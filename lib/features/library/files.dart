import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import 'document_service.dart';
import 'text_extractor.dart';

const kindIcons = <DocKind, IconData>{
  DocKind.pdf: Icons.picture_as_pdf_rounded,
  DocKind.image: Icons.image_rounded,
  DocKind.docx: Icons.description_rounded,
  DocKind.pptx: Icons.slideshow_rounded,
  DocKind.audio: Icons.graphic_eq_rounded,
  DocKind.video: Icons.movie_rounded,
  DocKind.text: Icons.notes_rounded,
};

const folderIcons = <String, IconData>{
  'folder': Icons.folder_rounded,
  'revision': Icons.replay_rounded,
  'exam': Icons.school_rounded,
  'collection': Icons.collections_bookmark_rounded,
};

String folderKindName(AppLocalizations l, String kind) => switch (kind) {
      'revision' => l.folderRevision,
      'exam' => l.folderExam,
      'collection' => l.folderCollection,
      _ => l.folderPlain,
    };

String fileSize(int bytes) => bytes < 1 << 20
    ? '${(bytes / 1024).ceil()} KB'
    : '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';

String readingState(AppLocalizations l, Document d, double? progress) => progress != null
    ? l.readingFile((progress * 100).round())
    : switch (d.textState) {
        'pending' => l.readWaiting,
        'partial' => l.readPartly,
        'none' => l.readNone,
        'failed' => l.readFailed,
        _ => '',
      };

/// Opens the ways to bring a file in, then copies it.
/// Returns the ids of the added files.
Future<List<String>> addFiles(BuildContext context, WidgetRef ref, {Placement at = (folderId: null, subjectId: null, lessonId: null)}) async {
  final l = context.l;
  final how = await openSheet<String>(
      context,
      SheetBody(title: l.addFiles, children: [
        for (final (icon, label, value) in [
          (Icons.upload_file_rounded, l.fromPhone, 'files'),
          (Icons.photo_library_outlined, l.fromGallery, 'gallery'),
          (Icons.photo_camera_outlined, l.takePhoto, 'camera'),
        ])
          Builder(
              builder: (context) => ListTile(
                  leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, value))),
        Muted(l.fileTypes),
      ]));
  if (how == null || !context.mounted) return const [];
  final service = ref.read(documentServiceProvider);
  final messenger = ScaffoldMessenger.of(context);
  void say(String s) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(s)));
  var files = <({String name, String path})>[];
  try {
    if (how == 'files') {
      final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: DocKind.allExtensions);
      files = [
        for (final f in picked)
          if (f.path != null) (name: f.name, path: f.path!),
      ];
    } else {
      final x = await ImagePicker().pickImage(source: how == 'camera' ? ImageSource.camera : ImageSource.gallery);
      if (x != null) files = [(name: x.name, path: x.path)];
    }
  } on Object {
    say(l.pickFailed);
    return const [];
  }
  if (files.isEmpty) return const [];
  say(l.copyingFiles);
  final r = await service.add(files, at);
  say(r.refused.isEmpty ? l.filesAdded(r.added.length) : l.filesRefused(r.refused.join(l.listComma)));
  return r.added;
}

class DocumentTile extends ConsumerWidget {
  const DocumentTile(this.d, {super.key});
  final Document d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(subjectMapProvider)[d.subjectId];
    final progress = ref.watch(readingProvider.select((m) => m[d.id]));
    final state = readingState(l, d, progress);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
          backgroundColor: s == null ? context.colors.secondaryContainer : Color(s.color),
          foregroundColor: s == null ? context.colors.onSecondaryContainer : inkOn(Color(s.color)),
          child: Icon(kindIcons[DocKind.of(d.kind)])),
      title: Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text([
        if (s != null) s.name,
        if (d.pageCount > 1) l.pageCount(d.pageCount),
        fileSize(d.size),
        if (state.isNotEmpty) state,
      ].join(' · ')),
      onTap: () => context.push('/document/${d.id}'),
    );
  }
}

