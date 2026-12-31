import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/forms.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../data/store.dart';
import '../../ai/ai_actions.dart';
import '../../ai/ai_client.dart';
import '../../ai/ai_services.dart';
import '../../library/document_service.dart';
import '../../library/text_extractor.dart';
import '../../settings/prefs.dart';
import '../domain/schedule_engine.dart';
import '../import/class_draft.dart';
import '../import/schedule_reader.dart';
import 'class_sheet.dart';

typedef PickedFile = ({String name, String path});

/// How a timetable gets in: 'files', 'gallery' or 'camera'. Any file can be
/// chosen, because chat apps often give files a wrong type.
final schedulePickerProvider = Provider<Future<PickedFile?> Function(String how)>((ref) => (how) async {
      if (how == 'files') {
        final f = (await FilePicker.pickFiles()).firstOrNull;
        return f?.path == null ? null : (name: f!.name, path: f.path!);
      }
      final x = await ImagePicker().pickImage(
          source: how == 'camera' ? ImageSource.camera : ImageSource.gallery, maxWidth: 2200, maxHeight: 2200, imageQuality: 88);
      return x == null ? null : (name: x.name, path: x.path);
    });

enum _Kind { image, pdf, word, table }

/// By content first: names from chat apps can't be trusted.
({_Kind kind, String mime}) _kindOf(Uint8List b, String name) {
  bool at(int from, List<int> sign) => b.length >= from + sign.length && listEquals(b.sublist(from, from + sign.length), sign);
  if (at(0, const [0xFF, 0xD8, 0xFF])) return (kind: _Kind.image, mime: 'image/jpeg');
  if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return (kind: _Kind.image, mime: 'image/png');
  if (at(0, const [0x52, 0x49, 0x46, 0x46]) && at(8, const [0x57, 0x45, 0x42, 0x50])) return (kind: _Kind.image, mime: 'image/webp');
  if (at(0, const [0x25, 0x50, 0x44, 0x46])) return (kind: _Kind.pdf, mime: '');
  return (kind: name.toLowerCase().endsWith('.docx') ? _Kind.word : _Kind.table, mime: '');
}

class _Entry {
  _Entry(this.draft, {required this.known, bool over = false}) : chosen = !known && !over;
  ClassDraft draft;
  final bool known;
  bool chosen;
}

/// Turns the timetable someone already has into weekly classes and tasks.
/// Nothing is saved before it has been checked here.
class ImportScheduleScreen extends ConsumerStatefulWidget {
  const ImportScheduleScreen({super.key});
  @override
  ConsumerState<ImportScheduleScreen> createState() => _ImportScheduleScreenState();
}

class _ImportScheduleScreenState extends ConsumerState<ImportScheduleScreen> {
  PickedFile? _file;
  Grid? _grid;
  ColumnPick? _pick;
  List<_Entry>? _entries;
  var _past = 0;
  var _byAi = false, _busy = false, _remind = true;
  String? _error;

  Future<void> _choose(String how) async {
    final l = context.l;
    final PickedFile? f;
    try {
      f = await ref.read(schedulePickerProvider)(how);
    } on Object {
      if (mounted) setState(() => _error = l.pickFailed);
      return;
    }
    if (f == null || !mounted) return;
    setState(() => (_error = null, _busy = true));
    try {
      final file = File(f.path);
      if (await file.length() > maxScheduleFile) throw const ScheduleFileException(FileProblem.tooBig);
      final bytes = await file.readAsBytes();
      final k = _kindOf(bytes, f.name);
      if (!mounted) return;
      if (k.kind != _Kind.table) {
        setState(() => _busy = false);
        return _readByAi(f, () => _forAi(bytes, k, f!));
      }
      final r = await compute(readSchedule, (bytes: bytes, name: f.name, now: ref.read(clockProvider)()));
      if (mounted) _show(f, r);
    } on ScheduleFileException catch (e) {
      _failed(switch (e.problem) {
        FileProblem.oldExcel => l.importOldExcel,
        FileProblem.tooBig => l.importTooBig,
        FileProblem.unreadable => l.importUnreadable,
      });
    } on Object {
      _failed(l.importUnreadable);
    }
  }

