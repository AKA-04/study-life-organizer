import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../dashboard/home_screen.dart' show PermissionBanner;
import '../scheduling/domain/schedule_engine.dart';
import '../settings/prefs.dart';

Future<void> editReminder(BuildContext context, [Reminder? r]) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _ReminderSheet(r));

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final p = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    final now = ref.watch(minuteProvider).valueOrNull ?? ref.read(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: Text(l.reminders)),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => editReminder(context), icon: const Icon(Icons.add_alarm_rounded), label: Text(l.addReminder)),
      body: AsyncBody(
        value: ref.watch(remindersProvider),
        builder: (list) => ListView(padding: context.page(4, 96), children: [
          const PermissionBanner(),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.myReminders, style: context.text.titleMedium),
              if (list.isEmpty)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(l.noReminders, style: TextStyle(color: context.colors.onSurfaceVariant))),
              for (final r in list)
                if (nextOccurrence(r, now) case final next)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => editReminder(context, r),
                    title: Text(r.title),
                    subtitle: Text('${l.recurrence(Recurrence.of(r.recurrence))}\n'
                        '${next == null ? l.reminderOver : fmt.dateTime(next)}'),
                    trailing: Semantics(
                      label: r.title,
                      child: Switch(
                        value: r.enabled && next != null,
                        onChanged: next == null
                            ? null
                            : (v) => ref.read(repoProvider).updateReminder(r.id, RemindersCompanion(enabled: Value(v))))),
                  ),
            ]),
          ),
          SizedBox(height: context.shape.gap),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.scheduleAlarms, style: context.text.titleMedium),
              for (final (title, key, value) in [
                (l.alarmAtStart, 'taskStartAlarm', p.taskStartAlarm),
                (l.alarmAtEnd, 'taskEndAlarm', p.taskEndAlarm),
                (l.alarmAtBreakEnd, 'breakEndAlarm', p.breakEndAlarm),
              ])
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(title),
                    value: value,
                    onChanged: (v) => set(key, v)),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.classAlarm),
                  value: p.classAlarm,
                  onChanged: (v) => set('classAlarm', v)),
              if (p.classAlarm)
                NumberField(label: l.classLead, value: p.classLead, max: 120, onChanged: (v) => set('classLead', v)),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.studyReminders),
                  subtitle: Text(l.studyRemindersHint),
                  value: p.studyReminders,
                  onChanged: (v) => set('studyReminders', v)),
              if (p.studyReminders)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.remindAt),
                    trailing: Text(fmt.minuteOfDay(p.remindAt), style: context.text.titleSmall),
                    onTap: () async {
                      final m = await pickMinute(context, p.remindAt, p.use24h);
                      if (m != null) set('remindAt', m);
                    }),
              NumberField(label: l.snoozeLength, value: p.snoozeMin, min: 1, max: 60, onChanged: (v) => set('snoozeMin', v)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ReminderSheet extends ConsumerStatefulWidget {
  const _ReminderSheet(this.old);
  final Reminder? old;
  @override
  ConsumerState<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<_ReminderSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late DateTime _at = widget.old?.at ??
      ScheduleEngine.roundUp(ref.read(clockProvider)().add(const Duration(hours: 1)));
  late var _rec = Recurrence.of(widget.old?.recurrence ?? 'once');
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l;
    if (_title.text.trim().isEmpty) return setState(() => _error = l.titleNeeded);
    if (_rec == Recurrence.once && !_at.isAfter(ref.read(clockProvider)())) {
      return setState(() => _error = l.timePassed);
    }
    await ref.read(repoProvider).saveReminder(RemindersCompanion(
        id: Value(widget.old?.id ?? Repository.newId()),
        title: Value(_title.text.trim()),
        at: Value(_at),
        recurrence: Value(_rec.name),
        enabled: const Value(true)));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: _title, maxLength: 120, decoration: InputDecoration(labelText: l.remindMe, counterText: '')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton(
                onPressed: () async {
                  final d = await pickDate(context, _at);
                  if (d != null) setState(() => _at = atMinute(d, _at.hour * 60 + _at.minute));
                },
                child: Text(fmt.day(_at))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton(
                onPressed: () async {
                  final m = await pickMinute(context, _at.hour * 60 + _at.minute, ref.read(prefsProvider).use24h);
                  if (m != null) setState(() => _at = atMinute(_at, m));
                },
                child: Text(fmt.time(_at))),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final r in Recurrence.values)
            ChoiceChip(
                label: Text(l.recurrence(r)),
                selected: r == _rec,
                onSelected: (_) => setState(() => _rec = r)),
        ]),
        if (_rec == Recurrence.monthly && _at.day > 28)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.monthlySkips(_at.day))),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: TextStyle(color: context.colors.error))),
        const SizedBox(height: 16),
        Row(children: [
          if (widget.old != null) ...[
            OutlinedButton(
                onPressed: () async {
                  await ref.read(repoProvider).updateReminder(
                      widget.old!.id, const RemindersCompanion(deleted: Value(true)));
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(l.delete)),
            const SizedBox(width: 12),
          ],
          Expanded(child: FilledButton(onPressed: _save, child: Text(l.save))),
        ]),
      ]),
    );
  }
}
