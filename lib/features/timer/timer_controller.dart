import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/services/notification_service.dart';
import '../../data/repository.dart';
import '../settings/prefs.dart';
import 'domain/timer_run.dart';

/// Owns the running timer: saves it at every change, records finished
/// sessions, and keeps the alarms matching.
class TimerController extends Notifier<TimerRun?> {
  static const _key = 'timer';
  Timer? _wake;

  DateTime get _now => ref.read(clockProvider)();
  AppPrefs get _prefs => ref.read(prefsProvider);

  @override
  TimerRun? build() {
    ref.onDispose(() => _wake?.cancel());
    final saved = ref.watch(kvProvider).readJson(_key);
    if (saved == null) return null;
    final TimerRun run;
    try {
      run = TimerRun.fromJson(saved);
    } on Object {
      return null;
    }
    // Catch up with whatever happened while the app was closed.
    Future.microtask(refresh);
    return run;
  }

  void startManual({required int focusMin, required int breakMin, String? taskId, String? subjectId, String label = ''}) =>
      _start([
        Segment(isBreak: false, seconds: focusMin * 60, taskId: taskId, subjectId: subjectId, label: label),
        if (breakMin > 0) Segment(isBreak: true, seconds: breakMin * 60),
      ]);

  void startPomodoro({String? taskId, String? subjectId, String label = ''}) {
    final p = _prefs;
    _start([
      for (var i = 1; i <= p.rounds; i++) ...[
        Segment(isBreak: false, seconds: p.focusMin * 60, taskId: taskId, subjectId: subjectId, label: label),
        Segment(isBreak: true, seconds: (i == p.rounds ? p.longBreakMin : p.breakMin) * 60),
      ],
    ]);
  }

  /// Runs the given scheduled tasks with their own durations and breaks.
  void startSchedule(List<Task> tasks) {
    _start([
      for (final t in tasks) ...[
        Segment(isBreak: false, seconds: t.durationMin * 60, taskId: t.id, subjectId: t.subjectId, label: t.title),
        if (t.breakAfterMin > 0)
          Segment(isBreak: true, seconds: t.breakAfterMin * 60, taskId: t.id),
      ],
    ], fromSchedule: true);
  }

  void _start(List<Segment> segments, {bool fromSchedule = false}) {
    if (segments.isEmpty) return;
    final old = state;
    if (old != null) _record(old.end(_now).$2);
    _set(TimerRun.start(segments, _now,
        autoBreak: _prefs.autoBreak,
        autoNext: _prefs.autoNext,
        fromSchedule: fromSchedule));
  }

  void pause() => _set(_fresh?.pause(_now));
  void resume() => _set(_fresh?.resume(_now));
  void startWaiting() => _set(_fresh?.startWaiting(_now));
  void extend(int minutes) => _set(_fresh?.extend(minutes));
  void dropNextBreak() => _set(_fresh?.withoutNextBreak());

  void restart() {
    final run = _fresh;
    if (run == null) return;
    _record(run.end(_now).$2);
    _set(run.restart(_now));
  }

  void skip() => _step(_fresh?.skip(_now));

  void end() {
    _step(_fresh?.end(_now));
    _set(null);
  }

  /// Catches up with the clock.
  void refresh() {
    final run = state;
    if (run == null) return;
    final (next, records) = run.advance(_now);
    if (records.isEmpty) {
      _arm(run);
      return;
    }
    _record(records);
    _set(next);
  }

  /// [refresh], and sets the alarms again. They can be missing: Android may
  /// close the app before a change reached the notification plugin.
  void renew() {
    refresh();
    if (state != null) _notify(state);
  }

  /// The state after everything that already ended has been recorded.
  TimerRun? get _fresh {
    refresh();
    return state;
  }

  void _step(TimerStep? step) {
    if (step == null) return;
    _record(step.$2);
    _set(step.$1);
  }

  void _set(TimerRun? run) {
    state = run;
    ref.read(kvProvider).write(_key, run == null ? null : jsonEncode(run.toJson()));
    _arm(run);
    _notify(run);
  }

  /// Wakes the app at the end of the segment. Only for the open app: when it is
  /// suspended the alarms do the job and [refresh] catches up.
  void _arm(TimerRun? run) {
    _wake?.cancel();
    if (run == null || !run.isRunning) return;
    _wake = Timer(
        Duration(milliseconds: run.remainingMs(_now) + 30), refresh);
  }

  void _record(List<SegmentRecord> records) {
    if (records.isEmpty) return;
    final repo = ref.read(repoProvider);
    repo.addSessions(records);
    for (final r in records) {
      final id = r.segment.taskId;
      // Only schedule mode knows that the session covered the whole task.
      if (r.completed && !r.segment.isBreak && id != null && (state?.fromSchedule ?? false)) {
        repo.setDone(id, true);
      }
    }
  }

  void _notify(TimerRun? run) {
    final service = ref.read(notificationsProvider);
    final l = ref.read(stringsProvider);
    final p = _prefs;
    if (run == null || !run.isRunning) {
      service.showTimer(null, const [], sound: p.timerSound, vibrate: p.timerVibrate);
      return;
    }
    String name(Segment s) => s.isBreak
        ? l.breakTime
        : (s.label.isEmpty ? l.focusTime : s.label);
    final now = _now;
    final ends = run.upcomingEnds(now);
    final later = <TimerAlarm>[
      for (final (at, ended, next) in ends)
        TimerAlarm(
          at,
          next == null
              ? l.timerAllDone
              : ended.isBreak ? l.breakOver : l.sessionOver,
          next == null
              ? name(ended)
              : run.startsByItself(next)
                  ? l.nowRunning(name(next))
                  : l.tapToStart(name(next)),
          countdownTo: next != null && run.startsByItself(next)
              ? at.add(Duration(seconds: next.seconds))
              : null,
        ),
      if (p.warnMin > 0)
        for (final (at, ended, _) in ends)
          if (!ended.isBreak)
            TimerAlarm(at.subtract(Duration(minutes: p.warnMin)),
                l.minutesLeft(p.warnMin), name(ended)),
    ];
    service.showTimer(
        TimerAlarm(now, name(run.current), run.current.isBreak ? l.breakTime : l.focusTime,
            countdownTo: run.endsAt(now)),
        later,
        sound: p.timerSound,
        vibrate: p.timerVibrate);
  }
}

final timerProvider =
    NotifierProvider<TimerController, TimerRun?>(TimerController.new);