  void _failed(String why) {
    if (mounted) setState(() => (_error = why, _busy = false));
  }

  void _show(PickedFile f, ScheduleRead r, {bool byAi = false}) => setState(() {
        _file = f;
        _busy = false;
        _error = null;
        _grid = r.grid;
        _pick = r.pick;
        _past = r.past;
        _byAi = byAi;
        final now = ref.read(clockProvider)();
        _entries = [for (final d in r.drafts) _Entry(d, known: _known(d), over: d.over(now))];
      });

  bool _known(ClassDraft d) {
    final name = d.title.toLowerCase();
    if (d.once) {
      final tasks = ref.read(allTasksProvider).valueOrNull ?? const <Task>[];
      return tasks.any((t) =>
          t.title.toLowerCase() == name && switch (t.startAt ?? t.deadline) { null => false, final at => dateOnly(at) == dateOnly(d.date!) });
    }
    var left = d.weekdays;
    for (final c in ref.read(commitmentsProvider).valueOrNull ?? const <Commitment>[]) {
      if (c.date == null && c.title.toLowerCase() == name && c.startMin == d.start) left &= ~c.weekdays;
    }
    return d.weekdays != 0 && left == 0;
  }

  // AI ------------------------------------------------------------------------------

  Future<void> _readByAi(PickedFile f, Future<({AiSource? source, List<({List<int> bytes, String mime})> images})> Function() input) async {
    final now = ref.read(clockProvider)();
    final service = ref.read(analysisServiceProvider);
    final grid = _grid, pick = _pick;
    final found = await runAi(context, ref, context.l.aiReading, () async {
      final i = await input();
      return service.timetable(source: i.source, images: i.images);
    });
    if (found == null || !mounted) return;
    final t = tidyDrafts(found, now);
    final same = _file == f;
    _show(f, ScheduleRead(drafts: t.drafts, past: t.past, grid: same ? grid : null, pick: same ? pick : null), byAi: true);
  }

  Future<({AiSource? source, List<({List<int> bytes, String mime})> images})> _forAi(
      Uint8List bytes, ({_Kind kind, String mime}) k, PickedFile f) async {
    if (k.kind == _Kind.image) return (source: null, images: [(bytes: bytes, mime: k.mime)]);
    if (k.kind == _Kind.word) {
      final pages = await compute(extractOffice, (kind: DocKind.docx, bytes: bytes));
      return (source: AiSource(title: f.name, text: pages.map((p) => p.content).join('\n')), images: const <({List<int> bytes, String mime})>[]);
    }
    // As pictures, because the text of a PDF table loses its columns.
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openFile(f.path);
    try {
      if (doc.pages.length > 6) throw const AiException(AiError.tooLong);
      return (
        source: null,
        images: [
          for (final p in doc.pages)
            if (await DocumentService.pagePng(p, width: 1700) case final png?) (bytes: png, mime: 'image/png'),
        ],
      );
    } finally {
      await doc.dispose();
    }
  }

  void _gridByAi() => _readByAi(_file!, () async => (
        source: AiSource(title: _file!.name, text: _grid!.map((r) => r.map((c) => c.replaceAll('\n', ' ')).join(' | ')).join('\n')),
        images: const <({List<int> bytes, String mime})>[],
      ));

  // Checking ------------------------------------------------------------------------

  Future<void> _edit(_Entry e) async {
    final l = context.l;
    final old = e.draft;
    final d = await editClass(context, old, importing: true);
    if (d == null || !mounted) return;
    var others = 0;
    setState(() {
      e
        ..draft = d
        ..chosen = true;
      if (old.start == null && d.start != null && d.slot.isNotEmpty) {
        for (final x in _entries!) {
          if (x.draft.slot == d.slot && x.draft.start == null) {
            x.draft = x.draft.copy(start: d.start, end: d.end);
            others++;
          }
        }
      }
    });
    if (others > 0) showMessage(context, l.importSlotFilled(others));
  }

