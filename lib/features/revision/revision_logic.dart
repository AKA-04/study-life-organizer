import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show Value;

import '../../core/db/database.dart';
import '../scheduling/domain/schedule_engine.dart';

// Flashcards --------------------------------------------------------------------

enum Grade { again, hard, good, easy }

/// Spaced repetition in the style of SM-2: the gap grows by the card's ease,
/// and a forgotten card starts over. "Again" returns the same day.
FlashcardsCompanion reviewCard(Flashcard c, Grade g, DateTime now) {
  if (g == Grade.again) {
    return FlashcardsCompanion(
        intervalDays: const Value(0),
        ease: Value(max(130, c.ease - 20)),
        lapses: Value(c.lapses + 1),
        dueAt: Value(now.add(const Duration(minutes: 10))));
  }
  final ease = max(130, c.ease + switch (g) { Grade.hard => -15, Grade.easy => 15, _ => 0 });
  final old = c.intervalDays;
  final good = old == 0 ? 1 : max(old + 1, old == 1 ? 3 : (old * ease / 100).round());
  final days = switch (g) {
    Grade.hard => old == 0 ? 1 : max(old + 1, (old * 1.2).round()),
    Grade.easy => old == 0 ? 4 : max(good + 1, (good * 1.3).round()),
    _ => good,
  };
  return FlashcardsCompanion(
      intervalDays: Value(min(days, 365)),
      ease: Value(ease),
      dueAt: Value(addDays(dateOnly(now), min(days, 365))));
}

// Revision passes ---------------------------------------------------------------

/// Days to wait before the next pass, by how many are done and how it went.
int nextRevisionGap(int cycle, int confidence) {
  const gaps = [1, 3, 7, 16, 35];
  final g = gaps[min(cycle, gaps.length) - 1];
  return switch (confidence) { 1 => max(1, g ~/ 2), 3 => (g * 1.5).round(), _ => g };
}

/// Spreads [passes] rounds over all [lessons] evenly across the days before
/// [examAt], finishing one round before the next begins.
/// Never plans on or after exam day, except when the exam is today.
List<({Lesson lesson, int cycle, DateTime day})> prepPlan({
  required List<Lesson> lessons,
  required DateTime now,
  required DateTime examAt,
  required int passes,
}) {
  if (lessons.isEmpty || passes < 1) return const [];
  final today = dateOnly(now);
  final days = max(1, (dateOnly(examAt).difference(today).inHours / 24).round());
  final total = passes * lessons.length;
  return [
    for (var i = 0; i < total; i++)
      (
        lesson: lessons[i % lessons.length],
        cycle: i ~/ lessons.length + 1,
        day: addDays(today, i * days ~/ total),
      ),
  ];
}

// Quizzes -------------------------------------------------------------------------

enum QuestionKind {
  choice,
  trueFalse,
  short,
  calculation,
  exam;

  static QuestionKind of(String s) => values.asNameMap()[s] ?? short;

  /// Marked by the student against the model answer.
  bool get selfMarked => this == exam;
}

List<String> optionsOf(QuizQuestion q) => _strings(q.options);
List<String> lessonIdsOf(Exam e) => _strings(e.lessonIds);

String encodeStrings(List<String> s) => jsonEncode(s);

List<String> _strings(String json) {
  try {
    return [for (final x in jsonDecode(json) as List) '$x'];
  } on Object {
    return const [];
  }
}

const _digits = '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹';

/// Makes spellings that mean the same thing equal: case, spacing, Arabic
/// letter forms and vowel marks, Arabic digits.
String normalise(String s) => s
    .toLowerCase()
    .replaceAllMapped(RegExp('[$_digits]'), (m) => '${_digits.indexOf(m[0]!) % 10}')
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll('٫', '.')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

double? _number(String s) {
  final t = normalise(s).replaceAll(',', '').replaceAll('−', '-');
  final m = RegExp(r'^[^\d.+-]*([+-]?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?)').firstMatch(t);
  return m == null ? null : double.tryParse(m[1]!);
}

