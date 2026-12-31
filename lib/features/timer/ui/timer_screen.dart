import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/services/pip.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/wide.dart';
import '../../../data/models.dart';
import '../../../data/repository.dart';
import '../../dashboard/home_screen.dart' show PermissionBanner;
import '../../scheduling/domain/schedule_engine.dart';
import '../../scheduling/schedule_service.dart';
import '../../scheduling/ui/review_sheet.dart';
import '../../settings/prefs.dart';
import '../domain/timer_run.dart';
import '../timer_controller.dart';
import 'timer_shapes.dart';

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});
  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen> {
  var _full = false;

  void _setFull(bool v) {
    setState(() => _full = v);
    SystemChrome.setEnabledSystemUIMode(
        v ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    if (_full) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final run = ref.watch(timerProvider);
    final active = run != null && run.status != TimerStatus.finished;
    if (_full && active) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, _) => _setFull(false),
        child: Scaffold(
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _setFull(false),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(children: [
                  Expanded(child: Center(child: TimerFace(run: run, shape: ref.watch(prefsProvider).timerShape))),
                  Text(l.tapToLeave, style: TextStyle(color: context.colors.onSurfaceVariant)),
                ]),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l.focusTimer),
        actions: [
          if (active && (ref.watch(pipSupportedProvider).valueOrNull ?? false))
            IconButton(
                tooltip: l.floatingTimer,
                onPressed: () async {
                  if (!await ref.read(pipProvider.notifier).enter() && context.mounted) {
                    showMessage(context, l.floatingOff);
                  }
                },
                icon: const Icon(Icons.picture_in_picture_alt_rounded)),
          if (active)
            IconButton(
                tooltip: l.fullScreen,
                onPressed: () => _setFull(true),
                icon: const Icon(Icons.fullscreen_rounded)),
          IconButton(
              tooltip: l.timerSettings,
              onPressed: () => showModalBottomSheet<void>(
                  useRootNavigator: true,
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => const _TimerSettings()),
              icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      body: active
          ? _Running(run)
          : run != null ? const _Finished() : const _Setup(),
    );
  }
}

class _Finished extends ConsumerWidget {
  const _Finished();
  @override
  Widget build(BuildContext context, WidgetRef ref) => EmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: context.l.timerAllDone,
        body: context.l.sessionSaved,
        action: FilledButton(
            onPressed: ref.read(timerProvider.notifier).end,
            child: Text(context.l.newSession)),
      );
}

enum _Mode { pomodoro, schedule, manual }

