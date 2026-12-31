import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../data/models.dart';
import '../revision/revision_logic.dart';
import '../scheduling/domain/schedule_engine.dart';
import '../scheduling/import/class_draft.dart';
import '../settings/prefs.dart';
import '../studio/studio_doc.dart';
import 'ai_client.dart';

/// Most text sent in one request; the server refuses more. Roughly 40 dense
/// pages.
const maxSourceChars = 120000;

/// What an answer should be based on.
class AiSource {
  const AiSource({required this.text, this.title = ''});
  final String title, text;

  /// Marks each page so answers can point back to it.
  static AiSource pages(String title, Iterable<DocumentPage> pages) => AiSource(
      title: title,
      text: [for (final p in pages) if (p.content.isNotEmpty) '[page ${p.page}]\n${p.content}'].join('\n\n'));

  Map<String, Object?> toJson() {
    if (text.length > maxSourceChars) throw const AiException(AiError.tooLong);
    return {'title': title, 'text': text};
  }
}

String _s(Object? v) => v is String ? v.trim() : '';
int? _i(Object? v) => v is num && v.isFinite ? v.round() : null;
List<Map<String, dynamic>> _maps(Object? v) =>
    v is List ? [for (final x in v) if (x is Map<String, dynamic>) x] : throw const AiException(AiError.badAnswer);

/// Refuses an empty result, so no screen ever opens on nothing.
List<T> _some<T>(List<T> list) => list.isEmpty ? throw const AiException(AiError.badAnswer) : list;

abstract class _Service {
  _Service(this.ref);
  final Ref ref;
  AppPrefs get prefs => ref.read(prefsProvider);

  Future<Map<String, dynamic>> run(String job, Map<String, Object?> input) =>
      ref.read(aiProvider).job(job, {...input, 'prefs': prefs.forAi});
}

// Summaries and visual material ----------------------------------------------------

class SummaryService extends _Service {
  SummaryService(super.ref);

  Future<({String title, StudioDoc doc})> make(StudioKind kind, AiSource source, {String wish = ''}) async =>
      _doc(kind, await run('studio', {'kind': kind.name, 'source': source.toJson(), 'wish': wish}));

  Future<({String title, StudioDoc doc})> translate(StudioKind kind, String title, StudioDoc doc, String language) async {
    final r = _doc(kind, await run('translate', {'kind': kind.name, 'title': title, 'doc': jsonEncode(doc.toJson()), 'language': language}));
    // The look stays as it was: only words change.
    final old = {for (final n in doc.nodes) n.id: n};
    return (
      title: r.title,
      doc: r.doc.copy(color: doc.color, nodes: [
        for (final n in r.doc.nodes) n.copy(color: old[n.id]?.color, at: old[n.id]?.at, value: old[n.id]?.value),
      ]),
    );
  }

  ({String title, StudioDoc doc}) _doc(StudioKind kind, Map<String, dynamic> r) {
    final doc = StudioDoc.parse(r);
    if (doc.isEmpty(kind.shape)) throw const AiException(AiError.badAnswer);
    return (title: _s(r['title']), doc: doc);
  }
}

// Questions and cards ----------------------------------------------------------------

typedef CardDraft = ({String front, String back, int? page});

class QuestionDraft {
  const QuestionDraft({
    required this.kind,
    required this.prompt,
    this.options = const [],
    this.answer = '',
    this.explanation = '',
    this.page,
    this.lessonId,
    this.id,
  });
  final QuestionKind kind;
  final String prompt, answer, explanation;
  final List<String> options;
  final int? page;
  final String? lessonId, id;

  /// Whether it can be asked and marked: a choice question must contain its
  /// own answer.
  bool get valid =>
      prompt.trim().isNotEmpty &&
      answer.trim().isNotEmpty &&
      (kind != QuestionKind.choice ||
          options.toSet().length == options.length && options.length >= 2 && options.contains(answer)) &&
      (kind != QuestionKind.trueFalse || answer == 'true' || answer == 'false');
}

