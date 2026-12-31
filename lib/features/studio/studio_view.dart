import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/store.dart';
import 'studio_names.dart';

/// Everything made in the studio: summaries and diagrams, cards and quizzes.
class StudioView extends ConsumerWidget {
  const StudioView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final quizzes = ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[];
    final cards = ref.watch(flashcardsProvider).valueOrNull ?? const <Flashcard>[];
    return AsyncBody(
      value: ref.watch(studioItemsProvider),
      builder: (items) => items.isEmpty && quizzes.isEmpty && cards.isEmpty
          ? EmptyState(icon: Icons.auto_awesome_outlined, title: l.studioEmpty, body: l.studioEmptyBody)
          : ListView(padding: context.page(4, 96), children: [
              if (cards.isNotEmpty)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.style_outlined),
                    title: Text(l.flashcards),
                    subtitle: Text(l.cardCount(cards.length)),
                    onTap: () => context.push('/cards')),
              for (final x in items) StudioTile(x),
              if (quizzes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Muted(l.quizzes),
                for (final q in quizzes) QuizTile(q),
              ],
            ]),
    );
  }
}