class _Setup extends ConsumerStatefulWidget {
  const _Setup();
  @override
  ConsumerState<_Setup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<_Setup> {
  var _mode = _Mode.pomodoro;
  late var _focus = ref.read(prefsProvider).focusMin;
  late var _rest = ref.read(prefsProvider).breakMin;
  String? _subject;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    final timer = ref.read(timerProvider.notifier);
    final fmt = ref.watch(fmtProvider);
    final today = ref
        .watch(dayTasksProvider(dateOnly(ref.read(clockProvider)())))
        .where((t) => !t.done)
        .toList();
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? const <Subject>[];
    return PageWidth(child: Column(children: [
      Expanded(
        child: ListView(padding: context.page(4, 16), children: [
          const PermissionBanner(),
          SegmentedButton<_Mode>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: _Mode.pomodoro, label: Text(l.pomodoro)),
              ButtonSegment(value: _Mode.schedule, label: Text(l.mySchedule)),
              ButtonSegment(value: _Mode.manual, label: Text(l.manual)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          SizedBox(height: context.shape.gap),
          if (_mode == _Mode.schedule)
            SoftCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.scheduleModeHint, style: TextStyle(color: context.colors.onSurfaceVariant)),
                const SizedBox(height: 8),
                if (today.isEmpty) Text(l.nothingToday),
                for (final t in today)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.title),
                    subtitle: Text('${fmt.range(t.startAt!, t.endAt!)}\n${l.durationAndBreak(l.mins(t.durationMin), l.mins(t.breakAfterMin))}'),
                    trailing: IconButton(
                        tooltip: l.startFromHere,
                        onPressed: () => timer.startSchedule(today.sublist(today.indexOf(t))),
                        icon: const Icon(Icons.play_arrow_rounded)),
                  ),
              ]),
            )
          else
            SoftCard(
              child: Column(children: [
                if (_mode == _Mode.manual) ...[
                  NumberField(label: l.focusTime, value: _focus, min: 1, max: 300, onChanged: (v) => setState(() => _focus = v)),
                  NumberField(label: l.breakTime, value: _rest, max: 120, onChanged: (v) => setState(() => _rest = v)),
                ] else ...[
                  NumberField(label: l.focusTime, value: prefs.focusMin, min: 1, max: 180, onChanged: (v) => set('focusMin', v)),
                  NumberField(label: l.breakTime, value: prefs.breakMin, min: 1, max: 60, onChanged: (v) => set('breakMin', v)),
                  NumberField(label: l.longBreak, value: prefs.longBreakMin, min: 1, max: 120, onChanged: (v) => set('longBreakMin', v)),
                  NumberField(label: l.rounds, value: prefs.rounds, min: 1, max: 12, step: 1, format: (n) => '$n', onChanged: (v) => set('rounds', v)),
                ],
                if (subjects.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _subject,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.subject),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.none)),
                      for (final s in subjects) DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ],
                    onChanged: (v) => setState(() => _subject = v),
                  ),
              ]),
            ),
        ]),
      ),
      if (_mode != _Mode.schedule || today.isNotEmpty)
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => switch (_mode) {
                _Mode.pomodoro => timer.startPomodoro(subjectId: _subject),
                _Mode.schedule => timer.startSchedule(today),
                _Mode.manual => timer.startManual(focusMin: _focus, breakMin: _rest, subjectId: _subject),
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l.start),
            ),
          ),
        ),
    ]));
  }
}

class _Running extends ConsumerWidget {
  const _Running(this.run);
  final TimerRun run;

  Future<void> _extend(BuildContext context, WidgetRef ref, int minutes) async {
    ref.read(timerProvider.notifier).extend(minutes);
    final after = ref.read(timerProvider);
    if (after == null || !after.fromSchedule) return;
    await _resolveConflict(context, ref, after);
  }