class QuestionGenerationService extends _Service {
  QuestionGenerationService(super.ref);

  Future<List<CardDraft>> cards(AiSource source, int count) async {
    final r = await run('cards', {'source': source.toJson(), 'count': count});
    return _some([
      for (final c in _maps(r['cards']))
        if (_s(c['front']).isNotEmpty && _s(c['back']).isNotEmpty)
          (front: _s(c['front']), back: _s(c['back']), page: _i(c['page'])),
    ]);
  }

  Future<List<QuestionDraft>> questions(AiSource source, Set<QuestionKind> kinds, int count, {String wish = ''}) async {
    final r = await run('questions', {
      'source': source.toJson(),
      'kinds': [for (final k in kinds) k.name],
      'count': count,
      'wish': wish,
    });
    return _some([
      for (final q in _maps(r['questions'])) ?readQuestion(q),
    ]);
  }
}

/// Null when the AI's question can't be used as it is.
QuestionDraft? readQuestion(Map<String, dynamic> q) {
  final kind = QuestionKind.values.asNameMap()[q['kind']];
  if (kind == null) return null;
  final options = [
    if (q['options'] is List)
      for (final o in q['options'] as List)
        if (_s(o).isNotEmpty) _s(o),
  ];
  var answer = _s(q['answer']);
  if (kind == QuestionKind.trueFalse) answer = answer.toLowerCase();
  final d = QuestionDraft(
      kind: kind,
      prompt: _s(q['prompt']),
      options: kind == QuestionKind.choice ? options : const [],
      answer: answer,
      explanation: _s(q['explanation']),
      page: _i(q['page']));
  return d.valid ? d : null;
}

// Reading documents --------------------------------------------------------------------

typedef LessonDraft = ({String chapter, String title, int? from, int? to});
typedef TermDraft = ({bool formula, String title, String body, int? page});

class DocumentAnalysisService extends _Service {
  DocumentAnalysisService(super.ref);

  /// Lessons, chapters and page ranges from a syllabus or table of contents.
  Future<List<LessonDraft>> lessons(AiSource source) async {
    final r = await run('lessons', {'source': source.toJson()});
    return _some([for (final x in _maps(r['lessons'])) if (_s(x['title']).isNotEmpty) readLesson(x)]);
  }

  Future<List<TermDraft>> terms(AiSource source) async {
    final r = await run('terms', {'source': source.toJson()});
    return _some([
      for (final x in _maps(r['terms']))
        if (_s(x['title']).isNotEmpty && _s(x['body']).isNotEmpty)
          (formula: x['kind'] == 'formula', title: _s(x['title']), body: _s(x['body']), page: _i(x['page'])),
    ]);
  }

  /// Text of a photo or scanned page, in any language.
  Future<String> readImage(List<int> bytes, String mime) async =>
      _s((await run('ocr', {'image': 'data:$mime;base64,${base64Encode(bytes)}'}))['text']);

  /// Classes and dates from photos or the text of someone's own timetable.
  Future<List<ClassDraft>> timetable({AiSource? source, List<({List<int> bytes, String mime})> images = const []}) async {
    final now = ref.read(clockProvider)();
    final r = await run('timetable', {
      if (images.isEmpty) 'source': source!.toJson() else 'images': [for (final i in images) 'data:${i.mime};base64,${base64Encode(i.bytes)}'],
      'now': now.toIso8601String().substring(0, 16),
      'weekday': now.weekday,
    });
    // Nothing found is an answer here: the screen says so.
    return [for (final x in _maps(r['items'])) ?readClass(x)];
  }

  /// Speech to text. OpenAI takes files up to 25 MB; base64 adds a third, so
  /// the app stops at 18 MB.
  Future<String> transcribe(File file) async {
    if (await file.length() > 18 << 20) throw const AiException(AiError.tooLong);
    return _s((await run('transcribe', {
      'name': file.uri.pathSegments.last,
      'audio': base64Encode(await file.readAsBytes()),
    }))['text']);
  }
}

