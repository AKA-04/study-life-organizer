import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../studio/studio_names.dart';
import '../studio/studio_view.dart';
import 'files.dart';
import 'notes.dart';

/// Subjects, files and notes, with one search over all of them.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 4, vsync: this)..addListener(() => setState(() {}));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (label, action) = switch (_tabs.index) {
      0 => (l.addSubject, () => editSubject(context)),
      1 => (l.addFiles, () => addFiles(context, ref)),
      2 => (l.addNote, () => editNote(context)),
      _ => (l.create, () => context.push('/make')),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l.library),
        bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [Tab(text: l.subjects), Tab(text: l.files), Tab(text: l.notes), Tab(text: l.studio)]),
        actions: [
          IconButton(tooltip: l.search, onPressed: () => context.push('/search'), icon: const Icon(Icons.search_rounded)),
          if (_tabs.index == 1)
            IconButton(
                tooltip: l.newFolder,
                onPressed: () => editFolder(context),
                icon: const Icon(Icons.create_new_folder_outlined)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null, onPressed: action, icon: const Icon(Icons.add_rounded), label: Text(label)),
      body: TabBarView(
          controller: _tabs, children: const [_Subjects(), FilesView(), NotesView(), StudioView()]),
    );
  }
}

class _Subjects extends ConsumerWidget {
  const _Subjects();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final lessons = ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[];
    return AsyncBody(
      value: ref.watch(subjectsProvider),
      builder: (subjects) => subjects.isEmpty
            ? EmptyState(icon: Icons.folder_open_rounded, title: l.noSubjects, body: l.noSubjectsBody)
            : ListView(padding: context.page(4, 96, max: columnsWidth), children: [
                CardColumns([for (final s in subjects) _card(context, s, lessons)]),
              ]),
    );
  }

  Widget _card(BuildContext context, Subject s, List<Lesson> lessons) {
    final l = context.l;
                  final own = lessons.where((x) => x.subjectId == s.id);
                  final done = own.where((x) => x.done).length;
                  return SoftCard(
                    onTap: () => context.push('/subject/${s.id}'),
                    child: Row(children: [
                      CircleAvatar(
                          radius: 24,
                          backgroundColor: Color(s.color),
                          child: Icon(subjectIcons[s.icon], color: inkOn(Color(s.color)))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.name, style: context.text.titleMedium),
                          Text(own.isEmpty ? l.noLessons : l.lessonsDone(done, own.length)),
                          if (own.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                                value: done / own.length,
                                minHeight: 6,
                                borderRadius: BorderRadius.circular(3),
                                color: Color(s.color),
                                backgroundColor: Color(s.color).withValues(alpha: .18)),
                          ],
                        ]),
                      ),
                    ]),
                  );
  }
}

void editSubject(BuildContext context, [Subject? s]) => showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _SubjectSheet(s));

class _SubjectSheet extends ConsumerStatefulWidget {
  const _SubjectSheet(this.old);
  final Subject? old;
  @override
  ConsumerState<_SubjectSheet> createState() => _SubjectSheetState();
}

class _SubjectSheetState extends ConsumerState<_SubjectSheet> {
  late final _name = TextEditingController(text: widget.old?.name);
  late var _color = widget.old?.color ??
      subjectColors[(ref.read(subjectsProvider).valueOrNull?.length ?? 0) % subjectColors.length];
  late var _icon = widget.old?.icon ?? 'book';
  var _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return setState(() => _missing = true);
    await ref.read(repoProvider).saveSubject(
        id: widget.old?.id, name: _name.text.trim(), color: _color, icon: _icon);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(
                labelText: l.subjectName, counterText: '', errorText: _missing ? l.titleNeeded : null)),
        const SizedBox(height: 14),
        ColorDots(colors: subjectColors, value: _color, custom: true, onChanged: (c) => setState(() => _color = c)),
        const SizedBox(height: 10),
        Wrap(spacing: 4, children: [
          for (final e in subjectIcons.entries)
            IconButton(
                isSelected: e.key == _icon,
                tooltip: l.icon,
                style: IconButton.styleFrom(
                    backgroundColor: e.key == _icon ? context.colors.primaryContainer : null),
                onPressed: () => setState(() => _icon = e.key),
                icon: Icon(e.value)),
        ]),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: _save, child: Text(l.save))),
      ]),
    );
  }
}