  /// When the extra time runs into the next scheduled task, the student
  /// decides. Doing nothing keeps the schedule as it was.
  Future<void> _resolveConflict(BuildContext context, WidgetRef ref, TimerRun run) async {
    final l = context.l;
    final id = run.current.taskId;
    if (id == null) return;
    final now = ref.read(clockProvider)();
    var busyUntil = run.endsAt(now);
    final next = run.next;
    if (!run.current.isBreak && next != null && next.isBreak) {
      busyUntil = busyUntil.add(Duration(seconds: next.seconds));
    }
    busyUntil = ScheduleEngine.roundUp(busyUntil);
    ScheduleService service() => ref.read(scheduleServiceProvider);
    final changes = service().push(id, busyUntil);
    if (changes.isEmpty) return;
    final canDropBreak = !run.current.isBreak && next?.isBreak == true;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l.conflictTitle),
        children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(l.conflictBody(changes.first.task.title))),
          for (final (key, label) in [
            ('keep', l.conflictKeep),
            ('push', l.conflictPush),
            if (canDropBreak) ('break', l.conflictSkipBreak),
            ('next', l.conflictMoveNext),
          ])
            SimpleDialogOption(
                onPressed: () => Navigator.pop(context, key),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(label, style: Theme.of(context).textTheme.bodyLarge))),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'push':
        await reviewProposal(context, ref, Proposal(changes, const {}, const []));
      case 'next':
        await reviewProposal(context, ref,
            Proposal(service().push(id, busyUntil, onlyNext: true), const {}, const []));
      case 'break':
        ref.read(timerProvider.notifier).dropNextBreak();
        await ref.read(repoProvider).updateTask(id, const TasksCompanion(breakAfterMin: Value(0)));
        final still = service().push(id, ScheduleEngine.roundUp(run.endsAt(ref.read(clockProvider)())));
        if (still.isNotEmpty && context.mounted) {
          await reviewProposal(context, ref, Proposal(still, const {}, const []));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final timer = ref.read(timerProvider.notifier);
    final waiting = run.status == TimerStatus.waiting;
    final isBreak = run.current.isBreak;
    final next = run.next;
    final face = Center(child: TimerFace(run: run, shape: ref.watch(prefsProvider).timerShape));
    final title = [
        Text(segmentName(l, run.current),
            textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: context.text.headlineSmall),
        Text(
            waiting
                ? l.readyWhenYouAre
                : run.isRunning
                    ? l.endsAt(ref.watch(fmtProvider).time(run.endsAt(ref.read(clockProvider)())))
                    : l.paused,
            style: TextStyle(color: context.colors.onSurfaceVariant)),
    ];
    final controls = [
        if (next != null)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l.upNext(segmentName(l, next), l.mins(next.seconds ~/ 60)),
                  textAlign: TextAlign.center)),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: waiting ? timer.startWaiting : run.isRunning ? timer.pause : timer.resume,
            icon: Icon(run.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(waiting ? l.start : run.isRunning ? l.pause : l.resume),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
          TextButton.icon(
              onPressed: () => _extend(context, ref, 5),
              icon: const Icon(Icons.more_time_rounded),
              label: Text(isBreak ? l.extendBreak : l.extendSession)),
          TextButton.icon(
              onPressed: timer.skip,
              icon: const Icon(Icons.skip_next_rounded),
              label: Text(isBreak ? l.skipBreak : l.skip)),
          TextButton.icon(
              onPressed: timer.restart,
              icon: const Icon(Icons.replay_rounded),
              label: Text(l.restart)),
          TextButton.icon(
              onPressed: () async {
                if (await confirm(context, l.endTitle, l.endBody, l.endSession)) timer.end();
              },
              icon: const Icon(Icons.stop_rounded),
              label: Text(l.endSession)),
        ]),
    ];
    return LayoutBuilder(builder: (context, box) {
      // A phone on its side: the shape beside the buttons.
      if (box.maxHeight < 400 && box.maxWidth >= 500) {
        return SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Row(children: [
            Expanded(child: face),
            const SizedBox(width: 20),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                    child: Column(children: [...title, const SizedBox(height: 12), ...controls])),
              ),
            ),
          ]),
        );
      }
      return PageWidth(
        max: 640,
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(children: [
            ...title,
            Expanded(child: Padding(padding: const EdgeInsets.all(20), child: face)),
            ...controls,
          ]),
        ),
      );
    });
  }
}

class _TimerSettings extends ConsumerWidget {
  const _TimerSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final p = ref.watch(prefsProvider);
    final set = ref.read(prefsProvider.notifier).set;
    Widget toggle(String title, String key, bool value, [String? hint]) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: hint == null ? null : Text(hint),
        value: value,
        onChanged: (v) => set(key, v));
    return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
      Text(l.timerSettings, style: context.text.titleLarge),
      const SizedBox(height: 12),
      SegmentedButton<TimerShape>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: TimerShape.circle, label: Text(l.shapeCircle)),
          ButtonSegment(value: TimerShape.vertical, label: Text(l.shapeVertical)),
          ButtonSegment(value: TimerShape.horizontal, label: Text(l.shapeHorizontal)),
        ],
        selected: {p.timerShape},
        onSelectionChanged: (s) => set('timerShape', s.first.name),
      ),
      const SizedBox(height: 14),
      Text(l.focusColour),
      ColorDots(colors: palettes, value: p.focusColor, custom: true, onChanged: (c) => set('focusColor', c)),
      const SizedBox(height: 10),
      Text(l.breakColour),
      ColorDots(colors: palettes, value: p.breakColor, custom: true, onChanged: (c) => set('breakColor', c)),
      toggle(l.autoBreak, 'autoBreak', p.autoBreak),
      toggle(l.autoNext, 'autoNext', p.autoNext, l.autoNextHint),
      toggle(l.sound, 'timerSound', p.timerSound),
      toggle(l.vibration, 'timerVibrate', p.timerVibrate),
      NumberField(label: l.warnBefore, value: p.warnMin, max: 15, step: 1, format: (n) => n == 0 ? l.off : l.mins(n), onChanged: (v) => set('warnMin', v)),
      Text(l.appliesNext, style: TextStyle(color: context.colors.onSurfaceVariant)),
    ]);
  }
}
