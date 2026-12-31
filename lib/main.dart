import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/db/database.dart';
import 'core/db/kv_store.dart';
import 'core/env.dart';
import 'core/providers.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Arabic screens use the digits 0-9.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  if (Env.hasCloud) {
    await Supabase.initialize(
        url: Env.supabaseUrl, publishableKey: Env.supabaseKey);
  }
  final db = AppDatabase();
  final kv = await KvStore.open(db);
  runApp(ProviderScope(
    overrides: [
      dbProvider.overrideWithValue(db),
      kvProvider.overrideWithValue(kv),
      notificationsProvider.overrideWithValue(LocalNotifications()),
    ],
    child: const StudyLifeApp(),
  ));
}
