import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import 'repository.dart';

/// Reading and writing any synchronised table with the same stamping rules as
/// [Repository]: every write is newer than the last and waits for upload.
extension Store on Repository {
  Insertable<D> _stamped<D>(UpdateCompanion<D> c) => RawValuesInsertable<D>({
        ...c.toColumns(false),
        'updated_at': Variable(now().millisecondsSinceEpoch),
        'dirty': const Constant(true),
      });

  /// Adds a row, or replaces the given columns when the id exists. New rows
  /// need every required column.
  Future<void> put<T extends SyncColumns, D>(TableInfo<T, D> t, UpdateCompanion<D> c) =>
      db.into(t).insertOnConflictUpdate(_stamped(c));

  Future<void> putAll<T extends SyncColumns, D>(TableInfo<T, D> t, Iterable<UpdateCompanion<D>> rows) =>
      db.transaction(() async {
        for (final r in rows) {
          await put(t, r);
        }
      });

  Future<void> edit<T extends SyncColumns, D>(TableInfo<T, D> t, String id, UpdateCompanion<D> c) =>
      (db.update(t)..where((x) => x.id.equals(id))).write(_stamped(c));

  Future<void> remove<T extends SyncColumns, D>(TableInfo<T, D> t, String id) =>
      removeWhere(t, (x) => x.id.equals(id));

  Future<void> removeWhere<T extends SyncColumns, D>(
          TableInfo<T, D> t, Expression<bool> Function(T) test) =>
      (db.update(t)..where((x) => test(x) & x.deleted.not())).write(RawValuesInsertable<D>({
        'deleted': const Constant(true),
        'updated_at': Variable(now().millisecondsSinceEpoch),
        'dirty': const Constant(true),
      }));

  Stream<List<D>> live<T extends SyncColumns, D>(TableInfo<T, D> t,
          {Expression<bool> Function(T)? where, List<OrderingTerm Function(T)> by = const []}) =>
      (db.select(t)
            ..where((x) => where == null ? x.deleted.not() : x.deleted.not() & where(x))
            ..orderBy(by))
          .watch();

  // Changes that touch more than one table ------------------------------------

  Future<void> setLessonDone(Lesson x, bool done) => updateLesson(x.id,
      LessonsCompanion(done: Value(done), doneAt: Value(done ? now() : null)));

  /// Removes a file's record, text and collection entries. Notes, cards and
  /// studio items made from it stay.
  Future<void> removeDocument(String id) => db.transaction(() async {
        await removeWhere(db.documentPages, (x) => x.documentId.equals(id));
        await removeWhere(db.collectionItems, (x) => x.documentId.equals(id));
        await remove(db.documents, id);
      });

  /// Removes a folder. What it held moves to the folder above.
  Future<void> removeFolder(Folder f) => db.transaction(() async {
        for (final d in await (db.select(db.documents)..where((x) => x.folderId.equals(f.id))).get()) {
          await edit(db.documents, d.id, DocumentsCompanion(folderId: Value(f.parentId)));
        }
        for (final c in await (db.select(db.folders)..where((x) => x.parentId.equals(f.id))).get()) {
          await edit(db.folders, c.id, FoldersCompanion(parentId: Value(f.parentId)));
        }
        await removeWhere(db.collectionItems, (x) => x.folderId.equals(f.id));
        await remove(db.folders, f.id);
      });

  Future<void> removeQuiz(String id) => db.transaction(() async {
        await removeWhere(db.quizQuestions, (x) => x.quizId.equals(id));
        await removeWhere(db.quizAttempts, (x) => x.quizId.equals(id));
        await remove(db.quizzes, id);
      });

  Future<void> removeExam(String id) => db.transaction(() async {
        // Revision that is already done stays in the statistics.
        await removeWhere(db.revisions, (x) => x.examId.equals(id) & x.doneAt.isNull());
        await remove(db.exams, id);
      });

  Future<void> removeList(String id) => db.transaction(() async {
        await removeWhere(db.listItems, (x) => x.listId.equals(id));
        await remove(db.userLists, id);
      });

  Future<void> removeHabit(String id) => db.transaction(() async {
        await removeWhere(db.habitLogs, (x) => x.habitId.equals(id));
        await remove(db.habits, id);
      });

  Future<void> removeConversation(String id) => db.transaction(() async {
        await removeWhere(db.messages, (x) => x.conversationId.equals(id));
        await remove(db.conversations, id);
      });

