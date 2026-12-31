import 'dart:async';

import 'package:drift/drift.dart' hide Column;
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
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../scheduling/domain/schedule_engine.dart';
import '../scheduling/schedule_service.dart';
import '../scheduling/ui/review_sheet.dart';
import '../studio/studio_names.dart';
import 'cards_screen.dart' show dueCards;
import 'revision_logic.dart';

/// How well each lesson is known, from recorded results.
final strengthProvider = Provider<List<LessonStrength>>((ref) => strengths(
    lessons: ref.watch(lessonsProvider).valueOrNull ?? const [],
    revisions: ref.watch(revisionsProvider).valueOrNull ?? const [],
    cards: ref.watch(flashcardsProvider).valueOrNull ?? const [],
    reviews: ref.watch(cardReviewsProvider).valueOrNull ?? const [],
    quizzes: ref.watch(quizzesProvider).valueOrNull ?? const [],
    questions: ref.watch(allQuestionsProvider).valueOrNull ?? const [],
    attempts: ref.watch(attemptsProvider).valueOrNull ?? const []));

List<LessonStrength> examLessons(Exam e, List<LessonStrength> all) {
  final ids = lessonIdsOf(e).toSet();
  return [
    for (final s in all)
      if (ids.isEmpty ? e.subjectId != null && s.lesson.subjectId == e.subjectId : ids.contains(s.lesson.id)) s,
  ];
}

int daysUntil(DateTime at, DateTime now) => (dateOnly(at).difference(dateOnly(now)).inHours / 24).round();

String countdown(AppLocalizations l, DateTime at, DateTime now) =>
    switch (daysUntil(at, now)) { < 0 => l.past, 0 => l.today, final d => l.inDays(d) };

/// Asks how it went, records it, and plans the next pass unless the revision
/// belongs to an exam plan that already has its own passes.
Future<void> finishRevision(BuildContext context, WidgetRef ref, Revision r) async {
  final l = context.l;
  final how = await openSheet<int>(
      context,
      SheetBody(title: l.howWell, children: [
        for (final (v, label) in [(1, l.confWeak), (2, l.confFair), (3, l.confStrong)])
          ListTile(title: Text(label), onTap: () => Navigator.pop(context, v)),
      ]));
  if (how == null) return;
  final repo = ref.read(repoProvider), now = repo.now();
  await repo.db.transaction(() async {
    await repo.edit(repo.db.revisions, r.id, RevisionsCompanion(doneAt: Value(now), confidence: Value(how)));
    if (r.examId == null) {
      await repo.put(
          repo.db.revisions,
          RevisionsCompanion.insert(
              id: Repository.newId(),
              updatedAt: 0,
              title: r.title,
              subjectId: Value(r.subjectId),
              lessonId: Value(r.lessonId),
              cycle: Value(r.cycle + 1),
              pageFrom: Value(r.pageFrom),
              pageTo: Value(r.pageTo),
              dueAt: addDays(dateOnly(now), nextRevisionGap(r.cycle, how))));
    }
  });
}

class RevisionTile extends ConsumerWidget {
  const RevisionTile(this.r, {super.key});
  final Revision r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l, now = ref.watch(clockProvider)();
    final late = r.doneAt == null && dateOnly(r.dueAt).isBefore(dateOnly(now));
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
          value: r.doneAt != null,
          semanticLabel: r.title,
          onChanged: r.doneAt != null ? null : (_) => finishRevision(context, ref, r)),
      title: Text(r.title),
      subtitle: Text([
        ref.watch(fmtProvider).day(r.doneAt ?? r.dueAt),
        l.passN(r.cycle),
        if (r.pageFrom != null) l.pages('${r.pageFrom}', '${r.pageTo ?? r.pageFrom}'),
      ].join(' · '), style: late ? TextStyle(color: context.colors.error) : null),
      trailing: r.doneAt != null
          ? null
          : IconButton(
              tooltip: l.planLesson,
              onPressed: () => context.push(Uri(path: '/task/new', queryParameters: {
                    'title': r.title,
                    'subject': ?r.subjectId,
                    'lesson': ?r.lessonId,
                    'category': TaskCategory.revision.name,
                  }).toString()),
              icon: const Icon(Icons.add_task_rounded)),
      onTap: () => openSheet<void>(context, RevisionSheet(old: r)),
    );
  }
}

