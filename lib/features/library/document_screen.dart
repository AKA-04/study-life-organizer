import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_client.dart';
import '../ai/ai_services.dart';
import '../studio/studio_names.dart';
import 'cloud_files.dart';
import 'document_service.dart';
import 'extract_screens.dart';
import 'files.dart';
import 'media_view.dart';
import 'notes.dart';
import 'text_extractor.dart';

/// A stored file: the original, the text found in it, and what was made from it.
class DocumentScreen extends ConsumerStatefulWidget {
  const DocumentScreen({super.key, required this.id, this.page = 1});
  final String id;
  final int page;
  @override
  ConsumerState<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends ConsumerState<DocumentScreen> {
  late var _page = widget.page;
  late final Future<void> _pdfReady = pdfrxFlutterInitialize();

  DocumentService get _service => ref.read(documentServiceProvider);
  Repository get _repo => ref.read(repoProvider);

  Future<void> _menu(String action, Document d, File? file) async {
    final l = context.l;
    switch (action) {
      case 'details':
        editDocument(context, d);
      case 'move':
        final to = await pickFolder(context, ref.read(foldersProvider).valueOrNull ?? const []);
        if (to != null) await _repo.edit(_repo.db.documents, d.id, DocumentsCompanion(folderId: Value(to.id)));
      case 'collections':
        await openSheet<void>(context, CollectionsSheet(d.id));
      case 'open':
        final r = await OpenFilex.open(file!.path);
        if (r.type != ResultType.done && mounted) showMessage(context, l.noAppToOpen);
      case 'share':
        await SharePlus.instance.share(ShareParams(files: [XFile(file!.path)], title: d.title));
      case 'read':
        await _service.readAgain(d.id);
      case 'readAi':
        await _readWithAi(d, file!);
      case 'lessons':
        await findLessons(context, ref, d);
      case 'terms':
        await findTerms(context, ref, d);
      case 'tasks':
        await context.push(Uri(path: '/assistant', queryParameters: {'document': d.id}).toString());
      case 'task':
        await context.push(Uri(path: '/task/new', queryParameters: {
          'title': d.title,
          'subject': ?d.subjectId,
          'lesson': ?d.lessonId,
          'document': d.id,
        }).toString());
      case 'delete':
        if (!await confirm(context, l.deleteNamed(d.title), l.deleteFileBody, l.delete)) return;
        final cloud = ref.read(cloudFilesProvider);
        await _service.delete(d);
        unawaited(cloud.remove(d));
        if (mounted) context.pop();
    }
  }

  /// One picture or page at a time, so a long scan can't surprise the user
  /// with its cost.
  Future<void> _readWithAi(Document d, File file) async {
    final l = context.l;
    final kind = DocKind.of(d.kind);
    final ai = ref.read(analysisServiceProvider);
    final media = kind == DocKind.audio || kind == DocKind.video;
    if (!media && kind != DocKind.image && !await confirm(context, l.readWithAi, l.readPageWithAi(_page), l.continue_)) return;
    if (!mounted) return;
    final text = await runAi<String>(context, ref, l.aiReading, () async {
      if (media) return ai.transcribe(file);
      final image = await _service.pageImage(d, _page);
      return image == null ? '' : ai.readImage(image.bytes, image.mime);
    });
    if (text == null || !mounted) return;
    if (text.isEmpty) return showMessage(context, l.readNone);
    final parts = media ? splitText(text) : [(page: kind == DocKind.image ? 1 : _page, heading: headingOf(text), content: text)];
    await _service.savePages(d.id, parts, ocr: {for (final p in parts) p.page}, keepOthers: kind == DocKind.pdf);
    final have = (await _repo.live(_repo.db.documentPages, where: (t) => t.documentId.equals(d.id)).first).length;
    await _repo.edit(
        _repo.db.documents,
        d.id,
        DocumentsCompanion(
            pageCount: media ? Value(parts.length) : const Value.absent(),
            textState: Value(media || have >= d.pageCount ? 'ready' : 'partial')));
  }

  Widget _original(Document d, AsyncValue<File?> local) {
    final l = context.l;
    return AsyncBody(
      value: local,
      builder: (file) {
        if (file == null) {
          return EmptyState(
              icon: Icons.cloud_download_outlined,
              title: l.notOnPhone,
              body: d.uploaded ? l.notOnPhoneCloud : l.notOnPhoneLost,
              action: !d.uploaded
                  ? null
                  : FilledButton(
                      onPressed: () async {
                        final ok = await ref.read(cloudFilesProvider).download(d);
                        ref.invalidate(localFileProvider(d.id));
                        if (!ok && mounted) showMessage(context, l.cloudFailed);
                      },
                      child: Text(l.download)));
        }
        return switch (DocKind.of(d.kind)) {
          DocKind.pdf => FutureBuilder(
              future: _pdfReady,
              builder: (context, s) => s.connectionState != ConnectionState.done
                  ? const Center(child: CircularProgressIndicator())
                  : PdfViewer.file(file.path,
                      initialPageNumber: _page,
                      params: PdfViewerParams(
                          backgroundColor: context.colors.surfaceContainerHighest,
                          onPageChanged: (p) => p == null ? null : setState(() => _page = p)))),
          DocKind.image => InteractiveViewer(
              maxScale: 6,
              child: Center(
                  child: Image.file(file,
                      semanticLabel: d.title,
                      errorBuilder: (_, _, _) => EmptyState(icon: Icons.broken_image_outlined, title: l.cantShow)))),
          DocKind.audio => MediaView(file, video: false),
          DocKind.video => MediaView(file, video: true),
          final kind => EmptyState(
              icon: kindIcons[kind]!,
              title: d.fileName,
              body: l.openHint,
              action: FilledButton.icon(
                  onPressed: () => _menu('open', d, file),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(l.openWith))),
        };
      },
    );
  }

  Widget _text(Document d) {
    final l = context.l;
    final progress = ref.watch(readingProvider.select((m) => m[d.id]));
    return AsyncBody(
      value: ref.watch(pagesProvider(d.id)),
      builder: (pages) {
        final state = readingState(l, d, progress);
        if (pages.isEmpty) {
          return EmptyState(
              icon: Icons.text_snippet_outlined, title: state.isEmpty ? l.readNone : state, body: l.noTextBody);
        }
        return ListView.builder(
          padding: context.page(8, 96),
          itemCount: pages.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) return state.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 8), child: Muted(state));
            final p = pages[i - 1];
            return Padding(
              padding: EdgeInsets.only(bottom: context.shape.gap),
              child: Titled(l.pageN(p.page), [
                if (p.ocr) Muted(l.readFromImage),
                SelectableText(p.content, textDirection: directionOf(p.content)),
              ], trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.copy,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: p.content));
                      showMessage(context, l.copied);
                    },
                    icon: const Icon(Icons.copy_rounded)),
                IconButton(
                    tooltip: l.addNote,
                    onPressed: () => editNote(context, document: d, page: p.page),
                    icon: const Icon(Icons.note_add_outlined)),
              ])),
            );
          },
        );
      },
    );
  }

  Widget _made(Document d) {
    final l = context.l;
    final notes = (ref.watch(notesProvider).valueOrNull ?? const <Note>[]).where((n) => n.documentId == d.id).toList();
    final studio = (ref.watch(studioItemsProvider).valueOrNull ?? const <StudioItem>[]).where((n) => n.documentId == d.id);
    final quizzes = (ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[]).where((n) => n.documentId == d.id);
    final cards = (ref.watch(flashcardsProvider).valueOrNull ?? const <Flashcard>[]).where((n) => n.documentId == d.id).length;
    final tasks = ref.watch(tasksProvider).where((t) => t.documentId == d.id);
    return ListView(padding: context.page(8, 96), children: [
      FilledButton.icon(
          onPressed: () => context.push('/make?document=${d.id}'),
          icon: const Icon(Icons.auto_awesome_rounded),
          label: Text(l.makeMaterial)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () => context.push('/chat/new?document=${d.id}'),
                icon: const Icon(Icons.school_outlined),
                label: Text(l.askTutor))),
        const SizedBox(width: 8),
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () => editNote(context, document: d, page: _page),
                icon: const Icon(Icons.note_add_outlined),
                label: Text(l.addNote))),
      ]),
      const SizedBox(height: 8),
      if (notes.isEmpty && studio.isEmpty && quizzes.isEmpty && cards == 0 && tasks.isEmpty)
        Padding(padding: const EdgeInsets.only(top: 12), child: Muted(l.nothingMade)),
      for (final n in notes) NoteTile(n),
      for (final x in studio) StudioTile(x),
      for (final q in quizzes) QuizTile(q),
      if (cards > 0)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.style_outlined),
            title: Text(l.cardCount(cards)),
            onTap: () => context.push('/cards?document=${d.id}')),
      for (final t in tasks)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(t.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
            title: Text(t.title),
            onTap: () => context.push('/task/${t.id}')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final d = ref.watch(documentProvider(widget.id));
    if (d == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.fileGone));
    final local = ref.watch(localFileProvider(d.id));
    final file = local.valueOrNull;
    final kind = DocKind.of(d.kind);
    final readable = d.textState == 'ready' || d.textState == 'partial';
    return DefaultTabController(
      length: 3,
      // A search hit opens on the text it was found in.
      initialIndex: 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(d.title),
          bottom: TabBar(tabs: [Tab(text: l.original), Tab(text: l.textTab), Tab(text: l.studyTab)]),
          actions: [
            PopupMenuButton<String>(
              tooltip: l.more_,
              onSelected: (a) => _menu(a, d, file),
              itemBuilder: (context) => [
                for (final (value, label, show) in [
                  ('details', l.fileDetails, true),
                  ('move', l.moveTo, true),
                  ('collections', l.collections, true),
                  ('task', l.planLesson, true),
                  ('open', l.openWith, file != null),
                  ('share', l.share, file != null),
                  ('lessons', l.findLessons, readable),
                  ('terms', l.findTerms, readable),
                  ('tasks', l.suggestTasks, readable),
                  ('readAi', kind == DocKind.audio || kind == DocKind.video ? l.transcribe : l.readWithAi,
                      file != null && (kind == DocKind.pdf ||
                          kind == DocKind.image ||
                          !ref.read(aiProvider).manual && (kind == DocKind.audio || kind == DocKind.video))),
                  ('read', l.readAgain, file != null && kind != DocKind.audio && kind != DocKind.video),
                  ('delete', l.delete, true),
                ])
                  if (show) PopupMenuItem(value: value, child: Text(label)),
              ],
            ),
          ],
        ),
        // Swiping belongs to the page viewer.
        body: TabBarView(physics: const NeverScrollableScrollPhysics(), children: [
          _original(d, local),
          _text(d),
          _made(d),
        ]),
      ),
    );
  }
}
