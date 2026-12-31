import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/services/voice.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_client.dart';
import '../ai/ai_services.dart';
import '../library/document_service.dart';
import '../library/files.dart';
import '../library/notes.dart';
import '../revision/revision_logic.dart' show encodeStrings;
import '../settings/prefs.dart';
import 'tutor_context.dart';
import 'tutor_screen.dart';

/// The student's own material this conversation may use.
Future<List<Passage>> gatherPassages(WidgetRef ref, {required Set<String> documents, required bool useNotes, String? subject, String? lesson}) async {
  final repo = ref.read(repoProvider);
  final docs = (await repo.live(repo.db.documents).first).where((d) => documents.contains(d.id)).toList();
  return [
    for (final d in docs)
      for (final p in await ref.read(pagesProvider(d.id).future))
        Passage(d.title, p.content, documentId: d.id, page: p.page),
    if (useNotes)
      for (final n in await repo.live(repo.db.notes).first)
        if (documents.contains(n.documentId) ||
            (lesson != null ? n.lessonId == lesson : subject != null && n.subjectId == subject))
          Passage(n.title, n.body, documentId: n.documentId, page: n.page),
  ];
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.id, this.document, this.subject, this.lesson});
  final String? id, document, subject, lesson;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  late final _id = widget.id ?? Repository.newId();
  late var _saved = widget.id != null;
  late var _style = ref.read(prefsProvider).aiStyle;
  late String? _subject = widget.subject, _lesson = widget.lesson;
  late var _documents = {?widget.document};
  var _useNotes = false;
  String? _image;

  StreamSubscription<String>? _stream;
  var _busy = false;
  var _text = '';
  var _given = const <Passage>[];
  AiError? _error;

  Repository get _repo => ref.read(repoProvider);

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      unawaited(_load());
    } else if (widget.document != null || widget.lesson != null) {
      unawaited(_fill());
    }
  }

  Future<void> _load() async {
    final c = (await _repo.live(_repo.db.conversations, where: (t) => t.id.equals(_id)).first).firstOrNull;
    if (c == null || !mounted) return;
    setState(() {
      _style = c.style;
      _subject = c.subjectId;
      _lesson = c.lessonId;
      _documents = documentIdsOf(c.documentIds).toSet();
      _useNotes = c.useNotes;
    });
  }

  /// Takes the subject and lesson from the file or lesson it was opened from.
  Future<void> _fill() async {
    final d = widget.document == null
        ? null
        : (await _repo.live(_repo.db.documents, where: (t) => t.id.equals(widget.document!)).first).firstOrNull;
    final lesson = widget.lesson ?? d?.lessonId;
    final x = lesson == null
        ? null
        : (await _repo.live(_repo.db.lessons, where: (t) => t.id.equals(lesson)).first).firstOrNull;
    if (!mounted) return;
    setState(() {
      _lesson = x?.id;
      _subject ??= x?.subjectId ?? d?.subjectId;
    });
  }

  @override
  void dispose() {
    unawaited(_stream?.cancel());
    _input.dispose();
    super.dispose();
  }

  Future<void> _store({String? title}) async {
    if (!_saved && title == null) return;
    final now = _repo.now();
    if (_saved) {
      await _repo.edit(
          _repo.db.conversations,
          _id,
          ConversationsCompanion(
              style: Value(_style),
              subjectId: Value(_subject),
              lessonId: Value(_lesson),
              documentIds: Value(encodeStrings(_documents.toList())),
              useNotes: Value(_useNotes),
              lastAt: title == null ? const Value.absent() : Value(now)));
      return;
    }
    await _repo.put(
        _repo.db.conversations,
        ConversationsCompanion.insert(
            id: _id,
            updatedAt: 0,
            title: title!,
            style: Value(_style),
            subjectId: Value(_subject),
            lessonId: Value(_lesson),
            documentIds: Value(encodeStrings(_documents.toList())),
            useNotes: Value(_useNotes),
            lastAt: now));
    _saved = true;
  }

  Future<void> _send() async {
    final q = _input.text.trim();
    if (q.isEmpty || _busy || !await aiReady(context, ref) || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final line = q.replaceAll(RegExp(r'\s+'), ' ');
    await _store(title: line.length > 60 ? '${line.characters.take(59)}…' : line);
    await _repo.put(
        _repo.db.messages,
        MessagesCompanion.insert(
            id: Repository.newId(),
            updatedAt: 0,
            conversationId: _id,
            role: 'user',
            content: q,
            imageDocumentId: Value(_image),
            at: _repo.now()));
    _input.clear();
    _image = null;
    await _answer();
  }

  /// Answers the last question in the conversation.
  Future<void> _answer() async {
    setState(() {
      _busy = true;
      _text = '';
      _error = null;
    });
    try {
      final all = await _repo.live(_repo.db.messages, where: (t) => t.conversationId.equals(_id)).first
        ..sort((a, b) => a.at.compareTo(b.at));
      final last = all.lastWhere((m) => m.role == 'user');
      _given = pickPassages(
          last.content,
          await gatherPassages(ref, documents: _documents, useNotes: _useNotes, subject: _subject, lesson: _lesson));
      if (!mounted) return;
      ({List<int> bytes, String mime})? image;
      final picture = (ref.read(documentsProvider).valueOrNull ?? const <Document>[])
          .where((d) => d.id == last.imageDocumentId)
          .firstOrNull;
      if (picture != null) image = await ref.read(documentServiceProvider).pageImage(picture, 1);
      if (!mounted) return;
      final lesson = (ref.read(lessonsProvider).valueOrNull ?? const <Lesson>[]).where((x) => x.id == _lesson).firstOrNull;
      _stream = ref
          .read(tutorServiceProvider)
          .reply(
              style: TutorStyle.values.asNameMap()[_style] ?? TutorStyle.simple,
              history: [for (final m in all) if (m.id != last.id && !m.at.isAfter(last.at)) m],
              question: last.content,
              source: _given.isEmpty ? null : AiSource(title: '', text: numbered(_given)),
              subject: ref.read(subjectMapProvider)[_subject]?.name ?? '',
              lesson: lesson?.title ?? '',
              image: image)
          .listen((d) => setState(() => _text += d),
              onError: (Object e) => _fail(e is AiException ? e.error : AiError.server),
              onDone: () => _keep(whole: true),
              cancelOnError: true);
    } on AiException catch (e) {
      _fail(e.error);
    } on Object {
      _fail(AiError.server);
    }
  }

  void _fail(AiError e) {
    _stream = null;
    if (mounted) {
      setState(() {
        _busy = false;
        _text = '';
        _error = e;
      });
    }
  }

  Future<void> _stop() async {
    await _stream?.cancel();
    await _keep(whole: false);
  }

  Future<void> _keep({required bool whole}) async {
    _stream = null;
    final raw = _text;
    if (raw.trim().isEmpty) {
      if (whole) return _fail(AiError.badAnswer);
      if (mounted) setState(() => _busy = false);
      return;
    }
    final r = readCitations(raw, _given);
    final id = Repository.newId();
    await _repo.put(
        _repo.db.messages,
        MessagesCompanion.insert(
            id: id,
            updatedAt: 0,
            conversationId: _id,
            role: 'assistant',
            content: r.text,
            sources: Value(encodeSources(r.sources)),
            at: _repo.now()));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _text = '';
    });
    if (whole && ref.read(prefsProvider).aiSpeak) unawaited(_speak(id, r.text));
  }

  Future<void> _speak(String id, String text) async {
    final speaker = ref.read(speakerProvider.notifier);
    if (ref.read(speakerProvider) == id) return speaker.stop();
    if (!await speaker.speak(id, text) && mounted) showMessage(context, context.l.noVoice);
  }

  Future<void> _attach() async {
    final ids = await addFiles(context, ref, at: (folderId: null, subjectId: _subject, lessonId: _lesson));
    if (ids.isEmpty || !mounted) return;
    final docs = await _repo.live(_repo.db.documents, where: (t) => t.id.isIn(ids)).first;
    setState(() {
      for (final d in docs) {
        d.kind == 'image' ? _image = d.id : _documents.add(d.id);
      }
    });
    await _store();
  }

  Future<void> _context() async {
    final r = await openSheet<ChatContext>(
        context, ChatContextSheet(subject: _subject, lesson: _lesson, documents: _documents, useNotes: _useNotes));
    if (r == null || !mounted) return;
    setState(() {
      _subject = r.subject;
      _lesson = r.lesson;
      _documents = r.documents;
      _useNotes = r.useNotes;
    });
    await _store();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final messages = ref.watch(messagesProvider(_id)).valueOrNull ?? const <Message>[];
    final conversations = ref.watch(conversationsProvider).valueOrNull;
    final title = conversations?.where((c) => c.id == _id).firstOrNull?.title;
    if (widget.id != null && conversations != null && title == null) {
      return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    }
    final docs = {for (final d in ref.watch(documentsProvider).valueOrNull ?? const <Document>[]) d.id: d};
    final using = _documents.where(docs.containsKey).length;
    final open = !_busy && messages.isNotEmpty && messages.last.role == 'user';
    // Newest at the bottom and the list starts there.
    final rows = <Widget>[
      for (final m in messages) _Bubble(m, onSpeak: () => _speak(m.id, m.content), subject: _subject, lesson: _lesson),
      if (_busy)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: _text.isEmpty
              ? Row(children: [
                  const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 12),
                  Text(l.aiThinking),
                ])
              : MarkdownView(readCitations(_text, _given).text, streaming: true),
        )
      else if (_error != null || open)
        SoftCard(
          child: Row(children: [
            Expanded(child: Text(_error == null ? l.notAnswered : aiErrorText(l, _error!))),
            if (open)
              TextButton(
                  onPressed: () async {
                    if (await aiReady(context, ref) && mounted) await _answer();
                  },
                  child: Text(l.tryAgain)),
          ]),
        ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(title ?? l.newChat), actions: [
        IconButton(
            tooltip: l.chatContext,
            onPressed: _busy ? null : _context,
            icon: Badge(
                isLabelVisible: using > 0 || _useNotes,
                label: Text('${using + (_useNotes ? 1 : 0)}'),
                child: const Icon(Icons.library_books_outlined))),
      ]),
      body: PageWidth(max: 840, child: Column(children: [
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(22) + 30,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            for (final s in TutorStyle.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                    label: Text(styleName(l, s.name)),
                    selected: _style == s.name,
                    onSelected: (_) {
                      setState(() => _style = s.name);
                      unawaited(_store());
                    }),
              ),
          ]),
        ),
        Expanded(
          child: rows.isEmpty
              ? SingleChildScrollView(
                  child: EmptyState(icon: Icons.school_outlined, title: l.askAnything, body: l.askAnythingBody))
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: rows.length,
                  itemBuilder: (_, i) => rows[rows.length - 1 - i]),
        ),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (docs[_image] case final d?)
              InputChip(
                  avatar: const Icon(Icons.image_outlined, size: 18),
                  label: Text(d.title, overflow: TextOverflow.ellipsis),
                  onDeleted: () => setState(() => _image = null)),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              IconButton(tooltip: l.attach, onPressed: _busy ? null : _attach, icon: const Icon(Icons.attach_file_rounded)),
              Expanded(
                child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 8000,
                    decoration: InputDecoration(hintText: l.typeQuestion, counterText: '')),
              ),
              MicButton(controller: _input),
              _busy
                  ? IconButton.filled(tooltip: l.stop, onPressed: _stop, icon: const Icon(Icons.stop_rounded))
                  : IconButton.filled(tooltip: l.send, onPressed: _send, icon: const Icon(Icons.arrow_upward_rounded)),
            ]),
          ]),
        ),
      ])),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble(this.m, {required this.onSpeak, this.subject, this.lesson});
  final Message m;
  final VoidCallback onSpeak;
  final String? subject, lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l, c = context.colors;
    if (m.role == 'user') {
      final image = m.imageDocumentId;
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .85),
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: c.primaryContainer, borderRadius: BorderRadius.circular(context.shape.radius)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (image != null)
              TextButton.icon(
                  onPressed: () => context.push('/document/$image'),
                  icon: const Icon(Icons.image_outlined),
                  label: Text(l.image)),
            SelectableText(m.content,
                textDirection: directionOf(m.content), style: TextStyle(color: c.onPrimaryContainer)),
          ]),
        ),
      );
    }
    final sources = decodeSources(m.sources);
    final speaking = ref.watch(speakerProvider) == m.id;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SelectionArea(child: MarkdownView(m.content)),
        if (sources.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 6, children: [
              for (final s in sources)
                ActionChip(
                    label: Text('[${s.n}] ${s.title}${s.page == null ? '' : ' · ${l.pageN(s.page!)}'}'),
                    onPressed: s.documentId == null
                        ? null
                        : () => context.push('/document/${s.documentId}?page=${s.page ?? 1}')),
            ]),
          ),
        Row(children: [
          IconButton(
              tooltip: l.copy,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: m.content)));
                showMessage(context, l.copied);
              },
              icon: const Icon(Icons.copy_rounded, size: 20)),
          IconButton(
              tooltip: speaking ? l.stop : l.readAloud,
              onPressed: onSpeak,
              icon: Icon(speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined, size: 20)),
          IconButton(
              tooltip: l.saveAsNote,
              onPressed: () {
                final NoteDraft draft = (title: _titleOf(m.content), body: m.content);
                context.push(
                    Uri(path: '/note/new', queryParameters: {'subject': ?subject, 'lesson': ?lesson}).toString(),
                    extra: draft);
              },
              icon: const Icon(Icons.note_add_outlined, size: 20)),
        ]),
      ]),
    );
  }

  static String _titleOf(String text) {
    final line = speakable(text).split('\n').firstWhere((x) => x.trim().isNotEmpty, orElse: () => '').trim();
    return line.length > 80 ? '${line.characters.take(79)}…' : line;
  }
}
