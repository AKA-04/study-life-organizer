import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../settings/prefs.dart';
import 'domain/schedule_engine.dart';

enum PlanOrder { mine, deadline, priority }

/// A plan the user hasn't approved yet.
class Proposal {
  const Proposal(this.changes, this.unplaced, this.issues);
  final List<ScheduleChange> changes;
  final Map<String, UnplacedReason> unplaced;
  final List<ScheduleIssue> issues;
}

/// Connects stored data to the engine. Nothing here writes: callers show the
/// [Proposal] and only then apply it through the repository.
class ScheduleService {
  ScheduleService(this.tasks, this.commitments, this.prefs);

  final List<Task> tasks;
  final List<Commitment> commitments;
  final AppPrefs prefs;

  late final engine = ScheduleEngine(EngineConfig(
    hours: prefs.hours,
    maxDailyStudyMin: prefs.maxDailyStudy,
    busy: busyOn,
  ));

  List<Block> busyOn(DateTime day) => [
        for (final c in commitments)
          if (c.occursOn(day))
            Block(atMinute(day, c.startMin), atMinute(day, c.endMin), c.title),
      ];

  List<Task> get unscheduled =>
      tasks.where((t) => t.startAt == null && !t.done).toList();

  /// Plans [ids] between [from] and [lastDay]; every other task stays put.
  Proposal propose({
    required Set<String> ids,
    required DateTime from,
    required DateTime lastDay,
    PlanOrder order = PlanOrder.mine,
  }) {
    final moving =
        tasks.where((t) => ids.contains(t.id) && !t.done && !t.locked).toList();
    _sort(moving, order);
    final movingIds = moving.map((t) => t.id).toSet();
    final fixed = [
      for (final t in tasks)
        if (!movingIds.contains(t.id) && t.startAt != null) t.engine,
    ];
    final before = [for (final t in moving) t.engine];
    final plan = engine.plan(
        tasks: before, fixed: fixed, from: from, lastDay: lastDay);
    return Proposal(
      ScheduleEngine.diff(before, plan),
      plan.unplaced,
      _issuesAbout(movingIds, [...plan.placed, ...fixed]),
    );
  }

  /// Unfinished tasks from [now] to the end of the day, including ones whose
  /// time has already passed today.
  Set<String> remainingOn(DateTime day) => _movable((t) =>
      t.startAt != null && dateOnly(t.startAt!) == dateOnly(day));

  Set<String> remainingBetween(DateTime first, DateTime last) => _movable((t) =>
      t.startAt != null &&
      !dateOnly(t.startAt!).isBefore(first) &&
      !dateOnly(t.startAt!).isAfter(last));

  Set<String> missed(DateTime now) =>
      _movable((t) => t.startAt != null && t.endAt!.isBefore(now));

  /// Problems a single edited task would cause.
  List<ScheduleIssue> check(EngineTask edited) => _issuesAbout({
        edited.id
      }, [
        edited,
        for (final t in tasks)
          if (t.id != edited.id && t.startAt != null) t.engine,
      ]);

  /// What has to move on that day when a task and its break run until
  /// [busyUntil].
  List<ScheduleChange> push(String afterId, DateTime busyUntil,
      {bool onlyNext = false}) {
    final task = tasks.where((t) => t.id == afterId).firstOrNull;
    if (task?.startAt == null) return const [];
    final day = dateOnly(task!.startAt!);
    return engine.pushFollowing(
      dayTasks: [
        for (final t in tasks)
          if (t.startAt != null && dateOnly(t.startAt!) == day) t.engine,
      ],
      afterId: afterId,
      busyUntil: busyUntil,
      onlyNext: onlyNext,
    );
  }

  Set<String> _movable(bool Function(Task) test) => {
        for (final t in tasks)
          if (!t.done && !t.locked && test(t)) t.id,
      };

  List<ScheduleIssue> _issuesAbout(Set<String> ids, List<EngineTask> all) {
    final days = {
      for (final t in all)
        if (ids.contains(t.id) && t.start != null) dateOnly(t.start!),
    };
    return engine
        .validate(all)
        .where((i) =>
            ids.contains(i.taskId) ||
            ids.contains(i.otherId) ||
            days.contains(i.day))
        .toList();
  }

  static void _sort(List<Task> list, PlanOrder order) {
    final index = {for (var i = 0; i < list.length; i++) list[i].id: i};
    final far = DateTime(9999);
    int byDeadline(Task a, Task b) =>
        (a.deadline ?? far).compareTo(b.deadline ?? far);
    list.sort((a, b) {
      final c = switch (order) {
        // Already scheduled tasks keep their sequence; new ones follow.
        PlanOrder.mine => (a.startAt ?? far).compareTo(b.startAt ?? far),
        PlanOrder.deadline => byDeadline(a, b),
        PlanOrder.priority => b.priority.compareTo(a.priority),
      };
      if (c != 0) return c;
      final d = order == PlanOrder.priority ? byDeadline(a, b) : 0;
      return d != 0 ? d : index[a.id]!.compareTo(index[b.id]!);
    });
  }
}

final scheduleServiceProvider = Provider<ScheduleService>((ref) =>
    ScheduleService(
        ref.watch(tasksProvider),
        ref.watch(commitmentsProvider).valueOrNull ?? const [],
        ref.watch(prefsProvider)));
