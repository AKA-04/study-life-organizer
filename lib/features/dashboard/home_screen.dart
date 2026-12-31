import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app.dart';
import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/services/device.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../library/files.dart';
import '../reminders/reminders_screen.dart' show editReminder;
import '../scheduling/domain/schedule_engine.dart';
import '../scheduling/schedule_service.dart';
import '../scheduling/ui/review_sheet.dart';
import '../scheduling/ui/schedule_screen.dart' show ClassLines;
import '../scheduling/ui/task_tile.dart';
import '../settings/prefs.dart';
import '../timer/domain/timer_run.dart';
import '../timer/timer_controller.dart';
import '../timer/ui/timer_shapes.dart';

/// Today at a glance. Every number comes from stored tasks and sessions.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider);
    final now = ref.watch(minuteProvider).valueOrNull ?? ref.read(clockProvider)();
    final gap = SizedBox(height: context.shape.gap);
    final cards = prefs.homeOrder.where((c) => !prefs.homeHidden.contains(c));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l.appName),
        actions: [
          IconButton(
              tooltip: context.l.customiseHome,
              onPressed: () => showModalBottomSheet<void>(
                  useRootNavigator: true,
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => const _CustomiseSheet()),
              icon: const Icon(Icons.dashboard_customize_outlined)),
          IconButton(
              tooltip: context.l.more,
              onPressed: () => context.push('/more'),
              icon: const Icon(Icons.menu_rounded)),
        ],
      ),
      body: ref.watch(allTasksProvider).isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: context.page(4, 88, max: columnsWidth),
              children: [
                const PermissionBanner(),
                _Today(now),
                gap,
                CardColumns([
                  for (final c in cards) switch (c) {
                    HomeCard.next => _NextTask(now),
                    HomeCard.timer => const _TimerCard(),
                    HomeCard.quick => const _QuickActions(),
                    HomeCard.today => _TodayTasks(now),
                    HomeCard.stats => _Stats(now),
                    HomeCard.deadlines => _Deadlines(now),
                    HomeCard.reminders => _NextAlarm(now),
                  },
                ]),
              ],
            ),
    );
  }
}

/// Shown only while Android is blocking alarms, with the reason and the fix.
class PermissionBanner extends ConsumerWidget {
  const PermissionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(permissionsProvider).valueOrNull;
    if (p == null) return const SizedBox.shrink();
    if (p.notify && p.exact) return const _HuaweiTip();
    final l = context.l;
    final service = ref.read(notificationsProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: context.shape.gap),
      child: SoftCard(
        color: context.colors.tertiaryContainer,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.notify ? l.exactOffTitle : l.notifyOffTitle,
              style: context.text.titleSmall
                  ?.copyWith(color: context.colors.onTertiaryContainer)),
          const SizedBox(height: 4),
          Text(p.notify ? l.exactOffBody : l.notifyOffBody,
              style: TextStyle(color: context.colors.onTertiaryContainer)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () async {
                await (p.notify ? service.askExact() : service.askNotify());
                ref.invalidate(permissionsProvider);
              },
              child: Text(l.allow),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Shown on Huawei until it is closed: alarms need a setting only the user can change.
class _HuaweiTip extends ConsumerWidget {
  const _HuaweiTip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final huawei = ref.watch(isHuaweiProvider).valueOrNull ?? false;
    if (!huawei || ref.watch(prefsProvider).huaweiTipDone) return const SizedBox.shrink();
    final l = context.l;
    return Padding(
      padding: EdgeInsets.only(bottom: context.shape.gap),
      child: SoftCard(
        color: context.colors.tertiaryContainer,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.huaweiTitle,
              style: context.text.titleSmall?.copyWith(color: context.colors.onTertiaryContainer)),
          const SizedBox(height: 4),
          Text(l.huaweiBody, style: TextStyle(color: context.colors.onTertiaryContainer)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(children: [
              TextButton(
                  onPressed: () async {
                    if (!await openAppSettings() && context.mounted) showMessage(context, l.huaweiCantOpen);
                  },
                  child: Text(l.openSettings)),
              TextButton(
                  onPressed: () => ref.read(prefsProvider.notifier).set('huaweiTipDone', true),
                  child: Text(l.huaweiDone)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = context.colors;
    final tasks = ref.watch(dayTasksProvider(dateOnly(now)));
    final done = tasks.where((t) => t.done).length;
    final percent = tasks.isEmpty ? 0 : (done * 100 / tasks.length).round();
    final hello = now.hour < 12
        ? l.goodMorning
        : now.hour < 17 ? l.goodAfternoon : l.goodEvening;
    return SoftCard(
      color: c.primaryContainer,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: c.onPrimaryContainer),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hello,
                    style: context.text.headlineSmall
                        ?.copyWith(color: c.onPrimaryContainer)),
                Text(ref.watch(fmtProvider).fullDay(now)),
              ]),
            ),
            if (tasks.isNotEmpty)
              Text('$percent%',
                  style: context.text.headlineSmall
                      ?.copyWith(color: c.onPrimaryContainer)),
          ]),
          const SizedBox(height: 16),
          DayRibbon(tasks: tasks, now: now),
          if (tasks.isNotEmpty || ref.watch(scheduleServiceProvider).busyOn(dateOnly(now)).isEmpty) ...[
            const SizedBox(height: 10),
            Text(tasks.isEmpty ? l.nothingToday : l.doneAndLeft(done, tasks.length - done)),
          ],
        ]),
      ),
    );
  }
}

