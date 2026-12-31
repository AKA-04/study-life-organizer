import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/repository.dart';
import '../../settings/prefs.dart';
import '../domain/schedule_engine.dart';
import '../schedule_service.dart';
import 'review_sheet.dart';
import 'task_tile.dart';

/// Puts unscheduled tasks on the calendar, in an order the student controls.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});
  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final _skipped = <String>{};
  var _order = PlanOrder.mine;
  late DateTime _first = dateOnly(ref.read(clockProvider)());
  late DateTime _last = addDays(_first, 6);

  Future<void> _make() async {
    final service = ref.read(scheduleServiceProvider);
    final now = ref.read(clockProvider)();
    final applied = await reviewProposal(
      context,
      ref,
      service.propose(
        ids: service.unscheduled.map((t) => t.id).where((id) => !_skipped.contains(id)).toSet(),
        from: _first.isBefore(now) ? now : _first,
        lastDay: _last,
        order: _order,
      ),
    );
    if (applied && mounted) context.go('/schedule');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final tasks = ref.watch(scheduleServiceProvider).unscheduled;
    final picked = tasks.where((t) => !_skipped.contains(t.id)).length;
    return Scaffold(
      appBar: AppBar(title: Text(l.makePlan)),
      bottomNavigationBar: SafeArea(
        minimum: context.page(8, 12),
        child: FilledButton(
            onPressed: picked == 0 ? null : _make, child: Text(l.previewPlan(picked))),
      ),
      body: tasks.isEmpty
          ? EmptyState(
              icon: Icons.event_available_rounded,
              title: l.nothingToPlan,
              body: l.nothingToPlanBody,
              action: FilledButton.tonal(
                  onPressed: () => context.push('/task/new'), child: Text(l.addTask)))
          : ReorderableListView(
              padding: context.page(4, 24),
              buildDefaultDragHandles: false,
              header: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SoftCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.planDays),
                      subtitle: Text('${fmt.day(_first)} – ${fmt.day(_last)}'),
                      trailing: const Icon(Icons.date_range_rounded),
                      onTap: () async {
                        final today = dateOnly(ref.read(clockProvider)());
                        final r = await showDateRangePicker(
                            context: context,
                            firstDate: today,
                            lastDate: addDays(today, 92),
                            initialDateRange: DateTimeRange(start: _first, end: _last));
                        if (r != null) {
                          setState(() {
                            _first = r.start;
                            _last = r.end;
                          });
                        }
                      },
                    ),
                    Text(l.orderBy, style: context.text.bodyLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<PlanOrder>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: PlanOrder.mine, label: Text(l.orderMine)),
                        ButtonSegment(value: PlanOrder.deadline, label: Text(l.deadline)),
                        ButtonSegment(value: PlanOrder.priority, label: Text(l.priority)),
                      ],
                      selected: {_order},
                      onSelectionChanged: (s) => setState(() => _order = s.first),
                    ),
                    const SizedBox(height: 10),
                    Text(l.planRules(l.mins(ref.watch(prefsProvider).maxDailyStudy)),
                        style: TextStyle(color: context.colors.onSurfaceVariant)),
                    TextButton(
                        onPressed: () => context.push('/commitments'),
                        child: Text(l.changeHours)),
                  ]),
                ),
                const SizedBox(height: 8),
              ]),
              onReorder: (from, to) {
                final ids = tasks.map((t) => t.id).toList();
                ids.insert(to > from ? to - 1 : to, ids.removeAt(from));
                setState(() => _order = PlanOrder.mine);
                ref.read(repoProvider).reorderTasks(ids);
              },
              children: [
                for (final (i, t) in tasks.indexed)
                  Row(key: ValueKey(t.id), children: [
                    Checkbox(
                        value: !_skipped.contains(t.id),
                        semanticLabel: t.title,
                        onChanged: (v) => setState(() =>
                            v! ? _skipped.remove(t.id) : _skipped.add(t.id))),
                    SubjectBadge(task: t),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => context.push('/task/${t.id}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.title, style: context.text.bodyLarge),
                            Text([
                              l.mins(t.durationMin),
                              if (t.deadline != null) l.due(fmt.day(t.deadline!)),
                            ].join(' · '), style: context.text.bodySmall),
                          ]),
                        ),
                      ),
                    ),
                    ReorderableDragStartListener(
                        index: i,
                        child: const Padding(
                            padding: EdgeInsets.all(12),
                            child: Icon(Icons.drag_handle_rounded))),
                  ]),
              ],
            ),
    );
  }
}
