import 'package:drift/drift.dart' show Value;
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
import 'revision_logic.dart';

typedef CardFilter = ({String? subject, String? lesson, String? document});

bool _fits(Flashcard c, CardFilter f) =>
    (f.subject == null || c.subjectId == f.subject) &&
    (f.lesson == null || c.lessonId == f.lesson) &&
    (f.document == null || c.documentId == f.document);

List<Flashcard> dueCards(Iterable<Flashcard> cards, DateTime now) =>
    cards.where((c) => !c.dueAt.isAfter(now)).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt));

/// The deck: all cards, or those of one subject, lesson or file.
class CardsScreen extends ConsumerStatefulWidget {
  const CardsScreen({super.key, required this.filter, this.open, this.add = false});
  final CardFilter filter;
  final String? open;
  final bool add;
  @override
  ConsumerState<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends ConsumerState<CardsScreen> {
  late var _subject = widget.filter.subject;

  CardFilter get _filter => (subject: _subject, lesson: widget.filter.lesson, document: widget.filter.document);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = (ref.read(flashcardsProvider).valueOrNull ?? const <Flashcard>[]).where((c) => c.id == widget.open).firstOrNull;
      if (mounted && (widget.add || c != null)) _edit(c);
    });
  }

  void _edit([Flashcard? c]) => openSheet<void>(context, _CardSheet(c, _filter));

  void _review(List<Flashcard> cards) => context.push('/cards/review', extra: [for (final c in cards) c.id]);

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[];
    return Scaffold(
      appBar: AppBar(title: Text(l.flashcards)),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null, onPressed: _edit, icon: const Icon(Icons.add_rounded), label: Text(l.addCard)),
      body: AsyncBody(
        value: ref.watch(flashcardsProvider),
        builder: (all) {
          final cards = all.where((c) => _fits(c, _filter)).toList();
          final due = dueCards(cards, ref.read(clockProvider)());
          return ListView(padding: context.page(4, 96), children: [
            if (subjects.isNotEmpty && widget.filter.document == null && widget.filter.lesson == null)
              Wrap(spacing: 6, children: [
                ChoiceChip(label: Text(l.all), selected: _subject == null, onSelected: (_) => setState(() => _subject = null)),
                for (final s in subjects)
                  ChoiceChip(
                      label: Text(s.name), selected: _subject == s.id, onSelected: (_) => setState(() => _subject = s.id)),
              ]),
            const SizedBox(height: 8),
            if (cards.isEmpty)
              EmptyState(
                  icon: Icons.style_outlined,
                  title: l.noCards,
                  body: l.noCardsBody,
                  action: OutlinedButton(onPressed: () => context.push('/make'), child: Text(l.makeMaterial)))
            else
              Row(children: [
                Expanded(
                    child: FilledButton(
                        onPressed: due.isEmpty ? null : () => _review(due), child: Text(l.reviewDue(due.length)))),
                const SizedBox(width: 12),
                Expanded(child: OutlinedButton(onPressed: () => _review(cards..shuffle()), child: Text(l.reviewAll))),
              ]),
            for (final c in cards)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.front, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(c.back, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Text(!c.dueAt.isAfter(ref.read(clockProvider)()) ? l.dueNow : ref.watch(fmtProvider).day(c.dueAt),
                      style: context.text.bodySmall),
                  onTap: () => _edit(c)),
          ]);
        },
      ),
    );
  }
}

class _CardSheet extends ConsumerStatefulWidget {
  const _CardSheet(this.old, this.at);
  final Flashcard? old;
  final CardFilter at;
  @override
  ConsumerState<_CardSheet> createState() => _CardSheetState();
}

