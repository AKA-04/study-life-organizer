import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../settings/prefs.dart';
import '../import/class_draft.dart';

/// 2024-01-01 was a Monday: a date whose weekday is [d].
DateTime anyWeekday(int d) => DateTime(2024, 1, d);

/// Asks for the name, days and times of a class or busy time. Null when closed
/// without saving. While [importing], a one-time entry is a task and may have
/// no time.
Future<ClassDraft?> editClass(BuildContext context, ClassDraft draft, {bool importing = false}) =>
    showModalBottomSheet<ClassDraft>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _ClassSheet(draft, importing));

String issueText(AppLocalizations l, DraftIssue i) => switch (i) {
      DraftIssue.title => l.titleNeeded,
      DraftIssue.day => l.pickADay,
      DraftIssue.time => l.importNoTime,
      DraftIssue.order => l.endAfterStart,
      DraftIssue.past => l.timePassed,
    };

class _ClassSheet extends ConsumerStatefulWidget {
  const _ClassSheet(this.old, this.importing);
  final ClassDraft old;
  final bool importing;
  @override
  ConsumerState<_ClassSheet> createState() => _ClassSheetState();
}

class _ClassSheetState extends ConsumerState<_ClassSheet> {
  late final _title = TextEditingController(text: widget.old.title);
  late var _days = widget.old.weekdays;
  late var _date = widget.old.date;
  late var _start = widget.old.start;
  late var _end = widget.old.end;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final d = ClassDraft(
        title: _title.text.trim(),
        weekdays: _date == null ? _days : 0,
        date: _date,
        start: _start,
        end: _end,
        slot: widget.old.slot,
        everyOther: _date == null && widget.old.everyOther,
        subject: widget.old.subject,
        notes: widget.old.notes,
        breakAfter: widget.old.breakAfter);
    final issue = d.issue(ref.read(clockProvider)());
    // A busy time that is over can still be corrected.
    if (issue != null && (widget.importing || issue != DraftIssue.past)) {
      return setState(() => _error = issueText(context.l, issue));
    }
    Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final prefs = ref.watch(prefsProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
            controller: _title,
            maxLength: 100,
            decoration: InputDecoration(labelText: l.commitmentName, counterText: '')),
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(widget.importing ? l.weeklyClass : l.recWeekly)),
            ButtonSegment(value: true, label: Text(widget.importing ? l.oneTimeTask : l.recOnce)),
          ],
          selected: {_date != null},
          onSelectionChanged: (s) => setState(() {
            if (s.first) {
              _date = ref.read(clockProvider)();
            } else {
              if (_days == 0) _days = 1 << (_date!.weekday - 1);
              _date = null;
            }
          }),
        ),
        const SizedBox(height: 10),
        if (_date == null)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < 7; i++)
              if ((prefs.weekStart + i - 1) % 7 + 1 case final d)
                FilterChip(
                    label: Text(fmt.weekday(anyWeekday(d))),
                    selected: _days & (1 << (d - 1)) != 0,
                    onSelected: (_) => setState(() => _days ^= 1 << (d - 1))),
          ])
        else
          OutlinedButton.icon(
              onPressed: () async {
                final d = await pickDate(context, _date!);
                if (d != null) setState(() => _date = d);
              },
              icon: const Icon(Icons.event_rounded),
              label: Text(fmt.day(_date!))),
        const SizedBox(height: 10),
        Row(children: [
          for (final isStart in [true, false]) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final m = await pickMinute(context, (isStart ? _start : _end ?? _start) ?? 8 * 60, prefs.use24h);
                  if (m != null) {
                    setState(() => isStart ? _start = m : _end = m == 0 ? 1440 : m);
                  }
                },
                child: Text('${isStart ? l.from : l.to} ${switch (isStart ? _start : _end) { null => '–', final m => fmt.minuteOfDay(m) }}'),
              ),
            ),
            if (isStart) const SizedBox(width: 12),
          ],
          if (widget.importing && _date != null && (_start ?? _end) != null)
            IconButton(
                tooltip: l.clearTime,
                onPressed: () => setState(() => _start = _end = null),
                icon: const Icon(Icons.close_rounded)),
        ]),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: TextStyle(color: context.colors.error))),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _save, child: Text(l.save))),
      ]),
    );
  }
}
