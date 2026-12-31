import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' hide Block;

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../data/store.dart';
import '../../settings/prefs.dart';
import '../domain/schedule_engine.dart';
import '../schedule_service.dart';
import 'review_sheet.dart';
import 'task_tile.dart';

enum _View { day, week, month, list }

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});
  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late var _view = _View.values.asNameMap()[ref.read(prefsProvider).calendarView] ?? _View.day;
  late DateTime _day = dateOnly(ref.read(clockProvider)());

  void _move(int dir) => setState(() => _day = switch (_view) {
        _View.week => addDays(_day, 7 * dir),
        _View.month => DateTime(_day.year, _day.month + dir),
        _ => addDays(_day, dir),
      });

  void _reschedule(String what) => reschedule(context, ref, what, day: _day);

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final today = dateOnly(ref.watch(minuteProvider).valueOrNull ?? ref.read(clockProvider)());
    final first = weekStartOf(_day, ref.watch(prefsProvider).weekStart);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.schedule),
        actions: [
          IconButton(
              tooltip: l.makePlan,
              onPressed: () => context.push('/plan'),
              icon: const Icon(Icons.auto_awesome_motion_rounded)),
          IconButton(
              tooltip: l.importSchedule,
              onPressed: () => context.push('/import-schedule'),
              icon: const Icon(Icons.file_download_outlined)),
          PopupMenuButton<String>(
            tooltip: l.reschedule,
            icon: const Icon(Icons.update_rounded),
            onSelected: _reschedule,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'missed', child: Text(l.rescheduleMissed)),
              PopupMenuItem(value: 'day', child: Text(l.rescheduleDay)),
              PopupMenuItem(value: 'week', child: Text(l.rescheduleWeek)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
          heroTag: null,
          tooltip: l.addTask,
          onPressed: () => context.push('/task/new?day=${_day.toIso8601String()}'),
          child: const Icon(Icons.add_rounded)),
      body: Column(children: [
        Padding(
          padding: context.page(0, 0, max: 960),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_View>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: _View.day, label: Text(l.day)),
                ButtonSegment(value: _View.week, label: Text(l.week)),
                ButtonSegment(value: _View.month, label: Text(l.month)),
                ButtonSegment(value: _View.list, label: Text(l.checklist)),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
        ),
        if (_view != _View.list)
          Padding(
            padding: context.page(4, 4, max: 960, side: 8),
            child: Row(children: [
              IconButton(
                  tooltip: l.previous,
                  onPressed: () => _move(-1),
                  icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: Text(
                    switch (_view) {
                      _View.month => fmt.month(_day),
                      _View.week => '${fmt.day(first)} – ${fmt.day(addDays(first, 6))}',
                      _ => fmt.fullDay(_day),
                    },
                    textAlign: TextAlign.center,
                    style: context.text.titleSmall),
              ),
              if (_day != today)
                TextButton(
                    onPressed: () => setState(() => _day = today),
                    child: Text(l.today)),
              IconButton(
                  tooltip: l.next,
                  onPressed: () => _move(1),
                  icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
        Expanded(
          child: AsyncBody(
            value: ref.watch(allTasksProvider),
            builder: (_) => switch (_view) {
              _View.day => _DayTimeline(_day),
              _View.week => _WeekView(first, today, _open),
              _View.month => _MonthView(_day, today, _open),
              _View.list => const _Checklist(),
            },
          ),
        ),
      ]),
    );
  }

  void _open(DateTime day) => setState(() {
        _day = day;
        _view = _View.day;
      });
}

/// Hours down the side, every task at its exact place and height.
class _DayTimeline extends ConsumerWidget {
  const _DayTimeline(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final prefs = ref.watch(prefsProvider);
    final tasks = ref.watch(dayTasksProvider(day));
    final subjects = ref.watch(subjectMapProvider);
    final now = ref.watch(minuteProvider).valueOrNull;
    final busy = ref.watch(scheduleServiceProvider).busyOn(day);
    final exams = examsOn(ref, day);
    if (tasks.isEmpty && busy.isEmpty) {
      if (exams.isNotEmpty) return ListView(padding: context.page(16, 16), children: [ExamLines(exams)]);
      return EmptyState(
          icon: Icons.wb_sunny_outlined,
          title: l.emptyDay,
          body: l.emptyDayBody,
          action: Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            FilledButton.tonal(onPressed: () => context.push('/plan'), child: Text(l.makePlan)),
            TextButton(onPressed: () => context.push('/import-schedule'), child: Text(l.importSchedule)),
          ]));
    }
    int minute(DateTime t) => t.difference(day).inMinutes.clamp(0, 1440);
    var first = 24, last = 0;
    void include(DateTime s, DateTime e) {
      if (minute(s) ~/ 60 < first) first = minute(s) ~/ 60;
      if ((minute(e) / 60).ceil() > last) last = (minute(e) / 60).ceil();
    }
    for (final t in tasks) {
      include(t.startAt!, t.engine.endWithBreak!);
    }
    for (final b in busy) {
      include(b.start, b.end);
    }
    // Tall enough that a 15-minute task can hold a line of text.
    final perMin = prefs.hourHeight / 60 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6);
    double y(DateTime t) => (minute(t) - first * 60) * perMin;
    const gutter = 72.0;
    final c = context.colors;
    final columns = _columns(tasks);
    return SingleChildScrollView(
      padding: context.page(8, 96, max: 960),
      child: Column(children: [ExamLines(exams), LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth - gutter;
        return SizedBox(
          // Room for the last hour's label, which hangs below its line.
          height: (last - first) * 60 * perMin + MediaQuery.textScalerOf(context).scale(26),
          child: Stack(children: [
            for (var h = first; h <= last; h++) ...[
              PositionedDirectional(
                  start: 0,
                  top: (h - first) * 60 * perMin,
                  width: gutter - 8,
                  child: Text(fmt.minuteOfDay(h * 60 % 1440),
                      style: context.text.bodySmall?.copyWith(color: c.onSurfaceVariant))),
              PositionedDirectional(
                  start: gutter,
                  end: 0,
                  top: (h - first) * 60 * perMin,
                  child: Divider(height: 1, color: c.outlineVariant.withValues(alpha: .5))),
            ],
            for (final b in busy)
              PositionedDirectional(
                start: gutter,
                end: 0,
                top: y(b.start),
                height: y(b.end) - y(b.start),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  alignment: AlignmentDirectional.topStart,
                  decoration: BoxDecoration(
                      color: c.surfaceContainerHighest.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(context.shape.radius / 2)),
                  child: Text(b.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: c.onSurfaceVariant)),
                ),
              ),
            for (final t in tasks) ...[
              if (t.breakAfterMin > 0)
                PositionedDirectional(
                  start: gutter + 14,
                  end: 0,
                  top: y(t.endAt!),
                  height: t.breakAfterMin * perMin,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: t.breakAfterMin * perMin < 14
                        ? null
                        : Text('${l.breakTime} · ${l.mins(t.breakAfterMin)}',
                            maxLines: 1,
                            style: context.text.labelMedium?.copyWith(
                                height: 1, color: c.onSurfaceVariant)),
                  ),
                ),
              PositionedDirectional(
                start: gutter + width * columns[t.id]!.$1 / columns[t.id]!.$2,
                width: width / columns[t.id]!.$2 - 2,
                top: y(t.startAt!),
                height: (t.durationMin * perMin).clamp(22, double.infinity),
                child: _TimelineBlock(t, taskColor(context, t, subjects)),
              ),
            ],
            if (now != null && dateOnly(now) == day && now.hour >= first && now.hour < last)
              PositionedDirectional(
                start: gutter - 6,
                end: 0,
                top: y(now),
                child: Container(height: 2, color: c.error),
              ),
          ]),
        );
      })]),
    );
  }

  /// Side-by-side position (column, column count) for tasks that overlap.
  static Map<String, (int, int)> _columns(List<Task> tasks) {
    final out = <String, (int, int)>{};
    var group = <Task>[];
    DateTime? groupEnd;
    void close() {
      final ends = <DateTime>[];
      final col = <String, int>{};
      for (final t in group) {
        var i = ends.indexWhere((e) => !e.isAfter(t.startAt!));
        if (i < 0) {
          i = ends.length;
          ends.add(t.endAt!);
        } else {
          ends[i] = t.endAt!;
        }
        col[t.id] = i;
      }
      col.forEach((id, i) => out[id] = (i, ends.length));
      group = [];
    }

    for (final t in tasks) {
      if (groupEnd != null && !t.startAt!.isBefore(groupEnd)) {
        close();
        groupEnd = null;
      }
      group.add(t);
      if (groupEnd == null || t.endAt!.isAfter(groupEnd)) groupEnd = t.endAt;
    }
    close();
    return out;
  }
}

