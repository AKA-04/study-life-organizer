/// The timer's state machine. It never counts: every value is derived from
/// stored timestamps, so sleep, app switches and reboots can't make it drift.
library;

class Segment {
  const Segment({
    required this.isBreak,
    required this.seconds,
    this.taskId,
    this.subjectId,
    this.label = '',
  });

  final bool isBreak;
  final int seconds;
  final String? taskId;
  final String? subjectId;
  final String label;

  Map<String, dynamic> toJson() => {
        'b': isBreak,
        's': seconds,
        't': taskId,
        'u': subjectId,
        'l': label,
      };

  factory Segment.fromJson(Map<String, dynamic> j) => Segment(
        isBreak: j['b'] as bool,
        seconds: j['s'] as int,
        taskId: j['t'] as String?,
        subjectId: j['u'] as String?,
        label: j['l'] as String? ?? '',
      );
}

/// [waiting]: the previous segment ended and the next needs a tap to start.
enum TimerStatus { running, paused, waiting, finished }

/// One finished or interrupted segment, ready to be stored.
class SegmentRecord {
  const SegmentRecord(this.segment, this.startedAt, this.endedAt,
      this.plannedSec, this.actualSec, this.completed);
  final Segment segment;
  final DateTime startedAt;
  final DateTime endedAt;
  final int plannedSec;
  final int actualSec;
  final bool completed;
}

typedef TimerStep = (TimerRun, List<SegmentRecord>);

class TimerRun {
  const TimerRun({
    required this.segments,
    required this.index,
    required this.status,
    required this.startedAt,
    required this.totalMs,
    required this.anchorMs,
    required this.autoBreak,
    required this.autoNext,
    required this.fromSchedule,
  });

  final List<Segment> segments;
  final int index;
  final TimerStatus status;

  /// When the current segment first started.
  final DateTime startedAt;

  /// Current segment length including extensions.
  final int totalMs;

  /// Running: epoch ms at which the segment ends. Otherwise: ms remaining.
  final int anchorMs;
  final bool autoBreak;
  final bool autoNext;
  final bool fromSchedule;

  Segment get current => segments[index];
  Segment? get next => index + 1 < segments.length ? segments[index + 1] : null;
  bool get isRunning => status == TimerStatus.running;
  bool get isActive => isRunning || status == TimerStatus.paused;

  static TimerRun start(
    List<Segment> segments,
    DateTime now, {
    bool autoBreak = true,
    bool autoNext = false,
    bool fromSchedule = false,
  }) {
    assert(segments.isNotEmpty);
    final ms = segments.first.seconds * 1000;
    return TimerRun(
      segments: segments,
      index: 0,
      status: TimerStatus.running,
      startedAt: now,
      totalMs: ms,
      anchorMs: now.millisecondsSinceEpoch + ms,
      autoBreak: autoBreak,
      autoNext: autoNext,
      fromSchedule: fromSchedule,
    );
  }

  int remainingMs(DateTime now) => isRunning
      ? (anchorMs - now.millisecondsSinceEpoch).clamp(0, totalMs)
      : anchorMs.clamp(0, totalMs);

  /// 1 = full, 0 = empty.
  double fraction(DateTime now) =>
      totalMs == 0 ? 0 : remainingMs(now) / totalMs;

  DateTime endsAt(DateTime now) =>
      now.add(Duration(milliseconds: remainingMs(now)));

  bool startsByItself(Segment s) => s.isBreak ? autoBreak : autoNext;

  /// Brings the run up to [now]. When the app was closed this may finish
  /// several segments; each starts exactly where the previous one ended.
  TimerStep advance(DateTime now) {
    var run = this;
    final records = <SegmentRecord>[];
    while (run.isRunning && run.anchorMs <= now.millisecondsSinceEpoch) {
      final ended = DateTime.fromMillisecondsSinceEpoch(run.anchorMs);
      records.add(run._record(ended, run.totalMs, true));
      run = run._moveOn(ended);
    }
    return (run, records);
  }

  TimerRun pause(DateTime now) => isRunning
      ? _with(status: TimerStatus.paused, anchorMs: remainingMs(now))
      : this;

  TimerRun resume(DateTime now) => status == TimerStatus.paused
      ? _with(
          status: TimerStatus.running,
          anchorMs: now.millisecondsSinceEpoch + remainingMs(now))
      : this;

