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
import '../scheduling/ui/task_tile.dart';
import '../settings/prefs.dart';
import 'habit_logic.dart';

const listIcons = {
  'shopping': Icons.shopping_cart_outlined,
  'project': Icons.account_tree_outlined,
  'other': Icons.checklist_rounded,
};

String listKindName(AppLocalizations l, String kind) =>
    switch (kind) { 'shopping' => l.listShopping, 'project' => l.listProject, _ => l.listOther };

String habitKindName(AppLocalizations l, String kind) =>
    switch (kind) { 'morning' => l.morningRoutine, 'evening' => l.eveningRoutine, _ => l.habits };

/// Everything that isn't study: routines, habits, lists and personal tasks.
class LifeScreen extends ConsumerWidget {
  const LifeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final now = ref.watch(minuteProvider).valueOrNull ?? ref.read(clockProvider)();
    final today = dateOnly(now);
    final habits = ref.watch(habitsProvider).valueOrNull ?? const <Habit>[];
    final done = <String, Set<DateTime>>{};
    for (final x in ref.watch(habitLogsProvider).valueOrNull ?? const <HabitLog>[]) {
      (done[x.habitId] ??= {}).add(dateOnly(x.day));
    }
    final lists = ref.watch(listsProvider).valueOrNull ?? const <UserList>[];
    final items = ref.watch(allListItemsProvider).valueOrNull ?? const <ListItem>[];
    final tasks = ref.watch(tasksProvider).where((t) => !t.cat.isStudy && (!t.done || (t.completedAt?.isAfter(today) ?? false))).toList();
    final gap = SizedBox(height: context.shape.gap);
    Widget add(String tip, VoidCallback f) =>
        IconButton(tooltip: tip, onPressed: f, icon: const Icon(Icons.add_rounded));

    Widget routine(String kind) {
      final own = habits.where((h) => h.kind == kind).toList();
      final due = own.where((h) => h.on(today)).toList();
      final n = due.where((h) => done[h.id]?.contains(today) ?? false).length;
      return Titled(habitKindName(l, kind), [
        if (own.isEmpty) Muted(kind == 'habit' ? l.noHabits : l.noRoutine),
        if (due.isNotEmpty) ...[
          LinearProgressIndicator(value: n / due.length, minHeight: 6, borderRadius: BorderRadius.circular(3)),
          const SizedBox(height: 6),
        ],
        for (final h in own)
          Row(children: [
            Checkbox(
                value: done[h.id]?.contains(today) ?? false,
                semanticLabel: h.title,
                onChanged: h.on(today) ? (v) => ref.read(repoProvider).setHabitDone(h.id, today, v!) : null),
            Expanded(
              child: InkWell(
                onTap: () => openSheet<void>(context, _HabitSheet(h, kind)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(h.title),
                    if (!h.on(today))
                      Text(l.notToday, style: context.text.bodySmall)
                    else if (h.remindMin != null)
                      Text(ref.watch(fmtProvider).minuteOfDay(h.remindMin!), style: context.text.bodySmall),
                  ]),
                ),
              ),
            ),
            if (streak(h, done[h.id] ?? const {}, today) case final s when s > 0) ...[
              Icon(Icons.local_fire_department_rounded, size: 18, color: context.colors.primary),
              Text(l.days(s), style: context.text.labelLarge),
            ],
          ]),
      ], trailing: add(l.add, () => openSheet<void>(context, _HabitSheet(null, kind))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.lifeOrganizer)),
      body: ListView(padding: context.page(4, 24), children: [
        routine('morning'),
        gap,
        routine('evening'),
        gap,
        routine('habit'),
        gap,
        Titled(l.lists, [
          if (lists.isEmpty) Muted(l.noLists),
          for (final x in lists)
            if (items.where((i) => i.listId == x.id) case final own)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(listIcons[x.kind] ?? Icons.checklist_rounded),
                  title: Text(x.title),
                  subtitle: Text([
                    l.doneOf(own.where((i) => i.done).length, own.length),
                    if (x.deadline != null) ref.watch(fmtProvider).day(x.deadline!),
                  ].join(' · ')),
                  onTap: () => context.push('/list/${x.id}')),
        ], trailing: add(l.newList, () => openSheet<void>(context, const _ListSheet(null)))),
        gap,
        for (final c in [TaskCategory.appointment, TaskCategory.personal, TaskCategory.household]) ...[
          Titled(l.category(c), [
            if (!tasks.any((t) => t.cat == c)) Muted(l.nothingHere),
            for (final t in tasks.where((t) => t.cat == c)) TaskTile(task: t, showDay: true),
          ], trailing: add(l.addTask, () => context.push('/task/new?category=${c.name}'))),
          gap,
        ],
      ]),
    );
  }
}

