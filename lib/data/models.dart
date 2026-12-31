import '../core/db/database.dart';
import '../features/scheduling/domain/schedule_engine.dart';

enum TaskCategory {
  firstStudy(true),
  lecture(true),
  questions(true),
  personalStudy(true),
  revision(true),
  examPractice(true),
  assignment(true),
  personal(false),
  appointment(false),
  household(false);

  const TaskCategory(this.isStudy);
  final bool isStudy;

  static TaskCategory of(String name) =>
      values.asNameMap()[name] ?? TaskCategory.personal;
}

enum Recurrence {
  once,
  hourly,
  daily,
  weekly,
  monthly;

  static Recurrence of(String name) => values.asNameMap()[name] ?? once;
}

extension TaskX on Task {
  TaskCategory get cat => TaskCategory.of(category);
  DateTime? get endAt => startAt?.add(Duration(minutes: durationMin));

  EngineTask get engine => EngineTask(
        id: id,
        title: title,
        durationMin: durationMin,
        breakAfterMin: breakAfterMin,
        start: startAt,
        deadline: deadline,
        done: done,
        locked: locked,
        isStudy: cat.isStudy,
      );
}

extension CommitmentX on Commitment {
  bool occursOn(DateTime day) => date != null
      ? dateOnly(date!) == dateOnly(day)
      : weekdays & (1 << (day.weekday - 1)) != 0;
}

/// The next time a reminder fires after [now], or null when it is over.
DateTime? nextOccurrence(Reminder r, DateTime now) {
  final at = r.at;
  if (at.isAfter(now)) return at;
  DateTime day(int offset) => DateTime(
      now.year, now.month, now.day + offset, at.hour, at.minute);
  switch (Recurrence.of(r.recurrence)) {
    case Recurrence.once:
      return null;
    case Recurrence.hourly:
      final t = DateTime(now.year, now.month, now.day, now.hour, at.minute);
      return t.isAfter(now) ? t : t.add(const Duration(hours: 1));
    case Recurrence.daily:
      return day(0).isAfter(now) ? day(0) : day(1);
    case Recurrence.weekly:
      final t = day((at.weekday - now.weekday) % 7);
      return t.isAfter(now) ? t : DateTime(t.year, t.month, t.day + 7, t.hour, t.minute);
    case Recurrence.monthly:
      // Months without that day (the 31st) are skipped, as Android does.
      for (var m = 0; m < 13; m++) {
        final t = DateTime(now.year, now.month + m, at.day, at.hour, at.minute);
        if (t.day == at.day && t.isAfter(now)) return t;
      }
      return null;
  }
}
