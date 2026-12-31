import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/wide.dart';
import '../authentication/cloud.dart';
import '../library/document_service.dart';
import '../timer/timer_controller.dart';
import 'prefs.dart';
import 'settings_parts.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _erase(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    if (!await confirm(context, l.eraseTitle, l.eraseBody, l.erase)) return;
    // Still signed in, the next sync would download everything again.
    if (ref.read(cloudProvider).signedIn) {
      await ref.read(cloudProvider.notifier).signOut();
    }
    ref.read(timerProvider.notifier).end();
    final kv = ref.read(kvProvider);
    await ref.read(documentServiceProvider).eraseFiles();
    await ref.read(dbProvider).eraseEverything();
    kv.clearCache();
    ref.invalidate(prefsProvider);
    if (context.mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final p = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    final fmt = ref.watch(fmtProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(padding: context.page(4, 24), children: [
        SettingsSection(l.languageAndTime, [
          SettingsChoice(l.language, ref.watch(localeProvider).languageCode, const {'en': 'English', 'ar': 'العربية'}, (v) => set('language', v)),
          SettingsChoice(l.weekStarts, p.weekStart, {
            for (final d in [6, 7, 1]) d: fmt.weekday(DateTime(2024, 1, d)),
          }, (v) => set('weekStart', v)),
          SettingsToggle(l.clock24, 'use24h', p.use24h),
        ]),
        SettingsSection(l.personalise, [
          ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.personaliseHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/personalise')),
        ]),
        SettingsSection(l.schedule, [
          NumberField(label: l.defaultDuration, value: p.defaultDuration, min: 5, max: 300, onChanged: (v) => set('defaultDuration', v)),
          NumberField(label: l.defaultBreak, value: p.defaultBreak, max: 60, onChanged: (v) => set('defaultBreak', v)),
          ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.commitments),
              subtitle: Text(l.commitmentsHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/commitments')),
        ]),
        SettingsSection(l.myData, [
          Text(l.myDataBody),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: context.colors.error),
              onPressed: () => _erase(context, ref),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l.eraseDevice)),
        ]),
      ]),
    );
  }
}