class _TimelineBlock extends ConsumerWidget {
  const _TimelineBlock(this.t, this.color);
  final Task t;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final fmt = ref.watch(fmtProvider);
    final style = context.text.titleSmall?.copyWith(
        height: 1.2,
        color: t.done ? c.onSurfaceVariant : c.onSurface,
        decoration: t.done ? TextDecoration.lineThrough : null);
    return Material(
      color: Color.alphaBlend(
          color.withValues(alpha: t.done ? .1 : .24), c.surfaceContainerLow),
      borderRadius: BorderRadius.circular(context.shape.radius / 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/task/${t.id}'),
        child: LayoutBuilder(builder: (context, box) {
          final line = MediaQuery.textScalerOf(context).scale(18);
          final roomy = box.maxHeight >= line * 2 + 10;
          return Padding(
            padding: EdgeInsetsDirectional.fromSTEB(12, roomy ? 6 : 0, 4, 0),
            child: Row(
              crossAxisAlignment: roomy ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                      if (roomy)
                        Text(fmt.range(t.startAt!, t.endAt!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(height: 1.3)),
                    ],
                  ),
                ),
                if (t.locked) const Icon(Icons.lock_outline_rounded, size: 16),
                if (box.maxHeight >= 34)
                  SizedBox(
                    height: 34,
                    width: 40,
                    child: Checkbox(
                        value: t.done,
                        semanticLabel: '${context.l.markDone}: ${t.title}',
                        onChanged: (_) => toggleDone(ref, t)),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _WeekView extends ConsumerWidget {
  const _WeekView(this.first, this.today, this.open);
  final DateTime first, today;
  final ValueChanged<DateTime> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limit = ref.watch(prefsProvider).maxDailyStudy;
    return ListView(padding: context.page(4, 96, max: columnsWidth), children: [
      CardColumns(across: false, [for (var i = 0; i < 7; i++) _day(context, ref, addDays(first, i), limit)]),
    ]);
  }

  Widget _day(BuildContext context, WidgetRef ref, DateTime day, int limit) {
    final l = context.l;
        final tasks = ref.watch(dayTasksProvider(day));
        final classes = ref.watch(scheduleServiceProvider).busyOn(day);
        final study = tasks.where((t) => t.cat.isStudy).fold(0, (a, t) => a + t.durationMin);
        return SoftCard(
          onTap: () => open(day),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(ref.watch(fmtProvider).fullDay(day),
                    style: context.text.titleSmall?.copyWith(
                        color: day == today ? context.colors.primary : null)),
              ),
              if (study > 0)
                Text(study > limit ? l.overloaded(l.mins(study)) : l.mins(study),
                    style: context.text.labelLarge?.copyWith(
                        color: study > limit
                            ? context.colors.error
                            : context.colors.onSurfaceVariant)),
            ]),
            ExamLines(examsOn(ref, day)),
            ClassLines(classes),
            if (tasks.isEmpty && classes.isEmpty)
              Text(l.free, style: TextStyle(color: context.colors.onSurfaceVariant)),
            for (final t in tasks) TaskTile(task: t),
          ]),
        );
  }
}