/// Whether [given] is right, or null when only the student can tell: open
/// questions, and written answers that don't match word for word.
bool? markAnswer(QuestionKind kind, String answer, String given) {
  if (given.trim().isEmpty) return false;
  final same = normalise(answer).replaceAll(RegExp(r'[.،,!؟?]+$'), '') ==
      normalise(given).replaceAll(RegExp(r'[.،,!؟?]+$'), '');
  switch (kind) {
    case QuestionKind.choice || QuestionKind.trueFalse:
      return same;
    case QuestionKind.calculation:
      if (same) return true;
      final a = _number(answer), b = _number(given);
      if (a == null || b == null) return null;
      // 1% covers rounding.
      return (a - b).abs() <= max(a.abs() * .01, 1e-9);
    case QuestionKind.short:
      return same ? true : null;
    case QuestionKind.exam:
      return null;
  }
}

typedef Marked = ({String answer, bool correct});

Map<String, Marked> answersOf(QuizAttempt a) {
  try {
    return {
      for (final e in (jsonDecode(a.answers) as Map<String, dynamic>).entries)
        e.key: (answer: '${e.value['answer']}', correct: e.value['correct'] == true),
    };
  } on Object {
    return const {};
  }
}

String encodeAnswers(Map<String, Marked> m) => jsonEncode(
    {for (final e in m.entries) e.key: {'answer': e.value.answer, 'correct': e.value.correct}});

// Strength --------------------------------------------------------------------------

/// How well a lesson is known, from recorded results only. [score] is null
/// until there is something to judge by.
class LessonStrength {
  const LessonStrength(this.lesson, this.score, this.passes);
  final Lesson lesson;
  final double? score;
  final int passes;
  bool get weak => score != null && score! < .6;
}

List<LessonStrength> strengths({
  required List<Lesson> lessons,
  required List<Revision> revisions,
  required List<Flashcard> cards,
  required List<CardReview> reviews,
  required List<Quiz> quizzes,
  required List<QuizQuestion> questions,
  required List<QuizAttempt> attempts,
}) {
  final quizLesson = {for (final q in quizzes) q.id: q.lessonId};
  final questionLesson = {for (final q in questions) q.id: q.lessonId ?? quizLesson[q.quizId]};
  final cardLesson = {for (final c in cards) c.id: c.lessonId};
  final right = <String, double>{}, all = <String, int>{};
  void add(String? lesson, double v, [int weight = 1]) {
    if (lesson == null) return;
    right.update(lesson, (x) => x + v * weight, ifAbsent: () => v * weight);
    all.update(lesson, (x) => x + weight, ifAbsent: () => weight);
  }

  // Only the latest result for each question and card says what is known now.
  final latest = <String, bool>{};
  for (final a in [...attempts]..sort((a, b) => a.startedAt.compareTo(b.startedAt))) {
    answersOf(a).forEach((id, m) => latest[id] = m.correct);
  }
  latest.forEach((id, ok) => add(questionLesson[id], ok ? 1 : 0));
  final lastReview = <String, CardReview>{};
  for (final r in reviews) {
    final old = lastReview[r.cardId];
    if (old == null || r.at.isAfter(old.at)) lastReview[r.cardId] = r;
  }
  for (final r in lastReview.values) {
    add(cardLesson[r.cardId], const [0.0, .5, 1.0, 1.0][r.grade.clamp(0, 3)]);
  }
  return [
    for (final l in lessons)
      () {
        final done = revisions.where((r) => r.lessonId == l.id && r.doneAt != null).toList()
          ..sort((a, b) => a.doneAt!.compareTo(b.doneAt!));
        if (done.isNotEmpty && done.last.confidence != null) {
          add(l.id, const [.2, .6, 1.0][done.last.confidence!.clamp(1, 3) - 1], 3);
        }
        final n = all[l.id] ?? 0;
        return LessonStrength(l, n == 0 ? null : right[l.id]! / n, done.length);
      }(),
  ];
}

/// Exam readiness from 0 to 1: a third each for lessons studied, lessons
/// revised, and results. Missing results count as zero, so it never flatters.
({double total, double studied, double revised, double results}) readiness(List<LessonStrength> s) {
  if (s.isEmpty) return (total: 0, studied: 0, revised: 0, results: 0);
  double share(double Function(LessonStrength) f) => s.fold(0.0, (a, x) => a + f(x)) / s.length;
  final studied = share((x) => x.lesson.done ? 1 : 0);
  final revised = share((x) => x.passes == 0 ? 0 : x.passes == 1 ? .6 : 1);
  final results = share((x) => x.score ?? 0);
  return (total: (studied + revised + results) / 3, studied: studied, revised: revised, results: results);
}
