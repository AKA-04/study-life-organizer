import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:study_life_organizer/features/studio/export.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/data/repository.dart';
import 'package:study_life_organizer/data/store.dart';
import 'package:study_life_organizer/features/library/document_service.dart';
import 'package:study_life_organizer/features/library/search.dart';
import 'package:study_life_organizer/features/library/text_extractor.dart';
import 'package:study_life_organizer/features/life/habit_logic.dart';
import 'package:study_life_organizer/features/revision/revision_logic.dart';

import 'helpers.dart';

Flashcard card({int interval = 0, int ease = 250}) => Flashcard(
    id: 'c', updatedAt: 1, deleted: false, dirty: false, front: 'f', back: 'b', dueAt: monday, intervalDays: interval, ease: ease, lapses: 0);

Lesson lesson(String id, {bool done = false}) =>
    Lesson(id: id, updatedAt: 1, deleted: false, dirty: false, subjectId: 's', title: id, chapter: '', description: '', done: done);

Uint8List zip(Map<String, String> parts) {
  final a = Archive();
  parts.forEach((n, s) {
    final b = utf8.encode(s);
    a.addFile(ArchiveFile(n, b.length, b));
  });
  return Uint8List.fromList(ZipEncoder().encode(a));
}

class FakeReader implements ImageReader {
  @override
  Future<String> read(String path) async => 'Chapter 2 Forces\nF = m a';
}

