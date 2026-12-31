/// The scheduling engine: pure Dart, no database, no clock, no widgets.
/// Everything that puts a task at a time (manual edits, automatic plans, AI
/// proposals later) is calculated or checked here.
library;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar-day arithmetic that stays correct across daylight-saving changes.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

DateTime atMinute(DateTime day, int minute) =>
    DateTime(day.year, day.month, day.day, 0, minute);

class EngineTask {
  const EngineTask({
    required this.id,
    required this.title,
    required this.durationMin,
    this.breakAfterMin = 0,
    this.start,
    this.deadline,
    this.done = false,
    this.locked = false,
    this.isStudy = true,
  });

  final String id;
  final String title;
  final int durationMin;
  final int breakAfterMin;
  final DateTime? start;
  final DateTime? deadline;
  final bool done;
  final bool locked;
  final bool isStudy;

  DateTime? get end => start?.add(Duration(minutes: durationMin));
  DateTime? get endWithBreak =>
      start?.add(Duration(minutes: durationMin + breakAfterMin));

  EngineTask at(DateTime? newStart) => EngineTask(
        id: id,
        title: title,
        durationMin: durationMin,
        breakAfterMin: breakAfterMin,
        start: newStart,
        deadline: deadline,
        done: done,
        locked: locked,
        isStudy: isStudy,
      );
}

class Block {
  const Block(this.start, this.end, [this.label = '']);
  final DateTime start;
  final DateTime end;
  final String label;

  bool overlaps(DateTime s, DateTime e) => s.isBefore(end) && e.isAfter(start);
}

/// Minutes since midnight.
class DayWindow {
  const DayWindow(this.startMin, this.endMin);
  final int startMin;
  final int endMin;
}

class EngineConfig {
  const EngineConfig({
    required this.hours,
    this.maxDailyStudyMin = 360,
    this.busy = _noBusy,
  });

  /// Available windows by weekday (1 = Monday). A missing day is a day off.
  final Map<int, List<DayWindow>> hours;
  final int maxDailyStudyMin;

  /// Fixed commitments on a given day.
  final List<Block> Function(DateTime day) busy;

  static List<Block> _noBusy(DateTime _) => const [];
}

enum UnplacedReason { tooLong, noRoom }

class PlanResult {
  const PlanResult(this.placed, this.unplaced);
  final List<EngineTask> placed;
  final Map<String, UnplacedReason> unplaced;
}

enum IssueType { overlap, badDuration, outsideHours, afterDeadline, overload, commitment }

class ScheduleIssue {
  const ScheduleIssue(this.type, {this.taskId, this.otherId, this.day, this.label});
  final IssueType type;
  final String? taskId;
  final String? otherId;
  final DateTime? day;
  final String? label;
}

class ScheduleChange {
  const ScheduleChange(this.task, this.from, this.to);
  final EngineTask task;
  final DateTime? from;

  /// Null means there was no room and the task becomes unscheduled.
  final DateTime? to;
}

class ScheduleEngine {
  const ScheduleEngine(this.config);
  final EngineConfig config;

  static DateTime roundUp(DateTime t, [int step = 5]) {
    final base = DateTime(t.year, t.month, t.day, t.hour, t.minute);
    final exact = base.isAtSameMomentAs(t) && t.minute % step == 0;
    if (exact) return base;
    return base.add(Duration(minutes: step - t.minute % step));
  }

  /// Places [tasks] one after another, in the order given, between [from] and
  /// the end of [lastDay]. [fixed] tasks (locked, completed or simply not being
  /// replanned) are never moved and never overlapped.
  PlanResult plan({
    required List<EngineTask> tasks,
    required List<EngineTask> fixed,
    required DateTime from,
    required DateTime lastDay,
  }) {
    final taken = _blocksOf(fixed);
    final load = _loadOf(fixed);
    final placed = <EngineTask>[];
    final unplaced = <String, UnplacedReason>{};
    var cursor = roundUp(from);
    final end = dateOnly(lastDay);

    for (final task in tasks) {
      if (!_canEverFit(task)) {
        unplaced[task.id] = UnplacedReason.tooLong;
        continue;
      }
      final slot = _firstSlot(task, cursor, end, taken, load);
      if (slot == null) {
        unplaced[task.id] = UnplacedReason.noRoom;
        continue;
      }
      final t = task.at(slot);
      placed.add(t);
      if (t.isStudy) {
        load.update(dateOnly(slot), (v) => v + t.durationMin,
            ifAbsent: () => t.durationMin);
      }
      cursor = t.endWithBreak!;
    }
    return PlanResult(placed, unplaced);
  }

