import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/features/timer/domain/timer_run.dart';

final t0 = DateTime(2027, 1, 4, 16);
DateTime at(int min, [int sec = 0]) => t0.add(Duration(minutes: min, seconds: sec));
const focus = Segment(isBreak: false, seconds: 1500, taskId: 'a');
const rest = Segment(isBreak: true, seconds: 300);
const focus2 = Segment(isBreak: false, seconds: 1500, taskId: 'b');
TimerRun run({bool autoBreak = true, bool autoNext = true}) =>
    TimerRun.start(const [focus, rest, focus2], t0, autoBreak: autoBreak, autoNext: autoNext);

void main() {
  test('remaining time and fraction come from the clock', () {
    expect(run().remainingMs(at(10)), 15 * 60000);
    expect(run().fraction(at(10)), closeTo(0.6, 1e-9));
    expect(run().remainingMs(at(99)), 0);
  });

  test('pauses are not counted', () {
    final r = run().pause(at(10)).resume(at(40));
    expect(r.remainingMs(at(45)), 10 * 60000);
    final (_, recs) = r.end(at(45));
    expect(recs.single.actualSec, 15 * 60);
    expect(recs.single.completed, isFalse);
  });

  test('the break starts exactly when the focus session ended, even if noticed late', () {
    final (r, recs) = run().advance(at(27));
    expect(recs.single.completed, isTrue);
    expect(recs.single.endedAt, at(25));
    expect(r.current.isBreak, isTrue);
    expect(r.remainingMs(at(27)), 3 * 60000);
  });

  test('catches up through several segments after the app was closed', () {
    final (r, recs) = run().advance(at(600));
    expect(recs.map((x) => x.endedAt), [at(25), at(30), at(55)]);
    expect(r.status, TimerStatus.finished);
  });

  test('with automatic start off it waits, and time away is not counted', () {
    final (r, recs) = run(autoNext: false).advance(at(600));
    expect(recs.length, 2);
    expect(r.status, TimerStatus.waiting);
    expect(r.current.taskId, 'b');
    expect(r.startWaiting(at(600)).remainingMs(at(610)), 15 * 60000);
  });

  test('extending keeps the elapsed time', () {
    final r = run().extend(5);
    expect(r.remainingMs(at(10)), 20 * 60000);
    final (_, recs) = r.advance(at(30));
    expect(recs.first.plannedSec, 1800);
    final paused = run().pause(at(10)).extend(5);
    expect(paused.remainingMs(at(50)), 20 * 60000);
  });

  test('restart goes back to the original length', () {
    expect(run().extend(5).restart(at(12)).remainingMs(at(12)), 1500000);
  });

  test('skip records an interrupted session and starts the next one', () {
    final (r, recs) = run(autoBreak: false).skip(at(5));
    expect(recs.single.completed, isFalse);
    expect(r.isRunning, isTrue);
    expect(r.current.isBreak, isTrue);
    expect(r.remainingMs(at(6)), 4 * 60000);
  });

  test('ending while waiting records nothing', () {
    final (w, _) = run(autoBreak: false).advance(at(25));
    expect(w.end(at(26)).$2, isEmpty);
  });

  test('dropping the next break goes straight to the next task', () {
    final (r, _) = run().withoutNextBreak().advance(at(25));
    expect(r.current.taskId, 'b');
    expect(r.withoutNextBreak().segments.length, 2);
  });

  test('alarms cover the whole automatic chain and stop where a tap is needed', () {
    expect(run().upcomingEnds(t0).map((e) => e.$1), [at(25), at(30), at(55)]);
    expect(run(autoNext: false).upcomingEnds(t0).map((e) => e.$1), [at(25), at(30)]);
    expect(run().pause(at(1)).upcomingEnds(at(1)), isEmpty);
  });

  test('survives being saved and restored', () {
    final r = run().extend(3);
    final back = TimerRun.fromJson(jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>);
    expect(back.remainingMs(at(7)), r.remainingMs(at(7)));
    expect(back.segments.map((s) => s.taskId), ['a', null, 'b']);
  });
}
