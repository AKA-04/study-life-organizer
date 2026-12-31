import 'package:flutter/material.dart';

import '../../features/settings/prefs.dart';

/// Starting palettes. Any other colour can be picked in Settings.
const palettes = <int>[
  0xFF7C6BC4, // lavender
  0xFFB0607F, // dusty pink
  0xFF4C7FB0, // light blue
  0xFF3F9E86, // mint
  0xFFA97B4F, // warm beige
];

const subjectColors = <int>[
  0xFF7C6BC4, 0xFFB0607F, 0xFF4C7FB0, 0xFFA97B4F, //
  0xFFC96A4B, 0xFF8A9A3B, 0xFF5B6FA8, 0xFF9C5BA8, 0xFF5F7480, 0xFF3F9E86,
];

const subjectIcons = <String, IconData>{
  'book': Icons.menu_book_rounded,
  'calc': Icons.calculate_rounded,
  'science': Icons.science_rounded,
  'bio': Icons.biotech_rounded,
  'code': Icons.code_rounded,
  'language': Icons.translate_rounded,
  'history': Icons.account_balance_rounded,
  'globe': Icons.public_rounded,
  'art': Icons.palette_rounded,
  'music': Icons.music_note_rounded,
  'health': Icons.favorite_rounded,
  'law': Icons.gavel_rounded,
};

/// Sizes that follow the user's shape and density choices.
class AppShape extends ThemeExtension<AppShape> {
  const AppShape(this.radius, this.gap, this.prefs);
  final double radius;
  final double gap;
  final AppPrefs prefs;

  @override
  AppShape copyWith() => this;
  @override
  AppShape lerp(AppShape? other, double t) => t < .5 ? this : other ?? this;
}

/// Black or white, whichever reads better on [c].
Color inkOn(Color c) => c.computeLuminance() > .18 ? Colors.black : Colors.white;

extension ThemeX on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  AppShape get shape => Theme.of(this).extension<AppShape>()!;
}

ThemeData buildTheme(AppPrefs p, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
      seedColor: Color(p.seed), brightness: brightness);
  // Page tinted, cards lighter than the page: cards read without outlines.
  final scheme = dark
      ? base
      : base.copyWith(
          surface: Color.alphaBlend(
              base.primary.withValues(alpha: .045), const Color(0xFFFCFBFD)),
          surfaceContainerLow: Colors.white,
        );
  final r = p.rounded ? 22.0 : 6.0;
  final small = p.rounded ? 14.0 : 4.0;
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(small));
  final t = ThemeData(
    colorScheme: scheme,
    fontFamily: p.font == 'system' ? null : p.font,
    visualDensity: p.compact ? VisualDensity.compact : VisualDensity.standard,
  );
  final text = t.textTheme;
  return t.copyWith(
    // Filled icon buttons only pick their own colour while this one is the default.
    iconTheme: t.iconTheme.copyWith(size: p.iconSize.toDouble()),
    scaffoldBackgroundColor: scheme.surface,
    extensions: [AppShape(r, p.compact ? 8 : 14, p)],
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      height: p.compact ? 62 : 72,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(small),
          borderSide: BorderSide(color: scheme.outlineVariant)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(small),
          borderSide: BorderSide(color: scheme.outlineVariant)),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            shape: rounded, minimumSize: const Size(64, 48))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            shape: rounded, minimumSize: const Size(64, 48))),
    chipTheme: t.chipTheme.copyWith(shape: rounded),
    dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r))),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(r))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