class RevisionScreen extends ConsumerWidget {
  const RevisionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l, now = ref.watch(clockProvider)();
    final cards = ref.watch(flashcardsProvider).valueOrNull ?? const <Flashcard>[];
    final due = dueCards(cards, now).length;
    final open = (ref.watch(revisionsProvider).valueOrNull ?? const <Revision>[]).where((r) => r.doneAt == null).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final soon = addDays(dateOnly(now), 7);
    final exams = (ref.watch(examsProvider).valueOrNull ?? const <Exam>[]);
    final coming = exams.where((e) => !dateOnly(e.at).isBefore(dateOnly(now))).toList()..sort((a, b) => a.at.compareTo(b.at));
    final past = exams.where((e) => dateOnly(e.at).isBefore(dateOnly(now)));
    final all = ref.watch(strengthProvider);
    final weak = all.where((s) => s.weak).toList()..sort((a, b) => a.score!.compareTo(b.score!));
    final quizzes = ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[];
    final gap = SizedBox(height: context.shape.gap);
    Widget add(String tip, VoidCallback f) => IconButton(tooltip: tip, onPressed: f, icon: const Icon(Icons.add_rounded));
    return Scaffold(
      appBar: AppBar(title: Text(l.revisionCenter)),
      body: ListView(padding: context.page(4, 24), children: [
        Titled(l.flashcards, [
          Row(children: [
            Expanded(child: Muted(cards.isEmpty ? l.noCards : due == 0 ? l.nothingDue : l.cardsDue(due))),
            if (due > 0)
              FilledButton(onPressed: () => context.push('/cards/review'), child: Text(l.reviewCards)),
          ]),
        ], onTap: () => context.push('/cards'), trailing: add(l.addCard, () => context.push('/cards?new=1'))),
        gap,
        Titled(l.exams, [
          if (coming.isEmpty) Muted(l.noExams),
          for (final e in coming)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircularProgressIndicator(
                    value: readiness(examLessons(e, all)).total,
                    semanticsLabel: l.readiness,
                    backgroundColor: context.colors.surfaceContainerHighest),
                title: Text(e.title),
                subtitle: Text('${ref.watch(fmtProvider).dateTime(e.at)} · ${countdown(l, e.at, now)}'),
                onTap: () => context.push('/exam/${e.id}')),
          if (past.isNotEmpty)
            ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                title: Text(l.pastExams),
                children: [
                  for (final e in past)
                    ListTile(
                        title: Text(e.title),
                        subtitle: Text(ref.watch(fmtProvider).day(e.at)),
                        onTap: () => context.push('/exam/${e.id}')),
                ]),
        ], trailing: add(l.addExam, () => editExam(context))),
        gap,
        Titled(l.revisions, [
          if (open.isEmpty) Muted(l.noRevisions),
          for (final r in open.where((r) => r.dueAt.isBefore(soon)).take(20)) RevisionTile(r),
          if (open.any((r) => !r.dueAt.isBefore(soon)))
            ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                title: Text(l.later),
                children: [for (final r in open.where((r) => !r.dueAt.isBefore(soon)).take(60)) RevisionTile(r)]),
        ], trailing: add(l.addRevision, () => openSheet<void>(context, const RevisionSheet()))),
        gap,
        Titled(l.weakTopics, [
          if (weak.isEmpty) Muted(l.noWeak),
          for (final s in weak.take(10))
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.lesson.title),
                subtitle: LinearProgressIndicator(
                    value: s.score, minHeight: 6, borderRadius: BorderRadius.circular(3), color: context.colors.error),
                trailing: TextButton(
                    onPressed: () => context.push('/make?lesson=${s.lesson.id}&subject=${s.lesson.subjectId}&questions=1'),
                    child: Text(l.practice))),
        ]),
        gap,
        Titled(l.quizzes, [
          if (quizzes.isEmpty) Muted(l.noQuizzes),
          for (final q in quizzes) QuizTile(q),
        ], trailing: add(l.create, () => context.push('/make?questions=1'))),
      ]),
    );
  }
}

