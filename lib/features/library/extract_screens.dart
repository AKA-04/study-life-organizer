import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_client.dart';
import '../ai/ai_services.dart';

Future<AiSource> documentSource(WidgetRef ref, Document d, {int? from, int? to}) async {
  final pages = await ref.read(pagesProvider(d.id).future);
  final s = AiSource.pages(d.title, pages.where((p) => (from == null || p.page >= from) && (to == null || p.page <= to)));
  if (s.text.length > maxSourceChars) throw const AiException(AiError.tooLong);
  return s;
}

/// Finds the lessons in a syllabus. The user picks which ones to add.
Future<void> findLessons(BuildContext context, WidgetRef ref, Document d) async {
  final l = context.l;
  final found = await runAi(context, ref, l.aiReading,
      () async => ref.read(analysisServiceProvider).lessons(await documentSource(ref, d)));
  if (found == null || !context.mounted) return;
  await openSheet<void>(context, LessonsReview(found, subject: d.subjectId));
}

class LessonsReview extends ConsumerStatefulWidget {
  const LessonsReview(this.found, {super.key, this.subject});
  final List<LessonDraft> found;
  final String? subject;
  @override
  ConsumerState<LessonsReview> createState() => _LessonsReviewState();
}

class _LessonsReviewState extends ConsumerState<LessonsReview> {
  late final _use = {for (var i = 0; i < widget.found.length; i++) i};
  late var _subject = widget.subject;
  var _missing = false;

  Future<void> _add() async {
    if (_subject == null) return setState(() => _missing = true);
    final repo = ref.read(repoProvider);
    await repo.putAll(repo.db.lessons, [
      for (final (i, x) in widget.found.indexed)
        if (_use.contains(i))
          LessonsCompanion.insert(
              id: Repository.newId(),
              updatedAt: 0,
              subjectId: _subject!,
              title: x.title,
              chapter: Value(x.chapter),
              pageFrom: Value(x.from),
              pageTo: Value(x.to)),
    ]);
    if (mounted) {
      showMessage(context, context.l.lessonsAdded(_use.length));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: l.findLessons, children: [
      Muted(l.checkAiFound),
      const SizedBox(height: 12),
      SubjectLessonPicker(subject: _subject, lesson: null, lessons: false, onChanged: (s, _) => setState(() => _subject = s)),
      if (_missing && _subject == null)
        Text(l.pickSubjectFirst, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      for (final (i, x) in widget.found.indexed)
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(x.title),
            subtitle: Text([
              if (x.chapter.isNotEmpty) x.chapter,
              if (x.from != null) l.pages('${x.from}', '${x.to ?? x.from}'),
            ].join(' · ')),
            value: _use.contains(i),
            onChanged: (v) => setState(() => v! ? _use.add(i) : _use.remove(i))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _use.isEmpty ? null : _add, child: Text(l.addChosen(_use.length))),
    ]);
  }
}

/// Finds definitions and formulas and saves the chosen ones as notes.
Future<void> findTerms(BuildContext context, WidgetRef ref, Document d) async {
  final l = context.l;
  final found = await runAi(context, ref, l.aiReading,
      () async => ref.read(analysisServiceProvider).terms(await documentSource(ref, d)));
  if (found == null || !context.mounted) return;
  await openSheet<void>(context, _TermsReview(found, d));
}

class _TermsReview extends ConsumerStatefulWidget {
  const _TermsReview(this.found, this.d);
  final List<TermDraft> found;
  final Document d;
  @override
  ConsumerState<_TermsReview> createState() => _TermsReviewState();
}

class _TermsReviewState extends ConsumerState<_TermsReview> {
  late final _use = {for (var i = 0; i < widget.found.length; i++) i};

  Future<void> _add() async {
    final repo = ref.read(repoProvider);
    await repo.putAll(repo.db.notes, [
      for (final (i, x) in widget.found.indexed)
        if (_use.contains(i))
          NotesCompanion.insert(
              id: Repository.newId(),
              updatedAt: 0,
              kind: Value(x.formula ? 'formula' : 'definition'),
              title: x.title,
              body: Value(x.body),
              subjectId: Value(widget.d.subjectId),
              lessonId: Value(widget.d.lessonId),
              documentId: Value(widget.d.id),
              page: Value(x.page),
              createdAt: repo.now()),
    ]);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: l.findTerms, children: [
      Muted(l.checkAiFound),
      for (final (i, x) in widget.found.indexed)
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(x.title),
            subtitle: MarkdownView(x.body),
            value: _use.contains(i),
            onChanged: (v) => setState(() => v! ? _use.add(i) : _use.remove(i))),
      const SizedBox(height: 12),
      FilledButton(onPressed: _use.isEmpty ? null : _add, child: Text(l.addChosen(_use.length))),
    ]);
  }
}
