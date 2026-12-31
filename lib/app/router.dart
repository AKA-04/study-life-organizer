import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/wide.dart';
import '../features/ai_tutor/chat_screen.dart';
import '../features/ai_tutor/tutor_screen.dart';
import '../features/analytics/progress_screen.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/authentication/account_screen.dart';
import '../features/dashboard/home_screen.dart';
import '../features/dashboard/more_screen.dart';
import '../features/library/document_screen.dart';
import '../features/library/files.dart';
import '../features/library/library_screen.dart';
import '../features/library/notes.dart';
import '../features/library/search_screen.dart';
import '../features/life/life_screen.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/revision/cards_screen.dart';
import '../features/revision/quiz_run.dart';
import '../features/revision/quiz_screen.dart';
import '../features/revision/revision_screen.dart';
import '../features/scheduling/ui/commitments_screen.dart';
import '../features/scheduling/ui/import_schedule_screen.dart';
import '../features/scheduling/ui/plan_screen.dart';
import '../features/scheduling/ui/schedule_screen.dart';
import '../features/scheduling/ui/task_editor.dart';
import '../features/settings/personalise_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/studio/make_screen.dart';
import '../features/studio/studio_screen.dart';
import '../features/timer/ui/timer_screen.dart';
import 'localization.dart';

GoRouter buildRouter(GlobalKey<NavigatorState> root) {
  GoRoute page(String path, Widget Function(GoRouterState) f) => GoRoute(
      path: path, parentNavigatorKey: root, builder: (_, s) => f(s));
  StatefulShellBranch tab(String path, Widget child) => StatefulShellBranch(
      routes: [GoRoute(path: path, builder: (_, _) => child)]);

  return GoRouter(
    navigatorKey: root,
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _Shell(shell),
        branches: [
          tab('/home', const HomeScreen()),
          tab('/schedule', const ScheduleScreen()),
          tab('/tutor', const TutorScreen()),
          tab('/library', const LibraryScreen()),
          tab('/progress', const ProgressScreen()),
        ],
      ),
      page('/more', (_) => const MoreScreen()),
      page('/timer', (_) => const TimerScreen()),
      page('/reminders', (_) => const RemindersScreen()),
      page('/commitments', (_) => const CommitmentsScreen()),
      page('/import-schedule', (_) => const ImportScheduleScreen()),
      page('/settings', (_) => const SettingsScreen()),
      page('/account', (_) => const AccountScreen()),
      page('/plan', (_) => const PlanScreen()),
      page('/subject/:id', (s) => SubjectScreen(id: s.pathParameters['id']!)),
      page('/task/new', (s) {
        final q = s.uri.queryParameters;
        return TaskEditor(
            day: DateTime.tryParse(q['day'] ?? ''),
            subjectId: q['subject'],
            lessonId: q['lesson'],
            documentId: q['document'],
            category: q['category'],
            initialTitle: q['title']);
      }),
      page('/task/:id', (s) => TaskEditor(taskId: s.pathParameters['id'])),
      page('/personalise', (_) => const PersonaliseScreen()),
      page('/search', (_) => const SearchScreen()),
      page('/folder/:id', (s) => FolderScreen(id: s.pathParameters['id']!)),
      page('/document/:id', (s) => DocumentScreen(
          id: s.pathParameters['id']!, page: int.tryParse(s.uri.queryParameters['page'] ?? '') ?? 1)),
      page('/note/new', (s) {
        final q = s.uri.queryParameters;
        return NoteScreen(
            document: q['document'],
            page: int.tryParse(q['page'] ?? ''),
            subject: q['subject'],
            lesson: q['lesson'],
            draft: s.extra as NoteDraft?);
      }),
      page('/note/:id', (s) => NoteScreen(id: s.pathParameters['id'])),
      page('/make', (s) {
        final q = s.uri.queryParameters;
        return MakeScreen(
            document: q['document'],
            lesson: q['lesson'],
            subject: q['subject'],
            note: q['note'],
            studio: q['studio'],
            questions: q['questions'] == '1');
      }),
      page('/studio/:id', (s) =>
          StudioScreen(id: s.pathParameters['id']!, edit: s.uri.queryParameters['edit'] == '1')),
      page('/quiz/:id', (s) => QuizScreen(id: s.pathParameters['id']!)),
      page('/quiz/:id/run', (s) => QuizRunScreen(id: s.pathParameters['id']!)),
      page('/attempt/:id', (s) => AttemptScreen(id: s.pathParameters['id']!)),
      page('/cards', (s) {
        final q = s.uri.queryParameters;
        return CardsScreen(
            filter: (subject: q['subject'], lesson: q['lesson'], document: q['document']),
            open: q['card'],
            add: q['new'] == '1');
      }),
      page('/cards/review', (s) => CardReviewScreen(ids: (s.extra as List<String>?) ?? const [])),
      page('/revision', (_) => const RevisionScreen()),
      page('/exam/:id', (s) => ExamScreen(id: s.pathParameters['id']!)),
      page('/life', (_) => const LifeScreen()),
      page('/list/:id', (s) => ListScreen(id: s.pathParameters['id']!)),
      page('/assistant', (s) => AssistantScreen(document: s.uri.queryParameters['document'])),
      page('/chat/new', (s) {
        final q = s.uri.queryParameters;
        return ChatScreen(document: q['document'], subject: q['subject'], lesson: q['lesson']);
      }),
      page('/chat/:id', (s) => ChatScreen(id: s.pathParameters['id'])),
    ],
  );
}

class _Shell extends StatelessWidget {
  const _Shell(this.shell);
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final tabs = [
      (Icons.home_outlined, Icons.home_rounded, l.home),
      (Icons.calendar_today_outlined, Icons.calendar_today_rounded, l.schedule),
      (Icons.school_outlined, Icons.school_rounded, l.tutor),
      (Icons.folder_outlined, Icons.folder_rounded, l.library),
      (Icons.insights_outlined, Icons.insights_rounded, l.progress),
    ];
    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);
    final assistant = FloatingActionButton.small(
        heroTag: null,
        tooltip: l.assistant,
        onPressed: () => context.push('/assistant'),
        child: const Icon(Icons.auto_awesome_rounded));
    // A phone on its side is wide too, but has no height for a side bar.
    if (context.isWide && MediaQuery.sizeOf(context).height >= 480) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            scrollable: true,
            labelType: NavigationRailLabelType.all,
            leading: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: assistant),
            selectedIndex: shell.currentIndex,
            onDestinationSelected: go,
            destinations: [
              for (final (icon, selected, label) in tabs)
                NavigationRailDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: Text(label),
                    padding: const EdgeInsets.symmetric(vertical: 4)),
            ],
          ),
          Expanded(
            // Pages measure the room beside the bar, not the whole screen.
            child: LayoutBuilder(builder: (context, box) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                  data: media.copyWith(size: Size(box.maxWidth, media.size.height)), child: shell);
            }),
          ),
        ]),
      );
    }
    return Scaffold(
      body: shell,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: assistant,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: go,
        destinations: [
          for (final (icon, selected, label) in tabs)
            NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: label),
        ],
      ),
    );
  }
}
