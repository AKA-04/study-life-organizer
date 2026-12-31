import '../../core/db/database.dart';
import '../../data/models.dart';
import '../scheduling/domain/schedule_engine.dart';

/// Totals for a period, calculated from recorded sessions and tasks only.
class StudyStats {
  StudyStats(List<TimerSession> sessions, List<Task> tasks, this.from, this.to,
      {List<Lesson> lessons = const [], List<Revision> revisions = const []}) {
    for (final s in sessions) {
      if (s.isBreak) {
        breakSec += s.actualSec;
        continue;
      }
      focusSec += s.actualSec;
      plannedSec += s.plannedSec;
      s.completed ? completed++ : interrupted++;
      byDay.update(dateOnly(s.startedAt), (v) => v + s.actualSec, ifAbsent: () => s.actualSec);
      bySubject.update(s.subjectId, (v) => v + s.actualSec, ifAbsent: () => s.actualSec);
    }
    bool within(DateTime? t) => t != null && !t.isBefore(from) && t.isBefore(to);
    tasksDone = tasks.where((t) => t.done && within(t.completedAt)).length;
    assignments = tasks.where((t) => t.done && t.cat == TaskCategory.assignment && within(t.completedAt)).length;
    int pages(int? a, int? b) => a == null ? 0 : (b ?? a) - a + 1;
    for (final x in lessons.where((x) => x.done && within(x.doneAt))) {
      lessonsDone++;
      pagesStudied += pages(x.pageFrom, x.pageTo);
    }
    final byId = {for (final x in lessons) x.id: x};
    for (final r in revisions.where((r) => within(r.doneAt))) {
      revisionsDone++;
      final x = r.pageFrom == null ? byId[r.lessonId] : null;
      pagesRevised += pages(r.pageFrom ?? x?.pageFrom, r.pageFrom == null ? x?.pageTo : r.pageTo);
    }
    tasksPlanned = tasks.where((t) => within(t.startAt)).length;
    tasksPlannedDone = tasks.where((t) => within(t.startAt) && t.done).length;
  }

  final DateTime from, to;
  int focusSec = 0, breakSec = 0, plannedSec = 0;
  int completed = 0, interrupted = 0;
  int lessonsDone = 0, pagesStudied = 0, revisionsDone = 0, pagesRevised = 0;
  late final int assignments;
  late final int tasksDone, tasksPlanned, tasksPlannedDone;
  final byDay = <DateTime, int>{};
  final bySubject = <String?, int>{};

  int get sessions => completed + interrupted;
  int get averageSec => sessions == 0 ? 0 : focusSec ~/ sessions;
}
