import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/core/db/kv_store.dart';
import 'package:study_life_organizer/core/providers.dart';
import 'package:study_life_organizer/core/services/notification_service.dart';
import 'package:study_life_organizer/data/repository.dart';
import 'package:study_life_organizer/features/ai/ai_client.dart';
import 'package:study_life_organizer/features/library/document_service.dart';

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(DatabaseConnection(
    NativeDatabase.memory(),
    closeStreamsSynchronously: true));
}

/// Monday, 16:10.
final monday = DateTime(2027, 1, 4, 16, 10);

class TestClock {
  DateTime now = monday;
  void pass(int minutes) => now = now.add(Duration(minutes: minutes));
}

class FakeNotifications implements NotificationService {
  List<Alarm> alarms = [];
  TimerAlarm? timerNow;
  List<TimerAlarm> timerLater = [];
  bool allowed = true;
  void Function(String, Map<String, dynamic>)? tap;

  @override
  Future<void> init(onTap) async => tap = onTap;
  @override
  Future<bool> canNotify() async => allowed;
  @override
  Future<bool> canBeExact() async => allowed;
  @override
  Future<void> askNotify() async => allowed = true;
  @override
  Future<void> askExact() async => allowed = true;
  @override
  Future<void> syncAlarms(List<Alarm> a, ActionLabels labels) async => alarms = a;
  @override
  Future<void> cancelSnooze(String taskId) async {}
  @override
  Future<void> showTimer(TimerAlarm? now, List<TimerAlarm> later,
      {required bool sound, required bool vibrate}) async {
    timerNow = now;
    timerLater = later;
  }
}

/// Answers each job with the JSON given for it.
class FakeAi implements AiClient {
  @override
  AiError? blocked;
  @override
  bool manual = false;
  final answers = <String, Map<String, dynamic>>{};
  List<String> chatParts = [];
  AiError? fails;
  final asked = <(String, Map<String, Object?>)>[];

  @override
  Future<Map<String, dynamic>> job(String name, Map<String, Object?> input) async {
    asked.add((name, jsonDecode(jsonEncode(input)) as Map<String, dynamic>));
    if (fails != null) throw AiException(fails!);
    return answers[name]!;
  }

  @override
  Stream<String> chat(Map<String, Object?> input) async* {
    asked.add(('chat', jsonDecode(jsonEncode(input)) as Map<String, dynamic>));
    yield* Stream.fromIterable(chatParts);
    if (fails != null) throw AiException(fails!);
  }
}

final ai = FakeAi();

Future<List<Override>> overrides(
        AppDatabase db, FakeNotifications n, TestClock clock) async =>
    [
      dbProvider.overrideWithValue(db),
      kvProvider.overrideWithValue(await KvStore.open(db)),
      notificationsProvider.overrideWithValue(n),
      clockProvider.overrideWithValue(() => clock.now),
      aiProvider.overrideWithValue(ai),
      filesRootProvider.overrideWith((_) async => Directory.systemTemp.createTempSync('files')),
      minuteProvider.overrideWith((_) => Stream.value(clock.now)),
    ];

TasksCompanion task(String id,
        {int min = 45,
        int rest = 10,
        DateTime? start,
        DateTime? deadline,
        bool locked = false,
        String category = 'firstStudy',
        String? subject,
        String? title}) =>
    TasksCompanion(
        id: Value(id),
        title: Value(title ?? 'Task $id'),
        category: Value(category),
        subjectId: Value(subject),
        durationMin: Value(min),
        breakAfterMin: Value(rest),
        startAt: Value(start),
        deadline: Value(deadline),
        locked: Value(locked));

Repository repoOf(AppDatabase db, TestClock clock) =>
    Repository(db, () => clock.now);