/// The folders and files directly inside [folder], or at the top level.
class FilesView extends ConsumerWidget {
  const FilesView({super.key, this.folder});
  final Folder? folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final folders = (ref.watch(foldersProvider).valueOrNull ?? const <Folder>[])
        .where((f) => f.parentId == folder?.id)
        .toList();
    return AsyncBody(
      value: ref.watch(documentsProvider),
      builder: (all) {
        final inside = {
          if (folder?.kind == 'collection')
            for (final c in ref.watch(collectionItemsProvider).valueOrNull ?? const <CollectionItem>[])
              if (c.folderId == folder!.id) c.documentId,
        };
        final docs = all
            .where((d) => folder?.kind == 'collection' ? inside.contains(d.id) : d.folderId == folder?.id)
            .toList();
        if (docs.isEmpty && folders.isEmpty) {
          return EmptyState(
              icon: Icons.upload_file_rounded,
              title: l.noFiles,
              body: folder?.kind == 'collection' ? l.collectionHint : l.noFilesBody);
        }
        return ListView(padding: context.page(4, 96), children: [
          for (final f in folders)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                    backgroundColor: context.colors.primaryContainer,
                    foregroundColor: context.colors.onPrimaryContainer,
                    child: Icon(folderIcons[f.kind] ?? Icons.folder_rounded)),
                title: Text(f.name),
                subtitle: f.kind == 'folder' ? null : Text(folderKindName(l, f.kind)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/folder/${f.id}')),
          for (final d in docs) DocumentTile(d),
        ]);
      },
    );
  }
}

class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = (ref.watch(foldersProvider).valueOrNull ?? const <Folder>[]).where((x) => x.id == id).firstOrNull;
    if (f == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.folder_off_outlined, title: l.folderGone));
    return Scaffold(
      appBar: AppBar(title: Text(f.name), actions: [
        if (f.kind != 'collection')
          IconButton(
              tooltip: l.newFolder,
              onPressed: () => editFolder(context, parent: f.id),
              icon: const Icon(Icons.create_new_folder_outlined)),
        IconButton(
            tooltip: l.edit,
            onPressed: () => editFolder(context, old: f),
            icon: const Icon(Icons.edit_outlined)),
        IconButton(
            tooltip: l.delete,
            onPressed: () async {
              if (!await confirm(context, l.deleteNamed(f.name), l.deleteFolderBody, l.delete)) return;
              await ref.read(repoProvider).removeFolder(f);
              if (context.mounted) context.pop();
            },
            icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      floatingActionButton: f.kind == 'collection'
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => addFiles(context, ref, at: (folderId: f.id, subjectId: f.subjectId, lessonId: null)),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.addFiles)),
      body: FilesView(folder: f),
    );
  }
}

void editFolder(BuildContext context, {Folder? old, String? parent}) => openSheet<void>(context, _FolderSheet(old, parent));

class _FolderSheet extends ConsumerStatefulWidget {
  const _FolderSheet(this.old, this.parent);
  final Folder? old;
  final String? parent;
  @override
  ConsumerState<_FolderSheet> createState() => _FolderSheetState();
}

class _FolderSheetState extends ConsumerState<_FolderSheet> {
  late final _name = TextEditingController(text: widget.old?.name);
  late var _kind = widget.old?.kind ?? 'folder';
  late var _subject = widget.old?.subjectId;
  var _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return setState(() => _missing = true);
    final repo = ref.read(repoProvider);
    await repo.put(
        repo.db.folders,
        FoldersCompanion.insert(
            id: widget.old?.id ?? Repository.newId(),
            updatedAt: 0,
            name: _name.text.trim(),
            kind: Value(_kind),
            subjectId: Value(_subject),
            parentId: Value(widget.old == null ? widget.parent : widget.old!.parentId)));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: widget.old == null ? l.newFolder : l.edit, children: [
      TextField(
          controller: _name,
          autofocus: widget.old == null,
          maxLength: 80,
          decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _missing ? l.titleNeeded : null)),
      const SizedBox(height: 12),
      // A collection holds links, so it can't turn into a folder later.
      if (widget.old == null) ...[
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final k in folderIcons.keys)
            ChoiceChip(
                label: Text(folderKindName(l, k)), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
        ]),
        if (_kind == 'collection') Padding(padding: const EdgeInsets.only(top: 8), child: Muted(l.collectionHint)),
        const SizedBox(height: 12),
      ],
      SubjectLessonPicker(
          subject: _subject, lesson: null, lessons: false, onChanged: (s, _) => setState(() => _subject = s)),
      FilledButton(onPressed: _save, child: Text(l.save)),
    ]);
  }
}