/// The day as one strip: each task sits at its real time, with a line at now.
class DayRibbon extends ConsumerWidget {
  const DayRibbon({super.key, required this.tasks, required this.now});
  final List<Task> tasks;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectMapProvider);
    final fmt = ref.watch(fmtProvider);
    final day = dateOnly(now);
    int minute(DateTime t) => t.difference(day).inMinutes.clamp(0, 1440);
    var first = 8 * 60, last = 22 * 60;
    for (final t in tasks) {
      final s = minute(t.startAt!), e = minute(t.endAt!);
      if (s < first) first = s ~/ 60 * 60;
      if (e > last) last = (e / 60).ceil() * 60;
    }
    final classes = [
      for (final b in ref.watch(scheduleServiceProvider).busyOn(day)) (minute(b.start), minute(b.end)),
    ];
    for (final (s, e) in classes) {
      if (s < first) first = s ~/ 60 * 60;
      if (e > last) last = (e / 60).ceil() * 60;
    }
    final c = context.colors;
    final nowMin = minute(now);
    return ExcludeSemantics(
      child: Column(children: [
        SizedBox(
          height: 30,
          child: LayoutBuilder(builder: (context, box) {
            double x(int m) => (m - first) / (last - first) * box.maxWidth;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: c.surface.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(9)),
                ),
              ),
              for (final (s, e) in classes)
                PositionedDirectional(
                  start: x(s),
                  width: x(e) - x(s),
                  top: 4,
                  bottom: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: c.onSurfaceVariant.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(5)),
                  ),
                ),
              for (final t in tasks)
                PositionedDirectional(
                  start: x(minute(t.startAt!)),
                  width: (x(minute(t.endAt!)) - x(minute(t.startAt!)))
                      .clamp(3, box.maxWidth),
                  top: 4,
                  bottom: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: taskColor(context, t, subjects)
                          .withValues(alpha: t.done ? .35 : 1),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              if (nowMin >= first && nowMin <= last)
                PositionedDirectional(
                  start: x(nowMin) - 1,
                  width: 2,
                  top: -4,
                  bottom: -4,
                  child: ColoredBox(color: c.onPrimaryContainer),
                ),
            ]);
          }),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final m in [first, (first + last) ~/ 2, last])
            Text(fmt.minuteOfDay(m), style: context.text.labelMedium?.copyWith(color: c.onPrimaryContainer)),
        ]),
      ]),
    );
  }
}

class _Titled extends StatelessWidget {
  const _Titled(this.title, this.children, {this.onTap});
  final String title;
  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SoftCard(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: context.text.titleMedium),
          const SizedBox(height: 10),
          ...children,
        ]),
      );
}