class _HabitSheet extends ConsumerStatefulWidget {
  const _HabitSheet(this.old, this.kind);
  final Habit? old;
  final String kind;
  @override
  ConsumerState<_HabitSheet> createState() => _HabitSheetState();
}

class _HabitSheetState extends ConsumerState<_HabitSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late var _days = widget.old?.weekdays ?? 127;
  late int? _remind = widget.old?.remindMin;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l;
    if (_title.text.trim().isEmpty) return setState(() => _error = l.titleNeeded);
    if (_days == 0) return setState(() => _error = l.pickDays);
    final repo = ref.read(repoProvider);
    await repo.put(
        repo.db.habits,
        HabitsCompanion.insert(
            id: widget.old?.id ?? Repository.newId(),
            updatedAt: 0,
            title: _title.text.trim(),
            kind: Value(widget.kind),
            weekdays: Value(_days),
            remindMin: Value(_remind),
            sortOrder: Value(widget.old?.sortOrder ?? (ref.read(habitsProvider).valueOrNull?.length ?? 0))));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, fmt = ref.watch(fmtProvider);
    final first = weekStartOf(ref.read(clockProvider)(), ref.watch(prefsProvider).weekStart);
    return SheetBody(title: habitKindName(l, widget.kind), children: [
      TextField(
          controller: _title,
          maxLength: 120,
          autofocus: widget.old == null,
          decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _error)),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 4, children: [
        for (var i = 0; i < 7; i++)
          if (addDays(first, i) case final d)
            FilterChip(
                label: Text(fmt.weekday(d)),
                selected: _days & (1 << (d.weekday - 1)) != 0,
                onSelected: (_) => setState(() => _days ^= 1 << (d.weekday - 1))),
      ]),
      ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.remindMe),
          subtitle: Text(_remind == null ? l.none : fmt.minuteOfDay(_remind!)),
          trailing: _remind == null
              ? const Icon(Icons.alarm_add_rounded)
              : IconButton(
                  tooltip: l.clear, onPressed: () => setState(() => _remind = null), icon: const Icon(Icons.close_rounded)),
          onTap: () async {
            final m = await pickMinute(context, _remind ?? (widget.kind == 'evening' ? 21 * 60 : 7 * 60), ref.read(prefsProvider).use24h);
            if (m != null) setState(() => _remind = m);
          }),
      const SizedBox(height: 8),
      Row(children: [
        if (widget.old != null) ...[
          OutlinedButton(
              onPressed: () async {
                if (!await confirm(context, l.deleteNamed(widget.old!.title), l.deleteHabitBody, l.delete)) return;
                await ref.read(repoProvider).removeHabit(widget.old!.id);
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

class _ListSheet extends ConsumerStatefulWidget {
  const _ListSheet(this.old);
  final UserList? old;
  @override
  ConsumerState<_ListSheet> createState() => _ListSheetState();
}

class _ListSheetState extends ConsumerState<_ListSheet> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _notes = TextEditingController(text: widget.old?.notes);
  late var _kind = widget.old?.kind ?? 'shopping';
  late DateTime? _deadline = widget.old?.deadline;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return setState(() => _error = context.l.titleNeeded);
    final repo = ref.read(repoProvider), id = widget.old?.id ?? Repository.newId();
    await repo.put(
        repo.db.userLists,
        UserListsCompanion.insert(
            id: id,
            updatedAt: 0,
            title: _title.text.trim(),
            kind: _kind,
            deadline: Value(_deadline),
            notes: Value(_notes.text.trim()),
            createdAt: widget.old?.createdAt ?? repo.now()));
    if (!mounted) return;
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (widget.old == null) unawaited(router.push('/list/$id'));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetBody(title: widget.old == null ? l.newList : l.edit, children: [
      TextField(
          controller: _title, maxLength: 120, decoration: InputDecoration(labelText: l.title, counterText: '', errorText: _error)),
      const SizedBox(height: 12),
      Wrap(spacing: 6, children: [
        for (final k in listIcons.keys)
          ChoiceChip(
              avatar: Icon(listIcons[k], size: 18),
              showCheckmark: false,
              label: Text(listKindName(l, k)),
              selected: _kind == k,
              onSelected: (_) => setState(() => _kind = k)),
      ]),
      ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.deadline),
          subtitle: Text(_deadline == null ? l.none : ref.watch(fmtProvider).fullDay(_deadline!)),
          trailing: _deadline == null
              ? const Icon(Icons.flag_outlined)
              : IconButton(
                  tooltip: l.clear, onPressed: () => setState(() => _deadline = null), icon: const Icon(Icons.close_rounded)),
          onTap: () async {
            final d = await pickDate(context, _deadline ?? ref.read(clockProvider)());
            if (d != null) setState(() => _deadline = d);
          }),
      TextField(controller: _notes, minLines: 1, maxLines: 4, decoration: InputDecoration(labelText: l.notes)),
      const SizedBox(height: 16),
      FilledButton(onPressed: _save, child: Text(l.save)),
    ]);
  }
}

class ListScreen extends ConsumerStatefulWidget {
  const ListScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends ConsumerState<ListScreen> {
  final _new = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _new.dispose();
    _focus.dispose();
    super.dispose();
  }

  Repository get _repo => ref.read(repoProvider);

  Future<void> _add(int order) async {
    final t = _new.text.trim();
    if (t.isEmpty) return;
    _new.clear();
    _focus.requestFocus();
    await _repo.put(
        _repo.db.listItems,
        ListItemsCompanion.insert(
            id: Repository.newId(), updatedAt: 0, listId: widget.id, title: t, sortOrder: Value(order)));
  }

  Future<void> _edit(ListItem i) async {
    final l = context.l;
    final title = TextEditingController(text: i.title), quantity = TextEditingController(text: i.quantity);
    final r = await openSheet<String>(
        context,
        Builder(
            builder: (context) => SheetBody(title: l.edit, children: [
                  TextField(controller: title, maxLength: 200, decoration: InputDecoration(labelText: l.title, counterText: '')),
                  const SizedBox(height: 12),
                  TextField(controller: quantity, maxLength: 40, decoration: InputDecoration(labelText: l.quantity, counterText: '')),
                  const SizedBox(height: 16),
                  Row(children: [
                    OutlinedButton(onPressed: () => Navigator.pop(context, 'delete'), child: Text(l.delete)),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, 'save'), child: Text(l.save))),
                  ]),
                ])));
    if (r == 'delete') await _repo.remove(_repo.db.listItems, i.id);
    if (r == 'save' && title.text.trim().isNotEmpty) {
      await _repo.edit(_repo.db.listItems, i.id,
          ListItemsCompanion(title: Value(title.text.trim()), quantity: Value(quantity.text.trim())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final x = (ref.watch(listsProvider).valueOrNull ?? const <UserList>[]).where((x) => x.id == widget.id).firstOrNull;
    if (x == null) return Scaffold(appBar: AppBar(), body: EmptyState(icon: Icons.search_off_rounded, title: l.itemGone));
    final items = (ref.watch(allListItemsProvider).valueOrNull ?? const <ListItem>[]).where((i) => i.listId == x.id).toList();
    final done = items.where((i) => i.done).toList();
    final next = items.fold(0, (a, i) => i.sortOrder >= a ? i.sortOrder + 1 : a);
    return Scaffold(
      appBar: AppBar(title: Text(x.title), actions: [
        IconButton(
            tooltip: l.edit,
            onPressed: () => openSheet<void>(context, _ListSheet(x)),
            icon: const Icon(Icons.edit_outlined)),
        PopupMenuButton<String>(
            tooltip: l.more_,
            onSelected: (v) async {
              if (v == 'clear') {
                await _repo.removeWhere(_repo.db.listItems, (t) => t.listId.equals(x.id) & t.done);
              } else if (await confirm(context, l.deleteNamed(x.title), l.deleteListBody, l.delete)) {
                await _repo.removeList(x.id);
                if (context.mounted) context.pop();
              }
            },
            itemBuilder: (_) => [
                  if (done.isNotEmpty) PopupMenuItem(value: 'clear', child: Text(l.clearDone)),
                  PopupMenuItem(value: 'delete', child: Text(l.delete)),
                ]),
      ]),
      bottomNavigationBar: BottomAction(
        child: TextField(
            controller: _new,
            focusNode: _focus,
            maxLength: 200,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(next),
            decoration: InputDecoration(
                labelText: l.addItem,
                counterText: '',
                suffixIcon: IconButton(tooltip: l.add, onPressed: () => _add(next), icon: const Icon(Icons.add_rounded)))),
      ),
      body: ListView(padding: context.page(4, 24), children: [
        if (x.deadline != null) Muted('${l.deadline}: ${ref.watch(fmtProvider).fullDay(x.deadline!)}'),
        if (x.notes.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(x.notes)),
        if (items.isEmpty) EmptyState(icon: listIcons[x.kind] ?? Icons.checklist_rounded, title: l.emptyList),
        for (final i in items)
          Row(children: [
            Checkbox(
                value: i.done,
                semanticLabel: i.title,
                onChanged: (v) => _repo.edit(_repo.db.listItems, i.id, ListItemsCompanion(done: Value(v!)))),
            Expanded(
              child: InkWell(
                onTap: () => _edit(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(i.quantity.isEmpty ? i.title : '${i.title} · ${i.quantity}',
                      style: i.done
                          ? TextStyle(decoration: TextDecoration.lineThrough, color: context.colors.onSurfaceVariant)
                          : null),
                ),
              ),
            ),
          ]),
      ]),
    );
  }
}
