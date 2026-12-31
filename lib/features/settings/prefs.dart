import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/models.dart';
import '../scheduling/domain/schedule_engine.dart';

enum TimerShape { circle, vertical, horizontal }

enum HomeCard { next, timer, quick, today, stats, deadlines, reminders }

enum CardLook { soft, outlined, flat }

const categoryColors = <TaskCategory, int>{
  TaskCategory.firstStudy: 0xFF7C6BC4,
  TaskCategory.lecture: 0xFF4C7FB0,
  TaskCategory.questions: 0xFFC96A4B,
  TaskCategory.personalStudy: 0xFF5B6FA8,
  TaskCategory.revision: 0xFF3F9E86,
  TaskCategory.examPractice: 0xFFB0607F,
  TaskCategory.assignment: 0xFF9C5BA8,
  TaskCategory.personal: 0xFF5F7480,
  TaskCategory.appointment: 0xFFA97B4F,
  TaskCategory.household: 0xFF8A9A3B,
};

enum AiLanguage { auto, english, msa, jordanian, levantine, egyptian, gulf, iraqi, maghrebi, mixed }

enum AiLevel { low, medium, high }

enum AiTone { friendly, formal, encouraging }

/// Which language scientific terms are given in.
enum AiTerms { english, translated, both }

/// Preferences as an immutable JSON map with typed getters and defaults.
/// Unknown or damaged values fall back to the default.
class AppPrefs {
  const AppPrefs(this._m);
  final Map<String, dynamic> _m;

  T _g<T>(String k, T d) => _m[k] is T ? _m[k] as T : d;
  T _e<T extends Enum>(String k, List<T> values, T d) =>
      values.asNameMap()[_m[k]] ?? d;

  AppPrefs set(String k, Object? v) => AppPrefs({..._m, k: v});
  Map<String, dynamic> toJson() => _m;

  // Appearance
  String? get language => _m['language'] as String?;
  ThemeMode get themeMode => _e('themeMode', ThemeMode.values, ThemeMode.system);
  int get seed => _g('seed', 0xFF7C6BC4);
  String get font => _g('font', 'Cairo');
  double get textScale => _g<num>('textScale', 1).toDouble();
  bool get rounded => _g('rounded', true);
  CardLook get cardLook => _e('cardLook', CardLook.values, CardLook.soft);
  int get iconSize => _g('iconSize', 24);
  bool get compact => _g('compact', false);
  int get weekStart => _g('weekStart', DateTime.sunday);
  bool get use24h => _g('use24h', false);

  // Calendar
  String get calendarView => _g('calendarView', 'day');
  int get hourHeight => _g('hourHeight', 114);
  bool get colorByCategory => _g('colorByCategory', false);
  int categoryColor(TaskCategory c) => _g('category_${c.name}', categoryColors[c]!);

  // AI. The names are sent to the server, which knows only these values.
  AiLanguage get aiLanguage => _e('aiLanguage', AiLanguage.values, AiLanguage.auto);
  AiLevel get aiDetail => _e('aiDetail', AiLevel.values, AiLevel.medium);
  AiLevel get aiLength => _e('aiLength', AiLevel.values, AiLevel.medium);
  AiTone get aiTone => _e('aiTone', AiTone.values, AiTone.friendly);
  AiTerms get aiTerms => _e('aiTerms', AiTerms.values, AiTerms.both);
  bool get aiVisual => _g('aiVisual', false);
  String get aiStyle => _g('aiStyle', 'simple');
  bool get aiSpeak => _g('aiSpeak', false);
  /// Speech input language: Arabic or English. Follows the app until chosen.
  bool voiceArabic(String app) => _g('voice', app) == 'ar';
  Map<String, Object?> get forAi => {
        'language': aiLanguage.name,
        'app': language ?? 'en',
        'detail': aiDetail.name,
        'length': aiLength.name,
        'tone': aiTone.name,
        'terms': aiTerms.name,
        'visual': aiVisual,
      };

  // Home
  List<HomeCard> get homeOrder {
    final saved = [
      for (final n in _g<List<dynamic>>('homeOrder', const []))
        ?HomeCard.values.asNameMap()[n],
    ];
    return [...saved, ...HomeCard.values.where((c) => !saved.contains(c))];
  }

  Set<HomeCard> get homeHidden => {
        for (final n in _g<List<dynamic>>('homeHidden', const []))
          ?HomeCard.values.asNameMap()[n],
      };

  // Scheduling
  int get defaultDuration => _g('defaultDuration', 45);
  int get defaultBreak => _g('defaultBreak', 10);
  int get maxDailyStudy => _g('maxDailyStudy', 360);

  /// Minutes [start, end] by weekday; a day that is off has no entry.
  Map<int, List<DayWindow>> get hours => {
        for (var d = 1; d <= 7; d++)
          if (dayOn(d)) d: [DayWindow(dayStart(d), dayEnd(d))],
      };
  bool dayOn(int d) => _g('day${d}On', true);
  int dayStart(int d) => _g('day${d}Start', 16 * 60);
  int dayEnd(int d) => _g('day${d}End', 22 * 60);

  // Timer
  TimerShape get timerShape => _e('timerShape', TimerShape.values, TimerShape.circle);
  int get focusColor => _g('focusColor', 0xFF7C6BC4);
  int get breakColor => _g('breakColor', 0xFF3F9E86);
  int get focusMin => _g('focusMin', 25);
  int get breakMin => _g('breakMin', 5);
  int get longBreakMin => _g('longBreakMin', 15);
  int get rounds => _g('rounds', 4);
  bool get autoBreak => _g('autoBreak', true);
  bool get autoNext => _g('autoNext', false);
  bool get timerSound => _g('timerSound', true);
  bool get timerVibrate => _g('timerVibrate', true);

  /// Minutes before the end to warn; 0 = no warning.
  int get warnMin => _g('warnMin', 0);

  // Notifications
  bool get huaweiTipDone => _g('huaweiTipDone', false);
  bool get taskStartAlarm => _g('taskStartAlarm', true);
  bool get taskEndAlarm => _g('taskEndAlarm', false);
  bool get breakEndAlarm => _g('breakEndAlarm', false);
  /// Exams, deadlines and revisions: the day before or on the day, at this minute.
  /// Before every class and busy time.
  bool get classAlarm => _g('classAlarm', false);
  int get classLead => _g('classLead', 10);
  bool get studyReminders => _g('studyReminders', true);
  int get remindAt => _g('remindAt', 17 * 60);
  int get snoozeMin => _g('snoozeMin', 10);
}

class PrefsNotifier extends Notifier<AppPrefs> {
  static const _key = 'prefs';

  @override
  AppPrefs build() => AppPrefs(ref.watch(kvProvider).readJson(_key) ?? {});

  void set(String key, Object? value) => setAll({key: value});

  void setAll(Map<String, Object?> values) {
    var p = state;
    values.forEach((k, v) => p = p.set(k, v));
    state = p;
    ref.read(kvProvider).write(_key, jsonEncode(p.toJson()));
  }
}

final prefsProvider =
    NotifierProvider<PrefsNotifier, AppPrefs>(PrefsNotifier.new);
