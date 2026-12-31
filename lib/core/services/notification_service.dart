import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One alarm the app wants to exist.
class Alarm {
  const Alarm({
    required this.id,
    required this.at,
    required this.title,
    this.body,
    this.payload = const {},
    this.repeat,
    this.actions = const ['snooze'],
  });

  final int id;
  final DateTime at;
  final String title;
  final String? body;
  final Map<String, dynamic> payload;
  final DateTimeComponents? repeat;
  /// Buttons, by name. Android shows at most three.
  final List<String> actions;
}

/// The text of each button, by name.
typedef ActionLabels = Map<String, String>;

/// What the timer shows in the notification shade while it runs.
class TimerAlarm {
  const TimerAlarm(this.at, this.title, this.body, {this.countdownTo});
  final DateTime at;
  final String title;
  final String body;

  /// Set when another segment starts by itself: its live countdown is shown.
  final DateTime? countdownTo;
}

/// The seam between app logic and Android. Tests use a fake.
abstract class NotificationService {
  Future<void> init(void Function(String action, Map<String, dynamic> payload) onTap);
  Future<bool> canNotify();
  Future<bool> canBeExact();
  Future<void> askNotify();
  Future<void> askExact();
  Future<void> syncAlarms(List<Alarm> alarms, ActionLabels labels);
  Future<void> cancelSnooze(String taskId);
  Future<void> showTimer(TimerAlarm? now, List<TimerAlarm> later,
      {required bool sound, required bool vibrate});
}

const _snoozeBase = 900000;
const _timerNow = 1;
const _timerLaterFirst = 10;
const _timerLaterLast = 99;
const firstAlarmId = 1000;

int snoozeId(String key) => _snoozeBase + (_stableHash(key) % 90000);

/// String.hashCode may change between runs; alarm ids must not.
int _stableHash(String s) =>
    s.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

Future<void> _setLocalZone() async {
  tzdata.initializeTimeZones();
  try {
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
  } on Object {
    // Unknown zone name: one-shot alarms still fire at the right instant.
  }
}

/// Runs in its own isolate when "Snooze" is tapped, even if the app is closed.
@pragma('vm:entry-point')
Future<void> onBackgroundAction(NotificationResponse r) async {
  if (r.actionId != 'snooze' || r.payload == null) return;
  DartPluginRegistrant.ensureInitialized();
  await _setLocalZone();
  final p = jsonDecode(r.payload!) as Map<String, dynamic>;
  final minutes = p['snooze'] as int? ?? 10;
  final plugin = FlutterLocalNotificationsPlugin();
  final android = plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  final exact = await android?.canScheduleExactNotifications() ?? false;
  await plugin.zonedSchedule(
    id: snoozeId(p['id'] as String? ?? '${r.id}'),
    title: p['title'] as String?,
    body: p['body'] as String?,
    payload: r.payload,
    scheduledDate: tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes)),
    notificationDetails: LocalNotifications.details(
        (p['labels'] as Map).cast<String, String>()),
    androidScheduleMode: exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