class RevisionSheet extends ConsumerStatefulWidget {
  const RevisionSheet({super.key, this.old, this.subject, this.lesson});
  final Revision? old;
  final String? subject, lesson;
  @override
  ConsumerState<RevisionSheet> createState() => _RevisionSheetState();
}

class _RevisionSheetState extends ConsumerState<RevisionSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _from = TextEditingController(text: widget.old?.pageFrom?.toString());
  late final _to = TextEditingController(text: widget.old?.pageTo?.toString());
  late var _subject = widget.old?.subjectId ?? widget.subject;
  late var _lesson = widget.old?.lessonId ?? widget.lesson;
  late var _due = widget.old?.dueAt ?? addDays(dateOnly(ref.read(clockProvider)()), 1);
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _from, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  Lesson? get _row => (ref.read(lessonsProvider).valueOrNull ?? const <Lesson>[]).where((x) => x.id == _lesson).firstOrNull;

  Future<void> _save() async {
    final l = context.l, title = _title.text.trim().isEmpty ? _row?.title ?? '' : _title.text.trim();
    final from = int.tryParse(_from.text), to = int.tryParse(_to.text);
    if (title.isEmpty) return setState(() => _error = l.titleNeeded);
    if ((to != null && from == null) || (from != null && to != null && to < from)) return setState(() => _error = l.badPages);
    final repo = ref.read(repoProvider);
    await repo.put(
        repo.db.revisions,
        RevisionsCompanion.insert(
            id: widget.old?.id ?? Repository.newId(),
            updatedAt: 0,
            title: title,
            subjectId: Value(_subject),
            lessonId: Value(_lesson),
            cycle: Value(widget.old?.cycle ?? 1),
            examId: Value(widget.old?.examId),
            pageFrom: Value(from),
            pageTo: Value(to),
            dueAt: _due));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: widget.old == null ? l.addRevision : l.edit, children: [
      SubjectLessonPicker(
          subject: _subject,
          lesson: _lesson,
          onChanged: (s, x) => setState(() {
                _subject = s;
                _lesson = x;
                final row = _row;
                if (row != null) {
                  _title.text = row.title;
                  _from.text = '${row.pageFrom ?? ''}';
                  _to.text = '${row.pageTo ?? ''}';
                }
              })),
      TextField(controller: _title, maxLength: 200, decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _error)),
      const SizedBox(height: 12),
      Row(children: [
        for (final (i, (c, label)) in [(_from, l.fromPage), (_to, l.toPage)].indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
              child: TextField(
                  controller: c,
                  maxLength: 5,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: label, counterText: ''))),
        ],
      ]),
      ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.dueDay),
          subtitle: Text(ref.watch(fmtProvider).fullDay(_due)),
          trailing: const Icon(Icons.calendar_today_rounded),
          onTap: () async {
            final d = await pickDate(context, _due);
            if (d != null) setState(() => _due = d);
          }),
      if (widget.old == null) Muted(l.revisionHint),
      const SizedBox(height: 12),
      Row(children: [
        if (widget.old != null) ...[
          OutlinedButton(
              onPressed: () async {
                final repo = ref.read(repoProvider);
                await repo.remove(repo.db.revisions, widget.old!.id);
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

// Exams ----------------------------------------------------------------------------------

Future<void> editExam(BuildContext context, [Exam? e]) => openSheet<void>(context, _ExamSheet(e));

class _ExamSheet extends ConsumerStatefulWidget {
  const _ExamSheet(this.old);
  final Exam? old;
  @override
  ConsumerState<_ExamSheet> createState() => _ExamSheetState();
}

class _ExamSheetState extends ConsumerState<_ExamSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _place = TextEditingController(text: widget.old?.place);
  late final _notes = TextEditingController(text: widget.old?.notes);
  late var _subject = widget.old?.subjectId;
  late DateTime _at = widget.old?.at ?? atMinute(addDays(dateOnly(ref.read(clockProvider)()), 14), 9 * 60);
  late final _lessons = widget.old == null ? <String>{} : lessonIdsOf(widget.old!).toSet();
  var _missing = false;

  @override
  void dispose() {
    for (final c in [_title, _place, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return setState(() => _missing = true);
    final repo = ref.read(repoProvider);
    await repo.put(
        repo.db.exams,
        ExamsCompanion.insert(
            id: widget.old?.id ?? Repository.newId(),
            updatedAt: 0,
            title: _title.text.trim(),
            subjectId: Value(_subject),
            at: _at,
            place: Value(_place.text.trim()),
            notes: Value(_notes.text.trim()),
            lessonIds: Value(encodeStrings(_lessons.toList()))));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, fmt = ref.watch(fmtProvider);
    final own = (ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[]).where((x) => x.subjectId == _subject);
    return SheetBody(title: widget.old == null ? l.addExam : l.edit, children: [
      TextField(
          controller: _title,
          maxLength: 200,
          decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _missing ? l.titleNeeded : null)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: OutlinedButton(
                onPressed: () async {
                  final d = await pickDate(context, _at);
                  if (d != null) setState(() => _at = atMinute(d, _at.hour * 60 + _at.minute));
                },
                child: Text(fmt.day(_at)))),
        const SizedBox(width: 12),
        Expanded(
            child: OutlinedButton(
                onPressed: () async {
                  final m = await pickMinute(context, _at.hour * 60 + _at.minute, fmt.h24);
                  if (m != null) setState(() => _at = atMinute(dateOnly(_at), m));
                },
                child: Text(fmt.time(_at)))),
      ]),
      const SizedBox(height: 12),
      SubjectLessonPicker(
          subject: _subject,
          lesson: null,
          lessons: false,
          onChanged: (s, _) => setState(() {
                _subject = s;
                _lessons.clear();
              })),
      if (own.isNotEmpty)
        ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: Text(l.examLessons),
            subtitle: Text(_lessons.isEmpty ? l.allLessons : l.lessonCount(_lessons.length)),
            children: [
              for (final x in own)
                CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(x.title),
                    value: _lessons.contains(x.id),
                    onChanged: (v) => setState(() => v! ? _lessons.add(x.id) : _lessons.remove(x.id))),
            ]),
      TextField(controller: _place, maxLength: 200, decoration: InputDecoration(labelText: l.place, counterText: '')),
      const SizedBox(height: 12),
      TextField(controller: _notes, minLines: 1, maxLines: 5, decoration: InputDecoration(labelText: l.notes)),
      const SizedBox(height: 16),
      FilledButton(onPressed: _save, child: Text(l.save)),
    ]);
  }
}

class ExamScreen extends ConsumerWidget {
  const ExamScreen({super.key, required this.id});
  final String id;

  Future<void> _plan(BuildContext context, WidgetRef ref, Exam e, List<LessonStrength> own) async {
    final l = context.l;
    var passes = 2, minutes = 45, schedule = true;
    final ok = await openSheet<bool>(
        context,
        StatefulBuilder(
            builder: (context, set) => SheetBody(title: l.prepPlan, children: [
                  Muted(l.prepPlanBody),
                  NumberField(label: l.passes, value: passes, min: 1, max: 5, step: 1, format: (n) => '$n', onChanged: (v) => set(() => passes = v)),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.putInSchedule),
                      value: schedule,
                      onChanged: (v) => set(() => schedule = v)),
                  if (schedule) NumberField(label: l.sessionLength, value: minutes, min: 10, max: 240, onChanged: (v) => set(() => minutes = v)),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.makePlan)),
                ])));
    if (ok != true || !context.mounted) return;
    final repo = ref.read(repoProvider), now = repo.now();
    final plan = prepPlan(lessons: [for (final s in own) s.lesson], now: now, examAt: e.at, passes: passes);
    final taskIds = <String>{};
    await repo.db.transaction(() async {
      // A new plan replaces what is still open from the old one.
      await repo.removeWhere(repo.db.revisions, (t) => t.examId.equals(e.id) & t.doneAt.isNull());
      for (final p in plan) {
        final title = l.reviseTitle(p.lesson.title);
        await repo.put(
            repo.db.revisions,
            RevisionsCompanion.insert(
                id: Repository.newId(),
                updatedAt: 0,
                title: p.lesson.title,
                subjectId: Value(p.lesson.subjectId),
                lessonId: Value(p.lesson.id),
                examId: Value(e.id),
                cycle: Value(p.cycle),
                pageFrom: Value(p.lesson.pageFrom),
                pageTo: Value(p.lesson.pageTo),
                dueAt: p.day));
        if (schedule) {
          final id = Repository.newId();
          taskIds.add(id);
          await repo.saveTask(TasksCompanion(
              id: Value(id),
              title: Value(title),
              category: Value(TaskCategory.revision.name),
              subjectId: Value(p.lesson.subjectId),
              lessonId: Value(p.lesson.id),
              durationMin: Value(minutes),
              // Due by the end of its day, but never after the exam starts.
              deadline: Value(() {
                final end = atMinute(p.day, 23 * 60 + 59);
                return end.isAfter(e.at) ? e.at : end;
              }())));
        }
      }
    });
    if (!schedule || !context.mounted) return;
    // The new tasks reach the providers a moment later.
    while (!taskIds.every(ref.read(tasksProvider).map((t) => t.id).toSet().contains)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (!context.mounted) return;
    }
    await reviewProposal(
        context,
        ref,
        ref.read(scheduleServiceProvider).propose(
            ids: taskIds, from: now, lastDay: dateOnly(e.at), order: PlanOrder.deadline));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l, fmt = ref.watch(fmtProvider), now = ref.watch(clockProvider)();
    final e = (ref.watch(examsProvider).valueOrNull ?? const <Exam>[]).where((e) => e.id == id).firstOrNull;
    if (e == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    final own = examLessons(e, ref.watch(strengthProvider));
    final r = readiness(own);
    final revisions = (ref.watch(revisionsProvider).valueOrNull ?? const <Revision>[]).where((x) => x.examId == id).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final quizzes = (ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[]).where((q) => q.examId == id);
    final gap = SizedBox(height: context.shape.gap);
    Widget bar(String label, double v) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(label)), Text('${(v * 100).round()}%')]),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: v, minHeight: 8, borderRadius: BorderRadius.circular(4)),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: Text(e.title), actions: [
        IconButton(tooltip: l.edit, onPressed: () => editExam(context, e), icon: const Icon(Icons.edit_outlined)),
        IconButton(
            tooltip: l.delete,
            onPressed: () async {
              if (!await confirm(context, l.deleteNamed(e.title), l.deleteExamBody, l.delete)) return;
              await ref.read(repoProvider).removeExam(id);
              if (context.mounted) context.pop();
            },
            icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      body: ListView(padding: context.page(4, 24), children: [
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(countdown(l, e.at, now), style: context.text.headlineSmall),
            Text(fmt.dateTime(e.at)),
            if (e.place.isNotEmpty) Text(e.place),
            if (e.notes.isNotEmpty) ...[const SizedBox(height: 8), Text(e.notes)],
          ]),
        ),
        gap,
        Titled(l.readiness, [
          if (own.isEmpty)
            Muted(l.examNoLessons)
          else ...[
            bar(l.readiness, r.total),
            bar(l.studiedShare, r.studied),
            bar(l.revisedShare, r.revised),
            bar(l.resultsShare, r.results),
            Muted(l.readinessHint),
          ],
        ]),
        gap,
        Titled(l.prepPlan, [
          if (own.isNotEmpty && e.at.isAfter(now))
            FilledButton.tonal(
                onPressed: () async {
                  if (revisions.any((r) => r.doneAt == null) &&
                      !await confirm(context, l.prepPlan, l.replacePlan, l.continue_)) {
                    return;
                  }
                  if (context.mounted) unawaited(_plan(context, ref, e, own));
                },
                child: Text(revisions.isEmpty ? l.makePlan : l.newPlan)),
          if (revisions.isEmpty) Muted(l.noRevisions),
          for (final x in revisions) RevisionTile(x),
        ]),
        gap,
        Titled(l.practice, [
          for (final q in quizzes) QuizTile(q),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                  onPressed: () => context.push(Uri(path: '/make', queryParameters: {'questions': '1', 'subject': ?e.subjectId}).toString()),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.makeQuestions))),
        ]),
        if (own.isNotEmpty) ...[
          gap,
          Titled(l.lessons, [
            for (final s in own)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(s.lesson.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
                  title: Text(s.lesson.title),
                  subtitle: Text([
                    l.passCount(s.passes),
                    if (s.score != null) '${(s.score! * 100).round()}%',
                    if (s.weak) l.weak,
                  ].join(' · '))),
          ]),
        ],
      ]),
    );
  }
}
