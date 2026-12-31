import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/core/db/kv_store.dart';
import 'package:study_life_organizer/data/models.dart';
import 'package:study_life_organizer/data/repository.dart';
import 'package:study_life_organizer/data/sync_service.dart';
import 'package:study_life_organizer/features/analytics/study_stats.dart';
import 'package:study_life_organizer/features/reminders/alarm_planner.dart';
import 'package:study_life_organizer/features/scheduling/domain/schedule_engine.dart';
import 'package:study_life_organizer/features/scheduling/schedule_service.dart';
import 'package:study_life_organizer/features/settings/prefs.dart';

import 'helpers.dart';

/// Behaves like the server: newest edit wins, every change gets a new number.
class FakeRemote implements RemoteStore {
  FakeRemote([this.userId = 'u1']);
  @override
  final String userId;
  final tables = <String, Map<String, (int, Map<String, dynamic>)>>{};
  int _rev = 0;

  @override
  Future<(List<Map<String, dynamic>>, String?)> pull(String table, String? cursor) async {
    final from = int.parse(cursor ?? '0');
    final rows = (tables[table] ?? {}).values.where((r) => r.$1 > from).toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));
    return ([for (final r in rows) r.$2], rows.isEmpty ? cursor : '${rows.last.$1}');
  }

  @override
  Future<void> push(String table, List<Map<String, dynamic>> rows) async {
    final t = tables[table] ??= {};
    for (final r in rows) {
      final old = t[r['id']];
      if (old != null && (old.$2['updated_at'] as int) >= (r['updated_at'] as int)) continue;
      t[r['id'] as String] = (++_rev, r);
    }
  }
}