/// Keeps only what makes sense; the screen asks for what is missing.
ClassDraft? readClass(Map<String, dynamic> x) {
  final title = [_s(x['title']), _s(x['room'])].where((t) => t.isNotEmpty).join(' · ').replaceAll(RegExp(r'\s+'), ' ');
  if (_s(x['title']).isEmpty) return null;
  int? minute(Object? v) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(_s(v));
    final t = m == null ? null : int.parse(m[1]!) * 60 + int.parse(m[2]!);
    return t == null || t > 1440 || int.parse(m![2]!) > 59 ? null : t;
  }

  final written = _s(x['date']);
  final date = RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(written) ? DateTime.tryParse(written) : null;
  const names = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  final start = minute(x['start']);
  var end = minute(x['end']);
  if (end == 0) end = 1440;
  if (start == null || (end != null && end <= start)) end = null;
  final days = x['days'];
  return ClassDraft(
      title: title.length > 100 ? title.substring(0, 100) : title,
      weekdays: date != null || days is! List ? 0 : days.map((d) => names.indexWhere((n) => n == d)).where((i) => i >= 0).fold(0, (a, i) => a | 1 << i),
      date: date,
      start: start,
      end: end ?? (start == null ? null : start + 60 > 1440 ? 1440 : start + 60),
      guessedEnd: start != null && end == null);
}

LessonDraft readLesson(Map<String, dynamic> x) {
  var from = _i(x['pageFrom']), to = _i(x['pageTo']);
  if (from == null || from < 1 || from > 99999) from = null;
  if (from == null || to == null || to < from || to > 99999) to = null;
  return (chapter: _s(x['chapter']), title: _s(x['title']), from: from, to: to);
}

// Revision ------------------------------------------------------------------------------

class RevisionService extends _Service {
  RevisionService(super.ref);

  /// Why each wrong answer is wrong, as markdown.
  Future<String> explainMistakes(List<({QuizQuestion question, String given})> wrong) async {
    final text = _s((await run('mistakes', {
      'mistakes': [
        for (final w in wrong.take(20))
          {'question': w.question.prompt, 'answer': w.question.answer, 'given': w.given},
      ],
    }))['text']);
    return text.isEmpty ? throw const AiException(AiError.badAnswer) : text;
  }
}

// Personal assistant ----------------------------------------------------------------------

enum ActionKind { task, reminder, exam, habit, listItem }

/// One change the assistant suggests. Nothing happens until the user agrees.
class AssistantAction {
  const AssistantAction({
    required this.kind,
    required this.title,
    this.category = TaskCategory.personal,
    this.subjectId,
    this.at,
    this.deadline,
    this.minutes = 45,
    this.recurrence = Recurrence.once,
    this.list = '',
    this.notes = '',
    this.schedule = false,
  });
  final ActionKind kind;
  final String title, list, notes;
  final TaskCategory category;
  final String? subjectId;
  final DateTime? at, deadline;
  final int minutes;
  final Recurrence recurrence;

  /// A task without a time that the planner should place.
  final bool schedule;
}

typedef AssistantReply = ({String text, List<AssistantAction> actions, String? open});

/// Pages the assistant may offer to open.
const assistantPages = {'plan', 'timer', 'revision', 'life', 'library', 'progress', 'reschedule'};

class PersonalAssistantService extends _Service {
  PersonalAssistantService(super.ref);