List<Exam> examsOn(WidgetRef ref, DateTime day) => [
      for (final e in ref.watch(examsProvider).valueOrNull ?? const <Exam>[])
        if (dateOnly(e.at) == day) e,
    ];

class ExamLines extends ConsumerWidget {
  const ExamLines(this.exams, {super.key});
  final List<Exam> exams;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(children: [
        for (final e in exams)
          ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.school_rounded, color: context.colors.primary, semanticLabel: context.l.exam),
              title: Text(e.title),
              trailing: Text(ref.watch(fmtProvider).time(e.at)),
              onTap: () => context.push('/exam/${e.id}')),
      ]);
}

/// Classes and busy times of one day, earliest first.
class ClassLines extends ConsumerWidget {
  const ClassLines(this.blocks, {super.key});
  final List<Block> blocks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = ref.watch(fmtProvider);
    return Column(children: [
      for (final b in [...blocks]..sort((a, b) => a.start.compareTo(b.start)))
        ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.event_repeat_rounded, color: context.colors.onSurfaceVariant),
            title: Text(b.label),
            trailing: Text('${fmt.time(b.start)} – ${fmt.time(b.end)}'),
            onTap: () => context.push('/commitments')),
    ]);
  }
}

class _MonthView extends ConsumerWidget {
  const _MonthView(this.month, this.today, this.open);
  final DateTime month, today;
  final ValueChanged<DateTime> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = context.colors;
    final fmt = ref.watch(fmtProvider);
    final prefs = ref.watch(prefsProvider);
    final start = weekStartOf(DateTime(month.year, month.month), prefs.weekStart);
    final byDay = <DateTime, List<Task>>{};
    final deadlines = <DateTime, int>{};
    for (final t in ref.watch(tasksProvider)) {
      if (t.startAt != null) (byDay[dateOnly(t.startAt!)] ??= []).add(t);
      if (t.deadline != null && !t.done) {
        deadlines.update(dateOnly(t.deadline!), (v) => v + 1, ifAbsent: () => 1);
      }
    }
    final exams = {for (final e in ref.watch(examsProvider).valueOrNull ?? const <Exam>[]) dateOnly(e.at)};
    Widget cell(DateTime d) {
      final tasks = byDay[d] ?? const <Task>[];
      final study = tasks.where((t) => t.cat.isStudy).fold(0, (a, t) => a + t.durationMin);
      final load = (study / prefs.maxDailyStudy).clamp(0.0, 1.0);
      final inMonth = d.month == month.month;
      return Semantics(
        button: true,
        label: [
          fmt.fullDay(d),
          l.taskCount(tasks.length),
          if (deadlines[d] != null) l.deadline,
          if (exams.contains(d)) l.exam,
        ].join(', '),
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(context.shape.radius / 2),
          onTap: () => open(d),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              // Darker = more study planned, up to the daily limit.
              color: c.primary.withValues(alpha: load * .35),
              borderRadius: BorderRadius.circular(context.shape.radius / 2),
              border: d == today ? Border.all(color: c.primary, width: 2) : null,
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${d.day}',
                  style: context.text.titleSmall?.copyWith(
                      color: inMonth ? c.onSurface : c.onSurface.withValues(alpha: .4))),
              SizedBox(
                height: 16,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (tasks.isNotEmpty)
                    Text('${tasks.length}', style: context.text.labelSmall),
                  if (deadlines[d] != null)
                    Icon(Icons.flag_rounded, size: 13, color: c.error),
                  if (exams.contains(d)) Icon(Icons.school_rounded, size: 13, color: c.primary),
                ]),
              ),
            ]),
          ),
        ),
      );
    }

    return ListView(padding: context.page(4, 96, max: columnsWidth, side: 12), children: [
      Row(children: [
        for (var i = 0; i < 7; i++)
          Expanded(
              child: Center(
                  child: Text(fmt.weekday(addDays(start, i)),
                      maxLines: 1,
                      style: context.text.labelMedium))),
      ]),
      for (var w = 0; w < 6; w++)
        if (w == 0 || addDays(start, w * 7).month == month.month)
          SizedBox(
            height: context.isWide ? 88 : 62,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < 7; i++) Expanded(child: cell(addDays(start, w * 7 + i))),
            ]),
          ),
      const SizedBox(height: 12),
      Text(l.monthHint,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(color: c.onSurfaceVariant)),
    ]);
  }
}

/// All open tasks grouped by subject, plus the ones finished recently.
class _Checklist extends ConsumerWidget {
  const _Checklist();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final subjects = ref.watch(subjectMapProvider);
    final weekAgo = addDays(ref.read(clockProvider)(), -7);
    final tasks = ref.watch(tasksProvider).where((t) =>
        !t.done || (t.completedAt?.isAfter(weekAgo) ?? false));
    if (tasks.isEmpty) {
      return EmptyState(
          icon: Icons.checklist_rounded, title: l.noTasks, body: l.noTasksBody);
    }
    final groups = <String, List<Task>>{};
    for (final t in tasks) {
      (groups[subjects[t.subjectId]?.name ?? l.category(t.cat)] ??= []).add(t);
    }
    return ListView(
      padding: context.page(12, 96),
      children: [
        for (final g in groups.entries)
          Padding(
            padding: EdgeInsets.only(bottom: context.shape.gap),
            child: SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(g.key, style: context.text.titleMedium),
                for (final t in [...g.value.where((t) => !t.done), ...g.value.where((t) => t.done)])
                  TaskTile(task: t, showDay: true),
              ]),
            ),
          ),
      ],
    );
  }
}