  Future<void> _columns() async {
    final pick = await openSheet<ColumnPick>(context, _ColumnSheet(_grid!, _pick));
    if (pick == null || !mounted) return;
    final f = _file!;
    setState(() => _busy = true);
    try {
      final r = await compute(readColumns, (grid: _grid!, pick: pick, now: ref.read(clockProvider)()));
      if (mounted) _show(f, r);
    } on Object {
      if (mounted) _failed(context.l.importUnreadable);
    }
  }

  Future<void> _save() async {
    final l = context.l;
    final now = ref.read(clockProvider)();
    final repo = ref.read(repoProvider);
    final prefs = ref.read(prefsProvider.notifier);
    final ready = [for (final e in _entries!) if (e.chosen && e.draft.issue(now) == null) e];
    setState(() => _busy = true);
    try {
      await repo.db.transaction(() async {
        await repo.putAll(repo.db.commitments, [
          for (final e in ready)
            if (!e.draft.once)
              CommitmentsCompanion(
                  id: Value(Repository.newId()),
                  title: Value(e.draft.title),
                  weekdays: Value(e.draft.weekdays),
                  startMin: Value(e.draft.start!),
                  endMin: Value(e.draft.end!)),
        ]);
        final subjects = {
          for (final s in await repo.db.select(repo.db.subjects).get())
            if (!s.deleted) s.name.trim().toLowerCase(): (s.id, s.color),
        };
        for (final d in ready.map((e) => e.draft).where((d) => d.once)) {
          final key = d.subject.toLowerCase();
          if (d.study && !subjects.containsKey(key)) {
            final id = Repository.newId(), used = subjects.values.map((s) => s.$2).toSet();
            final color = subjectColors.firstWhere((c) => !used.contains(c), orElse: () => subjectColors[subjects.length % subjectColors.length]);
            await repo.saveSubject(id: id, name: d.subject, color: color, icon: 'book');
            subjects[key] = (id, color);
          }
          final day = dateOnly(d.date!);
          await repo.saveTask(TasksCompanion(
              id: Value(Repository.newId()),
              title: Value(d.title),
              description: Value(d.notes),
              subjectId: Value(d.study ? subjects[key]!.$1 : null),
              breakAfterMin: Value(d.start == null ? 0 : d.breakAfter),
              category: Value((d.study ? TaskCategory.personalStudy : TaskCategory.appointment).name),
              durationMin: Value(d.start == null ? 60 : d.end! - d.start!),
              startAt: Value(d.start == null ? null : atMinute(day, d.start!)),
              deadline: Value(d.start == null ? DateTime(day.year, day.month, day.day, 23, 59) : null),
              // Plans must not move an exam. Missed study can be planned again.
              locked: Value(d.start != null && !d.study)));
        }
      });
    } on Object {
      return _failed(l.importSaveFailed);
    }
    if (ready.any((e) => !e.draft.once)) prefs.set('classAlarm', _remind);
    if (!mounted) return;
    final left = [for (final e in _entries!) if (e.chosen && !ready.contains(e)) e];
    showMessage(context, [l.importAdded(ready.length), if (left.isNotEmpty) l.importLeft(left.length)].join('\n'));
    if (left.isEmpty) return context.go('/schedule');
    setState(() {
      _busy = false;
      _entries = left;
      _past = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final entries = _entries;
    // Loaded before the first file is read, to recognise what is there already.
    ref
      ..watch(commitmentsProvider)
      ..watch(allTasksProvider);
    final now = ref.watch(clockProvider)();
    final ready = entries?.where((e) => e.chosen && e.draft.issue(now) == null).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l.importSchedule)),
      bottomNavigationBar: _busy || entries == null || entries.isEmpty
          ? null
          : BottomAction(child: FilledButton(onPressed: ready == 0 ? null : _save, child: Text(l.importAddN(ready)))),
      body: _busy
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(l.importReading),
            ]))
          : entries == null ? _begin(l) : _review(l, entries, now),
    );
  }

  Widget _begin(AppLocalizations l) => ListView(padding: context.page(4, 24), children: [
        Text(l.importIntro, style: context.text.bodyLarge),
        const SizedBox(height: 16),
        if (_error != null) ...[_ErrorCard(_error!), const SizedBox(height: 12)],
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (icon, label, how) in [
              (Icons.upload_file_rounded, l.importChooseFile, 'files'),
              (Icons.photo_library_outlined, l.fromGallery, 'gallery'),
              (Icons.photo_camera_outlined, l.takePhoto, 'camera'),
            ])
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: context.colors.primary),
                  title: Text(label),
                  onTap: () => _choose(how)),
          ]),
        ),
        const SizedBox(height: 16),
        Muted(l.importFileHint),
        const SizedBox(height: 10),
        Muted(l.importPhotoHint),
      ]);

  Widget _review(AppLocalizations l, List<_Entry> entries, DateTime now) {
    final tools = Wrap(spacing: 8, children: [
      if (_grid != null) TextButton.icon(onPressed: _columns, icon: const Icon(Icons.view_column_outlined), label: Text(l.importColumns)),
      if (_grid != null && !_byAi)
        TextButton.icon(onPressed: _gridByAi, icon: const Icon(Icons.auto_awesome_rounded), label: Text(l.importReadAi)),
      TextButton.icon(
          onPressed: () => setState(() => (_entries = null, _error = null)),
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(l.importOther)),
    ]);
    if (entries.isEmpty) {
      return EmptyState(
          icon: Icons.event_busy_outlined,
          title: l.importNothing,
          body: _past > 0 ? l.importPast(_past) : l.importNothingBody,
          action: tools);
    }
    final p = ref.watch(prefsProvider);
    return ListView(padding: context.page(4, 24), children: [
      if (_error != null) ...[_ErrorCard(_error!), const SizedBox(height: 12)],
      Text(l.importFound(entries.length), style: context.text.titleLarge),
      const SizedBox(height: 4),
      Muted([
        if (_byAi) l.checkAiFound,
        l.importCheck,
        if (_past > 0) l.importPast(_past),
        if (entries.any((e) => e.draft.over(now))) l.importOverHint,
        if (entries.any((e) => e.draft.slot.isNotEmpty && e.draft.start == null)) l.importSlots,
      ].join('\n')),
      tools,
      for (final e in entries)
        Padding(padding: EdgeInsets.only(top: context.shape.gap), child: _EntryCard(
            e, issue: e.draft.issue(now), onTap: () => _edit(e), onChosen: (v) => setState(() => e.chosen = v))),
      if (entries.any((e) => !e.draft.once)) ...[
        SizedBox(height: context.shape.gap),
        SoftCard(
          child: Column(children: [
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.classAlarm),
                value: _remind,
                onChanged: (v) => setState(() => _remind = v)),
            if (_remind)
              NumberField(
                  label: l.classLead,
                  value: p.classLead,
                  max: 120,
                  onChanged: (v) => ref.read(prefsProvider.notifier).set('classLead', v)),
          ]),
        ),
      ],
    ]);
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => SoftCard(
      color: context.colors.errorContainer,
      child: Semantics(liveRegion: true, child: Text(text, style: TextStyle(color: context.colors.onErrorContainer))));
}

