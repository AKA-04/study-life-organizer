import 'package:drift/drift.dart' show Value;

import '../../core/db/database.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_services.dart';

/// Saves the actions the user approved, all or none. Returns the ids of tasks
/// that still need a time from the planner.
Future<Set<String>> applyActions(Repository repo, List<AssistantAction> actions, {required int breakMin, required String listTitle}) =>
    repo.db.transaction(() async {
      final db = repo.db, toPlan = <String>{};
      final lists = {for (final x in await repo.live(db.userLists).first) x.title.trim().toLowerCase(): x.id};
      final items = await repo.live(db.listItems).first;
      for (final a in actions) {
        final id = Repository.newId();
        switch (a.kind) {
          case ActionKind.task:
            await repo.saveTask(TasksCompanion(
                id: Value(id),
                title: Value(a.title),
                description: Value(a.notes),
                category: Value(a.category.name),
                subjectId: Value(a.subjectId),
                durationMin: Value(a.minutes),
                breakAfterMin: Value(a.category.isStudy ? breakMin : 0),
                startAt: Value(a.at),
                deadline: Value(a.deadline)));
            if (a.schedule) toPlan.add(id);
          case ActionKind.reminder:
            await repo.saveReminder(RemindersCompanion(
                id: Value(id),
                title: Value(a.title),
                at: Value(a.at!),
                recurrence: Value(a.recurrence.name),
                enabled: const Value(true)));
          case ActionKind.exam:
            await repo.put(
                db.exams,
                ExamsCompanion.insert(
                    id: id, updatedAt: 0, title: a.title, subjectId: Value(a.subjectId), at: a.at!, notes: Value(a.notes)));
          case ActionKind.habit:
            await repo.put(
                db.habits,
                HabitsCompanion.insert(
                    id: id,
                    updatedAt: 0,
                    title: a.title,
                    kind: const Value('habit'),
                    remindMin: Value(a.at == null ? null : a.at!.hour * 60 + a.at!.minute)));
          case ActionKind.listItem:
            final name = a.list.trim().isEmpty ? listTitle : a.list.trim();
            final list = lists[name.toLowerCase()] ?? Repository.newId();
            if (!lists.containsKey(name.toLowerCase())) {
              lists[name.toLowerCase()] = list;
              await repo.put(
                  db.userLists,
                  UserListsCompanion.insert(
                      id: list, updatedAt: 0, title: name, kind: 'shopping', createdAt: repo.now()));
            }
            await repo.put(
                db.listItems,
                ListItemsCompanion.insert(
                    id: id, updatedAt: 0, listId: list, title: a.title, sortOrder: Value(items.length + actions.indexOf(a))));
        }
      }
      return toPlan;
    });
