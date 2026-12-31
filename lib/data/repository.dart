import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/db/database.dart';
import '../core/providers.dart';
import '../features/scheduling/domain/schedule_engine.dart';
import '../features/timer/domain/timer_run.dart';

const _uuid = Uuid();

/// All reads and writes of user data. Every write stamps the row for sync.
class Repository {
  Repository(this.db, this.now);
  final AppDatabase db;
  final DateTime Function() now;

  static String newId() => _uuid.v4();
  int get _stamp => now().millisecondsSinceEpoch;

  // Reads -------------------------------------------------------------------

  Stream<List<Subject>> watchSubjects() => (db.select(db.subjects)
        ..where((t) => t.deleted.not())
        ..orderBy([(t) => OrderingTerm(expression: t.name)]))
      .watch();

  Stream<List<Lesson>> watchLessons() => (db.select(db.lessons)
        ..where((t) => t.deleted.not())
        ..orderBy([
          (t) => OrderingTerm(expression: t.pageFrom, nulls: NullsOrder.last),
          (t) => OrderingTerm(expression: t.title),
        ]))
      .watch();

  /// Every live task and subtask, in the user's order.
  Stream<List<Task>> watchTasks() => (db.select(db.tasks)
        ..where((t) => t.deleted.not())
        ..orderBy([
          (t) => OrderingTerm(expression: t.sortOrder),
          (t) => OrderingTerm(expression: t.id),
        ]))
      .watch();

  Stream<List<Commitment>> watchCommitments() => (db.select(db.commitments)
        ..where((t) => t.deleted.not())
        ..orderBy([(t) => OrderingTerm(expression: t.startMin)]))
      .watch();

  Stream<List<Reminder>> watchReminders() => (db.select(db.reminders)
        ..where((t) => t.deleted.not())
        ..orderBy([(t) => OrderingTerm(expression: t.at)]))
      .watch();

  Stream<List<TimerSession>> watchSessions(DateTime from, DateTime to) =>
      (db.select(db.timerSessions)
            ..where((t) =>
                t.deleted.not() &
                t.startedAt.isBiggerOrEqualValue(from) &
                t.startedAt.isSmallerThanValue(to)))
          .watch();

  Future<Task?> task(String id) => (db.select(db.tasks)
        ..where((t) => t.id.equals(id) & t.deleted.not()))
      .getSingleOrNull();

  // Writes ------------------------------------------------------------------

  Future<void> saveSubject(
          {String? id, required String name, required int color, required String icon}) =>
      db.into(db.subjects).insertOnConflictUpdate(SubjectsCompanion.insert(
          id: id ?? newId(),
          updatedAt: _stamp,
          dirty: const Value(true),
          name: name,
          color: color,
          icon: Value(icon)));

  /// Removes the subject and its lessons. Tasks stay, without a subject.
  Future<void> deleteSubject(String id) => db.transaction(() async {
        await (db.update(db.lessons)..where((t) => t.subjectId.equals(id)))
            .write(LessonsCompanion(
                deleted: const Value(true), dirty: const Value(true), updatedAt: Value(_stamp)));
        await (db.update(db.tasks)..where((t) => t.subjectId.equals(id)))
            .write(TasksCompanion(
                subjectId: const Value(null),
                lessonId: const Value(null),
                dirty: const Value(true),
                updatedAt: Value(_stamp)));
        await (db.update(db.subjects)..where((t) => t.id.equals(id))).write(
            SubjectsCompanion(
                deleted: const Value(true), dirty: const Value(true), updatedAt: Value(_stamp)));
      });

