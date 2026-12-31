import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/prefs.dart';
import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// The language in use: the saved choice, or the phone's when it is Arabic,
/// otherwise English.
final localeProvider = Provider<Locale>((ref) {
  final saved = ref.watch(prefsProvider.select((p) => p.language));
  final code =
      saved ?? WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return Locale(code == 'ar' ? 'ar' : 'en');
});

/// Strings for code without a BuildContext, such as notifications.
final stringsProvider = Provider<AppLocalizations>(
    (ref) => lookupAppLocalizations(ref.watch(localeProvider)));
