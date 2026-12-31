import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../ai/ai_services.dart';
import '../ai_tutor/tutor_screen.dart' show styleName;
import 'prefs.dart';
import 'settings_parts.dart';

/// Looks, colours, calendar and how the AI answers.
class PersonaliseScreen extends ConsumerWidget {
  const PersonaliseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final p = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[];

    void pick(String title, int now, ValueChanged<int> save) => openSheet<void>(
        context,
        SheetBody(title: title, children: [
          Builder(
              builder: (c) => ColorDots(
                  colors: subjectColors,
                  value: now,
                  custom: true,
                  onChanged: (v) {
                    save(v);
                    Navigator.pop(c);
                  })),
        ]));
    Widget colour(String title, int now, ValueChanged<int> save) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        trailing: CircleAvatar(radius: 14, backgroundColor: Color(now)),
        onTap: () => pick(title, now, save));
    final levels = {AiLevel.low: l.low, AiLevel.medium: l.medium, AiLevel.high: l.high};

    return Scaffold(
      appBar: AppBar(title: Text(l.personalise)),
      body: ListView(padding: context.page(4, 24), children: [
        SettingsSection(l.appearance, [
          SettingsChoice(l.theme, p.themeMode, {
            ThemeMode.system: l.themeSystem,
            ThemeMode.light: l.themeLight,
            ThemeMode.dark: l.themeDark,
          }, (v) => set('themeMode', v.name)),
          Text(l.colour),
          ColorDots(colors: palettes, value: p.seed, custom: true, onChanged: (v) => set('seed', v)),
          const SizedBox(height: 14),
          SettingsChoice(l.font, p.font, {'Cairo': 'Cairo', 'Tajawal': 'Tajawal', 'system': l.fontSystem}, (v) => set('font', v)),
          Text(l.textSize),
          Slider(
              value: p.textScale,
              min: .85,
              max: 1.4,
              divisions: 11,
              label: '${(p.textScale * 100).round()}%',
              onChanged: (v) => set('textScale', v)),
          SettingsChoice(l.cardStyle, p.cardLook, {
            CardLook.soft: l.cardSoft,
            CardLook.outlined: l.cardOutlined,
            CardLook.flat: l.cardFlat,
          }, (v) => set('cardLook', v.name)),
          SettingsChoice(l.iconSize, p.iconSize, {20: l.small, 24: l.medium, 28: l.large}, (v) => set('iconSize', v)),
          SettingsToggle(l.roundedCards, 'rounded', p.rounded),
          SettingsToggle(l.compact, 'compact', p.compact),
        ]),
        SettingsSection(l.calendarLook, [
          SettingsChoice(l.firstView, p.calendarView,
              {'day': l.day, 'week': l.week, 'month': l.month, 'list': l.checklist}, (v) => set('calendarView', v)),
          SettingsChoice(l.hourHeight, p.hourHeight, {90: l.small, 114: l.medium, 150: l.large}, (v) => set('hourHeight', v)),
          SettingsToggle(l.colorByCategory, 'colorByCategory', p.colorByCategory, hint: l.colorByCategoryHint),
        ]),
        if (subjects.isNotEmpty)
          SettingsSection(l.subjectColours, [
            for (final s in subjects)
              colour(s.name, s.color,
                  (v) => ref.read(repoProvider).saveSubject(id: s.id, name: s.name, color: v, icon: s.icon)),
          ]),
        SettingsSection(l.categoryColours, [
          for (final c in TaskCategory.values)
            colour(l.category(c), p.categoryColor(c), (v) => set('category_${c.name}', v)),
        ]),
        SettingsSection(l.aiAnswers, [
          SettingsChoice(l.answerLanguage, p.aiLanguage, {
            for (final x in AiLanguage.values) x: aiLanguageName(l, x),
          }, (v) => set('aiLanguage', v.name)),
          SettingsChoice(l.teachingStyle, p.aiStyle, {
            for (final x in TutorStyle.values) x.name: styleName(l, x.name),
          }, (v) => set('aiStyle', v)),
          SettingsChoice(l.aiDetail, p.aiDetail, levels, (v) => set('aiDetail', v.name)),
          SettingsChoice(l.aiLength, p.aiLength, levels, (v) => set('aiLength', v.name)),
          SettingsChoice(l.aiTone, p.aiTone, {
            AiTone.friendly: l.toneFriendly,
            AiTone.formal: l.toneFormal,
            AiTone.encouraging: l.toneEncouraging,
          }, (v) => set('aiTone', v.name)),
          SettingsChoice(l.aiTerms, p.aiTerms, {
            AiTerms.english: l.termsEnglish,
            AiTerms.translated: l.termsTranslated,
            AiTerms.both: l.termsBoth,
          }, (v) => set('aiTerms', v.name)),
          SettingsToggle(l.aiVisual, 'aiVisual', p.aiVisual, hint: l.aiVisualHint),
          SettingsToggle(l.aiSpeak, 'aiSpeak', p.aiSpeak),
        ]),
      ]),
    );
  }
}

String aiLanguageName(AppLocalizations l, AiLanguage x) => switch (x) {
      AiLanguage.auto => l.langAuto,
      AiLanguage.english => 'English',
      AiLanguage.msa => l.langMsa,
      AiLanguage.jordanian => l.langJordanian,
      AiLanguage.levantine => l.langLevantine,
      AiLanguage.egyptian => l.langEgyptian,
      AiLanguage.gulf => l.langGulf,
      AiLanguage.iraqi => l.langIraqi,
      AiLanguage.maghrebi => l.langMaghrebi,
      AiLanguage.mixed => l.langMixed,
    };
