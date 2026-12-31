import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../data/repository.dart';
import '../../settings/prefs.dart';
import '../domain/schedule_engine.dart';
import '../schedule_service.dart';

String issueText(AppLocalizations l, Fmt fmt, ScheduleIssue i, String Function(String?) title) =>
    switch (i.type) {
      IssueType.overlap => l.issueOverlap(title(i.taskId), title(i.otherId)),
      IssueType.badDuration => l.issueDuration(title(i.taskId)),
      IssueType.outsideHours => l.issueHours(title(i.taskId)),
      IssueType.afterDeadline => l.issueDeadline(title(i.taskId)),
      IssueType.commitment => l.issueCommitment(title(i.taskId), i.label ?? ''),
      IssueType.overload => l.issueOverload(fmt.day(i.day!)),
    };

/// Shows exactly what would change. Nothing is saved until "Apply".
/// Returns true when the changes were applied.
Future<bool> reviewProposal(BuildContext context, WidgetRef ref, Proposal p) async {
  if (p.changes.isEmpty && p.unplaced.isEmpty) {
    showMessage(context, context.l.nothingToChange);
    return false;
  }
  return await showModalBottomSheet<bool>(
          useRootNavigator: true,
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => _ReviewSheet(p)) ??
      false;
}

/// Finds new times for what is left of the 'day' or 'week', or for everything
/// 'missed', and shows the result for approval.
Future<void> reschedule(BuildContext context, WidgetRef ref, String what, {DateTime? day}) async {
  final service = ref.read(scheduleServiceProvider);
  final now = ref.read(clockProvider)();
  final at = day ?? dateOnly(now);
  final first = weekStartOf(at, ref.read(prefsProvider).weekStart);
  final last = addDays(first, 6);
  DateTime notPast(DateTime d) => d.isBefore(now) ? now : d;
  final (ids, from, until) = switch (what) {
    'day' => (service.remainingOn(at), notPast(at), at),
    'week' => (service.remainingBetween(first, last), notPast(first), last),
    _ => (service.missed(now), now, addDays(now, 6)),
  };
  if (until.isBefore(dateOnly(now))) return showMessage(context, context.l.dayIsOver);
  await reviewProposal(context, ref, service.propose(ids: ids, from: from, lastDay: until));
}

class _ReviewSheet extends ConsumerWidget {
  const _ReviewSheet(this.p);
  final Proposal p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final titles = {for (final t in ref.watch(tasksProvider)) t.id: t.title};
    String title(String? id) => titles[id] ?? '';
    final c = context.colors;
    String when(DateTime? t) => t == null ? l.notScheduled : fmt.dateTime(t);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.reviewChanges, style: context.text.titleLarge),
        Text(l.reviewChangesHint, style: TextStyle(color: c.onSurfaceVariant)),
        const SizedBox(height: 12),
        Flexible(
          child: ListView(shrinkWrap: true, children: [
            for (final i in p.issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.warning_amber_rounded, size: 20, color: c.error),
                  const SizedBox(width: 8),
                  Expanded(child: Text(issueText(l, fmt, i, title))),
                ]),
              ),
            for (final ch in p.changes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ch.task.title),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (ch.from != null)
                    Text(when(ch.from),
                        style: TextStyle(
                            color: c.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough)),
                  Text(when(ch.to),
                      style: TextStyle(
                          color: ch.to == null ? c.error : c.primary,
                          fontWeight: FontWeight.w600)),
                  if (p.unplaced[ch.task.id] case final reason?)
                    Text(reason == UnplacedReason.tooLong ? l.whyTooLong : l.whyNoRoom),
                ]),
              ),
            for (final e in p.unplaced.entries)
              if (!p.changes.any((ch) => ch.task.id == e.key))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(title(e.key)),
                  subtitle: Text(
                      e.value == UnplacedReason.tooLong ? l.whyTooLong : l.whyNoRoom,
                      style: TextStyle(color: c.error)),
                ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l.cancel))),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: p.changes.isEmpty
                  ? null
                  : () async {
                      await ref.read(repoProvider).applyChanges(p.changes);
                      if (context.mounted) Navigator.pop(context, true);
                    },
              child: Text(l.apply),
            ),
          ),
        ]),
      ]),
    );
  }
}
