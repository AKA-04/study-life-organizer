import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../../data/store.dart';
import '../../settings/prefs.dart';
import '../../timer/timer_controller.dart';
import '../domain/schedule_engine.dart';
import '../schedule_service.dart';
import 'review_sheet.dart';

class TaskEditor extends ConsumerStatefulWidget {
  const TaskEditor({super.key, this.taskId, this.day, this.subjectId, this.lessonId, this.documentId, this.category, this.initialTitle});
  final String? taskId, subjectId, lessonId, documentId, category, initialTitle;
  final DateTime? day;

  @override
  ConsumerState<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends ConsumerState<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final Task? _old = ref
      .read(tasksProvider)
      .where((t) => t.id == widget.taskId)
      .firstOrNull;
  late final _id = _old?.id ?? Repository.newId();
  late final _title = TextEditingController(text: _old?.title ?? widget.initialTitle);
  late final _notes = TextEditingController(text: _old?.description);
  late var _category = _old?.cat ?? (widget.category == null ? TaskCategory.personalStudy : TaskCategory.of(widget.category!));
  late var _subject = _old?.subjectId ?? widget.subjectId;
  late var _lesson = _old?.lessonId ?? widget.lessonId;
  late var _document = _old?.documentId ?? widget.documentId;
  late var _duration = _old?.durationMin ?? ref.read(prefsProvider).defaultDuration;
  late var _break = _old?.breakAfterMin ?? ref.read(prefsProvider).defaultBreak;
  late var _start = _old?.startAt;
  late var _deadline = _old?.deadline;
  late var _priority = _old?.priority ?? 1;
  late var _locked = _old?.locked ?? false;
  late var _subtasks = _old == null ? <Task>[] : [...ref.read(subtasksProvider(_old.id))];
  var _dirty = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _edit(VoidCallback f) => setState(() {
        f();
        _dirty = true;
      });

  EngineTask get _engine => EngineTask(
      id: _id,
      title: _title.text.trim(),
      durationMin: _duration,
      breakAfterMin: _break,
      start: _start,
      deadline: _deadline,
      locked: _locked,
      done: _old?.done ?? false,
      isStudy: _category.isStudy);

  Future<void> _save() async {
    await ref.read(repoProvider).saveTask(
          TasksCompanion(
            id: Value(_id),
            title: Value(_title.text.trim()),
            description: Value(_notes.text.trim()),
            category: Value(_category.name),
            subjectId: Value(_subject),
            lessonId: Value(_lesson),
            documentId: Value(_document),
            durationMin: Value(_duration),
            breakAfterMin: Value(_break),
            startAt: Value(_start),
            deadline: Value(_deadline),
            priority: Value(_priority),
            locked: Value(_locked),
          ),
          subtasks: _subtasks,
        );
    if (mounted) context.pop();
  }

  Future<void> _pickStart() async {
    final now = ref.read(clockProvider)();
    final base = _start ?? ScheduleEngine.roundUp(now);
    final day = await pickDate(context, _start ?? widget.day ?? now);
    if (day == null || !mounted) return;
    final m = await pickMinute(context, base.hour * 60 + base.minute, ref.read(prefsProvider).use24h);
    if (m != null) _edit(() => _start = atMinute(day, m));
  }

  /// First time the rules allow, without moving anything else.
  void _findSlot() {
    final service = ref.read(scheduleServiceProvider);
    final now = ref.read(clockProvider)();
    final day = widget.day;
    final from = _start == null && day != null && day.isAfter(now) ? day : now;
    final plan = service.engine.plan(
      tasks: [_engine],
      fixed: [
        for (final t in service.tasks)
          if (t.id != _id && t.startAt != null) t.engine,
      ],
      from: from,
      lastDay: addDays(from, 30),
    );
    if (plan.placed.isEmpty) {
      showMessage(
          context,
          plan.unplaced[_id] == UnplacedReason.tooLong
              ? context.l.whyTooLong
              : context.l.whyNoRoom);
    } else {
      _edit(() => _start = plan.placed.single.start);
    }
  }