  /// Starts the segment that is waiting for a tap.
  TimerRun startWaiting(DateTime now) => status == TimerStatus.waiting
      ? _with(
          status: TimerStatus.running,
          startedAt: now,
          anchorMs: now.millisecondsSinceEpoch + totalMs)
      : this;

  /// Starts the current segment again from its full original length.
  TimerRun restart(DateTime now) => _with(
        status: TimerStatus.running,
        startedAt: now,
        totalMs: current.seconds * 1000,
        anchorMs: now.millisecondsSinceEpoch + current.seconds * 1000,
      );

  TimerRun extend(int minutes) => isActive || status == TimerStatus.waiting
      ? _with(
          totalMs: totalMs + minutes * 60000,
          anchorMs: anchorMs + minutes * 60000)
      : this;

  /// Leaves the current segment early. The next one starts right away: the
  /// person is holding the phone and has just asked for it.
  TimerStep skip(DateTime now) {
    final rec = _interrupted(now);
    var run = _moveOn(now);
    if (run.status == TimerStatus.waiting) run = run.startWaiting(now);
    return (run, rec);
  }

  TimerStep end(DateTime now) => (
        _with(status: TimerStatus.finished, anchorMs: 0),
        _interrupted(now),
      );

  /// Drops the break that follows the current segment.
  TimerRun withoutNextBreak() {
    if (next?.isBreak != true) return this;
    return _with(segments: [...segments]..removeAt(index + 1));
  }

  /// Segment ends still to come if nobody touches the phone, for alarms.
  List<(DateTime, Segment ended, Segment? next)> upcomingEnds(DateTime now) {
    final out = <(DateTime, Segment, Segment?)>[];
    if (!isRunning) return out;
    var at = DateTime.fromMillisecondsSinceEpoch(anchorMs);
    for (var i = index; i < segments.length; i++) {
      final following = i + 1 < segments.length ? segments[i + 1] : null;
      out.add((at, segments[i], following));
      if (following == null || !startsByItself(following)) break;
      at = at.add(Duration(seconds: following.seconds));
    }
    return out;
  }

  List<SegmentRecord> _interrupted(DateTime now) {
    if (!isActive) return const [];
    final actual = totalMs - remainingMs(now);
    return actual < 1000 ? const [] : [_record(now, actual, false)];
  }

  SegmentRecord _record(DateTime ended, int actualMs, bool completed) =>
      SegmentRecord(current, startedAt, ended, totalMs ~/ 1000,
          actualMs ~/ 1000, completed);

  TimerRun _moveOn(DateTime at) {
    final n = next;
    if (n == null) return _with(status: TimerStatus.finished, anchorMs: 0);
    final ms = n.seconds * 1000;
    final go = startsByItself(n);
    return _with(
      index: index + 1,
      status: go ? TimerStatus.running : TimerStatus.waiting,
      startedAt: at,
      totalMs: ms,
      anchorMs: go ? at.millisecondsSinceEpoch + ms : ms,
    );
  }

  TimerRun _with({
    List<Segment>? segments,
    int? index,
    TimerStatus? status,
    DateTime? startedAt,
    int? totalMs,
    int? anchorMs,
  }) =>
      TimerRun(
        segments: segments ?? this.segments,
        index: index ?? this.index,
        status: status ?? this.status,
        startedAt: startedAt ?? this.startedAt,
        totalMs: totalMs ?? this.totalMs,
        anchorMs: anchorMs ?? this.anchorMs,
        autoBreak: autoBreak,
        autoNext: autoNext,
        fromSchedule: fromSchedule,
      );

  Map<String, dynamic> toJson() => {
        'segments': [for (final s in segments) s.toJson()],
        'index': index,
        'status': status.name,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'totalMs': totalMs,
        'anchorMs': anchorMs,
        'autoBreak': autoBreak,
        'autoNext': autoNext,
        'fromSchedule': fromSchedule,
      };

  factory TimerRun.fromJson(Map<String, dynamic> j) => TimerRun(
        segments: [
          for (final s in j['segments'] as List)
            Segment.fromJson(s as Map<String, dynamic>)
        ],
        index: j['index'] as int,
        status: TimerStatus.values.byName(j['status'] as String),
        startedAt: DateTime.fromMillisecondsSinceEpoch(j['startedAt'] as int),
        totalMs: j['totalMs'] as int,
        anchorMs: j['anchorMs'] as int,
        autoBreak: j['autoBreak'] as bool,
        autoNext: j['autoNext'] as bool,
        fromSchedule: j['fromSchedule'] as bool,
      );
}
