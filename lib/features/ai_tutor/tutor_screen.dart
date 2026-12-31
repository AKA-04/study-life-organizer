import 'package:drift/drift.dart' hide Column;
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
import '../library/search.dart' show snippet;
import '../revision/revision_logic.dart' show normalise;

/// Conversations whose title or messages contain every word, with the piece
/// of the message that matched.
final conversationSearchProvider =
    FutureProvider.autoDispose.family<Map<String, String>, String>((ref, query) async {
  final repo = ref.watch(repoProvider);
  final words = normalise(query).split(' ').where((w) => w.isNotEmpty).toList();
  bool has(String s) {
    final n = normalise(s);
    return words.every(n.contains);
  }

  final out = <String, String>{};
  for (final m in await (repo.db.select(repo.db.messages)..where((t) => t.deleted.not())).get()) {
    if (!out.containsKey(m.conversationId) && has(m.content)) out[m.conversationId] = snippet(m.content, words);
  }
  for (final c in ref.watch(conversationsProvider).valueOrNull ?? const <Conversation>[]) {
    if (has(c.title)) out.putIfAbsent(c.id, () => '');
  }
  return out;
});

class TutorScreen extends ConsumerStatefulWidget {
  const TutorScreen({super.key});
  @override
  ConsumerState<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends ConsumerState<TutorScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _menu(String what, Conversation c) async {
    final l = context.l, repo = ref.read(repoProvider);
    if (what == 'rename') {
      final t = await askText(context, title: l.rename, initial: c.title);
      if (t != null && t.trim().isNotEmpty) {
        await repo.edit(repo.db.conversations, c.id, ConversationsCompanion(title: Value(t.trim())));
      }
    } else if (await confirm(context, l.deleteNamed(c.title), l.deleteChatBody, l.delete)) {
      await repo.removeConversation(c.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, fmt = ref.watch(fmtProvider);
    final q = _search.text.trim();
    final found = q.isEmpty ? null : ref.watch(conversationSearchProvider(q)).valueOrNull ?? const <String, String>{};
    final subjects = ref.watch(subjectMapProvider);
    final off = ref.watch(aiProvider).blocked;
    return Scaffold(
      appBar: AppBar(title: Text(l.tutor)),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => context.push('/chat/new'),
          icon: const Icon(Icons.add_comment_outlined),
          label: Text(l.newChat)),
      body: AsyncBody(
        value: ref.watch(conversationsProvider),
        builder: (all) {
          final list = found == null ? all : all.where((c) => found.containsKey(c.id)).toList();
          return ListView(padding: context.page(4, 96), children: [
            if (off != null) ...[
              SoftCard(
                  color: context.colors.tertiaryContainer,
                  onTap: off == AiError.signedOut ? () => context.push('/account') : null,
                  child: Text(aiErrorText(l, off), style: TextStyle(color: context.colors.onTertiaryContainer))),
              SizedBox(height: context.shape.gap),
            ],
            if (all.isNotEmpty) ...[
              TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      hintText: l.searchChats,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: q.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.clear,
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close_rounded)))),
              const SizedBox(height: 8),
            ],
            if (all.isEmpty)
              EmptyState(icon: Icons.school_outlined, title: l.noChats, body: l.noChatsBody)
            else if (list.isEmpty)
              EmptyState(icon: Icons.search_off_rounded, title: l.noResults),
            for (final c in list)
              ListTile(
                contentPadding: const EdgeInsetsDirectional.only(start: 4),
                leading: CircleAvatar(
                    backgroundColor: subjects[c.subjectId] == null
                        ? context.colors.surfaceContainerHighest
                        : Color(subjects[c.subjectId]!.color).withValues(alpha: .25),
                    child: Icon(subjectIcons[subjects[c.subjectId]?.icon] ?? Icons.chat_bubble_outline_rounded, size: 20)),
                title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                    (found?[c.id] ?? '').isNotEmpty
                        ? found![c.id]!
                        : [?subjects[c.subjectId]?.name, fmt.dateTime(c.lastAt)].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                onTap: () => context.push('/chat/${c.id}'),
                trailing: PopupMenuButton<String>(
                    tooltip: l.more_,
                    onSelected: (v) => _menu(v, c),
                    itemBuilder: (_) => [
                          PopupMenuItem(value: 'rename', child: Text(l.rename)),
                          PopupMenuItem(value: 'delete', child: Text(l.delete)),
                        ]),
              ),
          ]);
        },
      ),
    );
  }
}

String styleName(AppLocalizations l, String s) => switch (s) {
      'detailed' => l.styleDetailed,
      'steps' => l.styleSteps,
      'visual' => l.styleVisual,
      'exam' => l.styleExam,
      'examples' => l.styleExamples,
      'brief' => l.styleBrief,
      'socratic' => l.styleSocratic,
      _ => l.styleSimple,
    };

/// What the tutor may read in this conversation. Nothing is sent to it that
/// isn't chosen here.
class ChatContextSheet extends ConsumerStatefulWidget {
  const ChatContextSheet({super.key, required this.subject, required this.lesson, required this.documents, required this.useNotes});
  final String? subject, lesson;
  final Set<String> documents;
  final bool useNotes;
  @override
  ConsumerState<ChatContextSheet> createState() => _ChatContextSheetState();
}

typedef ChatContext = ({String? subject, String? lesson, Set<String> documents, bool useNotes});

class _ChatContextSheetState extends ConsumerState<ChatContextSheet> {
  late var _subject = widget.subject, _lesson = widget.lesson, _notes = widget.useNotes;
  late final _docs = {...widget.documents};

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final docs = [...ref.watch(documentsProvider).valueOrNull ?? const <Document>[]]
      ..sort((a, b) => (b.subjectId == _subject ? 1 : 0) - (a.subjectId == _subject ? 1 : 0));
    return SheetBody(title: l.chatContext, children: [
      Muted(l.chatContextHint),
      const SizedBox(height: 12),
      SubjectLessonPicker(
          subject: _subject,
          lesson: _lesson,
          onChanged: (s, x) => setState(() {
                _subject = s;
                _lesson = x;
              })),
      SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.useMyNotes),
          subtitle: Text(l.useMyNotesHint),
          value: _notes,
          onChanged: (v) => setState(() => _notes = v)),
      if (docs.isNotEmpty) Text(l.files, style: context.text.titleSmall),
      for (final d in docs)
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(d.title),
            value: _docs.contains(d.id),
            onChanged: (v) => setState(() => v! ? _docs.add(d.id) : _docs.remove(d.id))),
      const SizedBox(height: 12),
      FilledButton(
          onPressed: () =>
              Navigator.pop<ChatContext>(context, (subject: _subject, lesson: _lesson, documents: _docs, useNotes: _notes)),
          child: Text(l.save)),
    ]);
  }
}
