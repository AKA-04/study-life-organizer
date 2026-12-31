import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/app/app.dart';
import 'package:study_life_organizer/app/theme/app_theme.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/core/widgets/common.dart';
import 'package:study_life_organizer/features/ai/ai_client.dart';
import 'package:study_life_organizer/features/scheduling/domain/schedule_engine.dart' show dateOnly;
import 'package:study_life_organizer/features/settings/prefs.dart';
import 'package:study_life_organizer/features/timer/timer_controller.dart';
import 'helpers.dart';
import 'app_harness.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('tablet: side bar, two columns and a readable width; phone: as before', (t) async {
    await openApp(t, {'language': 'en'}, size: tabletWide);
    expect(find.byType(NavigationBar), findsNothing);
    await t.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Progress')));
    await settle(t);
    expect(find.byType(NavigationRail), findsOneWidget);
    router(t).push('/more');
    await settle(t);
    final a = t.getRect(find.text('Focus timer')), b = t.getRect(find.text('Revision center'));
    expect(a.top, b.top);
    expect(b.left - a.left, greaterThan(400));
    router(t).pop();
    router(t).push('/settings');
    await settle(t);
    final card = t.getRect(find.byType(SoftCard).first);
    expect(card.width, lessThanOrEqualTo(760));
    expect(card.center.dx, closeTo(tabletWide.width / 2, 1));
    router(t).go('/home');
    // Turning the tablet or splitting the screen changes the layout at once.
    t.view.physicalSize = phone * 2;
    await settle(t);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    await closeApp(t);
  });

  testWidgets('Huawei: the alarm tip shows until it is closed', (t) async {
    await openApp(t, {'language': 'en'}, huawei: true, size: tabletWide);
    expect(find.text('Let alarms ring on Huawei'), findsOneWidget);
    await t.tap(find.text("I've done this"));
    await settle(t);
    expect(find.text('Let alarms ring on Huawei'), findsNothing);
    expect(box.read(prefsProvider).huaweiTipDone, isTrue);
    await closeApp(t);
  });

  testWidgets('accessibility: touch sizes and labels', (t) async {
    final handle = t.ensureSemantics();
    await openApp(t, {'language': 'en'});
    final found = <String>{};
    for (final p in ['/home', '/schedule', '/tutor', '/library', '/progress', ...pages()]) {
      router(t).go('/home');
      await settle(t);
      if (p != '/home') router(t).push(p);
      await settle(t);
      for (final (name, g) in [('size', androidTapTargetGuideline), ('label', labeledTapTargetGuideline)]) {
        final r = await g.evaluate(t);
        if (!r.passed) found.add('$p $name: ${r.reason}');
      }
    }
    handle.dispose();
    await closeApp(t);
    expect(found.join('\n'), isEmpty);
  });

  test('text can be read in every palette, light and dark', () {
    double ratio(Color a, Color b) {
      final x = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (x[1] + .05) / (x[0] + .05);
    }

    final bad = <String>[];
    for (final seed in [...palettes, 0xFFFFEB3B, 0xFF000000, 0xFFFF0000]) {
      expect(ratio(inkOn(Color(seed)), Color(seed)), greaterThan(4.4));
      for (final b in Brightness.values) {
        final c = buildTheme(AppPrefs({'seed': seed}), b).colorScheme;
        final pairs = {
          'text': (c.onSurface, c.surface), 'card text': (c.onSurface, c.surfaceContainerLow),
          'muted': (c.onSurfaceVariant, c.surface), 'card muted': (c.onSurfaceVariant, c.surfaceContainerLow),
          'link': (c.primary, c.surface), 'card link': (c.primary, c.surfaceContainerLow),
          'button': (c.onPrimary, c.primary), 'tonal': (c.onSecondaryContainer, c.secondaryContainer),
          'container': (c.onPrimaryContainer, c.primaryContainer), 'notice': (c.onTertiaryContainer, c.tertiaryContainer),
          'error': (c.error, c.surface), 'card error': (c.error, c.surfaceContainerLow),
        };
        pairs.forEach((name, p) {
          if (ratio(p.$1, p.$2) < 4.5) bad.add('$name ${seed.toRadixString(16)} ${b.name} ${ratio(p.$1, p.$2)}');
        });
      }
    }
    expect(bad, isEmpty);
  });

  testWidgets('add a task, plan it, approve, and tick it off', (t) async {
    await openApp(t, {'language': 'en'}, seeded: false);
    await t.tap(find.text('Add task'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.text('Enter a name'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'Read chapter 1');
    await t.tap(find.text('Save'));
    await settle(t);
    await t.tap(find.text('Plan my tasks'));
    await settle(t);
    await t.tap(find.text('Preview plan (1)'));
    await settle(t);
    expect(find.text('Review the changes'), findsOneWidget);
    Future<Task> saved() async => (await t.runAsync(() => db.select(db.tasks).getSingle()))!;
    expect((await saved()).startAt, isNull);
    await t.tap(find.text('Apply'));
    await settle(t);
    expect((await saved()).startAt, DateTime(2027, 1, 4, 16, 10));
    expect(notifications.alarms, hasLength(0), reason: 'starts right now, so nothing to announce');
    await t.tap(find.byType(Checkbox).first);
    await settle(t);
    expect((await saved()).done, isTrue);
    await closeApp(t);
  });

  testWidgets('leaving an edited task asks first; delete can be undone', (t) async {
    await openApp(t, {'language': 'en'});
    router(t).push('/task/b');
    await settle(t);
    await t.enterText(find.byType(TextFormField).first, 'Changed');
    await t.pump();
    await t.tap(find.byType(BackButton));
    await settle(t);
    expect(find.text('Discard changes?'), findsOneWidget);
    await t.tap(find.text('Discard'));
    await settle(t);
    expect(find.text('New task'), findsNothing);
    router(t).push('/task/b');
    await settle(t);
    await t.tap(find.byTooltip('Delete'));
    await settle(t);
    Future<bool> gone() async => (await t.runAsync(() => (db.select(db.tasks)..where((x) => x.id.equals('b'))).getSingle()))!.deleted;
    expect(await gone(), isTrue);
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(await gone(), isFalse);
    await closeApp(t);
  });

  testWidgets('extending into the next task offers four choices and asks before moving', (t) async {
    await openApp(t, {'language': 'en'});
    final tasks = await t.runAsync(() => (db.select(db.tasks)..where((x) => x.id.equals('b'))).get());
    // "b" runs 17:00-17:15 but is started now (16:10); extend until it hits "o".
    clock.now = DateTime(2027, 1, 4, 17);
    box.read(timerProvider.notifier).startSchedule(tasks!);
    await t.runAsync(() => repoOf(db, clock).updateTask('o', TasksCompanion(startAt: Value(DateTime(2027, 1, 4, 17, 25)), locked: const Value(false))));
    router(t).push('/timer');
    await settle(t);
    await t.tap(find.text('+5 min'));
    await settle(t);
    expect(find.text('This runs into your next task'), findsOneWidget);
    expect(find.byType(SimpleDialogOption), findsNWidgets(4));
    await t.tap(find.text('Move the following tasks later'));
    await settle(t);
    expect(find.text('Review the changes'), findsOneWidget);
    Future<DateTime?> start() async => (await t.runAsync(() => (db.select(db.tasks)..where((x) => x.id.equals('o'))).getSingle()))!.startAt;
    expect(await start(), DateTime(2027, 1, 4, 17, 25));
    await t.tap(find.text('Apply'));
    await settle(t);
    expect(await start(), DateTime(2027, 1, 4, 17, 30));
    box.read(timerProvider.notifier).end();
    await closeApp(t);
  });

  testWidgets('Save stays above the keyboard, and a refused save keeps the edits', (t) async {
    await openApp(t, {'language': 'en'});
    router(t).push('/task/b');
    await settle(t);
    await t.enterText(find.byType(TextFormField).first, '');
    t.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
    await settle(t);
    expect(t.getRect(find.text('Save')).bottom, lessThan(740 - 300));
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.text('Enter a name'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await settle(t);
    expect(find.text('Discard changes?'), findsOneWidget);
    await closeApp(t);
  });

  Future<void> press(WidgetTester t, String text) async {
    final f = find.text(text);
    if (f.hitTestable().evaluate().isEmpty) {
      if (f.evaluate().isEmpty) await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
      await t.ensureVisible(f.last);
      await settle(t);
    }
    await t.tap(f.hitTestable().last);
    await settle(t);
  }

  Future<List<T>> rows<T>(WidgetTester t, Future<List<T>> Function() q) async => (await t.runAsync(q))!;

  testWidgets('tutor: the answer is kept with its source; a cut-off one can be tried again', (t) async {
    await openApp(t, {'language': 'en'});
    router(t).push('/chat/new?document=d');
    await settle(t);
    ai.chatParts = ['**SN2** has one ', 'step [[1]] and [[99]]'];
    await t.enterText(find.byType(TextField).last, 'How many steps?');
    await t.tap(find.byTooltip('Send'));
    await settle(t);
    final (job, input) = ai.asked.last;
    expect(job, 'chat');
    expect((input['source'] as Map)['text'], contains('Nucleophilic'));
    final all = await rows(t, () => (db.select(db.messages)..where((m) => m.conversationId.isNotValue('k'))).get());
    expect({for (final m in all) m.role}, {'user', 'assistant'});
    final answer = all.firstWhere((m) => m.role == 'assistant');
    expect(answer.content, '**SN2** has one step [1] and');
    expect(answer.sources, contains('"documentId":"d"'));

    ai
      ..chatParts = []
      ..fails = AiError.offline;
    await t.enterText(find.byType(TextField).last, 'And SN1?');
    await t.tap(find.byTooltip('Send'));
    await settle(t);
    ai.fails = null;
    expect(find.textContaining('internet'), findsWidgets);
    expect(t.takeException(), isNull);
    await closeApp(t);
  });

  testWidgets('assistant: nothing is saved before the user agrees, and only what is ticked', (t) async {
    await openApp(t, {'language': 'en'});
    ai.answers['assistant'] = {
      'reply': 'Here is a plan.',
      'open': '',
      'actions': [
        {'kind': 'task', 'title': 'Read slides', 'category': 'firstStudy', 'minutes': 40, 'schedule': true, 'subjectId': 's'},
        {'kind': 'reminder', 'title': 'Pack laptop', 'at': '2027-01-05T07:00', 'repeat': 'once'},
        {'kind': 'reminder', 'title': 'Without a time'},
      ],
    };
    router(t).push('/assistant?document=d');
    await settle(t);
    await t.tap(find.byTooltip('Send'));
    await settle(t);
    expect(((ai.asked.last.$2['source']) as Map)['text'], contains('[page 1]'));
    expect(find.text('Without a time'), findsNothing);
    Future<int> count() async => (await rows(t, () => (db.select(db.tasks)..where((x) => x.title.equals('Read slides'))).get())).length;
    expect(await count(), 0);
    await press(t, 'Pack laptop');
    await press(t, 'Add 1 chosen');
    expect(await count(), 1);
    expect((await rows(t, () => db.select(db.reminders).get())).map((r) => r.title), ['Drink water']);
    expect(find.text('Review the changes'), findsOneWidget);
    await press(t, 'Apply');
    final made = await rows(t, () => (db.select(db.tasks)..where((x) => x.title.equals('Read slides'))).get());
    expect(made.single.startAt, isNotNull);
    await closeApp(t);
  });

  testWidgets('cards made from a file are checked by the user, then reviewed', (t) async {
    await openApp(t, {'language': 'en'});
    ai.answers['cards'] = {
      'cards': [
        {'front': 'New one', 'back': 'B1', 'page': 1},
        {'front': 'New two', 'back': 'B2', 'page': 2},
        {'front': '', 'back': 'no front'},
      ],
    };
    router(t).push('/make?document=d');
    await settle(t);
    await press(t, 'Flashcards');
    await press(t, 'Make with AI');
    await t.tap(find.byType(Checkbox).first);
    await settle(t);
    await press(t, 'Add 1 chosen');
    final made = await rows(t, () => (db.select(db.flashcards)..where((c) => c.id.isNotIn(['c0', 'c1', 'c2']))).get());
    expect(made.map((c) => (c.front, c.page, c.documentId, c.subjectId)), [('New two', 2, 'd', 's')]);
    router(t).push('/cards/review', extra: ['c0', 'c1']);
    await settle(t);
    await press(t, 'Show answer');
    await press(t, 'Again');
    await press(t, 'Show answer');
    await press(t, 'Good');
    await press(t, 'Show answer');
    await press(t, 'Easy');
    expect(find.text('Review finished'), findsOneWidget);
    expect((await rows(t, () => db.select(db.cardReviews).get())).length, 3);
    final due = {for (final c in await rows(t, () => db.select(db.flashcards).get())) c.id: c.dueAt};
    expect(due['c0']!.isAfter(monday) && due['c1']!.isAfter(monday), isTrue);
    await closeApp(t);
  });

  testWidgets('questions from a file become a quiz that can be taken and marked', (t) async {
    await openApp(t, {'language': 'en'});
    ai.answers['questions'] = {
      'questions': [
        {'kind': 'choice', 'prompt': 'Steps in SN2?', 'options': ['One', 'Two'], 'answer': 'One', 'explanation': 'Concerted.'},
        {'kind': 'choice', 'prompt': 'Broken', 'options': ['One', 'Two'], 'answer': 'Three'},
        {'kind': 'short', 'prompt': 'Define rate', 'options': <String>[], 'answer': 'Change over time', 'explanation': ''},
      ],
    };
    router(t).push('/make?document=d&questions=1');
    await settle(t);
    await press(t, 'Make with AI');
    final quiz = (await rows(t, () => (db.select(db.quizzes)..where((q) => q.id.isNotValue('q'))).get())).single;
    expect((quiz.byAi, quiz.documentId), (true, 'd'));
    router(t).push('/quiz/${quiz.id}/run');
    await settle(t);
    await press(t, 'Two');
    await press(t, 'Check answer');
    expect(find.text('Concerted.'), findsOneWidget);
    await press(t, 'Next');
    await t.enterText(find.byType(TextField).last, 'how fast it changes');
    await press(t, 'Check answer');
    await press(t, 'I was right');
    await press(t, 'See result');
    final made = (await rows(t, () => (db.select(db.quizAttempts)..where((a) => a.quizId.equals(quiz.id))).get())).single;
    expect((made.correct, made.total), (1, 2));
    await closeApp(t);
  });

  testWidgets('a summary is made, saved and opened; a failure saves nothing', (t) async {
    await openApp(t, {'language': 'en'});
    Future<int> count() async => (await rows(t, () => db.select(db.studioItems).get())).length;
    final before = await count();
    router(t).push('/make?document=d');
    await settle(t);
    ai.fails = AiError.noCredit;
    await press(t, 'Make with AI');
    ai.fails = null;
    expect(await count(), before);
    expect(find.byType(SnackBar), findsOneWidget);
    ai.answers['studio'] = {'title': 'Mechanisms', 'text': '# Mechanisms\n\nOne step.'};
    await press(t, 'Make with AI');
    expect(await count(), before + 1);
    expect(find.text('Mechanisms'), findsWidgets);
    await closeApp(t);
  });

  /// Files are read in a second isolate, which takes a moment to start.
  Future<void> until(WidgetTester t, Finder f) async {
    for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
      await settle(t);
    }
    expect(f, findsWidgets);
  }

  Future<void> pick(WidgetTester t, String name, List<int> bytes) async {
    final file = File('${Directory.systemTemp.createTempSync('import').path}/$name');
    await t.runAsync(() => file.writeAsBytes(bytes));
    picked = (name: name, path: file.path);
  }

  testWidgets('a timetable file is checked, corrected and then repeats every week', (t) async {
    await openApp(t, {'language': 'en'}, picker: true);
    await pick(t, 'mine.csv', utf8.encode('Subject,Day,Time\nMaths,Sunday,8:00-9:30\nBiology,Monday,\nClass,Monday,8:00-14:00\nArt,Tuesday,10:00-11:00\n'));
    router(t).push('/import-schedule');
    await settle(t);
    await t.tap(find.text('Choose a file'));
    await until(t, find.text('4 entries found'));
    expect(find.text('Already in your schedule'), findsOneWidget);
    // Biology has no time yet and "Class" is there already.
    expect(find.text('Add 2 entries'), findsOneWidget);
    Future<List<Commitment>> saved() => rows(t, () => db.select(db.commitments).get());
    expect(await saved(), hasLength(1));
    await press(t, 'Add 2 entries');
    expect({for (final c in await saved()) (c.title, c.weekdays, c.startMin, c.endMin)},
        {('Class', 31, 480, 840), ('Maths', 64, 480, 570), ('Art', 2, 600, 660)});
    expect(box.read(prefsProvider).classAlarm, isTrue);
    // What still needs a time stays here.
    expect(find.text('1 entry found'), findsOneWidget);
    expect(find.text('Set the time'), findsOneWidget);
    await press(t, 'Biology');
    await press(t, 'Save');
    expect(find.text('Set the time'), findsWidgets);
    await closeApp(t);
  });

  testWidgets('a study plan fills subjects, notes and breaks, and leaves past study unticked', (t) async {
    await openApp(t, {'language': 'en'}, picker: true);
    final today = dateOnly(clock.now);
    String day(int n) => DateTime(today.year, today.month, today.day + n).toIso8601String().substring(0, 10);
    await pick(t, 'plan.csv', utf8.encode('Date,Start,End,Subject,Task,Break after,Notes\n'
        '${day(-1)},09:00,10:00,Geology,Old pages,15,\n${day(1)},09:00,10:00,Geology,New pages,15,Round 1\n${day(1)},10:15,11:00,biology,Cells,,\n'));
    router(t).push('/import-schedule');
    await settle(t);
    await t.tap(find.text('Choose a file'));
    await until(t, find.text('3 entries found'));
    expect(find.text('This time has already passed'), findsOneWidget);
    problem(t, 'review');
    await press(t, 'Add 2 entries');
    final subjects = await rows(t, () => db.select(db.subjects).get());
    final geology = subjects.singleWhere((s) => s.name == 'Geology'), biology = subjects.singleWhere((s) => s.name.toLowerCase() == 'biology');
    expect(geology.color, isNot(biology.color));
    final tasks = await rows(t, () => db.select(db.tasks).get());
    final made = tasks.singleWhere((x) => x.title == 'New pages');
    expect((made.subjectId, made.description, made.breakAfterMin, made.durationMin, made.locked, made.category),
        (geology.id, 'Round 1', 15, 60, false, 'personalStudy'));
    expect(tasks.singleWhere((x) => x.title == 'Cells').subjectId, biology.id);
    expect(tasks.where((x) => x.title == 'Old pages'), isEmpty);
    await closeApp(t);
  });

  testWidgets('a photo of a timetable is read by AI and an exam becomes a fixed task', (t) async {
    await openApp(t, {'language': 'en'}, picker: true);
    ai.answers['timetable'] = {
      'items': [
        {'title': 'Physics', 'room': 'B2', 'days': ['sun', 'tue'], 'date': '', 'start': '09:00', 'end': '10:00'},
        {'title': 'Final', 'room': '', 'days': <String>[], 'date': '2027-01-20', 'start': '12:00', 'end': '14:00'},
      ],
    };
    await pick(t, 'photo.jpg', [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
    router(t).push('/import-schedule');
    await settle(t);
    await t.tap(find.text('Take a photo'));
    await until(t, find.text('2 entries found'));
    expect((ai.asked.last.$2['images'] as List).single, startsWith('data:image/jpeg;base64,'));
    await press(t, 'Add 2 entries');
    final made = await rows(t, () => (db.select(db.tasks)..where((x) => x.title.equals('Final'))).get());
    expect((made.single.startAt, made.single.durationMin, made.single.locked), (DateTime(2027, 1, 20, 12), 120, true));
    expect((await rows(t, () => db.select(db.commitments).get())).map((c) => c.title), contains('Physics · B2'));
    await closeApp(t);
  });

  testWidgets('one time set by hand fills the row; columns can be chosen; large Arabic text fits', (t) async {
    await openApp(t, {'language': 'ar', 'textScale': 1.4}, picker: true);
    await pick(t, 'grid.csv', utf8.encode('Period,Sunday,Monday\n1,Maths,Biology\n2,Art,\n'));
    router(t).push('/import-schedule');
    await settle(t);
    problem(t, 'start');
    await t.tap(find.text('اختيار ملف'));
    await until(t, find.text('Maths'));
    problem(t, 'review');
    await press(t, 'Maths');
    problem(t, 'sheet');
    for (final label in ['من –', 'إلى –']) {
      await press(t, label);
      if (label.startsWith('إلى')) {
        await t.tap(find.byIcon(Icons.keyboard_outlined));
        await settle(t);
        await t.enterText(find.byType(TextField).at(find.byType(TextField).evaluate().length - 2), '9');
      }
      await t.tap(find.text(MaterialLocalizations.of(t.element(find.byType(TimePickerDialog))).okButtonLabel));
      await settle(t);
    }
    await press(t, 'حفظ');
    expect(find.textContaining('حُدّد الوقت لموعد آخر'), findsOneWidget);
    await press(t, 'اختيار الأعمدة');
    problem(t, 'columns');
    expect(find.byType(DropdownButtonFormField<int?>), findsNWidgets(8));
    await closeApp(t);
  });

  testWidgets('a file that is no timetable is explained and saves nothing', (t) async {
    await openApp(t, {'language': 'en'}, picker: true);
    await pick(t, 'old.xls', [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1, 0, 0]);
    router(t).push('/import-schedule');
    await settle(t);
    await t.tap(find.text('Choose a file'));
    await until(t, find.textContaining('old Excel file'));
    expect(find.text('Choose a file'), findsOneWidget);
    await closeApp(t);
  });

  testWidgets('with ChatGPT by hand, a pasted answer still waits for approval', (t) async {
    String? clipboard;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async =>
        c.method == 'Clipboard.getData' && clipboard != null ? {'text': clipboard} : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await openApp(t, {'language': 'en'}, byHand: true);
    Future<int> count() async => (await rows(t, () => db.select(db.flashcards).get())).length;
    final before = await count();
    router(t).push('/make?document=d');
    await settle(t);
    await press(t, 'Flashcards');
    await press(t, 'Make with AI');
    await press(t, 'Cancel');
    expect(find.text('Paste answer'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await press(t, 'Make with AI');
    clipboard = '```json\n{"cards": [{"front": "Pasted one", "back": "B", "page": 1}]}\n```';
    await press(t, 'Paste answer');
    expect(find.text('Pasted one'), findsOneWidget);
    expect(await count(), before);
    await closeApp(t);
  });

  testWidgets('without an AI server the app says so and everything else works', (t) async {
    await openApp(t, {'language': 'en'});
    ai.blocked = AiError.noKey;
    addTearDown(() => ai.blocked = null);
    final asked = ai.asked.length;
    router(t).push('/make?document=d');
    await settle(t);
    await press(t, 'Make with AI');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(ai.asked.length, asked);
    await press(t, 'Close');
    await closeApp(t);
  });

  testWidgets('blocked notifications are explained on Home', (t) async {
    await openApp(t, {'language': 'en'});
    expect(find.text('Notifications are off'), findsNothing);
    notifications.allowed = false;
    box.invalidate(permissionsProvider);
    await settle(t);
    expect(find.text('Notifications are off'), findsOneWidget);
    await t.tap(find.text('Allow'));
    await settle(t);
    expect(find.text('Notifications are off'), findsNothing);
    await closeApp(t);
  });
}
