import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';

/// Subject colour first; tasks without a subject use their category's. The
/// calendar settings can turn that round.
Color taskColor(BuildContext context, Task t, Map<String, Subject> subjects) {
  final prefs = context.shape.prefs, s = subjects[t.subjectId];
  return Color(s == null || prefs.colorByCategory ? prefs.categoryColor(t.cat) : s.color);
}

const _categoryIcons = {
  TaskCategory.personal: Icons.person_rounded,
  TaskCategory.appointment: Icons.event_rounded,
  TaskCategory.household: Icons.home_work_rounded,
};

class SubjectBadge extends ConsumerWidget {
  const SubjectBadge({super.key, required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectMapProvider);
    final color = taskColor(context, task, subjects);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
          color: color.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(context.shape.radius / 2)),
      child: Icon(
          subjectIcons[subjects[task.subjectId]?.icon] ??
              _categoryIcons[task.cat] ??
              Icons.menu_book_rounded,
          size: 22,
          color: context.colors.onSurface),
    );
  }
}

/// Marks a task done or not, and drops a snoozed alarm for it.
Future<void> toggleDone(WidgetRef ref, Task t) async {
  final notifications = ref.read(notificationsProvider);
  await ref.read(repoProvider).setDone(t.id, !t.done);
  await notifications.cancelSnooze(t.id);
}

class TaskTile extends ConsumerWidget {
  const TaskTile({super.key, required this.task, this.showDay = false, this.trailing});
  final Task task;
  final bool showDay;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final t = task;
    final fmt = ref.watch(fmtProvider);
    final subject = ref.watch(subjectMapProvider)[t.subjectId];
    final muted = context.colors.onSurfaceVariant;
    final details = [
      if (t.startAt != null)
        showDay
            ? '${fmt.day(t.startAt!)}, ${fmt.range(t.startAt!, t.endAt!)}'
            : fmt.range(t.startAt!, t.endAt!),
      l.mins(t.durationMin),
      ?subject?.name,
    ];
    return InkWell(
      onTap: () => context.push('/task/${t.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Checkbox(
              value: t.done,
              semanticLabel: '${l.markDone}: ${t.title}',
              activeColor: context.colors.primary,
              onChanged: (_) => toggleDone(ref, t)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title,
                  style: context.text.bodyLarge?.copyWith(
                      color: t.done ? muted : null,
                      decoration: t.done ? TextDecoration.lineThrough : null)),
              // Each part is its own Text so Arabic and Latin don't reorder.
              Wrap(spacing: 10, children: [
                for (final d in details)
                  Text(d, style: context.text.bodySmall?.copyWith(color: muted)),
              ]),
            ]),
          ),
          if (t.locked)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.lock_outline_rounded, size: 18, color: muted, semanticLabel: l.locked)),
          if (t.priority == 2 && !t.done)
            Icon(Icons.flag_rounded, size: 18, color: context.colors.error, semanticLabel: l.priorityHigh),
          ?trailing,
        ]),
      ),
    );
  }
}
