import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/features/settings/prefs.dart';
import 'package:study_life_organizer/features/timer/domain/timer_run.dart';
import 'package:study_life_organizer/features/timer/timer_controller.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late TestClock clock;
  late FakeNotifications notifications;
  late ProviderContainer box;

  Future<ProviderContainer> open() async =>
      ProviderContainer(overrides: await overrides(db, notifications, clock));

  setUp(() async {
    db = memoryDb();
    clock = TestClock();
    notifications = FakeNotifications();
    box = await open();
  });
  tearDown(() async {
    box.dispose();
    await db.close();
  });

  Future<List<TimerSession>> sessions() => db.select(db.timerSessions).get();

  test('survives the app being killed and records what happened meanwhile', () async {
    box.read(timerProvider.notifier).startPomodoro();
    expect(notifications.timerNow!.countdownTo, monday.add(const Duration(minutes: 25)));
    await pumpEventQueue();
    box.dispose();

    clock.pass(27);
    box = await open();
    box.read(timerProvider);
    await pumpEventQueue();
    final run = box.read(timerProvider)!;
    expect(run.current.isBreak, isTrue);
    expect(run.remainingMs(clock.now), 3 * 60000);
    final s = (await sessions()).single;
    expect((s.completed, s.actualSec, s.endedAt), (true, 1500, monday.add(const Duration(minutes: 25))));
  });

  test('alarms lost when the app closed are set again', () async {
    box.read(timerProvider.notifier).startManual(focusMin: 45, breakMin: 0);
    await pumpEventQueue();
    box.dispose();

    notifications = FakeNotifications();
    clock.pass(1);
    box = await open();
    box.read(timerProvider.notifier).renew();
    expect(notifications.timerNow, isNotNull);
    expect(notifications.timerLater.map((a) => a.at), contains(monday.add(const Duration(minutes: 45))));
  });

  test('schedule mode finishes the task; ending early does not', () async {
    final repo = repoOf(db, clock);
    await repo.saveTask(task('a', start: monday));
    await repo.saveTask(task('b', start: monday));
    final all = await repo.watchTasks().first;
    final timer = box.read(timerProvider.notifier);

    timer.startSchedule([all[0]]);
    clock.pass(20);
    timer.end();
    await pumpEventQueue();
    expect((await repo.task(all[0].id))!.done, isFalse);
    expect((await sessions()).single.completed, isFalse);

    timer.startSchedule([all[1]]);
    clock.pass(46);
    timer.refresh();
    await pumpEventQueue();
    expect((await repo.task(all[1].id))!.done, isTrue);
  });

  test('pausing removes the alarms, and warnings come before the end', () async {
    box.read(prefsProvider.notifier).set('warnMin', 5);
    final timer = box.read(timerProvider.notifier)..startManual(focusMin: 30, breakMin: 0);
    expect(notifications.timerLater.map((a) => a.at),
        containsAll([monday.add(const Duration(minutes: 25)), monday.add(const Duration(minutes: 30))]));
    timer.pause();
    expect(notifications.timerNow, isNull);
    expect(notifications.timerLater, isEmpty);
    expect(box.read(timerProvider)!.status, TimerStatus.paused);
  });

  test('a finished timer is recorded once', () async {
    final timer = box.read(timerProvider.notifier)..startManual(focusMin: 10, breakMin: 0);
    clock.pass(60);
    timer.refresh();
    timer.refresh();
    timer.end();
    await pumpEventQueue();
    expect(await sessions(), hasLength(1));
  });
}
