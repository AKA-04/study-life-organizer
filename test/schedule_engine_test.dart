import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/features/scheduling/domain/schedule_engine.dart';

EngineTask t(String id, int min,
        {int rest = 0, DateTime? at, DateTime? due, bool locked = false, bool done = false, bool study = true}) =>
    EngineTask(id: id, title: id, durationMin: min, breakAfterMin: rest, start: at, deadline: due, locked: locked, done: done, isStudy: study);

final mon = DateTime(2027, 1, 4); // a Monday
DateTime m(int h, [int min = 0, int day = 0]) => DateTime(2027, 1, 4 + day, h, min);

ScheduleEngine engine({int from = 16, int to = 20, int max = 360, List<Block> busy = const [], Set<int> off = const {}}) =>
    ScheduleEngine(EngineConfig(
      hours: {for (var d = 1; d <= 7; d++) if (!off.contains(d)) d: [DayWindow(from * 60, to * 60)]},
      maxDailyStudyMin: max,
      busy: (day) => busy.where((b) => dateOnly(b.start) == day).toList(),
    ));

void main() {
  PlanResult plan(ScheduleEngine e, List<EngineTask> tasks, {List<EngineTask> fixed = const [], DateTime? from, int days = 6}) =>
      e.plan(tasks: tasks, fixed: fixed, from: from ?? mon, lastDay: addDays(mon, days));
  Map<String, DateTime?> starts(PlanResult r) => {for (final x in r.placed) x.id: x.start};

  test('places tasks in order with breaks between them', () {
    final r = plan(engine(), [t('a', 50, rest: 10), t('b', 45, rest: 15), t('c', 30)]);
    expect(starts(r), {'a': m(16), 'b': m(17), 'c': m(18)});
  });

  test('starts from now, rounded up to five minutes', () {
    expect(starts(plan(engine(), [t('a', 30)], from: DateTime(2027, 1, 4, 16, 2, 30))), {'a': m(16, 5)});
    expect(ScheduleEngine.roundUp(DateTime(2027, 1, 4, 16, 5, 1)), m(16, 10));
    expect(ScheduleEngine.roundUp(DateTime(2027, 1, 4, 23, 58)), m(0, 0, 1));
  });

  test('goes around commitments and locked tasks, keeping the break free', () {
    final e = engine(busy: [Block(m(17), m(18), 'gym')]);
    final r = plan(e, [t('a', 55, rest: 10), t('b', 30)], fixed: [t('x', 30, rest: 10, at: m(18), locked: true)]);
    expect(starts(r), {'a': m(18, 40), 'b': m(16, 0, 1)});
  });

  test('moves to the next day when the window or the daily limit is full', () {
    expect(starts(plan(engine(), [t('a', 200), t('b', 60)])), {'a': m(16), 'b': m(16, 0, 1)});
    expect(starts(plan(engine(max: 90), [t('a', 60), t('b', 60)])), {'a': m(16), 'b': m(16, 0, 1)});
  });

  test('fixed tasks count towards the daily limit; personal tasks do not', () {
    final fixed = [t('x', 60, at: m(8), done: true)];
    expect(starts(plan(engine(max: 90), [t('a', 60)], fixed: fixed)), {'a': m(16, 0, 1)});
    expect(starts(plan(engine(max: 90), [t('p', 60, study: false)], fixed: fixed)), {'p': m(16)});
  });

  test('skips days off', () {
    expect(starts(plan(engine(off: {1, 2}), [t('a', 30)])), {'a': m(16, 0, 2)});
  });

  test('says why a task was not placed and still places the others', () {
    final r = plan(engine(), [t('huge', 300), t('a', 200), t('b', 200)], days: 0);
    expect(starts(r), {'a': m(16)});
    expect(r.unplaced, {'huge': UnplacedReason.tooLong, 'b': UnplacedReason.noRoom});
  });

  test('a plan never produces overlaps or leaves the hours (many shapes)', () {
    for (var seed = 1; seed < 200; seed++) {
      final tasks = [for (var i = 0; i < 12; i++) t('$i', 10 + (seed * 7 + i * 13) % 80, rest: (seed + i) % 4 * 5)];
      final fixed = [t('f', 40, rest: 5, at: m(16 + seed % 3, seed % 60), locked: true)];
      final e = engine(busy: [Block(m(17, 0, 1), m(17, 30 + seed % 30, 1))]);
      final r = plan(e, tasks, fixed: fixed);
      final issues = e.validate([...r.placed, ...fixed]).where((i) => i.taskId != 'f');
      expect(issues, isEmpty, reason: 'seed $seed');
      expect(r.placed.length + r.unplaced.length, tasks.length);
      final order = r.placed.map((x) => x.start!).toList();
      expect(order, [...order]..sort());
    }
  });

  group('pushFollowing', () {
    final day = [t('a', 30, rest: 10, at: m(16)), t('b', 30, rest: 10, at: m(16, 40)), t('c', 30, at: m(18))];

    test('a gap absorbs the delay', () {
      final c = engine().pushFollowing(dayTasks: day, afterId: 'a', busyUntil: m(17));
      expect(c.map((x) => (x.task.id, x.to)), [('b', m(17))]);
    });

    test('a long delay cascades', () {
      final c = engine().pushFollowing(dayTasks: day, afterId: 'a', busyUntil: m(17, 45));
      expect(c.map((x) => (x.task.id, x.to)), [('b', m(17, 45)), ('c', m(18, 25))]);
    });

    test('locked tasks stay and are jumped over', () {
      final d = [day[0], day[1], t('c', 30, at: m(17, 30), locked: true)];
      final c = engine().pushFollowing(dayTasks: d, afterId: 'a', busyUntil: m(17));
      expect(c.map((x) => (x.task.id, x.to)), [('b', m(18))]);
    });

    test('only the next task when asked', () {
      final c = engine().pushFollowing(dayTasks: day, afterId: 'a', busyUntil: m(17, 45), onlyNext: true);
      expect(c.map((x) => (x.task.id, x.to)), [('b', m(18, 30))]);
    });

    test('a task pushed past midnight becomes unscheduled, not lost', () {
      final d = [t('a', 30, at: m(23)), t('b', 20, at: m(23, 30))];
      final c = engine().pushFollowing(dayTasks: d, afterId: 'a', busyUntil: m(23, 50));
      expect(c.single.to, isNull);
    });
  });

  test('validate reports each kind of problem', () {
    final e = engine(max: 60, busy: [Block(m(19), m(20), 'gym')]);
    Set<IssueType> types(List<EngineTask> x) => e.validate(x).map((i) => i.type).toSet();
    expect(types([t('a', 60, at: m(16)), t('p', 30, at: m(16, 30), study: false)]), {IssueType.overlap});
    expect(types([t('a', 0, at: m(16))]), {IssueType.badDuration});
    expect(types([t('a', 30, at: m(10))]), {IssueType.outsideHours});
    expect(types([t('a', 30, at: m(16), due: m(16, 10))]), {IssueType.afterDeadline});
    expect(types([t('a', 30, at: m(19, 15))]), {IssueType.commitment});
    expect(types([t('a', 40, at: m(16)), t('b', 40, at: m(17))]), {IssueType.overload});
    expect(types([t('a', 60, at: m(16))]), isEmpty);
  });

  test('a long task is checked against every task it covers', () {
    final issues = engine().validate([t('a', 120, at: m(16)), t('b', 10, at: m(16, 10)), t('c', 10, at: m(17))]);
    expect(issues.map((i) => i.otherId), ['b', 'c']);
  });
}
