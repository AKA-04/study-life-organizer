import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:study_life_organizer/app/app.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/core/services/device.dart';
import 'package:study_life_organizer/features/ai/ai_client.dart';
import 'package:study_life_organizer/features/ai/handoff.dart';
import 'package:study_life_organizer/features/revision/revision_logic.dart';
import 'package:study_life_organizer/features/scheduling/ui/import_schedule_screen.dart';
import 'package:study_life_organizer/features/settings/prefs.dart';
import 'package:study_life_organizer/features/studio/studio_doc.dart';
import 'package:study_life_organizer/features/timer/timer_controller.dart';
import 'package:study_life_organizer/features/updates/updater.dart';

import 'helpers.dart';

const studioKinds = ['summaryShort', 'comparisonTable', 'flowchart', 'timeline', 'infographic', 'comparisonChart'];

List<String> pages() => [
          '/more', '/timer', '/reminders', '/commitments', '/import-schedule', '/settings', '/account', '/plan', '/subject/s', '/task/new', '/task/a',
          '/personalise', '/search', '/folder/f', '/document/d?page=2', '/note/new', '/note/n', '/make', '/make?document=d', '/make?lesson=l&questions=1',
          for (final k in studioKinds) ...['/studio/$k', '/studio/$k?edit=1'],
          '/quiz/q', '/quiz/q/run', '/attempt/t', '/cards', '/cards?card=c0', '/revision', '/exam/e', '/life', '/list/li', '/assistant', '/assistant?document=d', '/chat/new', '/chat/k',
        ];

const phone = Size(360, 740);

/// Huawei MatePad 11.5 (2456 × 1600 pixels), less the system bars.
const tabletWide = Size(1228, 752), tabletTall = Size(800, 1180), tabletHalf = Size(606, 752);

late AppDatabase db;
late TestClock clock;
late FakeNotifications notifications;
late ProviderContainer box;
PickedFile? picked;

/// Lets database work finish, then draws the result.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 350));
  }
}

Future<void> openApp(WidgetTester t, Map<String, Object> prefs, {bool seeded = true, bool picker = false, bool byHand = false, bool huawei = false, Updater? updater, Size size = phone}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    db = memoryDb();
    clock = TestClock();
    notifications = FakeNotifications();
    if (seeded) await seed();
    if (seeded) await seedLearning();
    final o = await overrides(db, notifications, clock);
    box = ProviderContainer(overrides: [
      ...o,
      isHuaweiProvider.overrideWith((_) => huawei),
      if (updater != null) updaterProvider.overrideWithValue(updater),
      if (byHand) aiProvider.overrideWith((ref) => ChatGptHandoff(ref.watch(rootNavigatorProvider))),
      if (picker) schedulePickerProvider.overrideWithValue((_) async => picked),
    ]);
    for (final e in prefs.entries) {
      box.read(prefsProvider.notifier).set(e.key, e.value);
    }
  });
  await t.pumpWidget(UncontrolledProviderScope(container: box, child: const StudyLifeApp()));
  await settle(t);
}

Future<void> closeApp(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  box.dispose();
  await t.pump(const Duration(seconds: 1));
  await t.runAsync(db.close);
}

Future<void> seed() async {
  final r = repoOf(db, clock);
  await r.saveSubject(id: 's', name: 'Organic chemistry and laboratory practice', color: 0xFF4C7FB0, icon: 'book');
  await r.saveLesson(const LessonsCompanion(
      id: Value('l'), subjectId: Value('s'), title: Value('Reaction mechanisms'), chapter: Value('Chapter 3'), pageFrom: Value(10), pageTo: Value(24)));
  await r.saveTask(task('a', start: DateTime(2027, 1, 4, 16), subject: 's', title: 'الفصل الثالث: قراءة أولى مع تلخيص النقاط'),
      subtasks: [r.newSubtask('a', 'Read the summary', 0)]);
  await r.saveTask(task('b', min: 15, start: DateTime(2027, 1, 4, 17), title: 'Short questions'));
  await r.saveTask(task('o', start: DateTime(2027, 1, 4, 17, 5), title: 'Overlapping task', locked: true));
  await r.saveTask(task('u', deadline: DateTime(2027, 1, 5), title: 'Waiting for a time'));
  await r.saveTask(task('m', start: DateTime(2027, 1, 3, 17), title: 'Missed yesterday'));
  await r.saveCommitment(const CommitmentsCompanion(
      id: Value('c'), title: Value('Class'), weekdays: Value(31), startMin: Value(480), endMin: Value(840)));
  await r.saveReminder(RemindersCompanion(
      id: const Value('r'), title: const Value('Drink water'), at: Value(DateTime(2027, 1, 1, 9)), recurrence: const Value('hourly')));
  await db.into(db.timerSessions).insert(TimerSessionsCompanion.insert(
      id: 'x', updatedAt: 1, subjectId: const Value('s'), isBreak: false, startedAt: DateTime(2027, 1, 4, 9), endedAt: DateTime(2027, 1, 4, 10), plannedSec: 3600, actualSec: 3400, completed: true));
}

