import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_services.dart';
import '../library/document_service.dart' show documentProvider;
import '../library/notes.dart' show MarkdownField;
import 'export.dart';
import 'studio_doc.dart';
import 'studio_names.dart';
import 'studio_render.dart';

/// Views and edits one summary, table, map, timeline or chart.
class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key, required this.id, this.edit = false});
  final String id;
  final bool edit;
  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  final _view = TransformationController();
  final _title = TextEditingController();
  final _text = TextEditingController();
  StudioItem? _item;
  var _doc = const StudioDoc();
  late var _editing = widget.edit;
  var _dirty = false, _busy = false, _fitted = false;

  StudioKind get _kind => StudioKind.of(_item!.kind);
  Repository get _repo => ref.read(repoProvider);

  @override
  void dispose() {
    _view.dispose();
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _load(StudioItem x) {
    _item = x;
    _doc = StudioDoc.decode(x.content);
    _title.text = x.title;
    _text.text = _doc.text;
  }

  void _set(StudioDoc d) => setState(() {
        _doc = d;
        _dirty = true;
      });

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return showMessage(context, context.l.titleNeeded);
    if (_kind.shape == StudioShape.text) _doc = _doc.copy(text: _text.text.trim());
    await _repo.edit(_repo.db.studioItems, widget.id,
        StudioItemsCompanion(title: Value(title), content: Value(_doc.encode())));
    if (mounted) {
      setState(() {
        _editing = false;
        _dirty = false;
      });
    }
  }

  Future<void> _export({required bool pdf}) async {
    setState(() => _busy = true);
    try {
      final pages = await renderPages(context, _title.text, studioPieces(_kind, _doc),
          natural: _kind.shape == StudioShape.map);
      await shareExport(_title.text, pages, pdf: pdf);
    } on Object {
      if (mounted) showMessage(context, context.l.exportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _translate() async {
    final l = context.l;
    final to = await openSheet<String>(
        context,
        SheetBody(title: l.translateTo, children: [
          for (final (id, name) in [('ar', 'العربية'), ('en', 'English'), ('fr', 'Français'), ('de', 'Deutsch'), ('tr', 'Türkçe'), ('es', 'Español')])
            ListTile(title: Text(name), onTap: () => Navigator.pop(context, id)),
        ]));
    if (to == null || !mounted) return;
    final r = await runAi(context, ref, l.aiWriting,
        () => ref.read(summaryServiceProvider).translate(_kind, _title.text, _doc, to));
    if (r == null) return;
    // A copy: the original stays.
    final x = _item!, id = Repository.newId();
    await _repo.put(
        _repo.db.studioItems,
        StudioItemsCompanion.insert(
            id: id,
            updatedAt: 0,
            kind: x.kind,
            title: r.title.isEmpty ? x.title : r.title,
            content: r.doc.encode(),
            subjectId: Value(x.subjectId),
            lessonId: Value(x.lessonId),
            documentId: Value(x.documentId),
            byAi: const Value(true),
            createdAt: _repo.now()));
    if (mounted) unawaited(context.push('/studio/$id'));
  }

  Future<void> _personalNote() async {
    final l = context.l;
    final c = TextEditingController(text: _item!.personalNote);
    final ok = await openSheet<bool>(
        context,
        Builder(
            builder: (context) => SheetBody(title: l.personalNote, children: [
                  TextField(controller: c, minLines: 3, maxLines: 10, autofocus: true),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.save)),
                ])));
    if (ok == true) {
      await _repo.edit(_repo.db.studioItems, widget.id, StudioItemsCompanion(personalNote: Value(c.text.trim())));
    }
  }

  Future<void> _delete() async {
    final l = context.l;
    if (!await confirm(context, l.deleteNamed(_item!.title), l.cantUndo, l.delete)) return;
    final repo = _repo;
    if (mounted) context.pop();
    await repo.remove(repo.db.studioItems, widget.id);
  }

  // Editing ---------------------------------------------------------------------

  Future<void> _editNode(StudioNode? n, {String? parent}) async {
    final r = await openSheet<_NodeEdit>(context, _NodeSheet(_kind, _doc, n));
    if (r == null) return;
    if (r.delete) return _set(_doc.withoutNode(n!.id));
    if (n == null) {
      final id = _doc.newNodeId();
      final node = StudioNode(id: id, text: r.node.text, detail: r.node.detail, icon: r.node.icon, value: r.node.value, color: r.node.color);
      return _set(_doc.copy(nodes: [..._doc.nodes, node], links: [..._doc.links, for (final x in r.links) (from: x.from, to: id, text: x.text)]));
    }
    _set(_doc.copy(
        nodes: [for (final x in _doc.nodes) x.id == n.id ? r.node : x],
        links: [for (final x in _doc.links) if (x.to != n.id) x, ...r.links]));
  }

  Future<void> _cell(int? row, int col) async {
    final l = context.l;
    final old = row == null ? _doc.columns[col] : _doc.rows[row][col];
    final v = await askText(context, title: l.edit, initial: old);
    if (v == null) return;
    if (row == null) return _set(_doc.copy(columns: [..._doc.columns]..[col] = v));
    _set(_doc.copy(rows: [for (final (i, r) in _doc.rows.indexed) i == row ? ([...r]..[col] = v) : r]));
  }

  void _fit(Size box, Size content) {
    if (_fitted || content.isEmpty) return;
    _fitted = true;
    final s = min(1.0, min(box.width / (content.width + 32), box.height / (content.height + 32))).clamp(.25, 1.0);
    final dx = max(16.0, (box.width - content.width * s) / 2), dy = max(16.0, (box.height - content.height * s) / 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _view.value = Matrix4.translationValues(dx, dy, 0)..scaleByDouble(s, s, s, 1);
    });
  }

  Widget _body(BuildContext context) {
    final l = context.l, shape = _kind.shape;
    if (!_editing && _doc.isEmpty(shape)) {
      return EmptyState(
          icon: studioKindIcon(_kind),
          title: l.nothingHere,
          action: FilledButton(onPressed: () => setState(() => _editing = true), child: Text(l.edit)));
    }
    if (shape == StudioShape.map) {
      if (_doc.nodes.isEmpty) return EmptyState(icon: studioKindIcon(_kind), title: l.addFirstBox);
      return LayoutBuilder(builder: (context, box) {
        _fit(box.biggest, MapCanvas.measure(context, _kind, _doc).total);
        return InteractiveViewer(
          transformationController: _view,
          constrained: false,
          minScale: .15,
          maxScale: 3,
          boundaryMargin: const EdgeInsets.all(600),
          child: MapCanvas(_kind, _doc,
              onTap: _editing ? _editNode : null,
              onMove: !_editing
                  ? null
                  : (id, by, all) => _set(_doc.copy(nodes: [
                        for (final n in _doc.nodes) n.copy(at: all[n.id]! + (n.id == id ? by : Offset.zero)),
                      ]))),
        );
      });
    }
    if (_editing && shape == StudioShape.text) {
      return ListView(padding: context.page(16, 16), children: [
        MarkdownField(
            controller: _text,
            minLines: 14,
            label: _kind == StudioKind.formulaSheet ? l.formulaHint : null,
            onChanged: () => setState(() => _dirty = true)),
      ]);
    }
    if (_editing && shape != StudioShape.table) {
      return ReorderableListView(
        padding: context.page(8, 96),
        onReorder: (from, to) {
          final list = [..._doc.nodes];
          list.insert(to > from ? to - 1 : to, list.removeAt(from));
          _set(_doc.copy(nodes: list));
        },
        children: [
          for (final (i, n) in _doc.nodes.indexed)
            KeyedSubtree(
                key: ValueKey(n.id),
                child: switch (shape) {
                  StudioShape.timeline => TimelineRow(_doc, i, onTap: () => _editNode(n)),
                  StudioShape.chart => BarRow(_doc, i, onTap: () => _editNode(n)),
                  _ => BlockView(_doc, i, big: _kind == StudioKind.illustrated, onTap: () => _editNode(n)),
                }),
        ],
      );
    }
    if (shape == StudioShape.table) {
      final table = Column(children: [
        TableRowView(_doc, null, onCell: _editing ? (c) => _cell(null, c) : null),
        for (var i = 0; i < _doc.rows.length; i++)
          TableRowView(_doc, i, onCell: _editing ? (c) => _cell(i, c) : null),
      ]);
      return LayoutBuilder(
        builder: (context, box) => ListView(padding: const EdgeInsets.fromLTRB(0, 8, 0, 96), children: [
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                  width: max(box.maxWidth - 32, _doc.columns.length * 130.0 * MediaQuery.textScalerOf(context).scale(1)),
                  child: table)),
          if (_editing)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(spacing: 8, children: [
                ActionChip(
                    label: Text(l.addRow),
                    onPressed: () => _set(_doc.copy(rows: [..._doc.rows, List.filled(_doc.columns.length, '')]))),
                ActionChip(
                    label: Text(l.addColumn),
                    onPressed: () => _set(_doc.copy(
                        columns: [..._doc.columns, l.column(_doc.columns.length + 1)],
                        rows: [for (final r in _doc.rows) [...r, '']]))),
                if (_doc.rows.isNotEmpty)
                  ActionChip(
                      label: Text(l.removeRow),
                      onPressed: () => _set(_doc.copy(rows: _doc.rows.sublist(0, _doc.rows.length - 1)))),
                if (_doc.columns.length > 1)
                  ActionChip(
                      label: Text(l.removeColumn),
                      onPressed: () => _set(_doc.copy(
                          columns: _doc.columns.sublist(0, _doc.columns.length - 1),
                          rows: [for (final r in _doc.rows) r.sublist(0, r.length - 1)]))),
              ]),
            ),
        ]),
      );
    }
    final pieces = studioPieces(_kind, _doc);
    return SelectionArea(
      child: ListView.builder(
          padding: context.page(8, 96),
          itemCount: pieces.length,
          itemBuilder: (context, i) =>
              Padding(padding: EdgeInsets.only(bottom: shape == StudioShape.text ? 12 : 0), child: pieces[i])),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final all = ref.watch(studioItemsProvider);
    final now = all.valueOrNull?.where((x) => x.id == widget.id).firstOrNull;
    if (now == null) {
      return Scaffold(
          appBar: AppBar(),
          body: all.isLoading
              ? const Center(child: CircularProgressIndicator())
              : EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    }
    if (_item == null || (!_dirty && _item != now)) _load(now);
    final doc = now.documentId == null ? null : ref.watch(documentProvider(now.documentId!));
    final nodes = _kind.shape != StudioShape.text && _kind.shape != StudioShape.table;
    return UnsavedGuard(
      dirty: _dirty,
      child: Scaffold(
        appBar: AppBar(
          title: _editing
              ? TextField(
                  controller: _title,
                  onChanged: (_) => _dirty = true,
                  decoration: InputDecoration(hintText: l.title, isDense: true))
              : Text(now.title),
          bottom: _busy ? const PreferredSize(preferredSize: Size.fromHeight(4), child: LinearProgressIndicator()) : null,
          actions: [
            if (_editing) ...[
              IconButton(
                  tooltip: l.colour,
                  onPressed: () => openSheet<void>(
                      context,
                      StatefulBuilder(
                          builder: (context, set) => SheetBody(title: l.colour, children: [
                                ColorDots(
                                    colors: subjectColors,
                                    value: _doc.color ?? 0,
                                    custom: true,
                                    onChanged: (c) {
                                      _set(_doc.copy(color: c, nodes: [
                                        for (final n in _doc.nodes)
                                          StudioNode(id: n.id, text: n.text, detail: n.detail, icon: n.icon, value: n.value, at: n.at),
                                      ]));
                                      set(() {});
                                    }),
                              ]))),
                  icon: const Icon(Icons.palette_outlined)),
              if (_kind.shape == StudioShape.map && _doc.nodes.any((n) => n.at != null))
                IconButton(
                    tooltip: l.autoLayout,
                    onPressed: () => _set(_doc.copy(nodes: [for (final n in _doc.nodes) n.copy(resetAt: true)])),
                    icon: const Icon(Icons.auto_fix_high_rounded)),
              TextButton(onPressed: _save, child: Text(l.save)),
            ] else ...[
              IconButton(
                  tooltip: l.edit, onPressed: () => setState(() => _editing = true), icon: const Icon(Icons.edit_outlined)),
              PopupMenuButton<VoidCallback>(
                tooltip: l.more_,
                onSelected: (f) => f(),
                itemBuilder: (_) => [
                  for (final (label, f) in <(String, VoidCallback)>[
                    if (!_busy && !_doc.isEmpty(_kind.shape)) (l.exportPdf, () => _export(pdf: true)),
                    if (!_busy && !_doc.isEmpty(_kind.shape)) (l.exportImages, () => _export(pdf: false)),
                    (l.personalNote, _personalNote),
                    (l.translate, _translate),
                    if (_kind.shape == StudioShape.text)
                      (l.copy, () {
                        Clipboard.setData(ClipboardData(text: _doc.text));
                        showMessage(context, l.copied);
                      }),
                    (l.makeMore, () => context.push('/make?studio=${now.id}')),
                    if (doc != null) (l.openSource, () => context.push('/document/${doc.id}')),
                    (l.delete, _delete),
                  ])
                    PopupMenuItem(value: f, child: Text(label)),
                ],
              ),
            ],
          ],
        ),
        floatingActionButton: _editing && nodes
            ? FloatingActionButton.extended(
                heroTag: null,
                onPressed: () => _editNode(null),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.add))
            : null,
        body: Column(children: [
          if (_editing && _kind.shape == StudioShape.map)
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 4), child: Muted(l.mapHint)),
          Expanded(child: _body(context)),
          if (!_editing && now.personalNote.isNotEmpty)
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: SingleChildScrollView(
                    child: SizedBox(
                        width: double.infinity,
                        child: SoftCard(onTap: _personalNote, child: Text(now.personalNote)))),
              ),
            ),
        ]),
      ),
    );
  }
}

