import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:share_plus/share_plus.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../scheduling/domain/schedule_engine.dart';
import '../settings/prefs.dart';
import 'study_stats.dart';

enum _Period { day, week, month }

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  var _period = _Period.week;

  (DateTime, DateTime) _range(DateTime today, int back) {
    switch (_period) {
      case _Period.day:
        return (addDays(today, -back), addDays(today, 1 - back));
      case _Period.week:
        final s = weekStartOf(today, ref.read(prefsProvider).weekStart);
        return (addDays(s, -7 * back), addDays(s, 7 - 7 * back));
      case _Period.month:
        return (DateTime(today.year, today.month - back), DateTime(today.year, today.month + 1 - back));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = context.colors;
    final now = ref.watch(minuteProvider).valueOrNull ?? ref.read(clockProvider)();
    final tasks = ref.watch(tasksProvider);
    final lessons = ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[];
    final revisions = ref.watch(revisionsProvider).valueOrNull ?? const <Revision>[];
    StudyStats stats(int back) {
      final r = _range(dateOnly(now), back);
      return StudyStats(ref.watch(sessionsProvider(r)).valueOrNull ?? const [], tasks, r.$1, r.$2, lessons: lessons, revisions: revisions);
    }

    final s = stats(0), before = stats(1);
    final subjects = ref.watch(subjectMapProvider);
    final gap = SizedBox(height: context.shape.gap);
    final diff = (s.focusSec - before.focusSec) ~/ 60;
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Text(value, style: context.text.titleSmall),
          ]),
        );
    final ranked = s.bySubject.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Every line of the report, now and in the period before.
    final report = [
      (l.studyTime, l.mins(s.focusSec ~/ 60), l.mins(before.focusSec ~/ 60)),
      (l.focusSessions, '${s.sessions}', '${before.sessions}'),
      (l.tasksFinished, '${s.tasksDone}', '${before.tasksDone}'),
      (l.lessonsFinished, '${s.lessonsDone}', '${before.lessonsDone}'),
      (l.pagesStudied, '${s.pagesStudied}', '${before.pagesStudied}'),
      (l.revisionsDone, '${s.revisionsDone}', '${before.revisionsDone}'),
      (l.pagesRevised, '${s.pagesRevised}', '${before.pagesRevised}'),
      (l.assignmentsDone, '${s.assignments}', '${before.assignments}'),
    ];
    final fmt = ref.watch(fmtProvider);
    final period = _period == _Period.day ? fmt.fullDay(s.from) : '${fmt.day(s.from)} – ${fmt.day(addDays(s.to, -1))}';
    void share() => SharePlus.instance.share(ShareParams(
        subject: l.studyReport,
        text: ['${l.studyReport}: $period', '', for (final (a, b, was) in report) '$a: $b (${l.before}: $was)'].join('\n')));

    return Scaffold(
      appBar: AppBar(title: Text(l.progress), actions: [
        IconButton(tooltip: l.shareReport, onPressed: share, icon: const Icon(Icons.share_outlined)),
      ]),
      body: ListView(padding: context.page(4, 88, max: columnsWidth), children: [
        SegmentedButton<_Period>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: _Period.day, label: Text(l.day)),
            ButtonSegment(value: _Period.week, label: Text(l.week)),
            ButtonSegment(value: _Period.month, label: Text(l.month)),
          ],
          selected: {_period},
          onSelectionChanged: (v) => setState(() => _period = v.first),
        ),
        gap,
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.studyTime, style: TextStyle(color: c.onSurfaceVariant)),
            Text(l.mins(s.focusSec ~/ 60), style: context.text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            Text(diff == 0
                ? l.sameAsBefore
                : diff > 0 ? l.moreThanBefore(l.mins(diff)) : l.lessThanBefore(l.mins(-diff))),
            if (_period != _Period.day && s.focusSec > 0) ...[
              const SizedBox(height: 18),
              SizedBox(height: 170, child: _Bars(s, monthly: _period == _Period.month)),
            ],
          ]),
        ),
        gap,
        CardColumns([
        if (lessons.isNotEmpty)
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.subjectProgress, style: context.text.titleMedium),
              for (final x in subjects.values)
                if (lessons.where((e) => e.subjectId == x.id).toList() case final own when own.isNotEmpty) ...[
                  row(x.name, l.ofTotal(own.where((e) => e.done).length, own.length)),
                  LinearProgressIndicator(
                      value: own.where((e) => e.done).length / own.length,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      color: Color(x.color),
                      backgroundColor: c.surfaceContainerHighest),
                ],
            ]),
          ),
        if (s.sessions == 0 && s.tasksPlanned == 0 && s.tasksDone == 0 && s.lessonsDone == 0 && s.revisionsDone == 0)
          SoftCard(child: Text(l.noStatsYet))
        else ...[
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.comparedWithBefore, style: context.text.titleMedium),
              for (final (name, value, was) in report)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(children: [
                    Expanded(child: Text(name)),
                    Text(value, style: context.text.titleSmall),
                    const SizedBox(width: 10),
                    Text('${l.before}: $was', style: context.text.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                  ]),
                ),
            ]),
          ),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.tasks, style: context.text.titleMedium),
              row(l.plannedAndDone, l.ofTotal(s.tasksPlannedDone, s.tasksPlanned)),
              if (s.tasksPlanned > 0)
                LinearProgressIndicator(
                    value: s.tasksPlannedDone / s.tasksPlanned,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4)),
              row(l.tasksFinished, '${s.tasksDone}'),
            ]),
          ),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.focusSessions, style: context.text.titleMedium),
              row(l.sessionsCompleted, '${s.completed}'),
              row(l.sessionsInterrupted, '${s.interrupted}'),
              row(l.averageSession, l.mins(s.averageSec ~/ 60)),
              row(l.plannedTime, l.mins(s.plannedSec ~/ 60)),
              row(l.actualTime, l.mins(s.focusSec ~/ 60)),
              row(l.breakTime, l.mins(s.breakSec ~/ 60)),
            ]),
          ),
          if (ranked.isNotEmpty)
            SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.bySubject, style: context.text.titleMedium),
                for (final e in ranked) ...[
                  row(subjects[e.key]?.name ?? l.noSubject, l.mins(e.value ~/ 60)),
                  LinearProgressIndicator(
                      value: ranked.first.value == 0 ? 0 : e.value / ranked.first.value,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      color: subjects[e.key] == null ? c.outline : Color(subjects[e.key]!.color),
                      backgroundColor: c.surfaceContainerHighest),
                ],
              ]),
            ),
        ],
        ]),
      ]),
    );
  }
}