class _NextTask extends ConsumerWidget {
  const _NextTask(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final open = ref
        .watch(tasksProvider)
        .where((t) => !t.done && t.startAt != null && t.endAt!.isAfter(now))
        .toList()
      ..sort((a, b) => a.startAt!.compareTo(b.startAt!));
    final current = open.where((t) => !t.startAt!.isAfter(now)).firstOrNull;
    final next = open.where((t) => t.startAt!.isAfter(now)).firstOrNull;
    Widget line(Task t, String label, String time) => InkWell(
          onTap: () => context.push('/task/${t.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              SubjectBadge(task: t),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label,
                      style: context.text.labelLarge
                          ?.copyWith(color: context.colors.onSurfaceVariant)),
                  Text(t.title, style: context.text.titleSmall),
                  Text(time),
                ]),
              ),
              if (t == current)
                IconButton.filledTonal(
                    tooltip: l.startTask,
                    onPressed: () {
                      ref.read(timerProvider.notifier).startSchedule([t]);
                      context.push('/timer');
                    },
                    icon: const Icon(Icons.play_arrow_rounded)),
            ]),
          ),
        );
    return _Titled(l.nowAndNext, [
      if (current == null && next == null)
        Text(l.nothingNext,
            style: TextStyle(color: context.colors.onSurfaceVariant)),
      if (current != null)
        line(current, l.now, l.until(fmt.time(current.endAt!))),
      if (next != null)
        line(
            next,
            l.startsIn(l.mins((next.startAt!.difference(now).inSeconds / 60).ceil())),
            dateOnly(next.startAt!) == dateOnly(now)
                ? fmt.range(next.startAt!, next.endAt!)
                : fmt.dateTime(next.startAt!)),
    ]);
  }
}

class _TimerCard extends ConsumerWidget {
  const _TimerCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final run = ref.watch(timerProvider);
    final prefs = ref.watch(prefsProvider);
    if (run == null || run.status == TimerStatus.finished) {
      return SoftCard(
        onTap: () => context.push('/timer'),
        child: Row(children: [
          Icon(Icons.timer_outlined, color: context.colors.primary, size: 32),
          const SizedBox(width: 14),
          Expanded(child: Text(l.focusTimer, style: context.text.titleMedium)),
          FilledButton.tonal(
            onPressed: () {
              ref.read(timerProvider.notifier).startPomodoro();
              context.push('/timer');
            },
            child: Text(l.startMinutes(prefs.focusMin)),
          ),
        ]),
      );
    }
    return SoftCard(
      onTap: () => context.push('/timer'),
      child: Row(children: [
        SizedBox.square(
            dimension: 64,
            child: TimerFace(run: run, shape: TimerShape.circle, showTime: false)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(segmentName(l, run.current), style: context.text.titleSmall),
            RemainingText(run: run, style: context.text.headlineSmall),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final items = [
      (Icons.add_task_rounded, l.addTask, () => context.push('/task/new')),
      (Icons.auto_awesome_motion_rounded, l.makePlan, () => context.push('/plan')),
      (Icons.file_download_outlined, l.importSchedule, () => context.push('/import-schedule')),
      (Icons.timer_outlined, l.focusTimer, () => context.push('/timer')),
      (Icons.auto_awesome_rounded, l.askAi, () => context.push('/assistant')),
      (Icons.upload_file_rounded, l.addFiles, () => addFiles(context, ref)),
      (Icons.alarm_add_rounded, l.addReminder, () => editReminder(context)),
      (Icons.update_rounded, l.rescheduleMissed, () => reschedule(context, ref, 'missed')),
    ];
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (icon, label, run) in items)
        ActionChip(
            avatar: Icon(icon, size: 20),
            label: Text(label),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            onPressed: run),
    ]);
  }
}

class _TodayTasks extends ConsumerWidget {
  const _TodayTasks(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(dayTasksProvider(dateOnly(now)));
    final classes = ref.watch(scheduleServiceProvider).busyOn(dateOnly(now));
    return _Titled(context.l.todaySchedule, [
      ClassLines(classes),
      if (tasks.isEmpty && classes.isEmpty)
        Text(context.l.nothingToday,
            style: TextStyle(color: context.colors.onSurfaceVariant)),
      for (final t in tasks) TaskTile(task: t),
    ]);
  }
}