  /// After something ran over until [busyUntil], moves only what has to move:
  /// later unlocked tasks on the same day are pushed back until a gap absorbs
  /// the delay. A task that no longer fits in the day comes back with no start.
  List<ScheduleChange> pushFollowing({
    required List<EngineTask> dayTasks,
    required String afterId,
    required DateTime busyUntil,
    bool onlyNext = false,
  }) {
    final current = dayTasks.firstWhere((t) => t.id == afterId);
    final day = dateOnly(current.start!);
    final later = dayTasks
        .where((t) =>
            t.id != afterId &&
            t.start != null &&
            !t.done &&
            !t.start!.isBefore(current.start!))
        .toList()
      ..sort((a, b) => a.start!.compareTo(b.start!));
    final movable = later.where((t) => !t.locked).toList();
    final moving = onlyNext ? movable.take(1).toList() : movable;
    final still = later.where((t) => !moving.contains(t)).toList();
    final blocks = [..._blocksOf(still), ...config.busy(day)];
    final changes = <ScheduleChange>[];
    final midnight = addDays(day, 1);
    var cursor = busyUntil;
    for (final t in moving) {
      if (!t.start!.isBefore(cursor)) break; // The gap absorbed the delay.
      final s = _skipBlocks(cursor, t.durationMin + t.breakAfterMin, blocks);
      if (s.add(Duration(minutes: t.durationMin)).isAfter(midnight)) {
        changes.add(ScheduleChange(t, t.start, null));
        continue;
      }
      changes.add(ScheduleChange(t, t.start, s));
      cursor = t.at(s).endWithBreak!;
    }
    return changes;
  }

  /// Independent check of any set of scheduled tasks, whoever produced it.
  List<ScheduleIssue> validate(List<EngineTask> tasks) {
    final issues = <ScheduleIssue>[];
    final list = tasks.where((t) => t.start != null).toList()
      ..sort((a, b) => a.start!.compareTo(b.start!));
    for (var i = 0; i < list.length; i++) {
      final t = list[i];
      if (t.durationMin <= 0) {
        issues.add(ScheduleIssue(IssueType.badDuration, taskId: t.id));
        continue;
      }
      // Compare with every later task that starts before this one ends, not
      // only the neighbour: a long task can cover several short ones.
      for (var j = i + 1; j < list.length; j++) {
        if (!list[j].start!.isBefore(t.end!)) break;
        issues.add(ScheduleIssue(IssueType.overlap,
            taskId: t.id, otherId: list[j].id));
      }
      if (t.done) continue;
      final day = dateOnly(t.start!);
      for (final b in config.busy(day)) {
        if (b.overlaps(t.start!, t.end!)) {
          issues.add(ScheduleIssue(IssueType.commitment,
              taskId: t.id, label: b.label));
        }
      }
      final inside = (config.hours[day.weekday] ?? const []).any((w) =>
          !t.start!.isBefore(atMinute(day, w.startMin)) &&
          !t.end!.isAfter(atMinute(day, w.endMin)));
      if (t.isStudy && !inside) {
        issues.add(ScheduleIssue(IssueType.outsideHours, taskId: t.id));
      }
      if (t.deadline != null && t.end!.isAfter(t.deadline!)) {
        issues.add(ScheduleIssue(IssueType.afterDeadline, taskId: t.id));
      }
    }
    _loadOf(list).forEach((day, minutes) {
      if (minutes > config.maxDailyStudyMin) {
        issues.add(ScheduleIssue(IssueType.overload, day: day));
      }
    });
    return issues;
  }

  /// What a plan would change compared with the current times.
  static List<ScheduleChange> diff(List<EngineTask> before, PlanResult plan) {
    final after = {for (final t in plan.placed) t.id: t.start};
    return [
      for (final t in before)
        if (after[t.id] != t.start) ScheduleChange(t, t.start, after[t.id]),
    ];
  }

  bool _canEverFit(EngineTask t) {
    if (t.isStudy && t.durationMin > config.maxDailyStudyMin) return false;
    return config.hours.values
        .expand((w) => w)
        .any((w) => w.endMin - w.startMin >= t.durationMin);
  }

  DateTime? _firstSlot(EngineTask t, DateTime cursor, DateTime lastDay,
      List<Block> taken, Map<DateTime, int> load) {
    for (var day = dateOnly(cursor);
        !day.isAfter(lastDay);
        day = addDays(day, 1)) {
      if (t.isStudy &&
          (load[day] ?? 0) + t.durationMin > config.maxDailyStudyMin) {
        continue;
      }
      final blocks = [...taken, ...config.busy(day)];
      final windows = [...?config.hours[day.weekday]]
        ..sort((a, b) => a.startMin.compareTo(b.startMin));
      for (final w in windows) {
        var s = atMinute(day, w.startMin);
        if (cursor.isAfter(s)) s = cursor;
        s = _skipBlocks(s, t.durationMin + t.breakAfterMin, blocks);
        // The break may run past the end of the window, the task may not.
        final e = s.add(Duration(minutes: t.durationMin));
        if (!e.isAfter(atMinute(day, w.endMin))) return s;
      }
    }
    return null;
  }

  static DateTime _skipBlocks(DateTime s, int minutes, List<Block> blocks) {
    var moved = true;
    while (moved) {
      moved = false;
      for (final b in blocks) {
        if (b.overlaps(s, s.add(Duration(minutes: minutes)))) {
          s = b.end;
          moved = true;
        }
      }
    }
    return s;
  }

  static List<Block> _blocksOf(List<EngineTask> tasks) => [
        for (final t in tasks)
          if (t.start != null) Block(t.start!, t.endWithBreak!, t.title),
      ];

  static Map<DateTime, int> _loadOf(List<EngineTask> tasks) {
    final load = <DateTime, int>{};
    for (final t in tasks) {
      if (t.start == null || !t.isStudy) continue;
      load.update(dateOnly(t.start!), (v) => v + t.durationMin,
          ifAbsent: () => t.durationMin);
    }
    return load;
  }
}
