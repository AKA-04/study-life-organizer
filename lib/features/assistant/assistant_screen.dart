import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/services/voice.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/wide.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import '../ai/ai_actions.dart';
import '../ai/ai_client.dart';
import '../ai/ai_services.dart';
import '../library/extract_screens.dart' show documentSource;
import '../scheduling/domain/schedule_engine.dart';
import '../scheduling/schedule_service.dart';
import '../scheduling/ui/review_sheet.dart';
import '../settings/prefs.dart';
import 'apply_actions.dart';

/// Takes a request in plain words and suggests changes. Nothing is saved
/// until the user ticks and confirms it.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.document});

  /// A document to suggest study tasks from.
  final String? document;
  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  AssistantReply? _reply;
  var _use = <int>{};
  var _saved = false, _busy = false, _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled || widget.document == null) return;
    _filled = true;
    _input.text = context.l.suggestTasksRequest;
  }

  /// The document's text, or null when this isn't about a document.
  Future<AiSource?> _source() async {
    if (widget.document == null) return null;
    final d = (await ref.read(documentsProvider.future)).where((d) => d.id == widget.document).firstOrNull;
    return d == null ? null : documentSource(ref, d);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final q = _input.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    final r = await runAi(
        context,
        ref,
        context.l.aiThinking,
        () async => ref.read(assistantServiceProvider).ask(q,
            source: await _source(),
            subjects: ref.read(subjectsProvider).valueOrNull ?? const [],
            tasks: ref.read(tasksProvider),
            exams: ref.read(examsProvider).valueOrNull ?? const [],
            lists: ref.read(listsProvider).valueOrNull ?? const []));
    if (r == null || !mounted) return;
    setState(() {
      _reply = r;
      _use = {for (var i = 0; i < r.actions.length; i++) i};
      _saved = false;
    });
  }

  Future<void> _apply() async {
    final l = context.l, repo = ref.read(repoProvider);
    setState(() => _busy = true);
    final plan = await applyActions(repo, [for (final (i, a) in _reply!.actions.indexed) if (_use.contains(i)) a],
        breakMin: ref.read(prefsProvider).defaultBreak, listTitle: l.listShopping);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _saved = true;
    });
    showMessage(context, l.savedIt);
    if (plan.isEmpty) return;
    // The planner needs the new rows; the rules, not the AI, choose the times.
    final service = ScheduleService(
        (await repo.watchTasks().first).where((t) => t.parentId == null).toList(),
        ref.read(commitmentsProvider).valueOrNull ?? const [],
        ref.read(prefsProvider));
    final now = ref.read(clockProvider)();
    if (mounted) {
      await reviewProposal(
          context, ref, service.propose(ids: plan, from: now, lastDay: addDays(now, 14), order: PlanOrder.deadline));
    }
  }

  void _open(String page) {
    if (page == 'reschedule') {
      unawaited(reschedule(context, ref, 'missed'));
    } else if (page == 'library' || page == 'progress') {
      context.go('/$page');
    } else {
      unawaited(context.push('/$page'));
    }
  }

  String _describe(AssistantAction a, AppLocalizations l, Fmt fmt, Map<String, Subject> subjects) => [
        switch (a.kind) {
          ActionKind.task => l.category(a.category),
          ActionKind.reminder => l.reminder,
          ActionKind.exam => l.exam,
          ActionKind.habit => l.habit,
          ActionKind.listItem => a.list.isEmpty ? l.listShopping : a.list,
        },
        ?subjects[a.subjectId]?.name,
        if (a.kind == ActionKind.habit && a.at != null)
          fmt.time(a.at!)
        else if (a.at != null)
          fmt.dateTime(a.at!)
        else if (a.schedule)
          l.plannerPicks,
        if (a.kind == ActionKind.task) l.mins(a.minutes),
        if (a.kind == ActionKind.reminder && a.recurrence != Recurrence.once) l.recurrence(a.recurrence),
        if (a.deadline != null) '${l.deadline}: ${fmt.dateTime(a.deadline!)}',
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final l = context.l, fmt = ref.watch(fmtProvider);
    final off = ref.watch(aiProvider).blocked;
    final subjects = ref.watch(subjectMapProvider);
    ref
      ..watch(examsProvider)
      ..watch(listsProvider)
      ..watch(commitmentsProvider);
    final r = _reply;
    final service = ref.watch(scheduleServiceProvider);
    final titles = {for (final t in ref.watch(tasksProvider)) t.id: t.title};
    return Scaffold(
      appBar: AppBar(title: Text(l.assistant)),
      bottomNavigationBar: SafeArea(
        minimum: context.page(8, 8 + MediaQuery.viewInsetsOf(context).bottom),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                decoration: InputDecoration(hintText: l.assistantHint, counterText: '')),
          ),
          MicButton(controller: _input),
          IconButton.filled(tooltip: l.send, onPressed: _busy ? null : _ask, icon: const Icon(Icons.arrow_upward_rounded)),
        ]),
      ),
      body: ListView(padding: context.page(4, 16), children: [
        if (off != null) ...[
          SoftCard(
              color: context.colors.tertiaryContainer,
              onTap: off == AiError.signedOut ? () => context.push('/account') : null,
              child: Text(aiErrorText(l, off), style: TextStyle(color: context.colors.onTertiaryContainer))),
          SizedBox(height: context.shape.gap),
        ],
        if (r == null) ...[
          Text(l.assistantIntro),
          const SizedBox(height: 12),
          for (final x in [l.assistantTry1, l.assistantTry2, l.assistantTry3])
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(onPressed: () => setState(() => _input.text = x), child: Text(x)),
              ),
            ),
        ] else ...[
          if (r.text.isNotEmpty) MarkdownView(r.text),
          for (final (i, a) in r.actions.indexed)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _use.contains(i),
              onChanged: _saved ? null : (v) => setState(() => v! ? _use.add(i) : _use.remove(i)),
              title: Text(a.title),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_describe(a, l, fmt, subjects)),
                if (a.kind == ActionKind.task && a.at != null && !_saved)
                  for (final issue in service.check(EngineTask(
                      id: 'new',
                      title: a.title,
                      durationMin: a.minutes,
                      start: a.at,
                      deadline: a.deadline,
                      isStudy: a.category.isStudy)))
                    Text(issueText(l, fmt, issue, (id) => titles[id] ?? a.title),
                        style: TextStyle(color: context.colors.error)),
              ]),
            ),
          if (r.actions.isNotEmpty)
            FilledButton(
                onPressed: _saved || _busy || _use.isEmpty ? null : _apply,
                child: Text(_saved ? l.savedIt : l.addChosen(_use.length))),
          if (r.open != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                  onPressed: () => _open(r.open!),
                  child: Text(switch (r.open) {
                    'plan' => l.makePlan,
                    'timer' => l.focusTimer,
                    'revision' => l.revisionCenter,
                    'life' => l.lifeOrganizer,
                    'library' => l.library,
                    'progress' => l.progress,
                    _ => l.rescheduleMissed,
                  })),
            ),
        ],
      ]),
    );
  }
}