class _CardSheetState extends ConsumerState<_CardSheet> {
  late final _front = TextEditingController(text: widget.old?.front);
  late final _back = TextEditingController(text: widget.old?.back);
  late var _subject = widget.old?.subjectId ?? widget.at.subject;
  late var _lesson = widget.old?.lessonId ?? widget.at.lesson;
  var _missing = false;

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  Future<void> _save({required bool more}) async {
    if (_front.text.trim().isEmpty || _back.text.trim().isEmpty) return setState(() => _missing = true);
    final repo = ref.read(repoProvider), old = widget.old;
    final words = FlashcardsCompanion(
        front: Value(_front.text.trim()),
        back: Value(_back.text.trim()),
        subjectId: Value(_subject),
        lessonId: Value(_lesson));
    if (old != null) {
      await repo.edit(repo.db.flashcards, old.id, words);
    } else {
      await repo.put(
          repo.db.flashcards,
          words.copyWith(
              id: Value(Repository.newId()), documentId: Value(widget.at.document), dueAt: Value(repo.now())));
    }
    if (!mounted) return;
    if (!more) return Navigator.pop(context);
    setState(() {
      _front.clear();
      _back.clear();
      _missing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: widget.old == null ? l.addCard : l.edit, children: [
      for (final (c, label) in [(_front, l.cardFront), (_back, l.cardBack)]) ...[
        TextField(controller: c, minLines: 2, maxLines: 6, decoration: InputDecoration(labelText: label, alignLabelWithHint: true)),
        const SizedBox(height: 12),
      ],
      SubjectLessonPicker(
          subject: _subject,
          lesson: _lesson,
          onChanged: (s, x) => setState(() {
                _subject = s;
                _lesson = x;
              })),
      if (_missing) Text(l.bothSides, style: TextStyle(color: context.colors.error)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
            child: OutlinedButton(
                onPressed: widget.old == null
                    ? () => _save(more: true)
                    : () async {
                        final repo = ref.read(repoProvider);
                        await repo.remove(repo.db.flashcards, widget.old!.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                child: Text(widget.old == null ? l.saveAndNext : l.delete))),
        const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: () => _save(more: false), child: Text(l.save))),
      ]),
    ]);
  }
}

/// Goes through cards one by one. Forgotten cards come back at the end.
class CardReviewScreen extends ConsumerStatefulWidget {
  const CardReviewScreen({super.key, this.ids});

  /// Null: everything that is due.
  final List<String>? ids;
  @override
  ConsumerState<CardReviewScreen> createState() => _CardReviewScreenState();
}

class _CardReviewScreenState extends ConsumerState<CardReviewScreen> {
  late final List<String> _queue = widget.ids?.toList() ??
      [for (final c in dueCards(ref.read(flashcardsProvider).valueOrNull ?? const [], ref.read(clockProvider)())) c.id];
  late final int _total = _queue.length;
  final _finished = <String>{};
  var _shown = false, _again = 0;

  Future<void> _grade(Flashcard c, Grade g) async {
    final repo = ref.read(repoProvider), now = repo.now();
    setState(() {
      _queue.removeAt(0);
      _shown = false;
      if (g == Grade.again) {
        _queue.add(c.id);
        _again++;
      } else {
        _finished.add(c.id);
      }
    });
    await repo.db.transaction(() async {
      await repo.edit(repo.db.flashcards, c.id, reviewCard(c, g, now));
      await repo.put(repo.db.cardReviews,
          CardReviewsCompanion.insert(id: Repository.newId(), updatedAt: 0, cardId: c.id, at: now, grade: g.index));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final byId = {for (final c in ref.watch(flashcardsProvider).valueOrNull ?? const <Flashcard>[]) c.id: c};
    final c = _queue.map((id) => byId[id]).nonNulls.firstOrNull;
    return Scaffold(
      appBar: AppBar(
          title: Text(l.reviewCards),
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(value: _total == 0 ? 0 : _finished.length / _total))),
      bottomNavigationBar: c == null
          ? null
          : BottomAction(
              child: !_shown
                  ? FilledButton(onPressed: () => setState(() => _shown = true), child: Text(l.showAnswer))
                  : Row(children: [
                      for (final (g, label) in [
                        (Grade.again, l.gradeAgain),
                        (Grade.hard, l.gradeHard),
                        (Grade.good, l.gradeGood),
                        (Grade.easy, l.gradeEasy),
                      ]) ...[
                        if (g != Grade.again) const SizedBox(width: 6),
                        Expanded(
                            child: FilledButton.tonal(
                                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                                onPressed: () => _grade(c, g),
                                child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  FittedBox(child: Text(label)),
                                  FittedBox(
                                      child: Text(
                                          g == Grade.again ? l.mins(10) : l.days(reviewCard(c, g, ref.read(clockProvider)()).intervalDays.value),
                                          style: context.text.bodySmall)),
                                ]))),
                      ],
                    ])),
      body: c == null
          ? EmptyState(
              icon: Icons.celebration_outlined,
              title: _total == 0 ? l.nothingDue : l.reviewDone,
              body: _total == 0 ? null : l.reviewDoneBody(_finished.length, _again),
              action: FilledButton(onPressed: () => context.pop(), child: Text(l.close)))
          : Center(
              child: SingleChildScrollView(
                padding: context.page(16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: SoftCard(
                    onTap: () => setState(() => _shown = true),
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      MarkdownView(c.front, style: context.text.titleLarge),
                      if (_shown) ...[
                        const Divider(height: 40),
                        MarkdownView(c.back),
                        if (c.documentId != null)
                          TextButton.icon(
                              onPressed: () => context.push('/document/${c.documentId}?page=${c.page ?? 1}'),
                              icon: const Icon(Icons.link_rounded),
                              label: Text(l.openSource)),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
    );
  }
}