/// One row of everything that has a page of its own.
Future<void> seedLearning() async {
  final now = clock.now;
  await db.batch((b) {
    const at = 1;
    b.insert(db.folders, FoldersCompanion.insert(id: 'f', updatedAt: at, name: 'Semester one', subjectId: const Value('s')));
    b.insert(db.documents, DocumentsCompanion.insert(
        id: 'd', updatedAt: at, title: 'Reaction mechanisms, lecture slides', kind: 'docx', fileName: 'slides.docx', size: const Value(2048),
        subjectId: const Value('s'), lessonId: const Value('l'), folderId: const Value('f'), pageCount: const Value(2), textState: const Value('done'), addedAt: now));
    for (final p in [1, 2]) {
      b.insert(db.documentPages, DocumentPagesCompanion.insert(
          id: 'p$p', updatedAt: at, documentId: 'd', page: p, heading: Value('Heading $p'), content: 'Nucleophilic substitution, part $p. ' * 20));
    }
    b.insert(db.notes, NotesCompanion.insert(
        id: 'n', updatedAt: at, title: 'Rate law', body: const Value(r'**v** = $k[A][B]$'), kind: const Value('formula'), subjectId: const Value('s'), documentId: const Value('d'), page: const Value(2), createdAt: now));
    final docs = {
      'summaryShort': const StudioDoc(text: '# Summary\n\n- one\n- two\n\n| a | b |\n|---|---|\n| 1 | 2 |'),
      'comparisonTable': const StudioDoc(columns: ['', 'SN1', 'SN2'], rows: [['Steps', '2', '1']]),
      'flowchart': const StudioDoc(nodes: [
        StudioNode(id: '1', text: 'Start'), StudioNode(id: '2', text: 'Primary carbon?', icon: 'decision'), StudioNode(id: '3', text: 'SN2'),
      ], links: [(from: '1', to: '2', text: ''), (from: '2', to: '3', text: 'yes')]),
      'timeline': const StudioDoc(nodes: [StudioNode(id: '1', text: '1828', detail: 'Urea is made')]),
      'infographic': const StudioDoc(nodes: [StudioNode(id: '1', text: 'Three facts', detail: 'about bonds', icon: 'science')]),
      'comparisonChart': const StudioDoc(unit: 'kJ', nodes: [StudioNode(id: '1', text: 'C–H', value: 413), StudioNode(id: '2', text: 'O–H', value: 463)]),
    };
    docs.forEach((kind, doc) => b.insert(db.studioItems, StudioItemsCompanion.insert(
        id: kind, updatedAt: at, kind: kind, title: 'A $kind', content: doc.encode(), subjectId: const Value('s'), documentId: const Value('d'), createdAt: now)));
    for (var i = 0; i < 3; i++) {
      b.insert(db.flashcards, FlashcardsCompanion.insert(
          id: 'c$i', updatedAt: at, front: 'Front $i', back: 'Back $i', subjectId: const Value('s'), lessonId: const Value('l'), dueAt: now.subtract(const Duration(days: 1))));
    }
    b.insert(db.exams, ExamsCompanion.insert(
        id: 'e', updatedAt: at, title: 'Organic chemistry final', subjectId: const Value('s'), at: now.add(const Duration(days: 9)), place: const Value('Hall 4'), lessonIds: const Value('["l"]')));
    b.insert(db.quizzes, QuizzesCompanion.insert(id: 'q', updatedAt: at, title: 'Mock exam', examId: const Value('e'), subjectId: const Value('s'), mock: const Value(true), timeLimitMin: const Value(30), createdAt: now));
    final q = [('choice', '["one","two"]', 'two'), ('trueFalse', '[]', 'true'), ('short', '[]', 'A long worked answer')];
    for (final (i, (kind, options, answer)) in q.indexed) {
      b.insert(db.quizQuestions, QuizQuestionsCompanion.insert(
          id: 'q$i', updatedAt: at, quizId: 'q', kind: kind, prompt: 'Question number $i?', options: Value(options), answer: answer, explanation: const Value('Because.'), sortOrder: Value(i)));
    }
    b.insert(db.quizAttempts, QuizAttemptsCompanion.insert(
        id: 't', updatedAt: at, quizId: 'q', startedAt: now, endedAt: now, correct: 1, total: 3,
        answers: encodeAnswers({'q0': (answer: 'two', correct: true), 'q1': (answer: 'false', correct: false)})));
    b.insert(db.revisions, RevisionsCompanion.insert(id: 'v', updatedAt: at, title: 'Revise mechanisms', subjectId: const Value('s'), lessonId: const Value('l'), examId: const Value('e'), dueAt: now));
    b.insert(db.habits, HabitsCompanion.insert(id: 'h', updatedAt: at, title: 'Read ten pages', remindMin: const Value(1200)));
    b.insert(db.habits, HabitsCompanion.insert(id: 'h2', updatedAt: at, title: 'Pack the bag', kind: const Value('morning')));
    b.insert(db.habitLogs, HabitLogsCompanion.insert(id: 'hl', updatedAt: at, habitId: 'h', day: DateTime(2027, 1, 3)));
    b.insert(db.userLists, UserListsCompanion.insert(id: 'li', updatedAt: at, title: 'Groceries', kind: 'shopping', createdAt: now));
    b.insert(db.listItems, ListItemsCompanion.insert(id: 'i', updatedAt: at, listId: 'li', title: 'Milk', quantity: const Value('2')));
    b.insert(db.conversations, ConversationsCompanion.insert(id: 'k', updatedAt: at, title: 'SN1 or SN2', documentIds: const Value('["d"]'), lastAt: now));
    b.insert(db.messages, MessagesCompanion.insert(id: 'k1', updatedAt: at, conversationId: 'k', role: 'user', content: 'What is the difference?', at: now));
    b.insert(db.messages, MessagesCompanion.insert(
        id: 'k2', updatedAt: at, conversationId: 'k', role: 'assistant', content: '**SN2** is one step [1]', at: now.add(const Duration(seconds: 1)),
        sources: const Value('[{"n":1,"title":"Slides","documentId":"d","page":2}]')));
  });
}

