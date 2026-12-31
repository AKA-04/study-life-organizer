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
import '../ai/ai_services.dart' show QuestionDraft;
import '../studio/make_screen.dart' show questionRow;
import '../studio/studio_names.dart';
import 'revision_logic.dart';

final quizProvider = Provider.family<Quiz?, String>(
    (ref, id) => (ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[]).where((q) => q.id == id).firstOrNull);

String answerText(AppLocalizations l, QuestionKind k, String answer) =>
    k != QuestionKind.trueFalse ? answer : answer == 'true' ? l.trueWord : answer == 'false' ? l.falseWord : answer;

/// A quiz or mock exam: its questions, past attempts and the start button.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l, fmt = ref.watch(fmtProvider);
    final quiz = ref.watch(quizProvider(id));
    if (quiz == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    final repo = ref.read(repoProvider);
    final attempts = (ref.watch(attemptsProvider).valueOrNull ?? const <QuizAttempt>[]).where((a) => a.quizId == id).toList();
    final exams = ref.watch(examsProvider).valueOrNull ?? const <Exam>[];
    void save(QuizzesCompanion c) => repo.edit(repo.db.quizzes, id, c);
    return Scaffold(
      appBar: AppBar(title: Text(quiz.title), actions: [
        IconButton(
            tooltip: l.rename,
            onPressed: () async {
              final t = await askText(context, title: l.rename, initial: quiz.title);
              if (t != null && t.trim().isNotEmpty) save(QuizzesCompanion(title: Value(t.trim())));
            },
            icon: const Icon(Icons.edit_outlined)),
        IconButton(
            tooltip: l.delete,
            onPressed: () async {
              if (!await confirm(context, l.deleteNamed(quiz.title), l.deleteQuizBody, l.delete)) return;
              await repo.removeQuiz(id);
              if (context.mounted) context.pop();
            },
            icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => openSheet<void>(context, _QuestionSheet(quiz, null, 1 << 20)),
          icon: const Icon(Icons.add_rounded),
          label: Text(l.addQuestion)),
      body: AsyncBody(
        value: ref.watch(questionsProvider(id)),
        builder: (questions) => ListView(padding: context.page(4, 96), children: [
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l.questionCount(questions.length), style: context.text.titleMedium),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.mockExam),
                  subtitle: Text(l.mockHint),
                  value: quiz.mock,
                  onChanged: (v) => save(QuizzesCompanion(
                      mock: Value(v), timeLimitMin: Value(v ? (quiz.timeLimitMin == 0 ? 60 : quiz.timeLimitMin) : 0)))),
              if (quiz.mock)
                NumberField(
                    label: l.timeLimit,
                    value: quiz.timeLimitMin,
                    min: 5,
                    max: 300,
                    onChanged: (v) => save(QuizzesCompanion(timeLimitMin: Value(v)))),
              if (exams.isNotEmpty)
                DropdownButtonFormField<String?>(
                    initialValue: exams.any((e) => e.id == quiz.examId) ? quiz.examId : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.forExam),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.none)),
                      for (final e in exams) DropdownMenuItem(value: e.id, child: Text(e.title)),
                    ],
                    onChanged: (v) => save(QuizzesCompanion(examId: Value(v)))),
              const SizedBox(height: 14),
              FilledButton.icon(
                  onPressed: questions.isEmpty ? null : () => context.push('/quiz/$id/run'),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.start)),
            ]),
          ),
          if (attempts.isNotEmpty) ...[
            const SizedBox(height: 16),
            Muted(l.attempts),
            for (final a in attempts)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded),
                  title: Text(l.scoreOf(a.correct, a.total)),
                  subtitle: Text(fmt.dateTime(a.endedAt)),
                  onTap: () => context.push('/attempt/${a.id}')),
          ],
          const SizedBox(height: 16),
          if (questions.isEmpty)
            EmptyState(icon: Icons.quiz_outlined, title: l.noQuestions, body: l.noQuestionsBody)
          else
            Muted(l.questions),
          for (final (i, q) in questions.indexed)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: context.text.bodySmall)),
                title: Text(q.prompt, maxLines: 3, overflow: TextOverflow.ellipsis),
                subtitle: Text(l.questionKind(QuestionKind.of(q.kind))),
                onTap: () => openSheet<void>(context, _QuestionSheet(quiz, q, q.sortOrder))),
        ]),
      ),
    );
  }
}

