import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/features/settings/prefs.dart';
import 'package:study_life_organizer/features/updates/updater.dart';

import 'app_harness.dart';

class FakeUpdater extends Updater {
  AppUpdate? found = AppUpdate('0.2.0', Uri.parse('https://example.com/a.apk'), 50000000);
  int checks = 0;
  bool offline = false;
  var download = StreamController<double>();
  @override
  Future<AppUpdate?> check() async {
    checks++;
    if (offline) throw Exception();
    return found;
  }

  @override
  Stream<double> install(AppUpdate update) => (download = StreamController<double>()).stream;
}

Map<String, Object?> release(String tag, List<String> files) => {
      'tag_name': tag,
      'assets': [for (final f in files) {'name': f, 'size': 9, 'browser_download_url': 'https://example.com/$f'}],
    };

void main() {
  setUpAll(loadFonts);

  test('versions compare as numbers', () {
    expect(isNewer('v0.1.10', '0.1.9'), isTrue);
    expect(isNewer('v1.0.0', '0.9.9'), isTrue);
    expect(isNewer('v0.1.1', '0.1.1'), isFalse);
    expect(isNewer('v0.1.0', '0.1.1'), isFalse);
    expect(isNewer('nightly', '0.1.1'), isFalse);
  });

  test('a release gives the file for this device, or nothing', () {
    const both = ['app-armeabi-v7a-release.apk', 'app-arm64-v8a-release.apk'];
    AppUpdate? read(Object? json, [List<String> abis = const ['arm64-v8a', 'armeabi-v7a']]) =>
        readRelease(json, installed: '0.1.1', abis: abis);
    final u = read(release('v0.1.2', both))!;
    expect(u.version, '0.1.2');
    expect(u.apk.path, '/app-arm64-v8a-release.apk');
    expect(read(release('v0.1.2', both), ['armeabi-v7a'])!.apk.path, '/app-armeabi-v7a-release.apk');
    expect(read(release('v0.1.2', both), ['x86']), isNull);
    expect(read(release('v0.1.2', [])), isNull);
    expect(read(release('v0.1.1', both)), isNull);
    expect(read({'message': 'rate limit'}), isNull);
    expect(read([]), isNull);
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('the pop-up downloads, can fail and be tried again ($lang)', (t) async {
      final fake = FakeUpdater();
      await openApp(t, {'language': lang, 'textScale': 1.4}, updater: fake);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('0.2.0'), findsOneWidget);
      await t.tap(find.byType(FilledButton).last);
      fake.download.add(.42);
      await settle(t);
      expect(find.textContaining('42%'), findsOneWidget);
      fake.download.addError(Exception());
      await settle(t);
      expect(find.byType(LinearProgressIndicator).hitTestable(), findsNothing);
      await t.tap(find.text(lang == 'en' ? 'Try again' : 'حاول مجددًا'));
      await settle(t);
      expect(find.textContaining('0%'), findsWidgets);
      unawaited(fake.download.close());
      await settle(t);
      if (lang == 'en') expect(find.textContaining('Finish in the Android window'), findsOneWidget);
      await t.tap(find.text(lang == 'en' ? 'Later' : 'لاحقًا'));
      await settle(t);
      expect(find.byType(AlertDialog), findsNothing);
      expect(box.read(prefsProvider).textScale, 1.4);
      await closeApp(t);
    });
  }

  testWidgets('checks at start, then at most every 6 hours; quiet when up to date', (t) async {
    final fake = FakeUpdater()..found = null;
    await openApp(t, {'language': 'en'}, updater: fake);
    expect(find.byType(AlertDialog), findsNothing);
    Future<void> comeBack() async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(t);
    }

    clock.pass(60);
    await comeBack();
    expect(fake.checks, 1);
    clock.pass(320);
    await comeBack();
    expect(fake.checks, 2);

    // A failed check doesn't count: the next return tries again.
    clock.pass(400);
    fake.offline = true;
    await comeBack();
    fake
      ..offline = false
      ..found = AppUpdate('0.2.0', Uri.parse('https://example.com/a.apk'), 1);
    expect(find.byType(AlertDialog), findsNothing);
    await comeBack();
    expect(fake.checks, 4);
    expect(find.byType(AlertDialog), findsOneWidget);
    await closeApp(t);
  });
}
