import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/repository.dart';
import '../../settings/prefs.dart';
import '../import/class_draft.dart';
import 'class_sheet.dart';

/// When the student can study, and what is already taken.
class CommitmentsScreen extends ConsumerWidget {
  const CommitmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final prefs = ref.watch(prefsProvider);
    final notifier = ref.read(prefsProvider.notifier);
    final list = ref.watch(commitmentsProvider).valueOrNull ?? const <Commitment>[];
    final days = [for (var i = 0; i < 7; i++) (prefs.weekStart + i - 1) % 7 + 1];

    Future<void> editHours(int d) async {
      final s = await pickMinute(context, prefs.dayStart(d), prefs.use24h);
      if (s == null || !context.mounted) return;
      var e = await pickMinute(context, prefs.dayEnd(d), prefs.use24h);
      if (e == null || !context.mounted) return;
      if (e == 0) e = 1440; // Midnight as an end means the end of the day.
      if (e <= s) {
        showMessage(context, l.endAfterStart);
        return;
      }
      notifier.setAll({'day${d}Start': s, 'day${d}End': e});
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.commitments), actions: [
        IconButton(
            tooltip: l.importSchedule,
            onPressed: () => context.push('/import-schedule'),
            icon: const Icon(Icons.file_download_outlined)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => _edit(context, ref),
          icon: const Icon(Icons.add_rounded),
          label: Text(l.addCommitment)),
      body: ListView(padding: context.page(4, 96), children: [
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.studyHours, style: context.text.titleMedium),
            Text(l.studyHoursHint, style: TextStyle(color: context.colors.onSurfaceVariant)),
            for (final d in days)
              Row(children: [
                Expanded(child: Text(fmt.weekday(anyWeekday(d)), style: context.text.bodyLarge)),
                TextButton(
                    onPressed: prefs.dayOn(d) ? () => editHours(d) : null,
                    child: Text(prefs.dayOn(d)
                        ? '${fmt.minuteOfDay(prefs.dayStart(d))} – ${fmt.minuteOfDay(prefs.dayEnd(d))}'
                        : l.dayOff)),
                Semantics(
                    label: fmt.weekday(anyWeekday(d)),
                    child: Switch(value: prefs.dayOn(d), onChanged: (v) => notifier.set('day${d}On', v))),
              ]),
            const Divider(),
            NumberField(
                label: l.maxDaily,
                value: prefs.maxDailyStudy,
                min: 30,
                max: 900,
                step: 30,
                onChanged: (v) => notifier.set('maxDailyStudy', v)),
          ]),
        ),
        SizedBox(height: context.shape.gap),
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.busyTimes, style: context.text.titleMedium),
            Text(l.busyTimesHint, style: TextStyle(color: context.colors.onSurfaceVariant)),
            for (final c in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(c.title),
                subtitle: Text([
                  c.date != null
                      ? fmt.day(c.date!)
                      : [for (final d in days) if (c.weekdays & (1 << (d - 1)) != 0) fmt.weekday(anyWeekday(d))].join(l.listComma),
                  '${fmt.minuteOfDay(c.startMin)} – ${fmt.minuteOfDay(c.endMin)}',
                ].join('\n')),
                onTap: () => _edit(context, ref, c),
                trailing: IconButton(
                    tooltip: l.delete,
                    onPressed: () => ref.read(repoProvider).deleteCommitment(c.id),
                    icon: const Icon(Icons.delete_outline_rounded)),
              ),
          ]),
        ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, [Commitment? c]) async {
    final repo = ref.read(repoProvider);
    final d = await editClass(
        context,
        c == null
            ? const ClassDraft(title: '', start: 8 * 60, end: 14 * 60)
            : ClassDraft(title: c.title, weekdays: c.weekdays, date: c.date, start: c.startMin, end: c.endMin));
    if (d == null) return;
    await repo.saveCommitment(CommitmentsCompanion(
        id: Value(c?.id ?? Repository.newId()),
        title: Value(d.title),
        weekdays: Value(d.weekdays),
        date: Value(d.date),
        startMin: Value(d.start!),
        endMin: Value(d.end!)));
  }
}