  Future<AssistantReply> ask(String request, {required List<Subject> subjects, required List<Task> tasks, required List<Exam> exams, required List<UserList> lists, AiSource? source}) async {
    final now = ref.read(clockProvider)();
    final until = addDays(dateOnly(now), 14);
    final r = await run('assistant', {
      'request': request,
      'source': source?.toJson(),
      'now': _local(now),
      'weekday': now.weekday,
      'subjects': [for (final s in subjects.take(40)) {'id': s.id, 'name': s.name}],
      'lists': [for (final x in lists.take(20)) x.title],
      'tasks': [
        for (final t in tasks.where((t) => !t.done && (t.startAt == null || t.startAt!.isBefore(until))).take(60))
          {
            'title': t.title,
            'start': t.startAt == null ? null : _local(t.startAt!),
            'minutes': t.durationMin,
            'deadline': t.deadline == null ? null : _local(t.deadline!),
          },
      ],
      'exams': [for (final e in exams.where((e) => e.at.isAfter(now)).take(20)) {'title': e.title, 'at': _local(e.at)}],
    });
    final open = _s(r['open']);
    final reply = (
      text: _s(r['reply']),
      actions: [
        for (final a in _maps(r['actions']).take(30)) ?readAction(a, now, {for (final s in subjects) s.id}),
      ],
      open: assistantPages.contains(open) ? open : null,
    );
    if (reply.text.isEmpty && reply.actions.isEmpty) throw const AiException(AiError.badAnswer);
    return reply;
  }
}

/// Local time without a zone: the model works in the user's own clock.
String _local(DateTime t) => t.toIso8601String().substring(0, 16);

/// Checks an action against the rules of the app: real subject, sane length,
/// a time that hasn't passed. Null when nothing useful is left.
AssistantAction? readAction(Map<String, dynamic> a, DateTime now, Set<String> subjectIds) {
  final kind = ActionKind.values.asNameMap()[a['kind']];
  final title = _s(a['title']);
  if (kind == null || title.isEmpty) return null;
  DateTime? time(Object? v) {
    final t = DateTime.tryParse(_s(v));
    if (t == null) return null;
    final local = DateTime(t.year, t.month, t.day, t.hour, t.minute);
    return local.isBefore(now) || local.isAfter(DateTime(now.year + 3)) ? null : local;
  }

  final at = time(a['at']);
  if (at == null && (kind == ActionKind.reminder || kind == ActionKind.exam)) return null;
  final subject = _s(a['subjectId']);
  return AssistantAction(
    kind: kind,
    title: title.length > 200 ? title.substring(0, 200) : title,
    category: TaskCategory.values.asNameMap()[a['category']] ?? TaskCategory.personal,
    subjectId: subjectIds.contains(subject) ? subject : null,
    at: at,
    deadline: time(a['deadline']),
    minutes: (_i(a['minutes']) ?? 45).clamp(5, 720),
    recurrence: Recurrence.values.asNameMap()[a['repeat']] ?? Recurrence.once,
    list: _s(a['list']),
    notes: _s(a['notes']),
    schedule: kind == ActionKind.task && at == null && a['schedule'] == true,
  );
}

// Tutor ---------------------------------------------------------------------------------------

enum TutorStyle { simple, detailed, steps, visual, exam, examples, brief, socratic }

class TutorService extends _Service {
  TutorService(super.ref);

  Stream<String> reply({
    required TutorStyle style,
    required List<Message> history,
    required String question,
    AiSource? source,
    String subject = '',
    String lesson = '',
    ({List<int> bytes, String mime})? image,
  }) =>
      ref.read(aiProvider).chat({
        'style': style.name,
        'subject': subject,
        'lesson': lesson,
        'source': source?.toJson(),
        'question': question,
        'image': image == null ? null : 'data:${image.mime};base64,${base64Encode(image.bytes)}',
        // Enough to follow the conversation without paying for all of it.
        'history': [
          for (final m in history.length > 16 ? history.sublist(history.length - 16) : history)
            {'role': m.role, 'text': m.content.length > 6000 ? m.content.substring(0, 6000) : m.content},
        ],
        'prefs': prefs.forAi,
      });
}

final summaryServiceProvider = Provider(SummaryService.new);
final questionServiceProvider = Provider(QuestionGenerationService.new);
final analysisServiceProvider = Provider(DocumentAnalysisService.new);
final revisionServiceProvider = Provider(RevisionService.new);
final assistantServiceProvider = Provider(PersonalAssistantService.new);
final tutorServiceProvider = Provider(TutorService.new);
