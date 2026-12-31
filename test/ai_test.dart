import 'dart:convert';
import 'dart:ui';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/core/db/database.dart';
import 'package:study_life_organizer/core/services/voice.dart';
import 'package:study_life_organizer/data/models.dart';
import 'package:study_life_organizer/data/store.dart';
import 'package:study_life_organizer/features/ai/ai_client.dart';
import 'package:study_life_organizer/features/ai/ai_services.dart';
import 'package:study_life_organizer/features/ai_tutor/tutor_context.dart';
import 'package:study_life_organizer/features/assistant/apply_actions.dart';
import 'package:study_life_organizer/features/revision/revision_logic.dart';
import 'package:study_life_organizer/features/studio/studio_doc.dart';

import 'helpers.dart';

void main() {
  group('server answers', () {
    test('error codes, with and without a readable body', () {
      expect(errorOf(402, {'error': 'no_credit'}), AiError.noCredit);
      expect(errorOf(429, '{"error":"limit"}'), AiError.limit);
      expect(errorOf(429, '<html>'), AiError.busy);
      expect(errorOf(401, null), AiError.signedOut);
      expect(errorOf(404, 'Not found'), AiError.noKey);
      expect(errorOf(500, {'error': 'something new'}), AiError.server);
    });

    Stream<List<int>> bytes(String s, int size) async* {
      final b = utf8.encode(s);
      for (var i = 0; i < b.length; i += size) {
        yield b.sublist(i, i + size < b.length ? i + size : b.length);
      }
    }

    test('an answer survives being cut anywhere, even inside a letter', () async {
      const s = 'data: {"delta":"مرحبا "}\n\n: ping\n\ndata: {"delta":"SN2"}\n\ndata: {"done":true}\n\n';
      for (final size in [1, 3, 7, 500]) {
        expect((await readChat(bytes(s, size)).toList()).join(), 'مرحبا SN2');
      }
    });
    test('a cut-off or failed answer never passes for a full one', () async {
      Matcher fails(AiError e) => throwsA(isA<AiException>().having((x) => x.error, 'error', e));
      await expectLater(readChat(bytes('data: {"delta":"a"}\n\n', 9)).toList(), fails(AiError.offline));
      await expectLater(readChat(bytes('data: {"delta":"a"}\n\ndata: {"error":"refused"}\n\n', 9)).toList(), fails(AiError.refused));
      await expectLater(readChat(bytes('data: {broken\n\n', 9)).toList(), fails(AiError.offline));
    });
  });

  group('checking what the AI made', () {
    test('questions that could not be marked are dropped', () {
      Map<String, dynamic> q(String kind, String answer, [List<Object?> options = const []]) =>
          {'kind': kind, 'prompt': 'P?', 'answer': answer, 'options': options, 'explanation': 'E', 'page': 3};
      final ok = readQuestion(q('choice', ' b ', ['a', 'b', '']))!;
      expect(ok.options, ['a', 'b']);
      expect((ok.answer, ok.page), ('b', 3));
      expect(readQuestion(q('choice', 'z', ['a', 'b'])), isNull);
      expect(readQuestion(q('choice', 'a', ['a', 'a'])), isNull);
      expect(readQuestion(q('trueFalse', 'True'))!.answer, 'true');
      expect(readQuestion(q('trueFalse', 'maybe')), isNull);
      expect(readQuestion(q('short', '')), isNull);
      expect(readQuestion(q('invented', 'a')), isNull);
      expect(readQuestion({'kind': 'short', 'prompt': 5}), isNull);
    });

    test('page ranges are kept only when they make sense', () {
      (int?, int?) pages(Object? a, Object? b) {
        final x = readLesson({'title': 't', 'pageFrom': a, 'pageTo': b});
        return (x.from, x.to);
      }

      expect(pages(3, 9), (3, 9));
      expect(pages(9, 3), (9, null));
      expect(pages(0, 5), (null, null));
      expect(pages('3', null), (null, null));
    });

    test('actions follow the rules of the app', () {
      AssistantAction? a(Map<String, dynamic> m) => readAction({'title': 'Read', 'kind': 'task', ...m}, monday, {'s'});
      expect(a({'at': '2027-01-05T18:00'})!.at, DateTime(2027, 1, 5, 18));
      expect(a({'at': '2027-01-03T18:00'})!.at, isNull, reason: 'the past');
      expect(a({'subjectId': 's'})!.subjectId, 's');
      expect(a({'subjectId': 'invented'})!.subjectId, isNull);
      expect(a({'minutes': 9999})!.minutes, 720);
      expect(a({'minutes': 'many', 'category': 'odd'})!.category, TaskCategory.personal);
      expect(a({'schedule': true})!.schedule, isTrue);
      expect(a({'schedule': true, 'at': '2027-01-05T18:00'})!.schedule, isFalse);
      expect(a({'kind': 'reminder'}), isNull);
      expect(a({'kind': 'exam', 'at': 'soon'}), isNull);
      expect(a({'kind': 'deleteEverything'}), isNull);
      expect(a({'title': '  '}), isNull);
    });

    test('too much text is refused before it is sent', () {
      expect(() => AiSource(text: 'x' * (maxSourceChars + 1)).toJson(), throwsA(isA<AiException>()));
    });
  });

  group('studio documents', () {
    test('damaged content is repaired', () {
      final d = StudioDoc.parse({
        'text': 4,
        'columns': ['a', 'b'],
        'rows': [['1'], ['1', '2', '3'], 'x'],
        'nodes': [{'id': '1', 'text': 'A', 'value': double.nan}, {'id': '1'}, {'id': 2, 'text': 'B', 'x': 5, 'y': 6}, null],
        'links': [{'from': '1', 'to': '2'}, {'from': '1', 'to': '2'}, {'from': '1', 'to': '1'}, {'from': '1', 'to': '9'}],
      });
      expect(d.rows, [['1', ''], ['1', '2']]);
      expect(d.nodes.map((n) => n.id), ['1', '2']);
      expect((d.nodes[0].value, d.nodes[1].at), (null, const Offset(5, 6)));
      expect(d.links, hasLength(1));
      expect(StudioDoc.decode('not json').isEmpty(StudioShape.map), isTrue);
      expect(StudioDoc.decode(d.encode()).encode(), d.encode());
      final less = d.withoutNode('1');
      expect((less.nodes.length, less.links.length, less.newNodeId() == '2'), (1, 0, false));
    });

    StudioDoc map(int n, List<(int, int)> links) => StudioDoc(
        nodes: [for (var i = 0; i < n; i++) StudioNode(id: '$i', text: '$i')],
        links: [for (final (a, b) in links) (from: '$a', to: '$b', text: '')]);

    test('boxes never overlap, in any shape and direction', () {
      final shapes = {
        'tree': map(7, [(0, 1), (0, 2), (1, 3), (1, 4), (2, 5), (2, 6)]),
        'loop': map(4, [(0, 1), (1, 2), (2, 0), (2, 3)]),
        'only a loop': map(2, [(0, 1), (1, 0)]),
        'loose': map(5, []),
        'diamond': map(6, [(0, 1), (0, 2), (1, 3), (2, 3), (3, 4), (0, 5)]),
        'wide and narrow': map(9, [(0, 1), (0, 2), (0, 3), (3, 4), (3, 5), (3, 6), (1, 7), (2, 8)]),
      };
      shapes.forEach((name, d) {
        final size = {for (final (i, n) in d.nodes.indexed) n.id: Size(80.0 + i * 25 % 90, 40.0 + i * 13 % 50)};
        for (final sideways in [true, false]) {
          for (final rtl in [true, false]) {
            final at = layoutMap(d, size, sideways: sideways, rtl: rtl);
            expect(at, hasLength(d.nodes.length));
            final boxes = [for (final e in at.entries) e.value & size[e.key]!];
            for (var i = 0; i < boxes.length; i++) {
              expect(boxes[i].left >= 0 && boxes[i].top >= 0, isTrue);
              for (var j = 0; j < i; j++) {
                expect(boxes[i].overlaps(boxes[j]), isFalse, reason: '$name sideways=$sideways rtl=$rtl: $i and $j');
              }
            }
          }
        }
      });
      expect(layoutMap(const StudioDoc(), const {}, sideways: true), isEmpty);
    });

    test('blocks keep code and formulas whole; marks toggle', () {
      expect(markdownBlocks('# A\n\ntext\nmore\n\n```\na\n\nb\n```\n\n\\[\nx\n\ny\n\\]\n\nend'),
          ['# A', 'text\nmore', '```\na\n\nb\n```', '\\[\nx\n\ny\n\\]', 'end']);
      final on = toggleMark('a word', 2, 6, '**');
      expect((on.text, on.text.substring(on.start, on.end)), ('a **word**', 'word'));
      expect(toggleMark(on.text, on.start, on.end, '**'), (text: 'a word', start: 2, end: 6));
    });
  });

  group('tutor', () {
    test('picks the pages about the question when not everything fits', () {
      final pages = [
        for (var i = 0; i < 30; i++)
          Passage('Book', '${i == 17 ? 'photosynthesis happens in chloroplasts ' : ''}${'filler words here ' * 20}', documentId: 'd', page: i + 1),
      ];
      expect(pickPassages('anything', pages), hasLength(30));
      final few = pickPassages('Explain photosynthesis', pages, limit: 1500);
      expect(few.map((p) => p.page), containsAll([18, 19]));
      expect(few.fold(0, (a, p) => a + p.text.length), lessThanOrEqualTo(1500));
      expect([...few.map((p) => p.page!)]..sort(), few.map((p) => p.page));
    });
    test('only real sources are cited', () {
      const given = [Passage('A', 'x', documentId: 'a', page: 1), Passage('B', 'y', documentId: 'b', page: 7)];
      expect(numbered(given), contains('[[2]] B, page 7\ny'));
      final r = readCitations('One [[2]]. Two [[1]] and [[2]]. Fake [[9]].', given);
      expect(r.text, 'One [1]. Two [2] and [1]. Fake.');
      expect(r.sources.map((s) => (s.n, s.documentId, s.page)), [(1, 'b', 7), (2, 'a', 1)]);
      expect(decodeSources(encodeSources(r.sources)), r.sources);
      expect(decodeSources('broken'), isEmpty);
      expect(documentIdsOf('["a",3]'), ['a']);
    });
    test('speech leaves out signs and separates the languages', () {
      expect(speakable('# Title\n\n- **one** [link](http://x) [[2]]\n\n| a | b |\n|---|---|\n| 1 | 2 |').replaceAll(RegExp(r'\s+'), ' '),
          'Title one link a b 1 2');
      expect(speechParts('Hello there. How are you? مرحبا بك. كيف حالك؟ Bye.'), hasLength(3));
      final long = speechParts('a' * 1500);
      expect(long.join(), 'a' * 1500);
      expect(long.every((p) => p.length <= 600), isTrue);
    });
  });

  group('approved suggestions', () {
    late AppDatabase db;
    setUp(() => db = memoryDb());
    tearDown(() => db.close());

    test('each kind lands in its own place', () async {
      final repo = repoOf(db, TestClock());
      await repo.put(db.userLists, UserListsCompanion.insert(id: 'li', updatedAt: 0, title: 'Groceries', kind: 'shopping', createdAt: monday));
      final at = DateTime(2027, 1, 6, 18);
      final plan = await applyActions(repo, [
        AssistantAction(kind: ActionKind.task, title: 'Read', category: TaskCategory.firstStudy, schedule: true),
        AssistantAction(kind: ActionKind.task, title: 'Call', at: at),
        AssistantAction(kind: ActionKind.reminder, title: 'Water', at: at, recurrence: Recurrence.daily),
        AssistantAction(kind: ActionKind.exam, title: 'Final', at: at),
        AssistantAction(kind: ActionKind.habit, title: 'Walk', at: at),
        const AssistantAction(kind: ActionKind.listItem, title: 'Milk', list: 'groceries '),
        const AssistantAction(kind: ActionKind.listItem, title: 'Tape'),
        const AssistantAction(kind: ActionKind.listItem, title: 'Glue'),
      ], breakMin: 10, listTitle: 'Shopping');
      final tasks = await db.select(db.tasks).get();
      final read = tasks.firstWhere((t) => t.title == 'Read'), call = tasks.firstWhere((t) => t.title == 'Call');
      expect(plan, {read.id});
      expect((read.breakAfterMin, call.breakAfterMin, call.startAt), (10, 0, at));
      expect((await db.select(db.reminders).getSingle()).recurrence, 'daily');
      expect((await db.select(db.exams).getSingle()).at, at);
      expect((await db.select(db.habits).getSingle()).remindMin, 18 * 60);
      final lists = {for (final x in await db.select(db.userLists).get()) x.id: x.title};
      expect(lists.values.toSet(), {'Groceries', 'Shopping'});
      expect({for (final i in await db.select(db.listItems).get()) i.title: lists[i.listId]},
          {'Milk': 'Groceries', 'Tape': 'Shopping', 'Glue': 'Shopping'});
    });

    test('all or none', () async {
      final repo = repoOf(db, TestClock());
      await expectLater(
          applyActions(repo, const [
            AssistantAction(kind: ActionKind.task, title: 'Read'),
            AssistantAction(kind: ActionKind.exam, title: 'No date'),
          ], breakMin: 10, listTitle: 'x'),
          throwsA(anything));
      expect(await db.select(db.tasks).get(), isEmpty);
    });
  });

  test('a task keeps its link to the document', () async {
    final db = memoryDb();
    final repo = repoOf(db, TestClock());
    await repo.saveTask(task('a').copyWith(documentId: const Value('d')));
    expect((await db.select(db.tasks).getSingle()).documentId, 'd');
    await db.close();
  });

  test('question kinds the app and the server share', () {
    expect(QuestionKind.values.map((k) => k.name), containsAll(['choice', 'trueFalse', 'short', 'exam']));
  });
}