class _EntryCard extends ConsumerWidget {
  const _EntryCard(this.entry, {required this.issue, required this.onTap, required this.onChosen});
  final _Entry entry;
  final DraftIssue? issue;
  final VoidCallback onTap;
  final ValueChanged<bool> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    final first = ref.watch(prefsProvider).weekStart;
    final d = entry.draft;
    final days = [for (var i = 0; i < 7; i++) (first + i - 1) % 7 + 1].where((x) => d.weekdays & (1 << (x - 1)) != 0);
    final when = [
      if (d.once) fmt.day(d.date!) else if (days.isNotEmpty) days.map((x) => fmt.weekday(anyWeekday(x))).join(l.listComma),
      if (d.start != null && d.end != null)
        '${fmt.minuteOfDay(d.start!)} – ${fmt.minuteOfDay(d.end!)}'
      else if (d.slot.isNotEmpty)
        d.slot
      else if (d.once)
        l.wholeDay,
    ].join(' · ');
    final notes = [
      if (entry.known) l.importKnown,
      if (d.over(ref.watch(clockProvider)())) l.timePassed,
      if (d.guessedEnd) l.importGuessedEnd,
      if (d.everyOther) l.importEveryOther,
    ];
    return SoftCard(
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Checkbox(
            semanticLabel: d.title,
            value: entry.chosen,
            onChanged: (v) => onChosen(v ?? false)),
        const SizedBox(width: 4),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.title.isEmpty ? l.titleNeeded : d.title, style: context.text.titleMedium),
            Text('${d.study ? d.subject : d.once ? l.oneTimeTask : l.weeklyClass}${when.isEmpty ? '' : ' · $when'}'),
            if (issue != null) Text(issueText(l, issue!), style: TextStyle(color: context.colors.error)),
            for (final n in notes) Muted(n),
          ]),
        ),
        Icon(Icons.edit_outlined, size: 20, color: context.colors.onSurfaceVariant, semanticLabel: l.entryEdit),
      ]),
    );
  }
}

