import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_services.dart';
import 'quiz_screen.dart';
import 'revision_logic.dart';

/// Practice shows the answer after every question. A mock exam keeps the
/// clock running and shows answers only at the end.
class QuizRunScreen extends ConsumerStatefulWidget {
  const QuizRunScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<QuizRunScreen> createState() => _QuizRunScreenState();
}

class _QuizRunScreenState extends ConsumerState<QuizRunScreen> {
  late final DateTime _started = ref.read(clockProvider)();
  final _given = <String, String>{};
  final _marks = <String, bool?>{};
  final _text = TextEditingController();
  Timer? _tick;
  DateTime? _end;
  List<QuizQuestion>? _all;
  var _i = 0, _checked = false, _marking = false, _saving = false;

  @override
  void initState() {
    super.initState();
    // Kept for the whole run, so an edit elsewhere can't shift the questions.
    ref.read(questionsProvider(widget.id).future).then((q) {
      if (!mounted) return;
      final quiz = ref.read(quizProvider(widget.id));
      setState(() {
        _all = q;
        if (quiz != null && quiz.mock && quiz.timeLimitMin > 0) {
          _end = _started.add(Duration(minutes: quiz.timeLimitMin));
          _tick = Timer.periodic(const Duration(seconds: 1), (_) => _clock());
        }
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _clock() {
    if (!mounted) return;
    if (!_marking && !ref.read(clockProvider)().isBefore(_end!)) {
      showMessage(context, context.l.timeUp);
      _keep();
      _toMarking();
    } else {
      setState(() {});
    }
  }

  bool get _mock => ref.read(quizProvider(widget.id))?.mock ?? false;
  QuizQuestion get _q => _all![_i];
  QuestionKind get _kind => QuestionKind.of(_q.kind);

  void _keep() {
    if (_kind != QuestionKind.choice && _kind != QuestionKind.trueFalse) _given[_q.id] = _text.text.trim();
  }

  void _go(int i) {
    _keep();
    setState(() {
      _i = i;
      _checked = false;
      _text.text = _given[_q.id] ?? '';
    });
  }

  void _check() {
    _keep();
    setState(() {
      _marks[_q.id] = markAnswer(_kind, _q.answer, _given[_q.id] ?? '');
      _checked = true;
    });
  }

  /// Marks a finished mock exam. Open answers wait for the student.
  void _toMarking() {
    _tick?.cancel();
    for (final q in _all!) {
      _marks[q.id] = markAnswer(QuestionKind.of(q.kind), q.answer, _given[q.id] ?? '');
    }
    setState(() => _marking = true);
    if (!_marks.values.contains(null)) _save();
  }

  Future<void> _save() async {
    if (_saving) return;
    _saving = true;
    final repo = ref.read(repoProvider), id = Repository.newId();
    await repo.put(
        repo.db.quizAttempts,
        QuizAttemptsCompanion.insert(
            id: id,
            updatedAt: 0,
            quizId: widget.id,
            startedAt: _started,
            endedAt: repo.now(),
            correct: _marks.values.where((v) => v == true).length,
            total: _all!.length,
            answers: encodeAnswers({
              for (final q in _all!) q.id: (answer: _given[q.id] ?? '', correct: _marks[q.id] == true),
            })));
    if (mounted) context.pushReplacement('/attempt/$id');
  }

  Widget _selfMark(QuizQuestion q) {
    final l = context.l;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      Muted(l.wereYouRight),
      const SizedBox(height: 6),
      Wrap(spacing: 8, children: [
        for (final (v, label) in [(true, l.iWasRight), (false, l.iWasWrong)])
          ChoiceChip(label: Text(label), selected: _marks[q.id] == v, onSelected: (_) => setState(() => _marks[q.id] = v)),
      ]),
    ]);
  }

  Widget _answerField() {
    final l = context.l, c = context.colors;
    if (_kind != QuestionKind.choice && _kind != QuestionKind.trueFalse) {
      return TextField(
          controller: _text,
          readOnly: _checked,
          minLines: _kind == QuestionKind.exam ? 5 : 1,
          maxLines: 12,
          decoration: InputDecoration(labelText: l.yourAnswer, alignLabelWithHint: true));
    }
    final options = _kind == QuestionKind.trueFalse ? const ['true', 'false'] : optionsOf(_q);
    return Column(children: [
      for (final o in options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            selected: _given[_q.id] == o,
            child: SoftCard(
              color: _checked && o == _q.answer
                  ? c.primaryContainer
                  : _checked && o == _given[_q.id]
                      ? c.errorContainer
                      : _given[_q.id] == o ? c.secondaryContainer : null,
              onTap: _checked ? null : () => setState(() => _given[_q.id] = o),
              child: Row(children: [
                Icon(
                    _checked && o == _q.answer
                        ? Icons.check_circle_rounded
                        : _checked && o == _given[_q.id]
                            ? Icons.cancel_rounded
                            : _given[_q.id] == o ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    size: 22),
                const SizedBox(width: 12),
                Expanded(child: MarkdownView(answerText(l, _kind, o))),
              ]),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, all = _all;
    final title = ref.watch(quizProvider(widget.id))?.title ?? '';
    if (all == null || all.isEmpty) {
      return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: all == null
              ? const Center(child: CircularProgressIndicator())
              : EmptyState(icon: Icons.quiz_outlined, title: l.noQuestions));
    }
    final left = _end?.difference(ref.read(clockProvider)());
    if (_marking) {
      final open = [for (final q in all) if (markAnswer(QuestionKind.of(q.kind), q.answer, _given[q.id] ?? '') == null) q];
      return UnsavedGuard(
        dirty: true,
        child: Scaffold(
          appBar: AppBar(title: Text(l.markOpen)),
          bottomNavigationBar: BottomAction(
              child: FilledButton(
                  onPressed: _marks.values.contains(null) ? null : _save, child: Text(l.seeResult))),
          body: ListView(padding: context.page(16, 16), children: [
            for (final q in open)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SoftCard(child: _Solution(q: q, given: _given[q.id] ?? '', extra: _selfMark(q)))),
          ]),
        ),
      );
    }
    final last = _i == all.length - 1;
    return UnsavedGuard(
      dirty: _given.isNotEmpty,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${_i + 1} / ${all.length}', textDirection: TextDirection.ltr),
          actions: [
            if (left != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: Text(
                    '${left.isNegative ? 0 : left.inMinutes}:${left.isNegative ? '00' : (left.inSeconds % 60).toString().padLeft(2, '0')}',
                    textDirection: TextDirection.ltr,
                    style: context.text.titleMedium
                        ?.copyWith(color: left.inMinutes < 5 ? context.colors.error : null)),
              ),
          ],
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4), child: LinearProgressIndicator(value: (_i + 1) / all.length)),
        ),
        bottomNavigationBar: BottomAction(
          child: Row(children: [
            if (_mock && _i > 0) ...[
              Expanded(child: OutlinedButton(onPressed: () => _go(_i - 1), child: Text(l.back))),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: _mock
                  ? FilledButton(
                      onPressed: () async {
                        if (!last) return _go(_i + 1);
                        _keep();
                        final empty = all.where((q) => (_given[q.id] ?? '').isEmpty).length;
                        if (empty > 0 && !await confirm(context, l.finishExam, l.unanswered(empty), l.finish)) return;
                        if (mounted && !_marking) _toMarking();
                      },
                      child: Text(last ? l.finish : l.next))
                  : _checked
                      ? FilledButton(
                          onPressed: _marks[_q.id] == null ? null : last ? _save : () => _go(_i + 1),
                          child: Text(last ? l.seeResult : l.next))
                      : FilledButton(onPressed: _check, child: Text(l.checkAnswer)),
            ),
          ]),
        ),
        body: ListView(padding: context.page(16, 16), children: [
          MarkdownView(_q.prompt, style: context.text.titleMedium),
          const SizedBox(height: 16),
          _answerField(),
          if (_checked) ...[
            const SizedBox(height: 12),
            SoftCard(
                child: _Solution(
                    q: _q,
                    given: '',
                    brief: true,
                    right: _marks[_q.id],
                    extra: markAnswer(_kind, _q.answer, _given[_q.id] ?? '') == null ? _selfMark(_q) : null)),
          ],
        ]),
      ),
    );
  }
}

class _Solution extends StatelessWidget {
  const _Solution({required this.q, required this.given, this.right, this.brief = false, this.extra});
  final QuizQuestion q;
  final String given;
  final bool? right;
  final bool brief;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final l = context.l, kind = QuestionKind.of(q.kind);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (!brief) ...[
        MarkdownView(q.prompt, style: context.text.titleSmall),
        const SizedBox(height: 10),
        Muted(l.yourAnswer),
        Text(given.isEmpty ? l.noAnswer : answerText(l, kind, given)),
        const SizedBox(height: 8),
      ],
      if (right != null)
        Row(children: [
          Icon(right! ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: right! ? context.colors.primary : context.colors.error),
          const SizedBox(width: 8),
          Text(right! ? l.correct : l.incorrect, style: context.text.titleSmall),
        ]),
      const SizedBox(height: 6),
      Muted(l.rightAnswer),
      MarkdownView(answerText(l, kind, q.answer)),
      if (q.explanation.isNotEmpty) ...[
        const SizedBox(height: 8),
        Muted(l.explanation),
        MarkdownView(q.explanation),
      ],
      ?extra,
    ]);
  }
}

