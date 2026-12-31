import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../core/services/pip.dart';
import '../core/widgets/common.dart';
import '../data/repository.dart';
import '../data/store.dart';
import '../features/ai/ai_client.dart';
import '../features/authentication/cloud.dart';
import '../features/library/document_service.dart';
import '../features/reminders/alarm_planner.dart';
import '../features/scheduling/domain/schedule_engine.dart';
import '../features/scheduling/schedule_service.dart';
import '../features/scheduling/ui/review_sheet.dart';
import '../features/settings/prefs.dart';
import '../features/timer/timer_controller.dart';
import '../features/timer/ui/timer_shapes.dart';
import '../features/updates/update_dialog.dart';
import '../features/updates/updater.dart';
import 'localization.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Whether Android lets the app notify and use exact alarms. Refreshed when
/// the app returns, because the user changes this in system settings.
final permissionsProvider = FutureProvider<({bool notify, bool exact})>((ref) async {
  final n = ref.watch(notificationsProvider);
  return (notify: await n.canNotify(), exact: await n.canBeExact());
});

class StudyLifeApp extends ConsumerStatefulWidget {
  const StudyLifeApp({super.key});
  @override
  ConsumerState<StudyLifeApp> createState() => _StudyLifeAppState();
}

class _StudyLifeAppState extends ConsumerState<StudyLifeApp>
    with WidgetsBindingObserver {
  late final _router = buildRouter(ref.read(rootNavigatorProvider));
  Timer? _alarmDelay;
  Timer? _syncDelay;
  DateTime? _updateCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(notificationsProvider).init(_onNotification).then((_) {
      if (!mounted) return;
      _planAlarms();
      ref.read(timerProvider.notifier).renew();
    });
    // Any change to these decides which alarms must exist.
    for (final p in [allTasksProvider, remindersProvider, examsProvider, revisionsProvider, habitsProvider, habitLogsProvider,
      commitmentsProvider]) {
      ref.listenManual(p, (_, _) => _changed());
    }
    // These don't ring, they only need to reach the cloud.
    for (final p in [
      subjectsProvider, lessonsProvider, foldersProvider, documentsProvider, notesProvider, //
      collectionItemsProvider, studioItemsProvider, flashcardsProvider, cardReviewsProvider, quizzesProvider,
      allQuestionsProvider, attemptsProvider, listsProvider, allListItemsProvider, conversationsProvider,
    ]) {
      ref.listenManual(p, (_, _) => _syncSoon());
    }
    ref.read(documentServiceProvider).readPending();
    ref.listenManual(prefsProvider, (_, _) => _planAlarms());
    ref.listenManual(permissionsProvider, (_, _) => _planAlarms());
    ref.read(timerProvider);
    ref.read(cloudProvider.notifier).sync();
    _checkUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _alarmDelay?.cancel();
    _syncDelay?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(timerProvider.notifier).renew();
    ref.invalidate(minuteProvider);
    ref.invalidate(permissionsProvider);
    _planAlarms();
    ref.read(cloudProvider.notifier).sync();
    _checkUpdate();
  }

  /// At every start, and at most every 6 hours while the app stays open.
  Future<void> _checkUpdate() async {
    final now = ref.read(clockProvider)();
    final last = _updateCheck;
    if (last != null && now.difference(last) < const Duration(hours: 6)) return;
    _updateCheck = now;
    final AppUpdate? found;
    try {
      found = await ref.read(updaterProvider).check();
    } on Exception {
      // Not worth a message; tried again when the app is next opened.
      _updateCheck = null;
      return;
    }
    final at = ref.read(rootNavigatorProvider).currentContext;
    final update = found;
    if (update == null || !mounted || at == null || !at.mounted) return;
    await showDialog<void>(context: at, barrierDismissible: false, builder: (_) => UpdateDialog(update));
  }

  void _changed() {
    _planAlarms();
    _syncSoon();
  }

  void _syncSoon() {
    if (!ref.read(cloudProvider).signedIn) return;
    _syncDelay?.cancel();
    _syncDelay = Timer(const Duration(seconds: 8),
        () => ref.read(cloudProvider.notifier).sync());
  }

  void _planAlarms() {
    _alarmDelay?.cancel();
    _alarmDelay = Timer(const Duration(milliseconds: 600), () {
      final tasks = ref.read(allTasksProvider).valueOrNull;
      final reminders = ref.read(remindersProvider).valueOrNull;
      if (tasks == null || reminders == null) return;
      final l = ref.read(stringsProvider);
      ref.read(notificationsProvider).syncAlarms(
            planAlarms(
              tasks: tasks,
              reminders: reminders,
              prefs: ref.read(prefsProvider),
              now: ref.read(clockProvider)(),
              exams: ref.read(examsProvider).valueOrNull ?? const [],
              revisions: ref.read(revisionsProvider).valueOrNull ?? const [],
              habits: ref.read(habitsProvider).valueOrNull ?? const [],
              habitLogs: ref.read(habitLogsProvider).valueOrNull ?? const [],
              commitments: ref.read(commitmentsProvider).valueOrNull ?? const [],
              texts: AlarmTexts(
                  classSoon: l.startsIn(l.mins(ref.read(prefsProvider).classLead)),
                  start: l.alarmStart, end: l.alarmEnd, breakOver: l.breakOver,
                  exam: l.alarmExam, deadline: l.alarmDeadline, revision: l.alarmRevision, habit: l.alarmHabit),
            ),
            {
              'start': l.startTask,
              'done': l.markDone,
              'snooze': l.snooze,
              'postpone': l.postpone,
              'schedule': l.openSchedule,
              'material': l.openMaterial,
            },
          );
    });
  }

  Future<void> _onNotification(String action, Map<String, dynamic> p) async {
    final id = p['id'] as String?;
    switch (p['kind']) {
      case 'timer':
        _router.go('/home');
        unawaited(_router.push('/timer'));
      case 'class':
        _router.go('/schedule');
      case 'task' when id != null:
        final repo = ref.read(repoProvider);
        final task = await repo.task(id);
        if (task == null) return;
        await ref.read(notificationsProvider).cancelSnooze(id);
        if (action == 'done') {
          await repo.setDone(id, true);
          _router.go('/schedule');
        } else if (action == 'start') {
          ref.read(timerProvider.notifier).startSchedule([task]);
          _router.go('/home');
          unawaited(_router.push('/timer'));
        } else if (action == 'material' && task.documentId != null) {
          _router.go('/home');
          unawaited(_router.push('/document/${task.documentId}'));
        } else {
          _router.go('/schedule');
          if (action == 'postpone') await _postpone(id);
        }
      case 'habit' when id != null:
        if (action == 'done') {
          final repo = ref.read(repoProvider);
          await repo.setHabitDone(id, dateOnly(ref.read(clockProvider)()), true);
          await ref.read(notificationsProvider).cancelSnooze(id);
        }
        _router.go('/home');
        unawaited(_router.push('/life'));
      case 'exam' when id != null:
        _router.go('/home');
        unawaited(_router.push('/exam/$id'));
      case 'revision':
        _router.go(action == 'schedule' ? '/schedule' : '/home');
        if (action != 'schedule') unawaited(_router.push('/revision'));
      case 'reminder':
        _router.go('/home');
        unawaited(_router.push('/reminders'));
    }
  }

  /// Offers the next free time, at least an hour from now.
  Future<void> _postpone(String id) async {
    await ref.read(allTasksProvider.future);
    final at = _router.routerDelegate.navigatorKey.currentContext;
    if (at == null || !at.mounted) return;
    final from = ref.read(clockProvider)().add(const Duration(hours: 1));
    await reviewProposal(
        at, ref, ref.read(scheduleServiceProvider).propose(ids: {id}, from: from, lastDay: addDays(from, 7)));
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(prefsProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l.appName,
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: buildTheme(prefs, Brightness.light),
      darkTheme: buildTheme(prefs, Brightness.dark),
      themeMode: prefs.themeMode,
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        // The app's own size setting works on top of the phone's.
        final scale = (media.textScaler.scale(14) / 14 * prefs.textScale).clamp(.8, 1.8);
        return MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear(scale)),
            child: ref.watch(pipProvider) ? const FloatingTimer() : child!);
      },
    );
  }
}
