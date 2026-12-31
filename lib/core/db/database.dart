import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Columns every synchronised table carries.
/// [updatedAt] decides conflicts (last write wins), [deleted] is a tombstone so
/// deletions reach other devices, [dirty] marks rows not yet uploaded.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  IntColumn get updatedAt => integer()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class Subjects extends Table with SyncColumns {
  TextColumn get name => text()();
  IntColumn get color => integer()();
  TextColumn get icon => text().withDefault(const Constant('book'))();
}

@TableIndex(name: 'lessons_subject', columns: {#subjectId})
class Lessons extends Table with SyncColumns {
  TextColumn get subjectId => text()();
  TextColumn get title => text()();
  TextColumn get chapter => text().withDefault(const Constant(''))();
  IntColumn get pageFrom => integer().nullable()();
  IntColumn get pageTo => integer().nullable()();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get doneAt => dateTime().nullable()();
}

/// The end time is never stored: it is always startAt + durationMin, so the
/// two can't disagree.
@TableIndex(name: 'tasks_start', columns: {#startAt})
@TableIndex(name: 'tasks_parent', columns: {#parentId})
class Tasks extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get category => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get documentId => text().nullable()();

  /// Set on subtasks, which are checklist items of the parent task.
  TextColumn get parentId => text().nullable()();
  IntColumn get durationMin => integer()();
  IntColumn get breakAfterMin => integer().withDefault(const Constant(0))();
  DateTimeColumn get startAt => dateTime().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(1))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get locked => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Time that is never available for study: classes, work, prayer, sport.
/// Weekly when [weekdays] is set (bit 0 = Monday), one-off when [date] is set.
class Commitments extends Table with SyncColumns {
  TextColumn get title => text()();
  IntColumn get weekdays => integer().withDefault(const Constant(0))();
  DateTimeColumn get date => dateTime().nullable()();
  IntColumn get startMin => integer()();
  IntColumn get endMin => integer()();
}

@TableIndex(name: 'sessions_start', columns: {#startedAt})
class TimerSessions extends Table with SyncColumns {
  TextColumn get taskId => text().nullable()();
  TextColumn get subjectId => text().nullable()();
  BoolColumn get isBreak => boolean()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  IntColumn get plannedSec => integer()();

  /// Time actually counted down: pauses are excluded.
  IntColumn get actualSec => integer()();
  BoolColumn get completed => boolean()();
}

class Reminders extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get taskId => text().nullable()();
  DateTimeColumn get at => dateTime()();
  TextColumn get recurrence => text().withDefault(const Constant('once'))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
}

/// A folder tree, and collections: a file sits in one folder but can be in
/// any number of collections.
class Folders extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get subjectId => text().nullable()();

  /// folder, revision, exam or collection.
  TextColumn get kind => text().withDefault(const Constant('folder'))();
}

/// A file or typed text. The original is kept on the device under
/// `documents/id/fileName`, and in private storage when [uploaded].
class Documents extends Table with SyncColumns {
  TextColumn get title => text()();

  /// pdf, image, docx, pptx, audio, video or text.
  TextColumn get kind => text()();
  TextColumn get fileName => text()();
  IntColumn get size => integer().withDefault(const Constant(0))();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get chapter => text().withDefault(const Constant(''))();
  TextColumn get folderId => text().nullable()();
  IntColumn get pageCount => integer().withDefault(const Constant(0))();

  /// pending, ready, partial (some pages have no text), none or failed.
  TextColumn get textState => text().withDefault(const Constant('pending'))();
  DateTimeColumn get addedAt => dateTime()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(false))();
}

/// Text of one page or slide; a long text file is cut into numbered parts.
@TableIndex(name: 'pages_document', columns: {#documentId})
class DocumentPages extends Table with SyncColumns {
  TextColumn get documentId => text()();
  IntColumn get page => integer()();
  TextColumn get heading => text().withDefault(const Constant(''))();
  TextColumn get content => text()();
  BoolColumn get ocr => boolean().withDefault(const Constant(false))();
}

class CollectionItems extends Table with SyncColumns {
  TextColumn get folderId => text()();
  TextColumn get documentId => text()();
}

/// Notes, and single definitions or formulas.
class Notes extends Table with SyncColumns {
  /// note, definition or formula.
  TextColumn get kind => text().withDefault(const Constant('note'))();
  TextColumn get title => text()();
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get documentId => text().nullable()();
  IntColumn get page => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Something made in the studio: a summary, map, chart or table.
class StudioItems extends Table with SyncColumns {
  TextColumn get kind => text()();
  TextColumn get title => text()();

  /// JSON, see StudioDoc.
  TextColumn get content => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get documentId => text().nullable()();
  TextColumn get personalNote => text().withDefault(const Constant(''))();
  BoolColumn get byAi => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

class Flashcards extends Table with SyncColumns {
  TextColumn get front => text()();
  TextColumn get back => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get documentId => text().nullable()();
  IntColumn get page => integer().nullable()();
  DateTimeColumn get dueAt => dateTime()();
  IntColumn get intervalDays => integer().withDefault(const Constant(0))();
  IntColumn get ease => integer().withDefault(const Constant(250))();
  IntColumn get lapses => integer().withDefault(const Constant(0))();
}

@TableIndex(name: 'reviews_at', columns: {#at})
class CardReviews extends Table with SyncColumns {
  TextColumn get cardId => text()();
  DateTimeColumn get at => dateTime()();

  /// 0 again, 1 hard, 2 good, 3 easy.
  IntColumn get grade => integer()();
}

@DataClassName('Quiz')
class Quizzes extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get documentId => text().nullable()();
  TextColumn get examId => text().nullable()();

  /// Minutes allowed; 0 = no limit. A mock exam always has one.
  IntColumn get timeLimitMin => integer().withDefault(const Constant(0))();
  BoolColumn get mock => boolean().withDefault(const Constant(false))();
  BoolColumn get byAi => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'questions_quiz', columns: {#quizId})
class QuizQuestions extends Table with SyncColumns {
  TextColumn get quizId => text()();

  /// choice, trueFalse, short, calculation or exam.
  TextColumn get kind => text()();
  TextColumn get prompt => text()();

  /// JSON list of choices.
  TextColumn get options => text().withDefault(const Constant('[]'))();
  TextColumn get answer => text()();
  TextColumn get explanation => text().withDefault(const Constant(''))();
  TextColumn get lessonId => text().nullable()();
  IntColumn get page => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class QuizAttempts extends Table with SyncColumns {
  TextColumn get quizId => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  IntColumn get correct => integer()();
  IntColumn get total => integer()();

  /// JSON map: question id to {answer, correct}.
  TextColumn get answers => text()();
}

class Exams extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get subjectId => text().nullable()();
  DateTimeColumn get at => dateTime()();
  TextColumn get place => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// JSON list of the lessons it covers; empty = the whole subject.
  TextColumn get lessonIds => text().withDefault(const Constant('[]'))();
}

/// One pass over a lesson or page range. [cycle] counts repeated passes.
class Revisions extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get examId => text().nullable()();
  IntColumn get cycle => integer().withDefault(const Constant(1))();
  IntColumn get pageFrom => integer().nullable()();
  IntColumn get pageTo => integer().nullable()();
  DateTimeColumn get dueAt => dateTime()();
  DateTimeColumn get doneAt => dateTime().nullable()();

  /// How it went: 1 weak, 2 fair, 3 strong. Set when done.
  IntColumn get confidence => integer().nullable()();
}

/// Habits and the steps of morning and evening routines.
class Habits extends Table with SyncColumns {
  TextColumn get title => text()();

  /// habit, morning or evening.
  TextColumn get kind => text().withDefault(const Constant('habit'))();

  /// Bit 0 = Monday.
  IntColumn get weekdays => integer().withDefault(const Constant(127))();
  IntColumn get remindMin => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// One row per habit and day; the id is made from both.
class HabitLogs extends Table with SyncColumns {
  TextColumn get habitId => text()();
  DateTimeColumn get day => dateTime()();
}

class UserLists extends Table with SyncColumns {
  TextColumn get title => text()();

  /// shopping, project or other.
  TextColumn get kind => text()();
  DateTimeColumn get deadline => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'items_list', columns: {#listId})
class ListItems extends Table with SyncColumns {
  TextColumn get listId => text()();
  TextColumn get title => text()();
  TextColumn get quantity => text().withDefault(const Constant(''))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Conversations extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get style => text().withDefault(const Constant('simple'))();
  TextColumn get subjectId => text().nullable()();
  TextColumn get lessonId => text().nullable()();

  /// JSON list of the documents the tutor may read in this chat.
  TextColumn get documentIds => text().withDefault(const Constant('[]'))();
  BoolColumn get useNotes => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastAt => dateTime()();
}

@TableIndex(name: 'messages_conversation', columns: {#conversationId})
class Messages extends Table with SyncColumns {
  TextColumn get conversationId => text()();

  /// user or assistant.
  TextColumn get role => text()();
  TextColumn get content => text()();

  /// JSON list of {documentId, page, title} the answer was based on.
  TextColumn get sources => text().withDefault(const Constant('[]'))();
  TextColumn get imageDocumentId => text().nullable()();
  DateTimeColumn get at => dateTime()();
}

/// Device-local values: preferences, running timer, sync cursors.
class KvEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [
  Subjects,
  Lessons,
  Tasks,
  Commitments,
  TimerSessions,
  Reminders,
  Folders,
  Documents,
  DocumentPages,
  CollectionItems,
  Notes,
  StudioItems,
  Flashcards,
  CardReviews,
  Quizzes,
  QuizQuestions,
  QuizAttempts,
  Exams,
  Revisions,
  Habits,
  HabitLogs,
  UserLists,
  ListItems,
  Conversations,
  Messages,
  KvEntries,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e])
      : super(e ?? driftDatabase(name: 'study_life'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(lessons, lessons.doneAt);
            await m.addColumn(tasks, tasks.documentId);
            // Creates the tables and indexes that don't exist yet.
            for (final e in allSchemaEntities) {
              if (_since2(e)) await m.create(e);
            }
          }
        },
      );

  bool _since2(DatabaseSchemaEntity e) {
    const first = {'subjects', 'lessons', 'tasks', 'commitments', 'timer_sessions', 'reminders', 'kv_entries'};
    const firstIndexes = {'lessons_subject', 'tasks_start', 'tasks_parent', 'sessions_start'};
    return !first.contains(e.entityName) && !firstIndexes.contains(e.entityName);
  }

  /// Tables that go to the cloud, parents before children.
  List<TableInfo<Table, dynamic>> get syncTables =>
      [
        subjects, lessons, tasks, commitments, timerSessions, reminders, //
        folders, documents, documentPages, collectionItems, notes, studioItems, flashcards, //
        cardReviews, quizzes, quizQuestions, quizAttempts, exams, revisions, //
        habits, habitLogs, userLists, listItems, conversations, messages,
      ];

  Future<void> eraseEverything() => transaction(() async {
        for (final t in allTables) {
          await delete(t).go();
        }
      });
}
