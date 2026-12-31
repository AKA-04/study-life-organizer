import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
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
import '../ai/ai_client.dart';
import '../ai/ai_services.dart';
import '../library/extract_screens.dart' show documentSource;
import '../revision/revision_logic.dart';
import 'studio_doc.dart';
import 'studio_names.dart';

/// What is known about a lesson: its own notes and the pages of its files.
Future<AiSource> lessonSource(WidgetRef ref, Lesson x) async {
  final notes = (await ref.read(notesProvider.future)).where((n) => n.lessonId == x.id);
  final docs = (await ref.read(documentsProvider.future)).where((d) => d.lessonId == x.id);
  final parts = <String>[x.title, x.description];
  for (final n in notes) {
    parts.add('${n.title}\n${n.body}');
  }
  for (final d in docs) {
    parts.add((await documentSource(ref, d)).text);
  }
  final text = parts.where((p) => p.trim().isNotEmpty).join('\n\n');
  if (text.length > maxSourceChars) throw const AiException(AiError.tooLong);
  return AiSource(title: x.title, text: text);
}

enum _From { file, lesson, text }

enum _Make { studio, cards, questions }

/// One place to make study material, from a file, a lesson or typed text,
/// with AI or by hand.
class MakeScreen extends ConsumerStatefulWidget {
  const MakeScreen({super.key, this.document, this.lesson, this.subject, this.note, this.studio, this.questions = false});
  final String? document, lesson, subject, note, studio;
  final bool questions;
  @override
  ConsumerState<MakeScreen> createState() => _MakeScreenState();
}

class _MakeScreenState extends ConsumerState<MakeScreen> {
  late var _from = widget.note != null || widget.studio != null
      ? _From.text
      : widget.lesson != null || (widget.subject != null && widget.document == null) ? _From.lesson : _From.file;
  late var _document = widget.document;
  late var _subject = widget.subject;
  late var _lesson = widget.lesson;
  late final _text = TextEditingController(text: _given());
  final _title = TextEditingController(), _wish = TextEditingController();
  final _first = TextEditingController(), _last = TextEditingController();
  late var _make = widget.questions ? _Make.questions : _Make.studio;
  var _kind = StudioKind.summaryShort;
  final _kinds = {QuestionKind.choice};
  var _count = 10, _mock = false, _minutes = 60;

  String? _given() {
    final n = (ref.read(notesProvider).valueOrNull ?? const <Note>[]).where((x) => x.id == widget.note).firstOrNull;
    if (n != null) return '${n.title}\n\n${n.body}';
    final s = (ref.read(studioItemsProvider).valueOrNull ?? const <StudioItem>[]).where((x) => x.id == widget.studio).firstOrNull;
    if (s == null) return null;
    final d = StudioDoc.decode(s.content);
    return [
      s.title,
      d.text,
      if (d.columns.isNotEmpty) d.columns.join(' | '),
      for (final r in d.rows) r.join(' | '),
      for (final x in d.nodes) '${x.text}${x.detail.isEmpty ? '' : ': ${x.detail}'}${x.value == null ? '' : ' (${x.value})'}',
    ].where((x) => x.isNotEmpty).join('\n');
  }

  @override
  void initState() {
    super.initState();
    _text; // Needs ref, which is gone by the time dispose would first ask for it.
  }

  @override
  void dispose() {
    for (final c in [_text, _title, _wish, _first, _last]) {
      c.dispose();
    }
    super.dispose();
  }

  Document? get _doc =>
      (ref.read(documentsProvider).valueOrNull ?? const <Document>[]).where((d) => d.id == _document).firstOrNull;
  Lesson? get _lessonRow =>
      (ref.read(lessonsProvider).valueOrNull ?? const <Lesson>[]).where((x) => x.id == _lesson).firstOrNull;

  ({String? subject, String? lesson, String? document}) get _links => switch (_from) {
        _From.file => (subject: _doc?.subjectId, lesson: _doc?.lessonId, document: _document),
        _From.lesson => (subject: _subject, lesson: _lesson, document: null),
        _From.text => (subject: _subject, lesson: _lesson, document: null),
      };