/// Picks a folder to move a file into. Returns null when closed.
Future<({String? id})?> pickFolder(BuildContext context, List<Folder> all) {
  final l = context.l;
  List<(Folder, int)> tree(String? parent, int depth) => [
        for (final f in all)
          if (f.parentId == parent && f.kind != 'collection' && depth < 8) ...[(f, depth), ...tree(f.id, depth + 1)],
      ];
  return openSheet(
      context,
      Builder(
          builder: (context) => SheetBody(title: l.moveTo, children: [
                ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: Text(l.topLevel),
                    onTap: () => Navigator.pop(context, (id: null))),
                for (final (f, depth) in tree(null, 0))
                  ListTile(
                      contentPadding: EdgeInsetsDirectional.only(start: 16 + depth * 20, end: 16),
                      leading: Icon(folderIcons[f.kind]),
                      title: Text(f.name),
                      onTap: () => Navigator.pop(context, (id: f.id))),
              ])));
}

void editDocument(BuildContext context, Document d) => openSheet<void>(context, _DocumentSheet(d));

class _DocumentSheet extends ConsumerStatefulWidget {
  const _DocumentSheet(this.d);
  final Document d;
  @override
  ConsumerState<_DocumentSheet> createState() => _DocumentSheetState();
}

class _DocumentSheetState extends ConsumerState<_DocumentSheet> {
  late final _title = TextEditingController(text: widget.d.title);
  late final _chapter = TextEditingController(text: widget.d.chapter);
  late var _subject = widget.d.subjectId;
  late var _lesson = widget.d.lessonId;
  var _missing = false;

  @override
  void dispose() {
    _title.dispose();
    _chapter.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return setState(() => _missing = true);
    final repo = ref.read(repoProvider);
    await repo.edit(
        repo.db.documents,
        widget.d.id,
        DocumentsCompanion(
            title: Value(_title.text.trim()),
            chapter: Value(_chapter.text.trim()),
            subjectId: Value(_subject),
            lessonId: Value(_lesson)));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: l.fileDetails, children: [
      TextField(
          controller: _title,
          maxLength: 200,
          decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _missing ? l.titleNeeded : null)),
      const SizedBox(height: 12),
      SubjectLessonPicker(
          subject: _subject,
          lesson: _lesson,
          onChanged: (s, x) => setState(() {
                _subject = s;
                _lesson = x;
              })),
      TextField(controller: _chapter, maxLength: 120, decoration: InputDecoration(labelText: l.chapter, counterText: '')),
      const SizedBox(height: 16),
      FilledButton(onPressed: _save, child: Text(l.save)),
    ]);
  }
}

/// Ticks for every collection the file is in.
class CollectionsSheet extends ConsumerWidget {
  const CollectionsSheet(this.documentId, {super.key});
  final String documentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final repo = ref.read(repoProvider);
    final all = (ref.watch(foldersProvider).valueOrNull ?? const <Folder>[]).where((f) => f.kind == 'collection');
    final inside = {
      for (final c in ref.watch(collectionItemsProvider).valueOrNull ?? const <CollectionItem>[])
        if (c.documentId == documentId) c.folderId,
    };
    return SheetBody(title: l.collections, children: [
      if (all.isEmpty) Muted(l.collectionHint),
      for (final f in all)
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(f.name),
            value: inside.contains(f.id),
            onChanged: (v) => repo.setInCollection(f.id, documentId, v!)),
      TextButton.icon(
          onPressed: () async {
            final name = await askText(context, title: l.newCollection);
            if (name == null) return;
            final id = Repository.newId();
            await repo.put(repo.db.folders,
                FoldersCompanion.insert(id: id, updatedAt: 0, name: name, kind: const Value('collection')));
            await repo.setInCollection(id, documentId, true);
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(l.newCollection)),
    ]);
  }
}

/// The file on disk, or null when it isn't on this device.
final localFileProvider = FutureProvider.autoDispose.family<File?, String>((ref, id) async {
  final d = ref.watch(documentProvider(id));
  if (d == null) return null;
  final f = await ref.watch(documentServiceProvider).fileOf(d);
  return await f.exists() ? f : null;
});