/// For sheets the app doesn't understand: which column holds what.
class _ColumnSheet extends StatefulWidget {
  const _ColumnSheet(this.grid, this.pick);
  final Grid grid;
  final ColumnPick? pick;
  @override
  State<_ColumnSheet> createState() => _ColumnSheetState();
}

class _ColumnSheetState extends State<_ColumnSheet> {
  late int? _title = widget.pick?.title;
  late int? _day = widget.pick?.day, _start = widget.pick?.start, _end = widget.pick?.end, _room = widget.pick?.room;
  late int? _subject = widget.pick?.subject, _notes = widget.pick?.notes, _break = widget.pick?.breakAfter;

  /// "B: Day, Sunday"
  late final _names = [
    for (var c = 0; c < widget.grid.first.length; c++)
      '${c < 26 ? '' : String.fromCharCode(64 + c ~/ 26)}${String.fromCharCode(65 + c % 26)}: '
          '${widget.grid.map((r) => r[c].replaceAll('\n', ' ').trim()).where((t) => t.isNotEmpty).toSet().take(2).join(', ')}',
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final ready = _title != null && (_day != null || _start != null);
    return SheetBody(title: l.importColumns, children: [
      Muted(l.importColumnsHint),
      for (final (label, value, set) in <(String, int?, ValueChanged<int?>)>[
        (l.title, _title, (v) => _title = v),
        (l.day, _day, (v) => _day = v),
        (l.startTime, _start, (v) => _start = v),
        (l.endTime, _end, (v) => _end = v),
        (l.room, _room, (v) => _room = v),
        (l.subject, _subject, (v) => _subject = v),
        (l.notes, _notes, (v) => _notes = v),
        (l.breakAfter, _break, (v) => _break = v),
      ])
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: DropdownButtonFormField<int?>(
              isExpanded: true,
              initialValue: value,
              decoration: InputDecoration(labelText: label),
              items: [
                DropdownMenuItem(value: null, child: Text(l.none)),
                for (var c = 0; c < _names.length; c++)
                  DropdownMenuItem(value: c, child: Text(_names[c], maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => set(v))),
        ),
      const SizedBox(height: 18),
      FilledButton(
          onPressed: ready
              ? () => Navigator.pop(
                  context, ColumnPick(title: _title!, day: _day, start: _start, end: _end, room: _room,
                      subject: _subject, notes: _notes, breakAfter: _break, headerRow: widget.pick?.headerRow ?? -1))
              : null,
          child: Text(l.importApply)),
    ]);
  }
}