class SubjectScreen extends ConsumerWidget {
  const SubjectScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(subjectMapProvider)[id];
    if (s == null) return Scaffold(appBar: AppBar());
    final lessons = (ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[])
        .where((x) => x.subjectId == id)
        .toList();
    final repo = ref.read(repoProvider);
    String? lastChapter;
    return Scaffold(
      appBar: AppBar(title: Text(s.name), actions: [
        IconButton(
            tooltip: l.edit,
            onPressed: () => editSubject(context, s),
            icon: const Icon(Icons.edit_outlined)),
        IconButton(
            tooltip: l.delete,
            onPressed: () async {
              if (!await confirm(context, l.deleteSubjectTitle(s.name), l.deleteSubjectBody, l.delete)) return;
              await repo.deleteSubject(id);
              if (context.mounted) context.pop();
            },
            icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => _editLesson(context),
          icon: const Icon(Icons.add_rounded),
          label: Text(l.addLesson)),
      body: ListView(padding: context.page(4, 96), children: [
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final (icon, label, go) in <(IconData, String, VoidCallback)>[
                  (Icons.upload_file_rounded, l.addFiles, () => addFiles(context, ref, at: (folderId: null, subjectId: id, lessonId: null))),
                  (Icons.auto_awesome_rounded, l.makeMaterial, () => context.push('/make?subject=$id')),
                  (Icons.school_outlined, l.askTutor, () => context.push('/chat/new?subject=$id')),
                ])
                  ActionChip(avatar: Icon(icon, size: 18), label: Text(label), onPressed: go),
              ]),
              if (lessons.isEmpty)
                EmptyState(icon: Icons.menu_book_outlined, title: l.noLessons, body: l.noLessonsBody),
              for (final x in lessons) ...[
                if (x.chapter.isNotEmpty && x.chapter != lastChapter)
                  Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                      child: Text(lastChapter = x.chapter, style: context.text.titleSmall)),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Checkbox(
                      value: x.done,
                      semanticLabel: x.title,
                      onChanged: (v) => repo.setLessonDone(x, v!)),
                  title: Text(x.title),
                  subtitle: x.pageFrom == null ? null : Text(l.pages('${x.pageFrom}', '${x.pageTo ?? x.pageFrom}')),
                  onTap: () => _editLesson(context, x),
                  trailing: IconButton(
                      tooltip: l.planLesson,
                      onPressed: () => context.push(Uri(path: '/task/new', queryParameters: {
                            'subject': id,
                            'lesson': x.id,
                            'title': x.title,
                          }).toString()),
                      icon: const Icon(Icons.add_task_rounded)),
                ),
              ],
              for (final (title, tiles) in [
                (l.files, [for (final d in ref.watch(documentsProvider).valueOrNull ?? const <Document>[]) if (d.subjectId == id) DocumentTile(d)]),
                (l.notes, [for (final n in ref.watch(notesProvider).valueOrNull ?? const <Note>[]) if (n.subjectId == id) NoteTile(n)]),
                (l.studio, [for (final x in ref.watch(studioItemsProvider).valueOrNull ?? const <StudioItem>[]) if (x.subjectId == id) StudioTile(x)]),
                (l.quizzes, [for (final q in ref.watch(quizzesProvider).valueOrNull ?? const <Quiz>[]) if (q.subjectId == id) QuizTile(q)]),
              ])
                if (tiles.isNotEmpty) ...[
                  Padding(
                      padding: const EdgeInsets.fromLTRB(4, 18, 4, 6), child: Text(title, style: context.text.titleMedium)),
                  ...tiles,
                ],
            ]),
    );
  }

  void _editLesson(BuildContext context, [Lesson? x]) => showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _LessonSheet(id, x));
}

class _LessonSheet extends ConsumerStatefulWidget {
  const _LessonSheet(this.subjectId, this.old);
  final String subjectId;
  final Lesson? old;
  @override
  ConsumerState<_LessonSheet> createState() => _LessonSheetState();
}

class _LessonSheetState extends ConsumerState<_LessonSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _chapter = TextEditingController(text: widget.old?.chapter);
  late final _about = TextEditingController(text: widget.old?.description);
  late final _from = TextEditingController(text: widget.old?.pageFrom?.toString());
  late final _to = TextEditingController(text: widget.old?.pageTo?.toString());
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _chapter, _about, _from, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final from = int.tryParse(_from.text), to = int.tryParse(_to.text);
    if (_title.text.trim().isEmpty) return setState(() => _error = context.l.titleNeeded);
    if ((to != null && from == null) || (from != null && to != null && to < from)) {
      return setState(() => _error = context.l.badPages);
    }
    await ref.read(repoProvider).saveLesson(LessonsCompanion(
        id: Value(widget.old?.id ?? Repository.newId()),
        subjectId: Value(widget.subjectId),
        title: Value(_title.text.trim()),
        chapter: Value(_chapter.text.trim()),
        description: Value(_about.text.trim()),
        pageFrom: Value(from),
        pageTo: Value(to),
        done: Value(widget.old?.done ?? false)));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget field(TextEditingController c, String label, {bool number = false}) => TextField(
        controller: c,
        keyboardType: number ? TextInputType.number : null,
        maxLength: number ? 5 : 200,
        decoration: InputDecoration(labelText: label, counterText: ''));
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        field(_title, l.lessonTitle),
        const SizedBox(height: 12),
        field(_chapter, l.chapter),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: field(_from, l.fromPage, number: true)),
          const SizedBox(width: 12),
          Expanded(child: field(_to, l.toPage, number: true)),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _about, minLines: 2, maxLines: 5, decoration: InputDecoration(labelText: l.notes)),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: TextStyle(color: context.colors.error))),
        const SizedBox(height: 16),
        Row(children: [
          if (widget.old != null) ...[
            OutlinedButton(
                onPressed: () async {
                  await ref.read(repoProvider).updateLesson(
                      widget.old!.id, const LessonsCompanion(deleted: Value(true)));
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text(l.delete)),
            const SizedBox(width: 12),
          ],
          Expanded(child: FilledButton(onPressed: _save, child: Text(l.save))),
        ]),
      ]),
    );
  }
}