/// Focus minutes per day. One series, so one colour and no legend.
class _Bars extends ConsumerWidget {
  const _Bars(this.s, {required this.monthly});
  final StudyStats s;
  final bool monthly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = context.colors;
    final fmt = ref.watch(fmtProvider);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    var days = [for (var d = s.from; d.isBefore(s.to); d = addDays(d, 1)) d];
    if (rtl) days = days.reversed.toList();
    final top = s.byDay.values.fold(0, (a, b) => a > b ? a : b) / 60;
    return BarChart(
      BarChartData(
        maxY: top <= 0 ? 1 : top * 1.12,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (x, _) {
                final d = days[x.toInt()];
                if (monthly && d.day != 1 && d.day % 5 != 0) return const SizedBox.shrink();
                return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(monthly ? '${d.day}' : fmt.weekday(d), style: context.text.labelMedium));
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => c.inverseSurface,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (g, _, _, _) => BarTooltipItem(
                '${fmt.day(days[g.x])}\n${l.mins((s.byDay[days[g.x]] ?? 0) ~/ 60)}',
                TextStyle(color: c.onInverseSurface, fontFamily: context.text.bodyMedium?.fontFamily)),
          ),
        ),
        barGroups: [
          for (final (i, d) in days.indexed)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                  toY: (s.byDay[d] ?? 0) / 60,
                  width: monthly ? 6 : 22,
                  color: c.primary,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
            ]),
        ],
      ),
      duration: Duration.zero,
    );
  }
}
