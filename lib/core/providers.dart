import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'db/kv_store.dart';
import 'services/notification_service.dart';

/// Replaced with real instances in main() (and with in-memory ones in tests).
final dbProvider = Provider<AppDatabase>((_) => throw UnimplementedError());
final kvProvider = Provider<KvStore>((_) => throw UnimplementedError());
final notificationsProvider =
    Provider<NotificationService>((_) => throw UnimplementedError());

/// The current time. Tests replace it to control the clock.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Emits at every minute change, for countdowns and the "now" marker.
final minuteProvider = StreamProvider<DateTime>((ref) async* {
  final now = ref.watch(clockProvider);
  while (true) {
    final t = now();
    yield t;
    await Future<void>.delayed(
        Duration(milliseconds: 60000 - t.second * 1000 - t.millisecond + 20));
  }
});