typedef _NodeEdit = ({StudioNode node, List<StudioLink> links, bool delete});

class _NodeSheet extends StatefulWidget {
  const _NodeSheet(this.kind, this.doc, this.old);
  final StudioKind kind;
  final StudioDoc doc;
  final StudioNode? old;
  @override
  State<_NodeSheet> createState() => _NodeSheetState();
}

class _NodeSheetState extends State<_NodeSheet> {
  late final _text = TextEditingController(text: widget.old?.text);
  late final _detail = TextEditingController(text: widget.old?.detail);
  late final _value = TextEditingController(text: widget.old?.value == null ? '' : plainNumber(widget.old!.value!));
  late var _color = widget.old?.color;
  late var _icon = widget.old?.icon ?? '';
  late final _from = <String, TextEditingController>{
    for (final x in widget.doc.links)
      if (x.to == widget.old?.id) x.from: TextEditingController(text: x.text),
    // A new box starts connected to the first one.
    if (widget.old == null && widget.kind.shape == StudioShape.map && widget.doc.nodes.isNotEmpty)
      (widget.kind == StudioKind.mindMap ? widget.doc.nodes.first : widget.doc.nodes.last).id: TextEditingController(),
  };
  String? _error;

  @override
  void dispose() {
    for (final c in [_text, _detail, _value, ..._from.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void _done({bool delete = false}) {
    final l = context.l;
    final value = double.tryParse(_value.text.trim());
    if (!delete && _text.text.trim().isEmpty) return setState(() => _error = l.titleNeeded);
    if (!delete && widget.kind.shape == StudioShape.chart && value == null) return setState(() => _error = l.numberNeeded);
    Navigator.pop<_NodeEdit>(context, (
      node: StudioNode(
          id: widget.old?.id ?? '',
          text: _text.text.trim(),
          detail: _detail.text.trim(),
          icon: _icon,
          value: value,
          color: _color,
          at: widget.old?.at),
      links: [for (final e in _from.entries) (from: e.key, to: widget.old?.id ?? '', text: e.value.text.trim())],
      delete: delete,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, shape = widget.kind.shape;
    return SheetBody(title: widget.old == null ? l.add : l.edit, children: [
      TextField(
          controller: _text,
          maxLength: 200,
          autofocus: widget.old == null,
          decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _error)),
      const SizedBox(height: 12),
      TextField(controller: _detail, minLines: 1, maxLines: 6, decoration: InputDecoration(labelText: l.details)),
      const SizedBox(height: 12),
      if (shape == StudioShape.chart) ...[
        TextField(
            controller: _value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: InputDecoration(labelText: l.value)),
        const SizedBox(height: 12),
      ],
      if (widget.kind == StudioKind.flowchart || widget.kind == StudioKind.diagram)
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.isDecision),
            value: _icon == 'decision',
            onChanged: (v) => setState(() => _icon = v ? 'decision' : '')),
      if (shape == StudioShape.blocks)
        Wrap(children: [
          for (final e in studioIcons.entries)
            IconButton(
                isSelected: _icon == e.key,
                tooltip: l.icon,
                style: IconButton.styleFrom(backgroundColor: _icon == e.key ? context.colors.primaryContainer : null),
                onPressed: () => setState(() => _icon = _icon == e.key ? '' : e.key),
                icon: Icon(e.value)),
        ]),
      ColorDots(colors: subjectColors, value: _color ?? 0, custom: true, onChanged: (c) => setState(() => _color = c)),
      if (shape == StudioShape.map && widget.doc.nodes.any((n) => n.id != widget.old?.id)) ...[
        const SizedBox(height: 12),
        Muted(l.connectedFrom),
        for (final n in widget.doc.nodes)
          if (n.id != widget.old?.id) ...[
            CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(n.text),
                value: _from.containsKey(n.id),
                onChanged: (v) => setState(() =>
                    v! ? _from[n.id] = TextEditingController() : _from.remove(n.id))),
            if (_from.containsKey(n.id) && widget.kind != StudioKind.mindMap)
              TextField(controller: _from[n.id], decoration: InputDecoration(labelText: l.linkText, isDense: true)),
          ],
      ],
      const SizedBox(height: 16),
      Row(children: [
        if (widget.old != null) ...[
          OutlinedButton(onPressed: () => _done(delete: true), child: Text(l.delete)),
          const SizedBox(width: 12),
        ],
        Expanded(child: FilledButton(onPressed: _done, child: Text(l.save))),
      ]),
    ]);
  }
}