  Future<void> _delete() async {
    final l = context.l;
    final repo = ref.read(repoProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.deleteTask(_id);
    if (!mounted) return;
    context.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(l.taskDeleted),
          persist: false,
          action: SnackBarAction(label: l.undo, onPressed: () => repo.restoreTask(_id))));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final fmt = ref.watch(fmtProvider);
    if (widget.taskId != null && _old == null) {
      return Scaffold(
          appBar: AppBar(),
          body: EmptyState(icon: Icons.search_off_rounded, title: l.taskGone));
    }
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[];
    final lessons = (ref.watch(lessonsProvider).valueOrNull ?? const <Lesson>[])
        .where((x) => x.subjectId == _subject)
        .toList();
    final documents = ref.watch(documentsProvider).valueOrNull ?? const <Document>[];
    final titles = {for (final t in ref.watch(tasksProvider)) t.id: t.title, _id: _title.text.trim()};
    final issues = _start == null || (_old?.done ?? false)
        ? const <ScheduleIssue>[]
        : ref.watch(scheduleServiceProvider).check(_engine);
    final gap = SizedBox(height: context.shape.gap + 2);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirm(context, l.discardTitle, l.discardBody, l.discard) && context.mounted) {
          setState(() => _dirty = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.pop();
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_old == null ? l.newTask : l.editTask),
          actions: [
            if (_old != null && !_old.done)
              IconButton(
                  tooltip: l.startTask,
                  onPressed: () {
                    ref.read(timerProvider.notifier).startSchedule([_old]);
                    context.pushReplacement('/timer');
                  },
                  icon: const Icon(Icons.play_circle_outline_rounded)),
            if (_old != null)
              IconButton(
                  tooltip: l.delete,
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline_rounded)),
          ],
        ),
        bottomNavigationBar: SafeArea(
          // Keeps Save above the keyboard.
          minimum: context.page(8, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                setState(() => _dirty = false);
                // Leave after the frame in which popping became allowed.
                WidgetsBinding.instance.addPostFrameCallback((_) => _save());
              },
              child: Text(l.save)),
        ),
        body: Form(
          key: _form,
          child: ListView(padding: context.page(8, 24), children: [
            TextFormField(
              controller: _title,
              maxLength: 200,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: l.title, counterText: ''),
              onChanged: (_) => _dirty ? null : _edit(() {}),
              validator: (v) => v!.trim().isEmpty ? l.titleNeeded : null,
            ),
            gap,
            DropdownButtonFormField<TaskCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.kind),
              items: [
                for (final c in TaskCategory.values)
                  DropdownMenuItem(value: c, child: Text(l.category(c))),
              ],
              onChanged: (v) => _edit(() => _category = v!),
            ),
            if (subjects.isNotEmpty) ...[
              gap,
              DropdownButtonFormField<String?>(
                initialValue: subjects.any((s) => s.id == _subject) ? _subject : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.subject),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.none)),
                  for (final s in subjects)
                    DropdownMenuItem(value: s.id, child: Text(s.name)),
                ],
                onChanged: (v) => _edit(() {
                  _subject = v;
                  _lesson = null;
                }),
              ),
            ],
            if (lessons.isNotEmpty) ...[
              gap,
              DropdownButtonFormField<String?>(
                key: ValueKey(_subject),
                initialValue: lessons.any((x) => x.id == _lesson) ? _lesson : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.lesson),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.none)),
                  for (final x in lessons)
                    DropdownMenuItem(value: x.id, child: Text(x.title)),
                ],
                onChanged: (v) => _edit(() => _lesson = v),
              ),
            ],
            if (documents.isNotEmpty) ...[
              gap,
              DropdownButtonFormField<String?>(
                initialValue: documents.any((d) => d.id == _document) ? _document : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.learningMaterial),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.none)),
                  for (final d in documents)
                    DropdownMenuItem(value: d.id, child: Text(d.title, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => _edit(() => _document = v),
              ),
              if (documents.any((d) => d.id == _document))
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                      onPressed: () => context.push('/document/$_document'),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: Text(l.openMaterial)),
                ),
            ],
            gap,
            SoftCard(
              child: Column(children: [
                NumberField(label: l.duration, value: _duration, min: 5, max: 720, onChanged: (v) => _edit(() => _duration = v)),
                NumberField(label: l.breakAfter, value: _break, max: 180, onChanged: (v) => _edit(() => _break = v)),
              ]),
            ),
            gap,
            SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.startTime),
                  subtitle: Text(_start == null
                      ? l.notScheduled
                      : '${fmt.day(_start!)}, ${fmt.range(_start!, _engine.end!)}'),
                  onTap: _pickStart,
                  trailing: _start == null
                      ? const Icon(Icons.edit_calendar_rounded)
                      : IconButton(
                          tooltip: l.clear,
                          onPressed: () => _edit(() => _start = null),
                          icon: const Icon(Icons.close_rounded)),
                ),
                for (final i in issues)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.warning_amber_rounded, size: 18, color: context.colors.error),
                      const SizedBox(width: 8),
                      Expanded(child: Text(issueText(l, fmt, i, (id) => titles[id] ?? ''))),
                    ]),
                  ),
                TextButton.icon(
                    onPressed: _findSlot,
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: Text(l.findSlot)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.locked),
                  subtitle: Text(l.lockedHint),
                  value: _locked,
                  onChanged: (v) => _edit(() => _locked = v),
                ),
              ]),
            ),
            gap,
            SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.deadline),
                  subtitle: Text(_deadline == null ? l.none : fmt.dateTime(_deadline!)),
                  trailing: _deadline == null
                      ? const Icon(Icons.flag_outlined)
                      : IconButton(
                          tooltip: l.clear,
                          onPressed: () => _edit(() => _deadline = null),
                          icon: const Icon(Icons.close_rounded)),
                  onTap: () async {
                    final d = await pickDate(context, _deadline ?? ref.read(clockProvider)());
                    if (d == null || !context.mounted) return;
                    final old = _deadline;
                    final m = await pickMinute(context, old == null ? 23 * 60 + 59 : old.hour * 60 + old.minute, ref.read(prefsProvider).use24h);
                    if (m != null) _edit(() => _deadline = atMinute(d, m));
                  },
                ),
                Text(l.priority, style: context.text.bodyLarge),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 0, label: Text(l.priorityLow)),
                    ButtonSegment(value: 1, label: Text(l.priorityNormal)),
                    ButtonSegment(value: 2, label: Text(l.priorityHigh)),
                  ],
                  selected: {_priority},
                  onSelectionChanged: (s) => _edit(() => _priority = s.first),
                ),
              ]),
            ),
            gap,
            SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.steps, style: context.text.titleSmall),
                for (final s in _subtasks)
                  Row(children: [
                    Checkbox(
                        value: s.done,
                        semanticLabel: s.title,
                        onChanged: (v) => _edit(() => _subtasks = [
                              for (final x in _subtasks) x.id == s.id ? x.copyWith(done: v) : x,
                            ])),
                    Expanded(child: Text(s.title)),
                    IconButton(
                        tooltip: l.delete,
                        onPressed: () => _edit(() => _subtasks = _subtasks.where((x) => x.id != s.id).toList()),
                        icon: const Icon(Icons.close_rounded)),
                  ]),
                TextButton.icon(
                    onPressed: () async {
                      final t = await askText(context, title: l.addStep);
                      if (t == null) return;
                      _edit(() => _subtasks = [
                            ..._subtasks,
                            ref.read(repoProvider).newSubtask(_id, t, _subtasks.length),
                          ]);
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l.addStep)),
              ]),
            ),
            gap,
            TextFormField(
                controller: _notes,
                minLines: 2,
                maxLines: 6,
                onChanged: (_) => _dirty ? null : _edit(() {}),
                decoration: InputDecoration(labelText: l.notes)),
          ]),
        ),
      ),
    );
  }
}