/// The result of one attempt, question by question.
class AttemptScreen extends ConsumerStatefulWidget {
  const AttemptScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<AttemptScreen> createState() => _AttemptScreenState();
}

class _AttemptScreenState extends ConsumerState<AttemptScreen> {
  String? _why;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = (ref.watch(attemptsProvider).valueOrNull ?? const <QuizAttempt>[]).where((a) => a.id == widget.id).firstOrNull;
    if (a == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    final answers = answersOf(a);
    final share = a.total == 0 ? 0.0 : a.correct / a.total;
    return Scaffold(
      appBar: AppBar(title: Text(l.result)),
      body: AsyncBody(
        value: ref.watch(questionsProvider(a.quizId)),
        builder: (questions) {
          final wrong = [
            for (final q in questions)
              if (answers[q.id]?.correct == false) (question: q, given: answers[q.id]!.answer),
          ];
          return ListView(padding: context.page(4, 24), children: [
            SoftCard(
              child: Column(children: [
                Text('${(share * 100).round()}%', style: context.text.displaySmall),
                Text(l.scoreOf(a.correct, a.total)),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: share, minHeight: 10, borderRadius: BorderRadius.circular(5)),
                const SizedBox(height: 14),
                if (wrong.isNotEmpty)
                  FilledButton.tonalIcon(
                      onPressed: () async {
                        final r = await runAi(context, ref, l.aiThinking,
                            () => ref.read(revisionServiceProvider).explainMistakes(wrong));
                        if (r != null && mounted) setState(() => _why = r);
                      },
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(l.explainMistakes)),
              ]),
            ),
            if (_why != null) ...[
              const SizedBox(height: 12),
              SoftCard(child: SelectionArea(child: MarkdownView(_why!))),
            ],
            const SizedBox(height: 12),
            for (final q in questions)
              if (answers[q.id] case final m?)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SoftCard(child: _Solution(q: q, given: m.answer, right: m.correct))),
          ]);
        },
      ),
    );
  }
}
