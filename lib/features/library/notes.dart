import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/services/voice.dart' show speakable;
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../studio/studio_doc.dart' show toggleMark;
import 'document_service.dart';

const noteIcons = <String, IconData>{
  'note': Icons.sticky_note_2_outlined,
  'definition': Icons.menu_book_outlined,
  'formula': Icons.functions_rounded,
};

String noteKindName(AppLocalizations l, String k) =>
    switch (k) { 'definition' => l.definition, 'formula' => l.formula, _ => l.note };

class NoteTile extends StatelessWidget {
  const NoteTile(this.n, {super.key});
  final Note n;
  @override
  Widget build(BuildContext context) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(noteIcons[n.kind] ?? Icons.sticky_note_2_outlined, color: context.colors.primary),
      title: Text(n.title),
      subtitle: n.body.isEmpty ? null : Text(speakable(n.body), maxLines: 2, overflow: TextOverflow.ellipsis),
      onTap: () => context.push('/note/${n.id}'));
}

class NotesView extends ConsumerStatefulWidget {
  const NotesView({super.key});
  @override
  ConsumerState<NotesView> createState() => _NotesViewState();
}

class _NotesViewState extends ConsumerState<NotesView> {
  String? _kind;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AsyncBody(
      value: ref.watch(notesProvider),
      builder: (all) => all.isEmpty
          ? EmptyState(icon: Icons.sticky_note_2_outlined, title: l.noNotes, body: l.noNotesBody)
          : ListView(padding: context.page(4, 96), children: [
              Wrap(spacing: 6, children: [
                for (final (k, label) in [(null, l.all), for (final k in noteIcons.keys) (k, noteKindName(l, k))])
                  ChoiceChip(label: Text(label), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
              ]),
              for (final n in all)
                if (_kind == null || n.kind == _kind) NoteTile(n),
            ]),
    );
  }
}

void editNote(BuildContext context, {Document? document, int? page, String? subject, String? lesson, NoteDraft? draft}) =>
    context.push(
        Uri(path: '/note/new', queryParameters: {
          'document': ?document?.id,
          if (document != null && page != null) 'page': '$page',
          'subject': ?(document?.subjectId ?? subject),
          'lesson': ?(document?.lessonId ?? lesson),
        }).toString(),
        extra: draft);

typedef NoteDraft = ({String title, String body});

class NoteScreen extends ConsumerStatefulWidget {
  const NoteScreen({super.key, this.id, this.document, this.page, this.subject, this.lesson, this.draft});
  final String? id, document, subject, lesson;
  final int? page;
  final NoteDraft? draft;
  @override
  ConsumerState<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends ConsumerState<NoteScreen> {
  late final Note? _old =
      (ref.read(notesProvider).valueOrNull ?? const <Note>[]).where((n) => n.id == widget.id).firstOrNull;
  late final _title = TextEditingController(text: _old?.title ?? widget.draft?.title);
  late final _body = TextEditingController(text: _old?.body ?? widget.draft?.body);
  late var _kind = _old?.kind ?? 'note';
  late var _subject = _old?.subjectId ?? widget.subject;
  late var _lesson = _old?.lessonId ?? widget.lesson;
  late final _document = _old?.documentId ?? widget.document;
  late final _page = _old?.page ?? widget.page;
  late var _editing = _old == null;
  late var _dirty = widget.draft != null;
  var _missing = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _changed() => _dirty ? null : setState(() => _dirty = true);

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return setState(() => _missing = true);
    final repo = ref.read(repoProvider);
    await repo.put(
        repo.db.notes,
        NotesCompanion.insert(
            id: _old?.id ?? Repository.newId(),
            updatedAt: 0,
            kind: Value(_kind),
            title: _title.text.trim(),
            body: Value(_body.text.trim()),
            subjectId: Value(_subject),
            lessonId: Value(_lesson),
            documentId: Value(_document),
            page: Value(_page),
            createdAt: _old?.createdAt ?? repo.now()));
    if (mounted) UnsavedGuard.leave(_inner.currentContext!);
  }