  /// Null after telling the user what is missing.
  Future<AiSource?> _source() async {
    final l = context.l;
    AiSource? s;
    if (_from == _From.file) {
      final d = _doc;
      if (d == null) {
        showMessage(context, l.pickFile);
        return null;
      }
      final a = int.tryParse(_first.text), b = int.tryParse(_last.text);
      if ((_first.text.isNotEmpty && a == null) || (_last.text.isNotEmpty && b == null) || (a != null && b != null && b < a)) {
        showMessage(context, l.badPages);
        return null;
      }
      s = await documentSource(ref, d, from: a, to: b);
    } else if (_from == _From.lesson) {
      final x = _lessonRow;
      if (x == null) {
        showMessage(context, l.pickLesson);
        return null;
      }
      s = await lessonSource(ref, x);
    } else {
      s = AiSource(text: _text.text.trim(), title: _title.text.trim());
    }
    if (s.text.trim().length < 20) {
      if (mounted) showMessage(context, l.nothingToRead);
      return null;
    }
    return s;
  }

  String _name(AiSource? s) {
    final given = _title.text.trim();
    if (given.isNotEmpty) return given;
    final base = s?.title ?? (_from == _From.file ? _doc?.title : _lessonRow?.title) ?? '';
    final what = switch (_make) { _Make.studio => context.l.studioKind(_kind), _Make.cards => context.l.flashcards, _ => _mock ? context.l.mockExam : context.l.practice };
    return base.isEmpty ? what : '$what: $base';
  }

  Future<void> _byAi() async {
    final l = context.l;
    if (_make == _Make.questions && _kinds.isEmpty) return showMessage(context, l.pickKinds);
    if (!await aiReady(context, ref) || !mounted) return;
    final AiSource? source;
    try {
      source = await _source();
    } on AiException catch (e) {
      if (mounted) showMessage(context, aiErrorText(l, e.error));
      return;
    }
    if (source == null || !mounted) return;
    final wish = _wish.text.trim(), s = source;
    switch (_make) {
      case _Make.studio:
        final r = await runAi(context, ref, l.aiWriting, () => ref.read(summaryServiceProvider).make(_kind, s, wish: wish));
        if (r != null) await _saveStudio(_title.text.trim().isEmpty && r.title.isNotEmpty ? r.title : _name(s), r.doc, ai: true);
      case _Make.cards:
        final r = await runAi(context, ref, l.aiWriting, () => ref.read(questionServiceProvider).cards(s, _count));
        if (r == null || !mounted) return;
        final added = await openSheet<bool>(context, _CardsReview(r, _links));
        if (added == true && mounted) {
          context.pushReplacement(_links.document == null ? '/cards' : '/cards?document=${_links.document}');
        }
      case _Make.questions:
        final r = await runAi(context, ref, l.aiWriting,
            () => ref.read(questionServiceProvider).questions(s, _kinds, _count, wish: wish));
        if (r != null) await _saveQuiz(_name(s), r, ai: true);
    }
  }

  Future<void> _byHand() async {
    switch (_make) {
      case _Make.studio:
        await _saveStudio(
            _name(null),
            _kind == StudioKind.comparisonTable
                ? StudioDoc(columns: [context.l.column(1), context.l.column(2), context.l.column(3)], rows: const [['', '', '']])
                : const StudioDoc(),
            ai: false);
      case _Make.cards:
        final k = _links;
        context.pushReplacement(Uri(path: '/cards', queryParameters: {
          'new': '1',
          'subject': ?k.subject,
          'lesson': ?k.lesson,
          'document': ?k.document,
        }).toString());
      case _Make.questions:
        await _saveQuiz(_name(null), const [], ai: false);
    }
  }

  Future<void> _saveStudio(String title, StudioDoc doc, {required bool ai}) async {
    final repo = ref.read(repoProvider), id = Repository.newId(), k = _links;
    await repo.put(
        repo.db.studioItems,
        StudioItemsCompanion.insert(
            id: id,
            updatedAt: 0,
            kind: _kind.name,
            title: title,
            content: doc.encode(),
            subjectId: Value(k.subject),
            lessonId: Value(k.lesson),
            documentId: Value(k.document),
            byAi: Value(ai),
            createdAt: repo.now()));
    if (mounted) context.pushReplacement('/studio/$id${ai ? '' : '?edit=1'}');
  }