class LocalNotifications implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> init(
      void Function(String action, Map<String, dynamic> payload) onTap) async {
    await _setLocalZone();
    void handle(NotificationResponse r) {
      if (r.payload == null) return;
      onTap(r.actionId ?? 'open',
          jsonDecode(r.payload!) as Map<String, dynamic>);
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false),
      ),
      onDidReceiveNotificationResponse: handle,
      onDidReceiveBackgroundNotificationResponse: onBackgroundAction,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      final r = launch!.notificationResponse;
      if (r != null) handle(r);
    }
  }

  @override
  Future<bool> canNotify() async =>
      await _android?.areNotificationsEnabled() ?? true;

  @override
  Future<bool> canBeExact() async =>
      await _android?.canScheduleExactNotifications() ?? true;

  @override
  Future<void> askNotify() async {
    final granted = await _android?.requestNotificationsPermission();
    // After two refusals Android stops asking; only its settings page helps.
    if (granted == false) await _android?.openAppNotificationSettings();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  @override
  Future<void> askExact() async => _android?.requestExactAlarmsPermission();

  static NotificationDetails details(ActionLabels actions) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Task alarms and reminders',
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            for (final e in actions.entries)
              AndroidNotificationAction(e.key, e.value, showsUserInterface: e.key != 'snooze'),
          ],
        ),
        iOS: const DarwinNotificationDetails(),
      );

  /// Runs calls one after another so two quick changes can't interleave.
  Future<void> _serial(Future<void> Function() job) =>
      _queue = _queue.then((_) => job()).catchError((Object e) {
        debugPrint('Notifications: $e');
      });

  Future<AndroidScheduleMode> _mode() async => await canBeExact()
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Future<void> syncAlarms(List<Alarm> alarms, ActionLabels labels) =>
      _serial(() async {
        final wanted = alarms.map((a) => a.id).toSet();
        for (final p in await _plugin.pendingNotificationRequests()) {
          if (p.id >= firstAlarmId &&
              p.id < _snoozeBase &&
              !wanted.contains(p.id)) {
            await _plugin.cancel(id: p.id);
          }
        }
        final mode = await _mode();
        for (final a in alarms) {
          await _plugin.zonedSchedule(
            id: a.id,
            title: a.title,
            body: a.body,
            payload: jsonEncode({
              ...a.payload,
              'title': a.title,
              'body': a.body,
              'labels': {for (final x in a.actions) x: labels[x]!},
            }),
            scheduledDate: tz.TZDateTime.from(a.at, tz.local),
            notificationDetails: details({for (final x in a.actions) x: labels[x]!}),
            androidScheduleMode: mode,
            matchDateTimeComponents: a.repeat,
          );
        }
      });

  @override
  Future<void> cancelSnooze(String taskId) =>
      _serial(() => _plugin.cancel(id: snoozeId(taskId)));

  @override
  Future<void> showTimer(TimerAlarm? now, List<TimerAlarm> later,
          {required bool sound, required bool vibrate}) =>
      _serial(() async {
        await _plugin.cancel(id: _timerNow);
        for (final p in await _plugin.pendingNotificationRequests()) {
          if (p.id >= _timerLaterFirst && p.id <= _timerLaterLast) {
            await _plugin.cancel(id: p.id);
          }
        }
        if (now != null) {
          await _plugin.show(
              id: _timerNow,
              title: now.title,
              body: now.body,
              payload: '{"kind":"timer"}',
              notificationDetails: _timer(now, quiet: true));
        }
        final mode = await _mode();
        final from = DateTime.now();
        for (var i = 0;
            i < later.length && i <= _timerLaterLast - _timerLaterFirst;
            i++) {
          if (!later[i].at.isAfter(from)) continue;
          await _plugin.zonedSchedule(
            id: _timerLaterFirst + i,
            title: later[i].title,
            body: later[i].body,
            payload: '{"kind":"timer"}',
            scheduledDate: tz.TZDateTime.from(later[i].at, tz.local),
            notificationDetails:
                _timer(later[i], sound: sound, vibrate: vibrate),
            androidScheduleMode: mode,
          );
        }
      });

  /// Android fixes sound and vibration per channel, so each combination has
  /// its own. A countdown removes itself when the segment is over.
  NotificationDetails _timer(TimerAlarm a,
      {bool quiet = false, bool sound = true, bool vibrate = true}) {
    final countdown = a.countdownTo;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        quiet ? 'timer_running' : 'timer_${sound ? 's' : ''}${vibrate ? 'v' : ''}_',
        quiet
            ? 'Running timer'
            : 'Timer alerts${sound ? ' · sound' : ''}${vibrate ? ' · vibration' : ''}',
        importance: quiet ? Importance.low : Importance.max,
        priority: quiet ? Priority.low : Priority.high,
        playSound: !quiet && sound,
        enableVibration: !quiet && vibrate,
        category: quiet
            ? AndroidNotificationCategory.progress
            : AndroidNotificationCategory.alarm,
        ongoing: quiet,
        autoCancel: !quiet,
        usesChronometer: countdown != null,
        chronometerCountDown: countdown != null,
        when: countdown?.millisecondsSinceEpoch,
        timeoutAfter: countdown?.difference(a.at).inMilliseconds,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }
}
