import '../../core/db/database.dart';
import '../scheduling/domain/schedule_engine.dart';

extension HabitX on Habit {
  bool on(DateTime day) => weekdays & (1 << (day.weekday - 1)) != 0;
}

/// Planned days in a row that were done, ending today. A day that is still
/// open today does not break the run.
int streak(Habit h, Set<DateTime> doneDays, DateTime today) {
  if (h.weekdays & 127 == 0) return 0;
  var n = 0;
  var day = today;
  if (h.on(day) && !doneDays.contains(day)) day = addDays(day, -1);
  while (true) {
    if (h.on(day)) {
      if (!doneDays.contains(day)) return n;
      n++;
    }
    day = addDays(day, -1);
  }
}