  Future<void> setHabitDone(String habitId, DateTime day, bool done) {
    final id = '$habitId-${day.year}-${day.month}-${day.day}';
    return done
        ? put(db.habitLogs, HabitLogsCompanion.insert(
            id: id, updatedAt: 0, habitId: habitId, day: day, deleted: const Value(false)))
        : remove(db.habitLogs, id);
  }

  Future<void> setInCollection(String folderId, String documentId, bool inside) {
    final id = '$folderId-$documentId';
    return inside
        ? put(db.collectionItems, CollectionItemsCompanion.insert(
            id: id, updatedAt: 0, folderId: folderId, documentId: documentId, deleted: const Value(false)))
        : remove(db.collectionItems, id);
  }
}

StreamProvider<List<D>> _table<T extends SyncColumns, D>(
        TableInfo<T, D> Function(AppDatabase) pick, List<OrderingTerm Function(T)> by) =>
    StreamProvider<List<D>>((ref) {
      final repo = ref.watch(repoProvider);
      return repo.live(pick(repo.db), by: by);
    });

StreamProviderFamily<List<D>, String> _child<T extends SyncColumns, D>(
        TableInfo<T, D> Function(AppDatabase) pick,
        Expression<String> Function(T) parent,
        List<OrderingTerm Function(T)> by) =>
    StreamProvider.family<List<D>, String>((ref, id) {
      final repo = ref.watch(repoProvider);
      return repo.live(pick(repo.db), where: (t) => parent(t).equals(id), by: by);
    });

OrderingTerm _down(Expression e) => OrderingTerm(expression: e, mode: OrderingMode.desc);
OrderingTerm _up(Expression e) => OrderingTerm(expression: e);

final foldersProvider = _table<$FoldersTable, Folder>((d) => d.folders, [(t) => _up(t.name)]);
final documentsProvider =
    _table<$DocumentsTable, Document>((d) => d.documents, [(t) => _down(t.addedAt)]);
final collectionItemsProvider =
    _table<$CollectionItemsTable, CollectionItem>((d) => d.collectionItems, []);
final notesProvider = _table<$NotesTable, Note>((d) => d.notes, [(t) => _down(t.createdAt)]);
final studioItemsProvider =
    _table<$StudioItemsTable, StudioItem>((d) => d.studioItems, [(t) => _down(t.createdAt)]);
final flashcardsProvider =
    _table<$FlashcardsTable, Flashcard>((d) => d.flashcards, [(t) => _up(t.dueAt)]);
final cardReviewsProvider = _table<$CardReviewsTable, CardReview>((d) => d.cardReviews, []);
final quizzesProvider = _table<$QuizzesTable, Quiz>((d) => d.quizzes, [(t) => _down(t.createdAt)]);
final attemptsProvider =
    _table<$QuizAttemptsTable, QuizAttempt>((d) => d.quizAttempts, [(t) => _down(t.startedAt)]);
final allQuestionsProvider =
    _table<$QuizQuestionsTable, QuizQuestion>((d) => d.quizQuestions, [(t) => _up(t.sortOrder)]);
final examsProvider = _table<$ExamsTable, Exam>((d) => d.exams, [(t) => _up(t.at)]);
final revisionsProvider = _table<$RevisionsTable, Revision>((d) => d.revisions, [(t) => _up(t.dueAt)]);
final habitsProvider = _table<$HabitsTable, Habit>((d) => d.habits, [(t) => _up(t.sortOrder), (t) => _up(t.id)]);
final habitLogsProvider = _table<$HabitLogsTable, HabitLog>((d) => d.habitLogs, []);
final listsProvider = _table<$UserListsTable, UserList>((d) => d.userLists, [(t) => _down(t.createdAt)]);
final allListItemsProvider = _table<$ListItemsTable, ListItem>(
    (d) => d.listItems, [(t) => _up(t.done), (t) => _up(t.sortOrder), (t) => _up(t.id)]);
final conversationsProvider =
    _table<$ConversationsTable, Conversation>((d) => d.conversations, [(t) => _down(t.lastAt)]);

final pagesProvider = _child<$DocumentPagesTable, DocumentPage>(
    (d) => d.documentPages, (t) => t.documentId, [(t) => _up(t.page)]);
final questionsProvider = _child<$QuizQuestionsTable, QuizQuestion>(
    (d) => d.quizQuestions, (t) => t.quizId, [(t) => _up(t.sortOrder), (t) => _up(t.id)]);
final messagesProvider = _child<$MessagesTable, Message>(
    (d) => d.messages, (t) => t.conversationId, [(t) => _up(t.at), (t) => _down(t.role)]);