  Future<void> saveLesson(LessonsCompanion c) => db
      .into(db.lessons)
      .insertOnConflictUpdate(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  Future<void> updateLesson(String id, LessonsCompanion c) =>
      (db.update(db.lessons)..where((t) => t.id.equals(id))).write(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  /// Saves a task with its checklist. Subtasks missing from [subtasks] are
  /// removed.
  Future<void> saveTask(TasksCompanion c, {List<Task>? subtasks}) =>
      db.transaction(() async {
        final id = c.id.value;
        final exists = await task(id) != null;
        if (exists) {
          await updateTask(id, c);
        } else {
          await db.into(db.tasks).insert(c.copyWith(
              updatedAt: Value(_stamp),
              dirty: const Value(true),
              sortOrder: Value(_stamp ~/ 1000)));
        }
        if (subtasks == null) return;
        final keep = subtasks.map((s) => s.id).toSet();
        await (db.update(db.tasks)
              ..where((t) => t.parentId.equals(id) & t.id.isNotIn(keep)))
            .write(_tombstone());
        for (final s in subtasks) {
          await db.into(db.tasks).insertOnConflictUpdate(
              s.copyWith(updatedAt: _stamp, dirty: true));
        }
      });

  Task newSubtask(String parentId, String title, int order) => Task(
      id: newId(),
      updatedAt: _stamp,
      deleted: false,
      dirty: true,
      title: title,
      description: '',
      category: 'personal',
      parentId: parentId,
      durationMin: 0,
      breakAfterMin: 0,
      priority: 1,
      done: false,
      locked: false,
      sortOrder: order);

  Future<void> updateTask(String id, TasksCompanion c) =>
      (db.update(db.tasks)..where((t) => t.id.equals(id))).write(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  Future<void> setDone(String id, bool done) => updateTask(
      id,
      TasksCompanion(
          done: Value(done), completedAt: Value(done ? now() : null)));

  /// Deletes a task with its steps. They share one time stamp, which is how
  /// [restoreTask] tells them from steps that were removed earlier.
  Future<void> deleteTask(String id) => (db.update(db.tasks)
        ..where((t) =>
            (t.id.equals(id) | t.parentId.equals(id)) & t.deleted.not()))
      .write(_tombstone());

  Future<void> restoreTask(String id) => db.transaction(() async {
        final t = await (db.select(db.tasks)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (t == null || !t.deleted) return;
        await (db.update(db.tasks)
              ..where((x) =>
                  (x.id.equals(id) | x.parentId.equals(id)) &
                  x.deleted &
                  x.updatedAt.equals(t.updatedAt)))
            .write(TasksCompanion(
                deleted: const Value(false),
                dirty: const Value(true),
                updatedAt: Value(_stamp)));
      });

  TasksCompanion _tombstone() => TasksCompanion(
      deleted: const Value(true), dirty: const Value(true), updatedAt: Value(_stamp));

  Future<void> reorderTasks(List<String> ids) => db.transaction(() async {
        for (var i = 0; i < ids.length; i++) {
          await updateTask(ids[i], TasksCompanion(sortOrder: Value(i)));
        }
      });

  /// Applies approved times. Completed and locked tasks are skipped even if a
  /// change names them: they may have been finished since the preview.
  Future<void> applyChanges(List<ScheduleChange> changes) =>
      db.transaction(() async {
        for (final c in changes) {
          await (db.update(db.tasks)
                ..where((t) =>
                    t.id.equals(c.task.id) & t.done.not() & t.locked.not()))
              .write(TasksCompanion(
                  startAt: Value(c.to),
                  updatedAt: Value(_stamp),
                  dirty: const Value(true)));
        }
      });

  Future<void> saveCommitment(CommitmentsCompanion c) => db
      .into(db.commitments)
      .insertOnConflictUpdate(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  Future<void> deleteCommitment(String id) =>
      (db.update(db.commitments)..where((t) => t.id.equals(id))).write(
          CommitmentsCompanion(
              deleted: const Value(true), dirty: const Value(true), updatedAt: Value(_stamp)));

  Future<void> saveReminder(RemindersCompanion c) => db
      .into(db.reminders)
      .insertOnConflictUpdate(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  Future<void> updateReminder(String id, RemindersCompanion c) =>
      (db.update(db.reminders)..where((t) => t.id.equals(id))).write(
          c.copyWith(updatedAt: Value(_stamp), dirty: const Value(true)));

  Future<void> addSessions(List<SegmentRecord> records) => db.batch((b) {
        b.insertAll(db.timerSessions, [
          for (final r in records)
            TimerSessionsCompanion.insert(
                id: newId(),
                updatedAt: _stamp,
                taskId: Value(r.segment.taskId),
                subjectId: Value(r.segment.subjectId),
                isBreak: r.segment.isBreak,
                startedAt: r.startedAt,
                endedAt: r.endedAt,
                plannedSec: r.plannedSec,
                actualSec: r.actualSec,
                completed: r.completed),
        ]);
      });
}

final repoProvider = Provider<Repository>(
    (ref) => Repository(ref.watch(dbProvider), ref.watch(clockProvider)));

final subjectsProvider =
    StreamProvider<List<Subject>>((ref) => ref.watch(repoProvider).watchSubjects());
final lessonsProvider =
    StreamProvider<List<Lesson>>((ref) => ref.watch(repoProvider).watchLessons());
final allTasksProvider =
    StreamProvider<List<Task>>((ref) => ref.watch(repoProvider).watchTasks());
final commitmentsProvider = StreamProvider<List<Commitment>>(
    (ref) => ref.watch(repoProvider).watchCommitments());
final remindersProvider = StreamProvider<List<Reminder>>(
    (ref) => ref.watch(repoProvider).watchReminders());

/// Top-level tasks (without checklist items).
final tasksProvider = Provider<List<Task>>((ref) =>
    (ref.watch(allTasksProvider).valueOrNull ?? const [])
        .where((t) => t.parentId == null)
        .toList());

final subtasksProvider = Provider.family<List<Task>, String>((ref, id) =>
    (ref.watch(allTasksProvider).valueOrNull ?? const [])
        .where((t) => t.parentId == id)
        .toList());

/// Scheduled tasks of one day in time order.
final dayTasksProvider = Provider.family<List<Task>, DateTime>((ref, day) =>
    ref
        .watch(tasksProvider)
        .where((t) => t.startAt != null && dateOnly(t.startAt!) == day)
        .toList()
      ..sort((a, b) => a.startAt!.compareTo(b.startAt!)));

final subjectMapProvider = Provider<Map<String, Subject>>((ref) => {
      for (final s in ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[])
        s.id: s
    });

final sessionsProvider =
    StreamProvider.family<List<TimerSession>, (DateTime, DateTime)>(
        (ref, r) => ref.watch(repoProvider).watchSessions(r.$1, r.$2));