void main() {
  group('flashcards', () {
    test('gaps grow, a forgotten card returns today, ease has a floor', () {
      expect(reviewCard(card(), Grade.good, monday).dueAt.value, DateTime(2027, 1, 5));
      expect(reviewCard(card(interval: 1), Grade.good, monday).intervalDays.value, 3);
      expect(reviewCard(card(interval: 3), Grade.good, monday).intervalDays.value, 8);
      final again = reviewCard(card(interval: 30, ease: 135), Grade.again, monday);
      expect(again.dueAt.value, monday.add(const Duration(minutes: 10)));
      expect((again.intervalDays.value, again.ease.value, again.lapses.value), (0, 130, 1));
      for (final i in [0, 1, 5, 40]) {
        final d = [for (final g in [Grade.hard, Grade.good, Grade.easy]) reviewCard(card(interval: i), g, monday).intervalDays.value];
        expect(d[0] <= d[1] && d[1] < d[2], isTrue, reason: '$i $d');
        expect(d[0], greaterThan(i));
      }
      expect(reviewCard(card(interval: 300), Grade.easy, monday).intervalDays.value, 365);
    });
  });

  group('exam plan', () {
    test('covers every lesson in each pass and ends before the exam', () {
      final plan = prepPlan(lessons: [for (var i = 0; i < 5; i++) lesson('$i')], now: monday, examAt: DateTime(2027, 1, 14, 9), passes: 2);
      expect(plan, hasLength(10));
      expect(plan.where((x) => x.cycle == 1).map((x) => x.lesson.id), ['0', '1', '2', '3', '4']);
      expect(plan.first.day, DateTime(2027, 1, 4));
      expect(plan.every((x) => x.day.isBefore(DateTime(2027, 1, 14))), isTrue);
      expect(plan.last.day, DateTime(2027, 1, 13));
    });
    test('works on exam day and with nothing to study', () {
      final today = prepPlan(lessons: [lesson('a')], now: monday, examAt: monday, passes: 2);
      expect(today.every((x) => x.day == DateTime(2027, 1, 4)), isTrue);
      expect(prepPlan(lessons: [], now: monday, examAt: monday, passes: 2), isEmpty);
    });
    test('gaps follow confidence', () {
      expect([nextRevisionGap(1, 1), nextRevisionGap(3, 2), nextRevisionGap(3, 3), nextRevisionGap(99, 1)], [1, 7, 11, 17]);
    });
  });

  group('marking', () {
    test('choices, numbers and written answers', () {
      expect(markAnswer(QuestionKind.choice, 'Paris', 'Paris'), isTrue);
      expect(markAnswer(QuestionKind.choice, 'Paris', 'Rome'), isFalse);
      expect(markAnswer(QuestionKind.calculation, '9.81 m/s²', '٩٫٨ م/ث'), isTrue);
      expect(markAnswer(QuestionKind.calculation, 'x = 12', '15'), isFalse);
      expect(markAnswer(QuestionKind.calculation, '-3', '3'), isFalse);
      expect(markAnswer(QuestionKind.calculation, '1e3', '1000'), isTrue);
      expect(markAnswer(QuestionKind.calculation, 'no solution', '4'), isNull);
      expect(markAnswer(QuestionKind.short, 'الطاقة الحركية', 'الطاقه الحركيّة.'), isTrue);
      expect(markAnswer(QuestionKind.short, 'Kinetic energy', 'energy of motion'), isNull);
      expect(markAnswer(QuestionKind.exam, 'x', 'x'), isNull);
      expect(markAnswer(QuestionKind.exam, 'x', '  '), isFalse);
    });
    test('damaged answers are ignored', () {
      final a = QuizAttempt(id: 'a', updatedAt: 1, deleted: false, dirty: false, quizId: 'q', startedAt: monday, endedAt: monday, correct: 0, total: 0, answers: 'oops');
      expect(answersOf(a), isEmpty);
    });
  });

  test('readiness never counts what has not happened', () {
    final s = strengths(lessons: [lesson('a', done: true), lesson('b')], revisions: [], cards: [], reviews: [], quizzes: [], questions: [], attempts: []);
    expect(s.map((x) => x.score), [null, null]);
    expect(s.any((x) => x.weak), isFalse);
    final r = readiness(s);
    expect((r.studied, r.revised, r.results), (.5, 0, 0));
    expect(readiness([]).total, 0);
  });

  test('a habit streak skips days off and forgives an open today', () {
    const h = Habit(id: 'h', updatedAt: 1, deleted: false, dirty: false, title: 't', kind: 'habit', weekdays: 0x1F, sortOrder: 0);
    final today = DateTime(2027, 1, 4); // Monday; Saturday and Sunday are off.
    final done = {DateTime(2027, 1, 1), DateTime(2026, 12, 31)};
    expect(streak(h, done, today), 2);
    expect(streak(h, {...done, today}, today), 3);
    expect(streak(h, {}, today), 0);
    expect(streak(h.copyWith(weekdays: 0), done, today), 0);
  });

  group('reading files', () {
    const w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
    test('Word: headings, tables and page breaks', () {
      final pages = extractOffice((kind: DocKind.docx, bytes: zip({
        'word/document.xml': '<w:document $w><w:body>'
            '<w:p><w:pPr><w:pStyle w:val="Heading1"/></w:pPr><w:r><w:t>Motion</w:t></w:r></w:p>'
            '<w:p><w:r><w:t xml:space="preserve">Speed is </w:t></w:r><w:r><w:t>distance over time.</w:t></w:r></w:p>'
            '<w:tbl><w:tr><w:tc><w:p><w:r><w:t>a</w:t></w:r></w:p></w:tc><w:tc><w:p><w:r><w:t>b</w:t></w:r></w:p></w:tc></w:tr></w:tbl>'
            '<w:p><w:r><w:br w:type="page"/><w:t>القوة</w:t></w:r></w:p>'
            '</w:body></w:document>'
      })));
      expect(pages, hasLength(2));
      expect(pages[0], (page: 1, heading: 'Motion', content: '# Motion\nSpeed is distance over time.\na | b'));
      expect(pages[1].content, 'القوة');
    });
    test('PowerPoint: slides in presentation order with their titles', () {
      const ns = 'xmlns:p="p" xmlns:a="a" xmlns:r="r"';
      String slide(String t, String b) => '<p:sld $ns><p:sp><p:txBody><a:p><a:r><a:t>$b</a:t></a:r></a:p></p:txBody></p:sp>'
          '<p:sp><p:nvPr><p:ph type="title"/></p:nvPr><p:txBody><a:p><a:r><a:t>$t</a:t></a:r></a:p></p:txBody></p:sp></p:sld>';
      final pages = extractOffice((kind: DocKind.pptx, bytes: zip({
        'ppt/presentation.xml': '<p:presentation $ns><p:sldIdLst><p:sldId id="1" r:id="r2"/><p:sldId id="2" r:id="r1"/></p:sldIdLst></p:presentation>',
        'ppt/_rels/presentation.xml.rels': '<Relationships><Relationship Id="r1" Target="slides/slide1.xml"/><Relationship Id="r2" Target="slides/slide2.xml"/></Relationships>',
        'ppt/slides/slide1.xml': slide('Second', 'two'),
        'ppt/slides/slide2.xml': slide('First', 'one'),
      })));
      expect(pages, [(page: 1, heading: 'First', content: '# First\none'), (page: 2, heading: 'Second', content: '# Second\ntwo')]);
    });
    test('a damaged file says so', () {
      expect(() => extractOffice((kind: DocKind.docx, bytes: Uint8List.fromList([1, 2, 3]))), throwsA(isA<UnreadableFile>()));
    });
    test('long text is cut without losing any', () {
      final words = List.generate(3000, (i) => 'word$i').join(' ');
      final parts = splitText(words);
      expect(parts.length, greaterThan(5));
      expect(parts.map((x) => x.content).join(' ').split(RegExp(r'\s+')), words.split(' '));
      expect(splitText('  \n '), isEmpty);
    });
    test('names and headings', () {
      expect(safeFileName('../../الفصل 1: (final) v2.PDF'), '1_final_v2.pdf');
      expect(safeFileName('ملخص.pdf'), 'file.pdf');
      expect(exportName('ملخّص: الفصل 1/2'), 'ملخّص الفصل 1 2');
      expect(exportName('../..'), 'file');
      expect(headingOf('intro words here that are long\nالفصل الثالث الحركة\nx'), 'الفصل الثالث الحركة');
      expect(cleanPdfText('accel-\neration  \n\n\n\nnext\u0000'), 'acceleration\n\nnext');
    });
  });

  group('library', () {
    late AppDatabase db;
    late Repository repo;
    late Directory tmp;
    late ProviderContainer box;
    setUp(() async {
      db = memoryDb();
      tmp = await Directory.systemTemp.createTemp('slo_test');
      box = ProviderContainer(overrides: [
        ...await overrides(db, FakeNotifications(), TestClock()),
        filesRootProvider.overrideWith((_) async => Directory(p.join(tmp.path, 'files'))),
        imageReaderProvider.overrideWithValue(FakeReader()),
      ]);
      repo = box.read(repoProvider);
    });
    tearDown(() async {
      box.dispose();
      await db.close();
      await tmp.delete(recursive: true);
    });

    test('files are copied, read, found, and fully deleted', () async {
      final service = box.read(documentServiceProvider);
      final txt = File(p.join(tmp.path, 'قوانين نيوتن.txt'))..writeAsStringSync('الفصل الأول القوى\nالقوّة تساوي الكتلة في التسارع');
      final img = File(p.join(tmp.path, 'board.png'))..writeAsBytesSync([1, 2, 3]);
      final bad = File(p.join(tmp.path, 'virus.exe'))..writeAsBytesSync([1]);
      final empty = File(p.join(tmp.path, 'empty.pdf'))..writeAsBytesSync([]);
      final r = await service.add([
        for (final f in [txt, img, bad, empty]) (name: p.basename(f.path), path: f.path),
      ], (folderId: null, subjectId: null, lessonId: null));
      expect(r.added, hasLength(2));
      expect(r.refused, ['virus.exe', 'empty.pdf']);
      await service.readPending();
      final docs = {for (final d in await db.select(db.documents).get()) d.id: d};
      final text = docs[r.added[0]]!, image = docs[r.added[1]]!;
      expect((text.title, text.textState, text.pageCount), ('قوانين نيوتن', 'ready', 1));
      final page = await (db.select(db.documentPages)..where((x) => x.documentId.equals(image.id))).getSingle();
      expect((page.ocr, page.heading), (true, 'Chapter 2 Forces'));

      // Different spelling and no vowel marks still match.
      final hits = await searchAll(repo, 'الكتله القوه');
      expect(hits.map((h) => (h.kind, h.id, h.page)), [(HitKind.page, text.id, 1)]);
      expect((await searchAll(repo, 'forces chapter')).single.id, image.id);
      expect(await searchAll(repo, '100%'), isEmpty);
      expect(await searchAll(repo, "o'brien _"), isEmpty);
      expect(await searchAll(repo, '  '), isEmpty);

      await service.delete(text);
      expect(await (await service.fileOf(text)).parent.exists(), isFalse);
      expect(await searchAll(repo, 'الكتلة'), isEmpty);
    });

    test('reading again replaces the text instead of doubling it', () async {
      final service = box.read(documentServiceProvider);
      final f = File(p.join(tmp.path, 'a.txt'))..writeAsStringSync('hello there');
      final id = (await service.add([(name: 'a.txt', path: f.path)], (folderId: null, subjectId: null, lessonId: null))).added.single;
      await service.readPending();
      await service.readAgain(id);
      expect((await db.select(db.documentPages).get()).where((x) => !x.deleted), hasLength(1));
    });

    test('a removed folder passes its contents up', () async {
      Future<void> folder(String id, String? parent) =>
          repo.put(db.folders, FoldersCompanion.insert(id: id, updatedAt: 0, name: id, parentId: Value(parent)));
      await folder('a', null);
      await folder('b', 'a');
      await folder('c', 'b');
      await repo.put(db.documents, DocumentsCompanion.insert(id: 'd', updatedAt: 0, title: 'd', kind: 'pdf', fileName: 'd.pdf', addedAt: monday, folderId: const Value('b')));
      await repo.removeFolder((await db.select(db.folders).get()).firstWhere((x) => x.id == 'b'));
      final left = [for (final f in await db.select(db.folders).get()) if (!f.deleted) (f.id, f.parentId)];
      expect(left, unorderedEquals([('a', null), ('c', 'a')]));
      expect((await db.select(db.documents).getSingle()).folderId, 'a');
    });

    test('a habit can be ticked, cleared and ticked again on the same day', () async {
      final day = DateTime(2027, 1, 4);
      for (final v in [true, false, true]) {
        await repo.setHabitDone('h', day, v);
        final row = await db.select(db.habitLogs).getSingle();
        expect((row.deleted, row.dirty), (!v, true));
      }
    });
  });

  test('a version 1 database keeps its data and gains the new tables', () async {
    final dir = await Directory.systemTemp.createTemp('slo_up');
    final file = File(p.join(dir.path, 'x.db'));
    final first = AppDatabase(NativeDatabase(file));
    await repoOf(first, TestClock()).saveTask(task('old', title: 'Keep me'));
    await first.customStatement('ALTER TABLE lessons DROP COLUMN done_at');
    await first.customStatement('ALTER TABLE tasks DROP COLUMN document_id');
    const kept = {'subjects', 'lessons', 'tasks', 'commitments', 'timer_sessions', 'reminders', 'kv_entries'};
    for (final t in first.allTables) {
      if (!kept.contains(t.actualTableName)) await first.customStatement('DROP TABLE ${t.actualTableName}');
    }
    await first.customStatement('PRAGMA user_version = 1');
    await first.close();
    final db = AppDatabase(NativeDatabase(file));
    expect((await db.select(db.tasks).getSingle()).title, 'Keep me');
    for (final t in db.allTables) {
      await db.select(t).get();
    }
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.single, 2);
    await db.close();
    await dir.delete(recursive: true);
  });
}