class _QuestionSheet extends ConsumerStatefulWidget {
  const _QuestionSheet(this.quiz, this.old, this.order);
  final Quiz quiz;
  final QuizQuestion? old;
  final int order;
  @override
  ConsumerState<_QuestionSheet> createState() => _QuestionSheetState();
}

class _QuestionSheetState extends ConsumerState<_QuestionSheet> {
  late var _kind = widget.old == null ? QuestionKind.choice : QuestionKind.of(widget.old!.kind);
  late final _prompt = TextEditingController(text: widget.old?.prompt);
  late final _answer = TextEditingController(text: _kind == QuestionKind.choice ? '' : widget.old?.answer);
  late final _why = TextEditingController(text: widget.old?.explanation);
  late final _options = [
    for (final o in widget.old == null || _kind != QuestionKind.choice ? const ['', '', '', ''] : optionsOf(widget.old!))
      TextEditingController(text: o),
  ];
  late int? _right = widget.old == null || _kind != QuestionKind.choice
      ? null
      : _options.indexWhere((c) => c.text == widget.old!.answer);
  late var _truth = widget.old?.answer == 'false' ? 'false' : 'true';
  var _bad = false;

  @override
  void dispose() {
    for (final c in [_prompt, _answer, _why, ..._options]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final d = QuestionDraft(
        id: widget.old?.id,
        kind: _kind,
        prompt: _prompt.text.trim(),
        options: _kind != QuestionKind.choice
            ? const []
            : [for (final c in _options) if (c.text.trim().isNotEmpty) c.text.trim()],
        answer: switch (_kind) {
          QuestionKind.choice => _right == null || _right! < 0 ? '' : _options[_right!].text.trim(),
          QuestionKind.trueFalse => _truth,
          _ => _answer.text.trim(),
        },
        explanation: _why.text.trim(),
        lessonId: widget.old?.lessonId,
        page: widget.old?.page);
    if (!d.valid) return setState(() => _bad = true);
    final repo = ref.read(repoProvider);
    var order = widget.order;
    if (widget.old == null) {
      final all = await ref.read(questionsProvider(widget.quiz.id).future);
      order = all.isEmpty ? 0 : all.last.sortOrder + 1;
    }
    await repo.put(repo.db.quizQuestions, questionRow(widget.quiz.id, d, order, lesson: widget.quiz.lessonId));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: widget.old == null ? l.addQuestion : l.edit, children: [
      Wrap(spacing: 6, children: [
        for (final k in QuestionKind.values)
          ChoiceChip(label: Text(l.questionKind(k)), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _prompt, minLines: 2, maxLines: 8, decoration: InputDecoration(labelText: l.question, alignLabelWithHint: true)),
      const SizedBox(height: 12),
      if (_kind == QuestionKind.choice) ...[
        Muted(l.markRight),
        RadioGroup<int>(
          groupValue: _right,
          onChanged: (v) => setState(() => _right = v),
          child: Column(children: [
            for (final (i, c) in _options.indexed)
              Row(children: [
                Radio(value: i),
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: TextField(controller: c, decoration: InputDecoration(labelText: l.optionN(i + 1), isDense: true)))),
              ]),
          ]),
        ),
        if (_options.length < 6)
          TextButton(onPressed: () => setState(() => _options.add(TextEditingController())), child: Text(l.addOption)),
      ] else if (_kind == QuestionKind.trueFalse)
        SegmentedButton(
            segments: [ButtonSegment(value: 'true', label: Text(l.trueWord)), ButtonSegment(value: 'false', label: Text(l.falseWord))],
            selected: {_truth},
            onSelectionChanged: (s) => setState(() => _truth = s.first))
      else
        TextField(controller: _answer, minLines: 1, maxLines: 8, decoration: InputDecoration(labelText: l.rightAnswer)),
      const SizedBox(height: 12),
      TextField(controller: _why, minLines: 1, maxLines: 6, decoration: InputDecoration(labelText: l.explanation)),
      if (_bad)
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_kind == QuestionKind.choice ? l.badChoice : l.badQuestion, style: TextStyle(color: context.colors.error))),
      const SizedBox(height: 16),
      Row(children: [
        if (widget.old != null) ...[
          OutlinedButton(
              onPressed: () async {
                final repo = ref.read(repoProvider);
                await repo.remove(repo.db.quizQuestions, widget.old!.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(l.delete)),
          const SizedBox(width: 12),
        ],
        Expanded(child: FilledButton(onPressed: _save, child: Text(l.save))),
      ]),
    ]);
  }
}