  final _inner = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (widget.id != null && _old == null) {
      return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.noteGone));
    }
    final doc = _document == null ? null : ref.watch(documentProvider(_document));
    final source = doc == null
        ? null
        : ActionChip(
            avatar: const Icon(Icons.link_rounded, size: 18),
            label: Text(_page == null ? doc.title : '${doc.title}, ${l.pageN(_page)}'),
            onPressed: () => context.push('/document/${doc.id}?page=${_page ?? 1}'));
    return UnsavedGuard(
      dirty: _dirty,
      child: Scaffold(
        key: _inner,
        appBar: AppBar(title: Text(_editing ? (_old == null ? l.addNote : l.edit) : noteKindName(l, _kind)), actions: [
          if (!_editing)
            IconButton(
                tooltip: l.copy,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${_title.text}\n\n${_body.text}'));
                  showMessage(context, l.copied);
                },
                icon: const Icon(Icons.copy_rounded)),
          if (!_editing)
            IconButton(
                tooltip: l.edit, onPressed: () => setState(() => _editing = true), icon: const Icon(Icons.edit_outlined)),
          if (_old != null)
            IconButton(
                tooltip: l.delete,
                onPressed: () async {
                  if (!await confirm(context, l.deleteNamed(_old.title), l.cantUndo, l.delete)) return;
                  final repo = ref.read(repoProvider);
                  await repo.remove(repo.db.notes, _old.id);
                  if (_inner.currentContext?.mounted ?? false) UnsavedGuard.leave(_inner.currentContext!);
                },
                icon: const Icon(Icons.delete_outline_rounded)),
        ]),
        bottomNavigationBar:
            _editing ? BottomAction(child: FilledButton(onPressed: _save, child: Text(l.save))) : null,
        body: ListView(padding: context.page(8, 24), children: [
          if (!_editing) ...[
            Text(_title.text, style: context.text.headlineSmall),
            const SizedBox(height: 12),
            if (_body.text.isNotEmpty) MarkdownView(_body.text),
            const SizedBox(height: 16),
            ?source,
          ] else ...[
            Wrap(spacing: 6, children: [
              for (final k in noteIcons.keys)
                ChoiceChip(
                    label: Text(noteKindName(l, k)),
                    selected: _kind == k,
                    onSelected: (_) => setState(() {
                          _kind = k;
                          _dirty = true;
                        })),
            ]),
            const SizedBox(height: 12),
            TextField(
                controller: _title,
                maxLength: 200,
                onChanged: (_) => _changed(),
                decoration: InputDecoration(
                    labelText: _kind == 'definition' ? l.term : l.title,
                    counterText: '',
                    errorText: _missing ? l.titleNeeded : null)),
            const SizedBox(height: 12),
            MarkdownField(controller: _body, onChanged: _changed),
            const SizedBox(height: 12),
            SubjectLessonPicker(
                subject: _subject,
                lesson: _lesson,
                onChanged: (s, x) => setState(() {
                      _subject = s;
                      _lesson = x;
                      _dirty = true;
                    })),
            if (source != null) Align(alignment: AlignmentDirectional.centerStart, child: source),
          ],
        ]),
      ),
    );
  }
}

/// A text box with buttons for the few marks students use.
class MarkdownField extends StatelessWidget {
  const MarkdownField({super.key, required this.controller, required this.onChanged, this.label, this.minLines = 8});
  final TextEditingController controller;
  final VoidCallback onChanged;
  final String? label;
  final int minLines;

  void _wrap(String mark) {
    final v = controller.value, s = v.selection;
    if (!s.isValid) return;
    final r = toggleMark(v.text, s.start, s.end, mark);
    controller.value =
        TextEditingValue(text: r.text, selection: TextSelection(baseOffset: r.start, extentOffset: r.end));
    onChanged();
  }

  void _line(String start) {
    final v = controller.value, s = v.selection;
    if (!s.isValid) return;
    final at = s.start == 0 ? 0 : v.text.lastIndexOf('\n', s.start - 1) + 1;
    final has = v.text.startsWith(start, at);
    controller.value = TextEditingValue(
        text: has ? v.text.replaceRange(at, at + start.length, '') : v.text.replaceRange(at, at, start),
        selection: TextSelection.collapsed(
            offset: (s.end + (has ? -start.length : start.length)).clamp(at, v.text.length + start.length)));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(children: [
        for (final (icon, name, f) in <(IconData, String, VoidCallback)>[
          (Icons.format_bold_rounded, l.bold, () => _wrap('**')),
          (Icons.highlight_rounded, l.highlight, () => _wrap('==')),
          (Icons.title_rounded, l.heading, () => _line('## ')),
          (Icons.format_list_bulleted_rounded, l.bulletList, () => _line('- ')),
        ])
          IconButton(tooltip: name, onPressed: f, icon: Icon(icon)),
      ]),
      TextField(
          controller: controller,
          minLines: minLines,
          maxLines: 24,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(labelText: label ?? l.noteText, alignLabelWithHint: true)),
    ]);
  }
}