void main() {
  late AppDatabase db;
  late TestClock clock;
  late Repository repo;
  setUp(() {
    db = memoryDb();
    clock = TestClock();
    repo = repoOf(db, clock);
  });
  tearDown(() => db.close());

  Future<List<Task>> tasks() => repo.watchTasks().first;
  Future<ScheduleService> service([Map<String, dynamic> prefs = const {}]) async =>
      ScheduleService((await tasks()).where((t) => t.parentId == null).toList(),
          await repo.watchCommitments().first, AppPrefs(prefs));

  group('repository', () {
    test('editing a task keeps what the form does not change', () async {
      await repo.saveTask(task('a'));
      await repo.setDone('a', true);
      await repo.saveTask(const TasksCompanion(id: Value('a'), title: Value('New')));
      final t = (await tasks()).single;
      expect((t.title, t.done, t.completedAt), ('New', true, clock.now));
    });

    test('steps are saved, removed and restored with their task', () async {
      final s1 = repo.newSubtask('a', 'one', 0), s2 = repo.newSubtask('a', 'two', 1);
      await repo.saveTask(task('a'), subtasks: [s1, s2]);
      await repo.saveTask(task('a'), subtasks: [s2]);
      expect((await tasks()).map((t) => t.title), containsAll(['Task a', 'two']));
      expect(await tasks(), hasLength(2));
      await repo.deleteTask('a');
      expect(await tasks(), isEmpty);
      await repo.restoreTask('a');
      expect((await tasks()).map((t) => t.title), containsAll(['Task a', 'two']));
    });

    test('undoing a delete does not bring back steps removed earlier', () async {
      final s1 = repo.newSubtask('a', 'one', 0), s2 = repo.newSubtask('a', 'two', 1);
      await repo.saveTask(task('a'), subtasks: [s1, s2]);
      await repo.saveTask(task('a'), subtasks: [s2]);
      clock.pass(1);
      await repo.deleteTask('a');
      await repo.restoreTask('a');
      expect(await tasks(), hasLength(2));
    });

    test('approved changes never touch done or locked tasks', () async {
      await repo.saveTask(task('a', start: monday));
      await repo.saveTask(task('b', start: monday, locked: true));
      await repo.saveTask(task('c', start: monday));
      final all = await tasks();
      await repo.setDone('a', true);
      final to = monday.add(const Duration(hours: 3));
      await repo.applyChanges([for (final t in all) ScheduleChange(t.engine, monday, to)]);
      final after = {for (final t in await tasks()) t.id: t.startAt};
      expect(after, {'a': monday, 'b': monday, 'c': to});
    });

    test('deleting a subject keeps its tasks', () async {
      await repo.saveSubject(id: 's', name: 'Physics', color: 1, icon: 'book');
      await repo.saveTask(task('a', subject: 's'));
      await repo.deleteSubject('s');
      expect(await repo.watchSubjects().first, isEmpty);
      expect((await tasks()).single.subjectId, isNull);
    });
  });

  group('schedule service', () {
    test('plans around a weekly commitment and changes nothing by itself', () async {
      await repo.saveCommitment(const CommitmentsCompanion(
          id: Value('c'), title: Value('Class'), weekdays: Value(1),
          startMin: Value(17 * 60), endMin: Value(19 * 60)));
      await repo.saveTask(task('a', min: 60));
      final p = (await service()).propose(ids: {'a'}, from: monday, lastDay: monday);
      expect(p.changes.single.to, DateTime(2027, 1, 4, 19));
      expect(p.issues, isEmpty);
      expect((await tasks()).single.startAt, isNull);
    });

    test('a one-off commitment only blocks its date', () async {
      await repo.saveCommitment(CommitmentsCompanion(
          id: const Value('c'), title: const Value('Doctor'), date: Value(monday),
          startMin: const Value(960), endMin: const Value(1320)));
      final s = await service();
      expect(s.busyOn(DateTime(2027, 1, 4)), hasLength(1));
      expect(s.busyOn(DateTime(2027, 1, 11)), isEmpty);
    });

    test('missed tasks are found; done and locked ones are left out', () async {
      final early = DateTime(2027, 1, 3, 17);
      await repo.saveTask(task('a', start: early));
      await repo.saveTask(task('b', start: early, locked: true));
      await repo.saveTask(task('c', start: early));
      await repo.setDone('c', true);
      expect((await service()).missed(clock.now), {'a'});
    });

    test('running over pushes later tasks of that day', () async {
      await repo.saveTask(task('a', start: monday));
      await repo.saveTask(task('b', start: DateTime(2027, 1, 4, 17, 5)));
      final ch = (await service()).push('a', DateTime(2027, 1, 4, 17, 20));
      expect(ch.single.task.id, 'b');
      expect(ch.single.to, DateTime(2027, 1, 4, 17, 20));
    });
  });

  group('reminders and alarms', () {
    Reminder r(DateTime at, Recurrence rec) => Reminder(
        id: 'r', updatedAt: 0, deleted: false, dirty: false, title: 'x', at: at, recurrence: rec.name, enabled: true);

    test('next occurrence of every repeat', () {
      final now = DateTime(2027, 1, 4, 16, 10); // Monday
      DateTime? next(DateTime at, Recurrence rec) => nextOccurrence(r(at, rec), now);
      final old = DateTime(2026, 12, 1, 9, 30); // Tuesday
      expect(next(old, Recurrence.once), isNull);
      expect(next(old, Recurrence.hourly), DateTime(2027, 1, 4, 16, 30));
      expect(next(old, Recurrence.daily), DateTime(2027, 1, 5, 9, 30));
      expect(next(old, Recurrence.weekly), DateTime(2027, 1, 5, 9, 30));
      expect(next(old, Recurrence.monthly), DateTime(2027, 2, 1, 9, 30));
      expect(next(DateTime(2027, 6), Recurrence.daily), DateTime(2027, 6));
    });

    test('the 31st skips months without one', () {
      expect(nextOccurrence(r(DateTime(2026, 12, 31, 9), Recurrence.monthly), DateTime(2027, 2, 2)),
          DateTime(2027, 3, 31, 9));
    });

    test('alarms follow the settings and leave out done and past tasks', () async {
      await repo.saveTask(task('a', start: monday.add(const Duration(hours: 1))));
      await repo.saveTask(task('past', start: monday.subtract(const Duration(hours: 5))));
      await repo.saveTask(task('done', start: monday.add(const Duration(hours: 2))));
      await repo.setDone('done', true);
      final all = await tasks();
      List alarms(Map<String, dynamic> p) => planAlarms(
          tasks: all, reminders: const [], prefs: AppPrefs(p), now: monday,
          texts: const AlarmTexts(start: 's', end: 'e', breakOver: 'b'));
      expect(alarms({}), hasLength(1));
      expect(alarms({'taskEndAlarm': true, 'breakEndAlarm': true}).map((a) => a.body), ['s', 'e', 'b']);
      expect(alarms({'taskStartAlarm': false}), isEmpty);
    });

    test('exams, deadlines and revisions are announced in time', () async {
      await repo.saveTask(task('a', deadline: DateTime(2027, 1, 7, 12)));
      final all = await tasks();
      List<(String, DateTime)> alarms(Map<String, dynamic> p) => [
            for (final a in planAlarms(
                tasks: all, reminders: const [], prefs: AppPrefs(p), now: monday,
                exams: [Exam(id: 'e', updatedAt: 0, deleted: false, dirty: false, title: 'Final', at: DateTime(2027, 1, 5, 9), place: '', notes: '', lessonIds: '[]')],
                revisions: [
                  for (final (i, day) in [2, 4, 6].indexed)
                    Revision(id: 'r$i', updatedAt: 0, deleted: false, dirty: false, title: 'R$i', dueAt: DateTime(2027, 1, day), cycle: 1),
                ],
                texts: const AlarmTexts(start: 's', end: 'e', breakOver: 'b', exam: 'exam', deadline: 'deadline', revision: 'revision')))
              (a.payload['kind'] as String, a.at),
          ];
      expect(alarms({}), [
        ('exam', DateTime(2027, 1, 4, 17)),
        ('revision', DateTime(2027, 1, 4, 17)),
        ('exam', DateTime(2027, 1, 5, 7)),
        ('task', DateTime(2027, 1, 6, 17)),
        ('revision', DateTime(2027, 1, 6, 17)),
        ('task', DateTime(2027, 1, 7, 10)),
      ]);
      expect(alarms({'studyReminders': false}), isEmpty);
    });

    test('classes ring every week, a one-time busy time once, and only when wanted', () {
      Commitment c(String id, {int days = 0, DateTime? date}) => Commitment(
          id: id, updatedAt: 0, deleted: false, dirty: false, title: id, weekdays: days, date: date, startMin: 480, endMin: 540);
      List alarms(Map<String, dynamic> p) => planAlarms(
          tasks: const [], reminders: const [], prefs: AppPrefs(p), now: monday,
          commitments: [c('Maths', days: 1 | 4), c('Trip', date: DateTime(2027, 1, 8)), c('Over', date: DateTime(2027, 1, 1))],
          texts: const AlarmTexts(start: 's', end: 'e', breakOver: 'b'));
      expect(alarms({}), isEmpty);
      final on = alarms({'classAlarm': true, 'classLead': 15});
      expect({for (final a in on) (a.title, a.at)}, {
        ('Maths', DateTime(2027, 1, 6, 7, 45)),
        ('Maths', DateTime(2027, 1, 11, 7, 45)),
        ('Trip', DateTime(2027, 1, 8, 7, 45)),
      });
      expect(on.every((a) => (a.payload as Map)['kind'] == 'class'), isTrue);
    });

    test('a habit rings on its days, and not again once done today', () {
      final h = Habit(id: 'h', updatedAt: 0, deleted: false, dirty: false, title: 'Walk', kind: 'habit', weekdays: 0x7f, remindMin: 1200, sortOrder: 0);
      List<DateTime> at(List<HabitLog> logs) => [
            for (final a in planAlarms(
                tasks: const [], reminders: const [], prefs: AppPrefs(const {}), now: monday, habits: [h], habitLogs: logs,
                texts: const AlarmTexts(start: 's', end: 'e', breakOver: 'b')))
              a.at,
          ];
      expect(at([]).first, DateTime(2027, 1, 4, 20));
      expect(at([]), hasLength(7));
      final done = at([HabitLog(id: 'l', updatedAt: 0, deleted: false, dirty: false, habitId: 'h', day: DateTime(2027, 1, 4))]);
      expect((done.first, done.length), (DateTime(2027, 1, 5, 20), 13));
    });
  });

  test('statistics separate focus, breaks and days', () {
    TimerSession s(int day, int sec, {bool rest = false, bool ok = true, String? subject}) => TimerSession(
        id: '$day$sec', updatedAt: 0, deleted: false, dirty: false, subjectId: subject, isBreak: rest,
        startedAt: DateTime(2027, 1, day, 10), endedAt: DateTime(2027, 1, day, 11),
        plannedSec: 1500, actualSec: sec, completed: ok);
    final st = StudyStats([s(4, 1500, subject: 'p'), s(4, 300, rest: true), s(5, 500, ok: false)],
        const [], DateTime(2027, 1, 3), DateTime(2027, 1, 10));
    expect((st.focusSec, st.breakSec, st.completed, st.interrupted, st.averageSec), (2000, 300, 1, 1, 1000));
    expect(st.byDay, {DateTime(2027, 1, 4): 1500, DateTime(2027, 1, 5): 500});
    expect(st.bySubject, {'p': 1500, null: 500});
  });

  test('pages are counted once per lesson and per revision', () {
    Lesson x(String id, int? a, int? b, DateTime? done) => Lesson(
        id: id, updatedAt: 0, deleted: false, dirty: false, subjectId: 's', title: id, chapter: '', description: '',
        pageFrom: a, pageTo: b, done: done != null, doneAt: done);
    Revision r(String lesson, int? a, int? b, DateTime? done) => Revision(
        id: lesson, updatedAt: 0, deleted: false, dirty: false, title: 'r', lessonId: lesson, pageFrom: a, pageTo: b, dueAt: monday, cycle: 1, doneAt: done);
    final st = StudyStats(const [], const [], DateTime(2027, 1, 3), DateTime(2027, 1, 10),
        lessons: [x('a', 10, 19, monday), x('b', 5, null, monday), x('c', 1, 9, DateTime(2027)), x('d', 1, 9, null)],
        revisions: [r('a', null, null, monday), r('c', 2, 4, monday), r('d', 1, 9, null)]);
    expect((st.lessonsDone, st.pagesStudied, st.revisionsDone, st.pagesRevised), (2, 11, 2, 13));
  });

  group('sync', () {
    test('two devices end up with the same data, and the newest edit wins', () async {
      final remote = FakeRemote();
      final db2 = memoryDb();
      addTearDown(db2.close);
      final one = SyncService(db, await KvStore.open(db));
      final two = SyncService(db2, await KvStore.open(db2));
      final clock2 = TestClock();
      final repo2 = repoOf(db2, clock2);

      await repo.saveTask(task('a', start: monday, deadline: monday));
      await one.sync(remote);
      await two.sync(remote);
      final copy = (await repo2.watchTasks().first).single;
      expect(copy.startAt, monday);
      expect(copy.dirty, isFalse);

      clock.pass(1);
      await repo.saveTask(const TasksCompanion(id: Value('a'), title: Value('older edit')));
      clock2.pass(2);
      await repo2.saveTask(const TasksCompanion(id: Value('a'), title: Value('newer edit')));
      await two.sync(remote);
      await one.sync(remote);
      await two.sync(remote);
      expect((await tasks()).single.title, 'newer edit');
      expect((await repo2.watchTasks().first).single.title, 'newer edit');

      clock.pass(5);
      await repo.deleteTask('a');
      await one.sync(remote);
      await two.sync(remote);
      expect(await repo2.watchTasks().first, isEmpty);
    });

    test('data of one account is never sent to another', () async {
      await repo.saveTask(task('a'));
      final s = SyncService(db, await KvStore.open(db));
      await s.sync(FakeRemote());
      final other = FakeRemote('u2');
      await expectLater(s.sync(other), throwsA(isA<SyncOwnerMismatch>()));
      expect(other.tables, isEmpty);
    });
  });
}