class _Stats extends ConsumerWidget {
  const _Stats(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final day = dateOnly(now);
    final sessions =
        ref.watch(sessionsProvider((day, addDays(day, 1)))).valueOrNull ?? const [];
    final focus = sessions.where((s) => !s.isBreak);
    final sec = focus.fold(0, (a, s) => a + s.actualSec);
    final finished = ref
        .watch(tasksProvider)
        .where((t) => t.completedAt != null && dateOnly(t.completedAt!) == day)
        .length;
    Widget stat(String value, String label) => Expanded(
          child: Column(children: [
            Text(value, style: context.text.titleLarge),
            Text(label,
                textAlign: TextAlign.center, style: context.text.bodySmall),
          ]),
        );
    return SoftCard(
      onTap: () => context.go('/progress'),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        stat(l.mins(sec ~/ 60), l.studiedToday),
        stat('${focus.where((s) => s.completed).length}', l.focusSessions),
        stat('$finished', l.tasksFinished),
      ]),
    );
  }
}

class _Deadlines extends ConsumerWidget {
  const _Deadlines(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final list = <(DateTime, String, String, IconData?)>[
      for (final t in ref.watch(tasksProvider))
        if (t.deadline != null && !t.done) (t.deadline!, t.title, '/task/${t.id}', null),
      for (final e in ref.watch(examsProvider).valueOrNull ?? const <Exam>[])
        if (e.at.isAfter(now)) (e.at, e.title, '/exam/${e.id}', Icons.school_outlined),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return _Titled(l.deadlines, [
      if (list.isEmpty)
        Text(l.noDeadlines,
            style: TextStyle(color: context.colors.onSurfaceVariant)),
      for (final (at, title, path, icon) in list.take(5))
        InkWell(
          onTap: () => context.push(path),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              if (icon != null) ...[Icon(icon, size: 18, semanticLabel: l.exam), const SizedBox(width: 8)],
              Expanded(child: Text(title)),
              const SizedBox(width: 12),
              Text(
                at.isBefore(now)
                    ? l.overdue
                    : ref.watch(fmtProvider).day(at),
                style: context.text.labelLarge?.copyWith(
                    color: at.isBefore(addDays(now, 1))
                        ? context.colors.error
                        : context.colors.onSurfaceVariant),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _NextAlarm extends ConsumerWidget {
  const _NextAlarm(this.now);
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final all = <(DateTime, String)>[
      for (final r in ref.watch(remindersProvider).valueOrNull ?? const <Reminder>[])
        if (r.enabled)
          if (nextOccurrence(r, now) case final at?) (at, r.title),
      if (prefs.taskStartAlarm)
        for (final t in ref.watch(tasksProvider))
          if (!t.done && t.startAt != null && t.startAt!.isAfter(now))
            (t.startAt!, t.title),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return _Titled(
      l.nextAlarm,
      [
        if (all.isEmpty)
          Text(l.noAlarms,
              style: TextStyle(color: context.colors.onSurfaceVariant))
        else
          Row(children: [
            Expanded(child: Text(all.first.$2)),
            const SizedBox(width: 12),
            Text(ref.watch(fmtProvider).dateTime(all.first.$1),
                style: context.text.labelLarge),
          ]),
      ],
      onTap: () => context.push('/reminders'),
    );
  }
}

class _CustomiseSheet extends ConsumerWidget {
  const _CustomiseSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    String name(HomeCard c) => switch (c) {
          HomeCard.next => l.nowAndNext,
          HomeCard.timer => l.focusTimer,
          HomeCard.quick => l.quickActions,
          HomeCard.today => l.todaySchedule,
          HomeCard.stats => l.statistics,
          HomeCard.deadlines => l.deadlines,
          HomeCard.reminders => l.nextAlarm,
        };
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(l.customiseHome, style: context.text.titleLarge),
      SwitchListTile(
          title: Text(l.compact),
          value: prefs.compact,
          onChanged: (v) => set('compact', v)),
      const Divider(),
      Flexible(
        child: ReorderableListView(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          onReorder: (from, to) {
            final list = prefs.homeOrder;
            list.insert(to > from ? to - 1 : to, list.removeAt(from));
            set('homeOrder', [for (final c in list) c.name]);
          },
          children: [
            for (final (i, c) in prefs.homeOrder.indexed)
              ListTile(
                key: ValueKey(c),
                leading: ReorderableDragStartListener(
                    index: i, child: const Icon(Icons.drag_handle_rounded)),
                title: Text(name(c)),
                trailing: Switch(
                  value: !prefs.homeHidden.contains(c),
                  onChanged: (show) => set('homeHidden', [
                    for (final h in HomeCard.values)
                      if (h == c ? !show : prefs.homeHidden.contains(h)) h.name,
                  ]),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
    ]);
  }
}
