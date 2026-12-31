import '../domain/schedule_engine.dart';

/// What still has to be fixed before an entry can be saved.
enum DraftIssue { title, day, time, order, past }

/// One entry found in someone's own schedule. It is a weekly class, or a
/// one-time task when it has a [date].
class ClassDraft {
  const ClassDraft({
    required this.title,
    this.weekdays = 0,
    this.date,
    this.start,
    this.end,
    this.slot = '',
    this.guessedEnd = false,
    this.everyOther = false,
    this.subject = '',
    this.notes = '',
    this.breakAfter = 0,
  });
  final String title;

  /// Bit 0 = Monday, as in commitments.
  final int weekdays;
  final DateTime? date;

  /// Minutes after midnight. A task may have none.
  final int? start, end;

  /// The row or column it came from when that has a name but no time, such as
  /// "Period 1": setting the time once then fits all of them.
  final String slot;
  final bool guessedEnd;

  /// The file says every two weeks; the app repeats weekly.
  final bool everyOther;

  /// Set when the file is a study plan, with a subject and a task on each row.
  final String subject, notes;
  final int breakAfter;

  bool get once => date != null;
  bool get study => once && subject.isNotEmpty;

  /// Whether a study task's time has gone by. It can still be added.
  bool over(DateTime now) => study && atMinute(dateOnly(date!), end ?? 1440).isBefore(now);

  ClassDraft copy({String? title, int? weekdays, int? start, int? end}) => ClassDraft(
      title: title ?? this.title,
      weekdays: weekdays ?? this.weekdays,
      date: date,
      start: start ?? this.start,
      end: end ?? this.end,
      slot: slot,
      everyOther: everyOther,
      subject: subject,
      notes: notes,
      breakAfter: breakAfter);

  DraftIssue? issue(DateTime now) {
    if (title.trim().isEmpty) return DraftIssue.title;
    if (!once && weekdays == 0) return DraftIssue.day;
    if (once && !study && date!.isBefore(dateOnly(now))) return DraftIssue.past;
    if (start == null || end == null) return once && start == null && end == null ? null : DraftIssue.time;
    return end! <= start! ? DraftIssue.order : null;
  }

  @override
  String toString() => '$title|$weekdays|${date?.toIso8601String().substring(0, 10)}|$start-$end|$slot';
}

/// Tidies a list of entries: the same class on several days becomes one, dated
/// lessons that come back every week become a weekly class, and one-time
/// entries before today are left out and counted. Study plans stay as they are.
({List<ClassDraft> drafts, int past}) tidyDrafts(Iterable<ClassDraft> found, DateTime now) {
  final today = dateOnly(now);
  final groups = <String, List<ClassDraft>>{};
  final out = <ClassDraft>[];
  for (final d in found) {
    if (d.study) {
      out.add(d);
      continue;
    }
    final day = d.once ? 'd${d.start == null ? d.date : d.date!.weekday}' : 'w';
    (groups['${d.title.toLowerCase()}|$day|${d.start}|${d.end}|${d.slot}'] ??= []).add(d);
  }
  final weekly = <String, ClassDraft>{};
  var past = 0;
  void addWeekly(ClassDraft d) {
    final key = '${d.title.toLowerCase()}|${d.start}|${d.end}|${d.slot}';
    final old = weekly[key];
    weekly[key] = old == null ? d : old.copy(weekdays: old.weekdays | d.weekdays);
  }

  for (final g in groups.values) {
    if (!g.first.once) {
      g.forEach(addWeekly);
      continue;
    }
    final dates = {for (final d in g) dateOnly(d.date!)}.toList()..sort();
    final gaps = [for (var i = 1; i < dates.length; i++) (dates[i].difference(dates[i - 1]).inHours / 24).round()];
    final repeats = g.first.start != null && dates.length > 2 && gaps.every((x) => x <= 21);
    if (repeats && !dates.last.isBefore(today)) {
      final d = g.first;
      addWeekly(ClassDraft(
          title: d.title, weekdays: 1 << (dates.first.weekday - 1), start: d.start, end: d.end, guessedEnd: d.guessedEnd));
      continue;
    }
    for (final day in dates) {
      final d = g.firstWhere((x) => dateOnly(x.date!) == day);
      day.isBefore(today) ? past++ : out.add(d);
    }
  }
  int order(int? m) => m ?? 1441;
  final classes = weekly.values.toList()
    ..sort((a, b) {
      final byDay = (a.weekdays & -a.weekdays).compareTo(b.weekdays & -b.weekdays);
      return byDay != 0 ? byDay : order(a.start).compareTo(order(b.start));
    });
  out.sort((a, b) {
    final byDay = a.date!.compareTo(b.date!);
    return byDay != 0 ? byDay : order(a.start).compareTo(order(b.start));
  });
  return (drafts: [...classes, ...out].take(1000).toList(), past: past);
}