  Future<void> _saveQuiz(String title, List<QuestionDraft> questions, {required bool ai}) async {
    final repo = ref.read(repoProvider), id = Repository.newId(), k = _links;
    await repo.db.transaction(() async {
      await repo.put(
          repo.db.quizzes,
          QuizzesCompanion.insert(
              id: id,
              updatedAt: 0,
              title: title,
              subjectId: Value(k.subject),
              lessonId: Value(k.lesson),
              documentId: Value(k.document),
              mock: Value(_mock),
              timeLimitMin: Value(_mock ? _minutes : 0),
              byAi: Value(ai),
              createdAt: repo.now()));
      await repo.putAll(repo.db.quizQuestions, [
        for (final (i, q) in questions.indexed) questionRow(id, q, i, lesson: k.lesson),
      ]);
    });
    if (mounted) context.pushReplacement('/quiz/$id');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final docs = (ref.watch(documentsProvider).valueOrNull ?? const <Document>[]);
    ref.watch(lessonsProvider);
    Widget chips(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 10, bottom: 4), child: Muted(title)),
          Wrap(spacing: 6, runSpacing: 2, children: children),
        ]);
    Widget kind(StudioKind k) => ChoiceChip(
        avatar: Icon(studioKindIcon(k), size: 18),
        showCheckmark: false,
        label: Text(l.studioKind(k)),
        selected: _make == _Make.studio && _kind == k,
        onSelected: (_) => setState(() {
              _make = _Make.studio;
              _kind = k;
            }));
    return Scaffold(
      appBar: AppBar(title: Text(l.makeMaterial)),
      bottomNavigationBar: BottomAction(
        child: Row(children: [
          Expanded(child: OutlinedButton(onPressed: _byHand, child: Text(l.makeMyself, textAlign: TextAlign.center))),
          const SizedBox(width: 12),
          Expanded(
              child: FilledButton.icon(
                  onPressed: _byAi, icon: const Icon(Icons.auto_awesome_rounded), label: Text(l.makeWithAi, textAlign: TextAlign.center))),
        ]),
      ),
      body: ListView(padding: context.page(4, 24), children: [
        Titled(l.makeWhat, [
          chips(l.summaries, [for (final k in StudioKind.values) if (k.shape == StudioShape.text) kind(k)]),
          chips(l.visuals, [for (final k in StudioKind.values) if (k.shape != StudioShape.text) kind(k)]),
          chips(l.practice, [
            for (final (m, icon, label) in [
              (_Make.cards, Icons.style_outlined, l.flashcards),
              (_Make.questions, Icons.quiz_outlined, l.questions),
            ])
              ChoiceChip(
                  avatar: Icon(icon, size: 18),
                  showCheckmark: false,
                  label: Text(label),
                  selected: _make == m,
                  onSelected: (_) => setState(() => _make = m)),
          ]),
        ]),
        SizedBox(height: context.shape.gap),
        Titled(l.makeFrom, [
          SegmentedButton<_From>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: _From.file, label: Text(l.file)),
                ButtonSegment(value: _From.lesson, label: Text(l.lesson)),
                ButtonSegment(value: _From.text, label: Text(l.myText)),
              ],
              selected: {_from},
              onSelectionChanged: (s) => setState(() => _from = s.first)),
          const SizedBox(height: 14),
          if (_from == _From.file) ...[
            if (docs.isEmpty)
              Muted(l.noFiles)
            else
              DropdownButtonFormField<String>(
                  initialValue: docs.any((d) => d.id == _document) ? _document : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.file),
                  items: [for (final d in docs) DropdownMenuItem(value: d.id, child: Text(d.title, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _document = v)),
            const SizedBox(height: 12),
            Row(children: [
              for (final (i, (c, label)) in [(_first, l.fromPage), (_last, l.toPage)].indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                    child: TextField(
                        controller: c,
                        keyboardType: TextInputType.number,
                        maxLength: 5,
                        decoration: InputDecoration(labelText: label, hintText: l.all, counterText: ''))),
              ],
            ]),
          ] else ...[
            if (_from == _From.text) ...[
              TextField(
                  controller: _text,
                  minLines: 4,
                  maxLines: 12,
                  decoration: InputDecoration(labelText: l.myText, alignLabelWithHint: true)),
              const SizedBox(height: 12),
            ],
            SubjectLessonPicker(
                subject: _subject,
                lesson: _lesson,
                onChanged: (s, x) => setState(() {
                      _subject = s;
                      _lesson = x;
                    })),
          ],
        ]),
        SizedBox(height: context.shape.gap),
        Titled(l.options, [
          TextField(controller: _title, maxLength: 120, decoration: InputDecoration(labelText: l.titleOptional, counterText: '')),
          if (_make != _Make.studio) ...[
            const SizedBox(height: 8),
            NumberField(label: l.howMany, value: _count, min: 1, max: 40, step: 5, format: (n) => '$n', onChanged: (v) => setState(() => _count = v)),
          ],
          if (_make == _Make.questions) ...[
            Wrap(spacing: 6, children: [
              for (final k in QuestionKind.values)
                FilterChip(
                    label: Text(l.questionKind(k)),
                    selected: _kinds.contains(k),
                    onSelected: (v) => setState(() => v ? _kinds.add(k) : _kinds.remove(k))),
            ]),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.mockExam),
                subtitle: Text(l.mockHint),
                value: _mock,
                onChanged: (v) => setState(() => _mock = v)),
            if (_mock)
              NumberField(label: l.timeLimit, value: _minutes, min: 5, max: 300, onChanged: (v) => setState(() => _minutes = v)),
          ],
          if (_make != _Make.cards) ...[
            const SizedBox(height: 12),
            TextField(controller: _wish, maxLength: 500, minLines: 1, maxLines: 3, decoration: InputDecoration(labelText: l.wish, counterText: '')),
          ],
        ]),
      ]),
    );
  }
}

