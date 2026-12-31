import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show DateTimeComponents;

import '../../core/db/database.dart';
import '../../core/services/notification_service.dart';
import '../../data/models.dart';
import '../life/habit_logic.dart';
import '../scheduling/domain/schedule_engine.dart';
import '../settings/prefs.dart';

/// Texts the planner needs, so it stays free of BuildContext.
class AlarmTexts {
  const AlarmTexts(
      {required this.start,
      required this.end,
      required this.breakOver,
      this.exam = '',
      this.deadline = '',
      this.revision = '',
      this.habit = '',
      this.classSoon = ''});
  final String start;
  final String end;
  final String breakOver;
  final String exam, deadline, revision, habit, classSoon;
}

/// Decides which alarms should exist. Android allows about 500 per app; task
/// alarms are limited to the nearest ones and topped up at every app start.
List<Alarm> planAlarms({
  required List<Task> tasks,
  required List<Reminder> reminders,
  required AppPrefs prefs,
  required DateTime now,
  required AlarmTexts texts,
  int maxTaskAlarms = 150,
  List<Exam> exams = const [],
  List<Revision> revisions = const [],
  List<Habit> habits = const [],
  List<HabitLog> habitLogs = const [],
  List<Commitment> commitments = const [],
}) {
  final out = <Alarm>[];
  var id = firstAlarmId;

  for (final r in reminders.where((r) => r.enabled)) {
    final next = nextOccurrence(r, now);
    if (next == null) continue;
    final payload = {
      'kind': 'reminder',
      'id': r.id,
      'snooze': prefs.snoozeMin,
    };
    switch (Recurrence.of(r.recurrence)) {
      case Recurrence.hourly:
        // 24 daily alarms keep an hourly reminder going without the app.
        for (var h = 0; h < 24; h++) {
          var t = DateTime(now.year, now.month, now.day, h, r.at.minute);
          if (!t.isAfter(now)) {
            t = DateTime(t.year, t.month, t.day + 1, h, r.at.minute);
          }
          out.add(Alarm(id: id++, at: t, title: r.title, payload: payload, repeat: DateTimeComponents.time));
        }
      case final rec:
        out.add(Alarm(
          id: id++,
          at: next,
          title: r.title,
          payload: payload,
          repeat: switch (rec) {
            Recurrence.daily => DateTimeComponents.time,
            Recurrence.weekly => DateTimeComponents.dayOfWeekAndTime,
            Recurrence.monthly => DateTimeComponents.dayOfMonthAndTime,
            _ => null,
          },
        ));
    }
  }

  final forTasks = <(DateTime, Task, String, List<String>)>[
    for (final t in tasks)
      if (!t.done && t.startAt != null) ...[
        if (prefs.taskStartAlarm) (t.startAt!, t, texts.start, ['start', if (t.documentId == null) 'done' else 'material', 'snooze']),
        if (prefs.taskEndAlarm) (t.endAt!, t, texts.end, const ['done', 'postpone', 'snooze']),
        if (prefs.breakEndAlarm && t.breakAfterMin > 0)
          (t.endAt!.add(Duration(minutes: t.breakAfterMin)), t, texts.breakOver, const ['schedule', 'snooze']),
      ],
  ].where((e) => e.$1.isAfter(now)).toList()
    ..sort((a, b) => a.$1.compareTo(b.$1));

  for (final (at, t, body, actions) in forTasks.take(maxTaskAlarms)) {
    out.add(Alarm(
      id: id++,
      at: at,
      title: t.title,
      body: body,
      payload: {'kind': 'task', 'id': t.id, 'snooze': prefs.snoozeMin},
      actions: actions,
    ));
  }

  final today = dateOnly(now);
  final extra = <Alarm>[];
  void add(DateTime at, String title, String body, String kind, String key, List<String> actions,
      {DateTimeComponents? repeat}) {
    if (!at.isAfter(now)) return;
    extra.add(Alarm(
        id: 0,
        at: at,
        title: title,
        body: body,
        payload: {'kind': kind, 'id': key, 'snooze': prefs.snoozeMin},
        actions: actions,
        repeat: repeat));
  }

  if (prefs.studyReminders) {
    // The day before, and again two hours before.
    void twice(DateTime at, String title, String body, String kind, String id, List<String> actions) {
      add(atMinute(addDays(dateOnly(at), -1), prefs.remindAt), title, body, kind, id, actions);
      add(at.subtract(const Duration(hours: 2)), title, body, kind, id, actions);
    }

    for (final e in exams) {
      twice(e.at, e.title, texts.exam, 'exam', e.id, const ['snooze']);
    }
    for (final t in tasks) {
      if (t.deadline != null && !t.done) {
        twice(t.deadline!, t.title, texts.deadline, 'task', t.id, const ['start', 'done', 'snooze']);
      }
    }
    // One alarm for all revisions of a day; ones left over count for today.
    final byDay = <DateTime, List<Revision>>{};
    for (final r in revisions.where((r) => r.doneAt == null)) {
      final day = dateOnly(r.dueAt);
      (byDay[day.isBefore(today) ? today : day] ??= []).add(r);
    }
    byDay.forEach((day, list) => add(atMinute(day, prefs.remindAt), texts.revision,
        list.map((r) => r.title).join('\n'), 'revision', list.first.id, const ['schedule', 'snooze']));
  }
  for (final h in habits.where((h) => h.remindMin != null)) {
    final done = habitLogs.any((x) => x.habitId == h.id && dateOnly(x.day) == today);
    for (var i = 0; i < (done ? 14 : 7); i++) {
      final day = addDays(today, i);
      if (!h.on(day) || (i == 0 && done)) continue;
      // Repeats weekly. Once done today, single alarms skip the rest of today.
      final at = atMinute(day, h.remindMin!);
      add(at.isAfter(now) ? at : atMinute(addDays(day, 7), h.remindMin!), h.title, texts.habit, 'habit', h.id,
          const ['done', 'snooze'], repeat: done ? null : DateTimeComponents.dayOfWeekAndTime);
    }
  }
  final classes = <Alarm>[];
  if (prefs.classAlarm) {
    void soon(Commitment c, DateTime day, {required bool weekly}) {
      DateTime at(DateTime d) => atMinute(d, c.startMin).subtract(Duration(minutes: prefs.classLead));
      final next = weekly && !at(day).isAfter(now) ? at(addDays(day, 7)) : at(day);
      if (!next.isAfter(now)) return;
      classes.add(Alarm(
          id: 0,
          at: next,
          title: c.title,
          body: texts.classSoon,
          payload: {'kind': 'class', 'id': c.id, 'snooze': prefs.snoozeMin},
          actions: const ['schedule'],
          repeat: weekly ? DateTimeComponents.dayOfWeekAndTime : null));
    }

    for (final c in commitments) {
      if (c.date != null) {
        soon(c, dateOnly(c.date!), weekly: false);
      } else {
        for (var i = 0; i < 7; i++) {
          final day = addDays(today, i);
          if (c.weekdays & (1 << (day.weekday - 1)) != 0) soon(c, day, weekly: true);
        }
      }
    }
  }
  int byTime(Alarm a, Alarm b) => a.at.compareTo(b.at);
  extra.sort(byTime);
  classes.sort(byTime);
  for (final a in [...extra.take(150), ...classes.take(100)]) {
    out.add(Alarm(
        id: id++, at: a.at, title: a.title, body: a.body, payload: a.payload, actions: a.actions, repeat: a.repeat));
  }
  return out;
}