GoRouter router(WidgetTester t) => GoRouter.of(t.element(find.byType(Scaffold).first));

/// Scrolls through the page so everything in it is laid out.
Future<void> look(WidgetTester t, String where) async {
  final lists = find.byType(Scrollable).hitTestable();
  if (lists.evaluate().isNotEmpty) {
    for (var i = 0; i < 4; i++) {
      await t.drag(lists.first, const Offset(0, -500), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 300));
    }
  }
  problem(t, where);
}

/// Collected, so one run shows every page that breaks.
final problems = <String>[];
void problem(WidgetTester t, String where) {
  final e = t.takeException();
  if (e == null) return;
  final text = e is FlutterError ? e.toString() : '$e';
  problems.add('$where: ${text.length > 700 ? text.substring(0, 700) : text}');
}

Future<void> loadFonts() async {
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  final f = FontLoader('Cairo')
    ..addFont(File('assets/fonts/Cairo.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  await f.load();
}

/// Opens every page of the app and scrolls through it. Anything that does not
/// fit or fails to build is reported together at the end.
void layoutTest(String where, Size size, String lang, double scale) =>
    testWidgets('every page lays out: $where, $lang at $scale', (t) async {
      await openApp(t, {'language': lang, 'textScale': scale, if (scale > 1) 'themeMode': 'dark'}, size: size);
      await look(t, 'home');
      for (final p in ['/schedule', '/tutor', '/library', '/progress']) {
        router(t).go(p);
        await settle(t);
        await look(t, p);
      }
      router(t).go('/schedule');
      await settle(t);
      final bar = t.getRect(find.byWidgetPredicate((w) => w is SegmentedButton).first);
      for (final x in [.38, .62, .88]) {
        await t.tapAt(Offset(bar.left + bar.width * x, bar.center.dy));
        await settle(t);
        await look(t, 'schedule view $x');
      }
      for (final p in [...pages(),
        // What is left when something was deleted elsewhere.
        '/folder/x', '/document/x', '/note/x', '/studio/x', '/quiz/x', '/quiz/x/run', '/attempt/x', '/exam/x', '/list/x', '/chat/x', '/subject/x', '/task/x']) {
        router(t).go('/home');
        await settle(t);
        router(t).push(p);
        await settle(t);
        await look(t, p);
      }
      for (final shape in ['circle', 'vertical', 'horizontal']) {
        box.read(prefsProvider.notifier).set('timerShape', shape);
        box.read(timerProvider.notifier).startPomodoro(label: 'Organic chemistry and laboratory practice');
        router(t).go('/home');
        await settle(t);
        router(t).push('/timer');
        await settle(t);
        problem(t, 'running timer $shape');
        expect(find.text('25:00'), findsWidgets);
      }
      box.read(timerProvider.notifier).end();
      await closeApp(t);
      final found = problems.join('\n\n');
      problems.clear();
      expect(found, isEmpty);
    });