QuizQuestionsCompanion questionRow(String quizId, QuestionDraft q, int order, {String? lesson}) =>
    QuizQuestionsCompanion.insert(
        id: q.id ?? Repository.newId(),
        updatedAt: 0,
        quizId: quizId,
        kind: q.kind.name,
        prompt: q.prompt,
        options: Value(encodeStrings(q.options)),
        answer: q.answer,
        explanation: Value(q.explanation),
        lessonId: Value(q.lessonId ?? lesson),
        page: Value(q.page),
        sortOrder: Value(order));

class _CardsReview extends ConsumerStatefulWidget {
  const _CardsReview(this.cards, this.links);
  final List<CardDraft> cards;
  final ({String? subject, String? lesson, String? document}) links;
  @override
  ConsumerState<_CardsReview> createState() => _CardsReviewState();
}

class _CardsReviewState extends ConsumerState<_CardsReview> {
  late final _use = {for (var i = 0; i < widget.cards.length; i++) i};

  Future<void> _add() async {
    final repo = ref.read(repoProvider), k = widget.links;
    await repo.putAll(repo.db.flashcards, [
      for (final (i, c) in widget.cards.indexed)
        if (_use.contains(i))
          FlashcardsCompanion.insert(
              id: Repository.newId(),
              updatedAt: 0,
              front: c.front,
              back: c.back,
              subjectId: Value(k.subject),
              lessonId: Value(k.lesson),
              documentId: Value(k.document),
              page: Value(c.page),
              dueAt: repo.now()),
    ]);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: l.flashcards, children: [
      Muted(l.checkAiFound),
      for (final (i, c) in widget.cards.indexed)
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: MarkdownView(c.front),
            subtitle: MarkdownView(c.back, style: context.text.bodyMedium),
            value: _use.contains(i),
            onChanged: (v) => setState(() => v! ? _use.add(i) : _use.remove(i))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _use.isEmpty ? null : _add, child: Text(l.addChosen(_use.length))),
    ]);
  }
}
