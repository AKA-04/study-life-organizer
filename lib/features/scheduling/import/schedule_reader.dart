/// Reads a timetable someone already has: Excel, CSV or a calendar file.
/// Everything here is plain code without Flutter, so it can run in an isolate.
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:xml/xml.dart';

import '../../library/text_extractor.dart' show UnreadableFile, decodeText, zipPart;
import '../domain/schedule_engine.dart' show dateOnly;
import 'class_draft.dart';
import 'time_words.dart';

typedef Grid = List<List<String>>;

enum FileProblem { oldExcel, tooBig, unreadable }

class ScheduleFileException implements Exception {
  const ScheduleFileException(this.problem);
  final FileProblem problem;
}

/// Which column holds what in a sheet with one class per row.
class ColumnPick {
  const ColumnPick({required this.title, this.day, this.start, this.end, this.room, this.subject, this.notes, this.breakAfter, this.headerRow = -1});
  final int title;
  final int? day, start, end, room;

  /// Only in study plans.
  final int? subject, notes, breakAfter;

  /// The last row above the data, or -1.
  final int headerRow;
}

class ScheduleRead {
  const ScheduleRead({required this.drafts, this.past = 0, this.grid, this.pick});
  final List<ClassDraft> drafts;

  /// One-time entries that are over and were left out.
  final int past;

  /// The sheet itself, for choosing the columns by hand. Calendars have none.
  final Grid? grid;
  final ColumnPick? pick;
}

const maxScheduleFile = 10 * 1024 * 1024;
const _maxRows = 2000, _maxCols = 100, _maxTitle = 100;

ScheduleRead readSchedule(({Uint8List bytes, String name, DateTime now}) f) {
  final b = f.bytes;
  if (b.length > maxScheduleFile) throw const ScheduleFileException(FileProblem.tooBig);
  bool starts(List<int> sign) => b.length > sign.length && [for (var i = 0; i < sign.length; i++) b[i] == sign[i]].every((x) => x);
  if (starts(const [0xD0, 0xCF, 0x11, 0xE0])) throw const ScheduleFileException(FileProblem.oldExcel);
  final List<Grid> sheets;
  try {
    if (starts(const [0x50, 0x4B])) {
      sheets = _xlsx(b);
    } else {
      final text = decodeText(b);
      if (text.contains('BEGIN:VCALENDAR')) return _calendar(text, f.now);
      sheets = [_csv(text)];
    }
  } on ScheduleFileException {
    rethrow;
  } on UnreadableFile {
    throw const ScheduleFileException(FileProblem.unreadable);
  } on Exception {
    throw const ScheduleFileException(FileProblem.unreadable);
  }
  ({ScheduleRead read, int score})? best;
  for (final g in sheets.where((g) => g.isNotEmpty)) {
    final r = _understand(g, f.now);
    if (best == null || r.score > best.score) best = r;
  }
  return best?.read ?? const ScheduleRead(drafts: []);
}

/// Reads a sheet again with the columns someone chose.
ScheduleRead readColumns(({Grid grid, ColumnPick pick, DateTime now}) f) {
  final t = tidyDrafts(_list(f.grid, f.pick, f.now, _is24h(f.grid)), f.now);
  return ScheduleRead(drafts: t.drafts, past: t.past, grid: f.grid, pick: f.pick);
}

({ScheduleRead read, int score}) _understand(Grid g, DateTime now) {
  final h24 = _is24h(g);
  final pick = _guessColumns(g, now);
  bool clean(ClassDraft d) => d.issue(now) == null || d.issue(now) == DraftIssue.past;
  int score(List<ClassDraft> l) => l.fold(0, (a, d) => a + (clean(d) ? 2 : d.slot.isNotEmpty ? 1 : 0));

  var found = _weekGrid(g, now, h24);
  if (score(found) == 0) {
    final list = pick == null ? const <ClassDraft>[] : _list(g, pick, now, h24);
    // A real list: most rows have all they need.
    if (list.isNotEmpty && list.where(clean).length * 2 >= list.length) {
      found = list;
    } else {
      final turned = _weekGrid([for (var c = 0; c < g.first.length; c++) [for (final r in g) r[c]]], now, h24);
      found = score(turned) > score(list) ? turned : list;
    }
  }
  final t = tidyDrafts(found, now);
  return (read: ScheduleRead(drafts: t.drafts, past: t.past, grid: g, pick: pick), score: score(found));
}

// Cells ---------------------------------------------------------------------------

final _space = RegExp(r'\s+');
final _lines = RegExp(r'[\r\n]+');
final _letter = RegExp(r'\p{L}', unicode: true);

String _short(String s) {
  final t = s.replaceAll(_space, ' ').trim();
  return t.length <= _maxTitle ? t : t.substring(0, _maxTitle).trim();
}

/// The lines of a cell as one title: "Maths · Room 4".
String _title(Iterable<String> parts) {
  final seen = <String>{};
  return _short([
    for (final p in parts.expand((p) => p.split(_lines)))
      if (p.replaceAll(RegExp(r'^[\s,;:|()\-–—]+|[\s,;:|(\-–—]+$'), '') case final t when t.isNotEmpty && seen.add(t)) t,
  ].join(' · '));
}

const _nothing = {'', '-', '--', '—', '–', '_', '.', '/', '0', 'free', 'break', 'n/a', 'none', 'off', 'فراغ', 'استراحه', 'فرصه', 'لا يوجد'};
bool _empty(String cell) => _nothing.contains(plain(cell));
const _marks = {'x', '✓', '✔', '√', '•', '*', '●', '1', 'yes', 'نعم', '✗', '×'};

final _dateText = RegExp(r'(?<!\d)(?:\d{4}[-/.]\d{1,2}[-/.]\d{1,2}|\d{1,2}[-/]\d{1,2}[-/]\d{2,4})(?!\d)');
final _oneTime = RegExp(r'(?<![\d.:])\d{1,2}:\d{2}(?::\d{2})?(?!\d)\s*(?:[ap]\.?m\.?(?!\p{L})|صباحا|مساء|(?:ص|م)(?!\p{L}))?', unicode: true, caseSensitive: false);

/// The time in a cell, and what else it says.
({Span? span, String rest}) _split(String cell, {bool bare = false}) {
  if (timeOnly(cell, bare: bare) case final s?) return (span: s, rest: '');
  final day = _dateText.firstMatch(westernDigits(cell));
  final rest = day == null ? cell : cell.replaceRange(day.start, day.end, ' ');
  final date = day == null ? '' : '${day[0]} ';
  if (day != null) {
    if (timeOnly(rest) case final s?) return (span: s, rest: date);
  }
  if (timeInside(rest) case final t?) return (span: t.span, rest: '$date${t.rest}');
  if (_oneTime.firstMatch(westernDigits(rest)) case final m?) {
    if (timeOnly(m[0]!) case final s?) return (span: s, rest: '$date${rest.replaceRange(m.start, m.end, ' ')}');
  }
  return (span: null, rest: cell);
}

bool _is24h(Grid g) => g.any((r) => r.any((c) {
      final s = _split(c).span;
      return s != null && ((!s.start.marked && s.start.min >= 780) || (s.end != null && !s.end!.marked && s.end!.min >= 780));
    }));

// A week as a table -------------------------------------------------------------------

typedef _Head = ({int day, DateTime? date});

/// The weekday each column stands for, when a row is the head of a week.
Map<int, _Head>? _heads(List<String> row, DateTime now) {
  final out = <int, _Head>{};
  var named = 0;
  for (var c = 0; c < row.length; c++) {
    final cell = row[c];
    if (cell.trim().isEmpty) continue;
    if (_split(cell).span != null) return null;
    final date = cell.length > 40 ? null : dateIn(cell, now);
    var day = daysIn(cell);
    if (day == 0 && date != null) {
      // "Sunday 4 January": the month hides the day's name.
      day = 1 << (date.weekday - 1);
    } else if (day != 0) {
      named++;
    }
    if (day != 0 && day & (day - 1) == 0) out[c] = (day: day.bitLength, date: date);
  }
  if ({for (final h in out.values) h.day}.length >= (named > 1 ? 2 : 3)) {
    final dates = [for (final h in out.values) ?h.date]..sort();
    // Several far apart dates are due dates, not a week.
    return dates.length < 2 || dates.last.difference(dates.first).inDays <= 14 ? out : null;
  }
  return out.isEmpty ? _letterHeads(row) : null;
}

/// S M T W T F S
Map<int, _Head>? _letterHeads(List<String> row) {
  final out = <int, _Head>{};
  final cells = [for (var c = 0; c < row.length; c++) if (row[c].trim().isNotEmpty) (c, plain(row[c]))];
  for (var i = 0; i < cells.length; i++) {
    final (c, w) = cells[i];
    if (w.length > 2) continue;
    final before = cells.take(i).map((x) => x.$2);
    final day = switch (w) {
      't' when before.contains('t') => 4,
      's' when i + 1 < cells.length && cells[i + 1].$2 == 'm' => 7,
      's' when before.contains('s') && !before.contains('m') => 7,
      's' when i > 0 && cells[i - 1].$2 == 's' => 7,
      's' => 6,
      _ => switch (daysIn(row[c].trim().toUpperCase(), codes: true)) { final d when d != 0 && d & (d - 1) == 0 => d.bitLength, _ => 0 },
    };
    if (day != 0) out[c] = (day: day, date: null);
  }
  return {for (final h in out.values) h.day}.length >= 4 ? out : null;
}

final _exam = RegExp(r'\b(exam|exams|midterm|final|finals|quiz)\b|امتحان|اختبار|نهائي', caseSensitive: false);

class _Row {
  _Row(this.span, this.label);
  final Span? span;
  final String label;
  final cells = <int, List<String>>{};
}

List<ClassDraft> _weekGrid(Grid g, DateTime now, bool h24) {
  final heads = [for (final r in g) _heads(r, now)];
  final dates = {for (final h in heads) if (h != null) for (final x in h.values) ?x.date};
  // One week with its dates written above it is still a weekly timetable,
  // unless it is an exam week.
  final dated = dates.length > 7 || g.any((r) => r.any(_exam.hasMatch));
  final out = <ClassDraft>[];
  for (var r = 0; r < g.length; r++) {
    final head = heads[r];
    if (head == null) continue;
    var to = r + 1;
    while (to < g.length && heads[to] == null) {
      to++;
    }
    out.addAll(_week(g, r, to, {for (final e in head.entries) e.key: (day: e.value.day, date: dated ? e.value.date : null)}, h24));
  }
  return out;
}

List<ClassDraft> _week(Grid g, int headRow, int to, Map<int, _Head> head, bool h24) {
  final body = [for (var r = headRow + 1; r < to; r++) g[r]];
  final side = [for (var c = 0; c < g.first.length; c++) if (!head.containsKey(c) && body.any((r) => r[c].trim().isNotEmpty)) c];

  // Bare numbers down the side are hours when they start like a school day,
  // and period numbers when they start at 1.
  bool hours(int c) {
    final n = [for (final r in body) ?int.tryParse(westernDigits(r[c]).trim())];
    return n.length > 1 && n.first >= 7 && n.first <= 12 && n.every((x) => x <= 24);
  }

  final bare = {for (final c in side) if (hours(c)) c};
  final rows = <_Row>[];
  for (final r in body) {
    Span? span;
    final labels = <String>[];
    for (final c in side) {
      final cell = r[c].trim();
      if (cell.isEmpty) continue;
      final s = _split(cell, bare: bare.contains(c));
      if (s.span case final x?) {
        // From and To in columns of their own.
        if (span == null) {
          span = x;
        } else if (span.end == null && x.start != span.start) {
          span = (start: span.start, end: x.start);
        }
      }
      final label = _title([s.rest]);
      if (label.isEmpty) continue;
      final named = g[headRow][c].trim();
      labels.add(_letter.hasMatch(label) || named.isEmpty ? label : _short('$named $label'));
    }
    final label = labels.isEmpty ? '' : labels.first;
    final texts = {for (final c in head.keys) if (r[c].trim().isNotEmpty) c: r[c]};
    if (label.isNotEmpty && texts.isNotEmpty && texts.length == head.length && texts.values.every((t) => _title([t]) == label)) {
      continue; // One note across the whole table.
    }
    final last = rows.isEmpty ? null : rows.last;
    final same = last != null && ((span == null && label.isEmpty) || (span == last.span && label == last.label));
    if (side.isNotEmpty && last == null && span == null && label.isEmpty) continue;
    final row = side.isNotEmpty && same ? last : _Row(span, label);
    if (!identical(row, last)) rows.add(row);
    texts.forEach((c, t) => (row.cells[c] ??= []).add(t));
  }

  final axis = settleAxis([for (final r in rows) r.span], h24: h24);
  int? step;
  ({int start, int end, bool guessed})? time(int i) {
    final a = axis[i];
    if (a == null) return null;
    if (a.end != null) return (start: a.start, end: a.end!, guessed: false);
    final next = i + 1 < axis.length ? axis[i + 1]?.start : null;
    final gap = next == null ? null : next - a.start;
    if (gap != null && gap > 0 && gap <= 180) step = gap;
    return (start: a.start, end: min(1440, a.start + (step ?? 60)), guessed: true);
  }

  final times = [for (var i = 0; i < rows.length; i++) time(i)];
  final out = <ClassDraft>[];
  // Neighbouring columns under the same day belong together.
  final columns = <(_Head, List<int>)>[];
  for (final c in head.keys.toList()..sort()) {
    final h = head[c]!;
    if (columns.isNotEmpty && columns.last.$1 == h && columns.last.$2.last == c - 1) {
      columns.last.$2.add(c);
    } else {
      columns.add((h, [c]));
    }
  }
  for (final (h, cols) in columns) {
    ClassDraft make(String title, {int? start, int? end, String slot = '', bool guessed = false}) => ClassDraft(
        title: title,
        weekdays: h.date == null ? 1 << (h.day - 1) : 0,
        date: h.date,
        start: start,
        end: end ?? (start == null ? null : min(1440, start + 60)),
        slot: start == null ? slot : '',
        guessedEnd: guessed || (start != null && end == null));

    if (side.isEmpty) {
      out.addAll(_column([for (final r in rows) cols.expand((c) => r.cells[c] ?? const <String>[]).toSet().join('\n')], make, h24));
      continue;
    }
    ClassDraft? last;
    for (var i = 0; i < rows.length; i++) {
      final texts = [for (final c in cols) ...?rows[i].cells[c]].where((t) => !_empty(t)).toSet();
      if (texts.isEmpty) continue;
      final cell = texts.join('\n');
      final label = rows[i].label;
      final t = times[i];
      if (_marks.contains(plain(cell))) {
        // A list of classes with the days ticked.
        final s = rows[i].span == null ? null : settleSpan(rows[i].span!, h24: h24);
        out.add(make(label, start: s?.start, end: s?.end));
        continue;
      }
      final lines = cell.split(_lines).where((l) => l.trim().isNotEmpty).toList();
      final several = lines.length > 1 && lines.every((l) => _split(l).span != null && _title([_split(l).rest]).isNotEmpty);
      for (final part in several ? lines : [cell]) {
        final s = _split(part);
        final own = s.span == null ? null : settleSpan(s.span!, h24: h24);
        final text = _title([s.rest]);
        final d = own != null
            ? make(text.isEmpty ? label : text, start: own.start, end: own.end)
            : make(text, start: t?.start, end: t?.end, slot: label, guessed: t?.guessed ?? false);
        if (d.title.isEmpty && d.start == null) continue;
        // The same class in the rows below each other is one long class.
        if (last != null && d.start != null && last.end != null && last.title == d.title &&
            d.start! >= last.end! && d.start! - last.end! <= 15) {
          out.removeLast();
          last = make(d.title, start: last.start, end: d.end, guessed: d.guessedEnd);
        } else {
          last = d;
        }
        out.add(last);
      }
    }
  }
  return out;
}

/// A day's classes written below each other, with nothing down the side.
List<ClassDraft> _column(List<String> cells, ClassDraft Function(String title, {int? start, int? end, String slot}) make, bool h24) {
  final found = <({String title, Span? span, int row})>[];
  for (var i = 0; i < cells.length; i++) {
    if (_empty(cells[i])) continue;
    final s = _split(cells[i]);
    final title = _title([s.rest]);
    final last = found.isEmpty ? null : found.last;
    if (title.isEmpty && last != null && last.span == null) {
      found.last = (title: last.title, span: s.span, row: last.row);
    } else if (s.span == null && last != null && last.title.isEmpty) {
      found.last = (title: title, span: last.span, row: last.row);
    } else {
      found.add((title: title, span: s.span, row: i + 1));
    }
  }
  return [
    for (final f in found)
      if (f.span == null)
        make(f.title, slot: '${f.row}')
      else if (settleSpan(f.span!, h24: h24) case final s)
        make(f.title, start: s.start, end: s.end),
  ];
}

// One class per row ---------------------------------------------------------------------

enum _Kind { title, day, start, end, room, skip }

const _headWords = <String, _Kind>{
  'code': _Kind.skip, 'no': _Kind.skip, 'number': _Kind.skip, 'id': _Kind.skip, 'section': _Kind.skip, 'sec': _Kind.skip, //
  'credit': _Kind.skip, 'credits': _Kind.skip, 'hours': _Kind.skip, 'instructor': _Kind.skip, 'teacher': _Kind.skip,
  'lecturer': _Kind.skip, 'doctor': _Kind.skip, 'professor': _Kind.skip, 'crn': _Kind.skip, 'grade': _Kind.skip, 'type': _Kind.skip,
  'رقم': _Kind.skip, 'رمز': _Kind.skip, 'كود': _Kind.skip, 'شعبه': _Kind.skip, 'معتمده': _Kind.skip, 'ساعات': _Kind.skip,
  'مدرس': _Kind.skip, 'معلم': _Kind.skip, 'معلمه': _Kind.skip, 'دكتور': _Kind.skip, 'محاضر': _Kind.skip, 'نوع': _Kind.skip,
  'date': _Kind.day, 'day': _Kind.day, 'days': _Kind.day, 'weekday': _Kind.day, 'due': _Kind.day, 'deadline': _Kind.day,
  'تاريخ': _Kind.day, 'يوم': _Kind.day, 'ايام': _Kind.day,
  'end': _Kind.end, 'ends': _Kind.end, 'finish': _Kind.end, 'to': _Kind.end, 'until': _Kind.end,
  'نهايه': _Kind.end, 'انتهاء': _Kind.end, 'الي': _Kind.end, 'حتي': _Kind.end,
  'start': _Kind.start, 'starts': _Kind.start, 'begin': _Kind.start, 'from': _Kind.start, 'time': _Kind.start, 'times': _Kind.start,
  'hour': _Kind.start, 'بدايه': _Kind.start, 'بدء': _Kind.start, 'من': _Kind.start, 'وقت': _Kind.start, 'ساعه': _Kind.start,
  'موعد': _Kind.start, 'توقيت': _Kind.start,
  'room': _Kind.room, 'hall': _Kind.room, 'location': _Kind.room, 'place': _Kind.room, 'venue': _Kind.room, 'building': _Kind.room,
  'قاعه': _Kind.room, 'مكان': _Kind.room, 'غرفه': _Kind.room, 'مبني': _Kind.room,
  'subject': _Kind.title, 'course': _Kind.title, 'class': _Kind.title, 'title': _Kind.title, 'lesson': _Kind.title,
  'module': _Kind.title, 'event': _Kind.title, 'activity': _Kind.title, 'task': _Kind.title, 'name': _Kind.title,
  'summary': _Kind.title, 'exam': _Kind.title, 'lecture': _Kind.title, 'assignment': _Kind.title,
  'ماده': _Kind.title, 'مواد': _Kind.title, 'مساق': _Kind.title, 'مقرر': _Kind.title, 'درس': _Kind.title, 'حصه': _Kind.title,
  'نشاط': _Kind.title, 'حدث': _Kind.title, 'موضوع': _Kind.title, 'اسم': _Kind.title, 'امتحان': _Kind.title, 'محاضره': _Kind.title,
  'مهمه': _Kind.title, 'عنوان': _Kind.title,
};

/// What a column's heading says it holds, the most telling word first.
Set<_Kind> _kinds(String heading) {
  if (heading.length > 40) return const {};
  final kinds = <_Kind>{
    for (final w in plain(heading).split(RegExp(r'[^\p{L}]+', unicode: true)))
      if (w.isNotEmpty) ?(_headWords[w] ?? (w.startsWith('ال') ? _headWords[w.substring(2)] : null)),
  };
  if (kinds.contains(_Kind.skip)) return const {_Kind.skip};
  // "Exam date", "Start date", "Class time" and "Room name" are not titles.
  if (kinds.length > 1) kinds.remove(_Kind.title);
  if (kinds.contains(_Kind.day) && plain(heading).contains(RegExp('date|تاريخ'))) return const {_Kind.day};
  return kinds;
}

ColumnPick? _guessColumns(Grid g, DateTime now) {
  final cols = g.first.length;
  var headerRow = -1;
  final byName = <_Kind, int>{};
  final skip = <int>{};
  for (var r = 0; r < min(30, g.length); r++) {
    final named = [for (final c in g[r]) _kinds(c)];
    final all = named.expand((k) => k).toSet()..remove(_Kind.skip);
    if (all.length < 2 || g[r].any((c) => _split(c).span != null)) continue;
    headerRow = r;
    for (var c = 0; c < cols; c++) {
      if (named[c].contains(_Kind.skip)) skip.add(c);
      for (final k in named[c]) {
        // "Course name" beats "Course", and "Start time" beats "Time".
        final better = switch (k) {
          _Kind.title => plain(g[r][c]).contains(RegExp('name|title|اسم')),
          _ => false,
        };
        if (better || !byName.containsKey(k)) byName[k] = c;
      }
    }
    if (byName[_Kind.end] == byName[_Kind.start]) byName.remove(_Kind.end);
    break;
  }

  final rows = g.skip(headerRow + 1).where((r) => r.any((c) => c.trim().isNotEmpty)).toList();
  final times = <int>[], days = <int>[], texts = <(int, double)>[];
  for (var c = 0; c < cols; c++) {
    final cells = [for (final r in rows) if (r[c].trim().isNotEmpty) r[c]];
    if (cells.isEmpty) continue;
    final parts = [for (final x in cells) _split(x)];
    bool most(Iterable<bool> x) => x.where((v) => v).length * 2 > cells.length;
    if (most(parts.map((p) => p.span != null))) times.add(c);
    if (most(parts.map((p) => p.rest.length < 60 && (daysIn(p.rest, codes: true) != 0 || dateIn(p.rest, now) != null)))) {
      days.add(c);
    } else if (!times.contains(c) && !skip.contains(c)) {
      final words = cells.where(_letter.hasMatch).toSet();
      // Names vary and have no numbers in them; course codes do.
      if (words.isNotEmpty) texts.add((c, words.length * (words.where((w) => !w.contains(RegExp(r'\d'))).length + .5) / words.length));
    }
  }
  // A study plan names the subject and, next to it, what to do.
  int? subject, notes, breakAfter;
  if (headerRow >= 0) {
    int? headed(String words) => [
          for (var c = 0; c < cols; c++)
            if (RegExp('(^|\\s)(ال)?($words)(\\s|\$)').hasMatch(plain(g[headerRow][c]))) c,
        ].firstOrNull;
    final task = headed('task|topic|مهمه|موضوع'), of = headed('subject|ماده');
    if (task != null && of != null && task != of && byName.containsKey(_Kind.day)) {
      subject = of;
      byName[_Kind.title] = task;
      notes = headed('notes?|details|description|ملاحظات|تفاصيل');
      breakAfter = headed('break|استراحه');
    }
  }
  final used = {...byName.values, ?subject, ?notes, ?breakAfter};
  int? free(Iterable<int> l) => l.where((c) => !used.contains(c)).firstOrNull;
  texts.sort((a, b) => b.$2.compareTo(a.$2));
  final title = byName[_Kind.title] ?? free(texts.map((t) => t.$1));
  if (title == null) return null;
  used.add(title);
  final start = byName[_Kind.start] ?? free(times);
  final day = byName[_Kind.day] ?? free(days.where((c) => c != title)) ?? (days.contains(start) ? start : null);
  if (start == null && day == null) return null;
  if (start != null) used.add(start);
  final end = byName[_Kind.end] ?? (byName.containsKey(_Kind.start) ? null : free(times.where((c) => c != day)));
  return ColumnPick(title: title, day: day, start: start, end: end, room: byName[_Kind.room],
      subject: subject, notes: notes, breakAfter: breakAfter, headerRow: headerRow);
}

List<ClassDraft> _list(Grid g, ColumnPick p, DateTime now, bool h24) {
  final out = <ClassDraft>[];
  var title = '';
  var days = 0;
  DateTime? date;
  void when(String cell) {
    final rest = _split(cell).rest;
    if (rest.trim().isEmpty) return;
    final on = dateIn(rest, now), d = daysIn(rest, codes: true);
    if (on == null && d == 0) return;
    date = on;
    days = on == null ? d : 0;
  }

  for (var r = p.headerRow + 1; r < g.length; r++) {
    final row = g[r];
    String at(int? c) => c == null || c >= row.length ? '' : row[c].trim();
    if (p.headerRow >= 0 && at(p.title).isNotEmpty && at(p.title) == g[p.headerRow][p.title].trim()) continue;
    final filled = {for (final c in row) if (c.trim().isNotEmpty) c.trim()};
    if (filled.isEmpty) continue;
    // "Sunday" on a line of its own, above that day's classes.
    if (filled.length == 1 && (daysIn(filled.first) != 0 || (p.day == null && dateIn(filled.first, now) != null))) {
      when(filled.first);
      continue;
    }
    var from = _split(at(p.start), bare: true);
    if (from.span == null) from = _split(at(p.day)); // Day and time in one cell.
    final to = _split(at(p.end), bare: true);
    final hasTime = from.span != null;
    final ownDay = at(p.day);
    if (ownDay.isNotEmpty) {
      days = 0;
      date = null;
      when(ownDay);
    } else if (p.day != null && !hasTime) {
      days = 0;
      date = null;
    }
    // A date and time in one cell.
    if (p.day == null || (date == null && days == 0)) when(at(p.start));
    final name = _title([at(p.title)]);
    if (name.isNotEmpty) {
      title = name;
    } else if (!hasTime) {
      continue;
    }
    if (title.isEmpty || (!hasTime && days == 0 && date == null)) continue;
    final span = from.span == null ? null : (start: from.span!.start, end: to.span?.start ?? from.span!.end);
    final s = span == null ? null : settleSpan(span, h24: h24);
    final room = at(p.room);
    final subject = _empty(at(p.subject)) ? '' : _short(at(p.subject));
    out.add(ClassDraft(
        // Weekly classes have no subject of their own.
        title: _title([if (date == null) subject, title, if (!_empty(room)) room]),
        subject: date == null ? '' : subject,
        notes: at(p.notes),
        breakAfter: min(180, int.tryParse(RegExp(r'\d{1,4}').stringMatch(plain(at(p.breakAfter))) ?? '') ?? 0),
        weekdays: date == null ? days : 0,
        date: date,
        start: s?.start,
        end: s == null ? null : s.end ?? min(1440, s.start + 60),
        guessedEnd: s != null && s.end == null));
  }
  return out;
}

// CSV ------------------------------------------------------------------------------------

Grid _csv(String text) {
  var s = text;
  String? sep;
  if (RegExp(r'^\s*sep=(.)\r?\n').firstMatch(s) case final m?) {
    sep = m[1];
    s = s.substring(m.end);
  }
  final sample = s.split('\n').take(20).join('\n').replaceAll(RegExp('"[^"]*"'), '');
  if (sep == null) {
    int count(String d) => d.allMatches(sample).length;
    sep = ['\t', ';', ',', '|'].reduce((a, b) => count(b) > count(a) ? b : a);
  }
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    if (row.length < _maxCols) row.add(cell.toString().trim());
    cell.clear();
  }

  for (var i = 0; i < s.length && rows.length < _maxRows; i++) {
    final c = s[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < s.length && s[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.toString().trim().isEmpty) {
      cell.clear();
      quoted = true;
    } else if (c == sep) {
      endCell();
    } else if (c == '\n') {
      endCell();
      rows.add(row);
      row = [];
    } else if (c != '\r') {
      cell.write(c);
    }
  }
  if (rows.length < _maxRows && (cell.isNotEmpty || row.isNotEmpty)) {
    endCell();
    rows.add(row);
  }
  return _even(rows);
}

/// Every row equally long, without the empty end.
Grid _even(Grid rows) {
  while (rows.isNotEmpty && rows.last.every((c) => c.trim().isEmpty)) {
    rows.removeLast();
  }
  var cols = 0;
  for (final r in rows) {
    cols = max(cols, r.lastIndexWhere((c) => c.trim().isNotEmpty) + 1);
  }
  return [for (final r in rows) [for (var c = 0; c < cols; c++) c < r.length ? r[c] : '']];
}

// Excel ----------------------------------------------------------------------------------

Iterable<XmlElement> _all(XmlNode x, String name) => x.descendantElements.where((e) => e.name.local == name);
Iterable<XmlElement> _kids(XmlElement x, String name) => x.childElements.where((e) => e.name.local == name);
String? _attr(XmlElement x, String name) => x.attributes.where((a) => a.name.local == name).firstOrNull?.value;

String _text(XmlElement x) => [
      for (final t in _all(x, 't'))
        // Pronunciation hints aren't part of the text.
        if (!t.ancestorElements.any((e) => e.name.local == 'rPh')) t.innerText,
    ].join();

List<Grid> _xlsx(Uint8List bytes) {
  final a = ZipDecoder().decodeBytes(bytes);
  final book = zipPart(a, 'xl/workbook.xml');
  final links = {
    for (final r in zipPart(a, 'xl/_rels/workbook.xml.rels').rootElement.childElements) _attr(r, 'Id'): _attr(r, 'Target') ?? '',
  };
  final strings = a.findFile('xl/sharedStrings.xml') == null
      ? const <String>[]
      : [for (final si in _kids(zipPart(a, 'xl/sharedStrings.xml').rootElement, 'si')) _text(si)];
  final formats = a.findFile('xl/styles.xml') == null ? const <_Format>[] : _formats(zipPart(a, 'xl/styles.xml'));
  final from1904 = _all(book, 'workbookPr').any((e) => const {'1', 'true'}.contains(_attr(e, 'date1904')));
  return [
    for (final s in _all(book, 'sheet').take(30))
      if (!(_attr(s, 'state') ?? '').toLowerCase().contains('hidden'))
        // A chart sheet has no cells.
        if (links[s.attributes.where((x) => x.name.local == 'id' && x.name.prefix != null).firstOrNull?.value] case final path?
            when path.contains('worksheets/'))
          _sheet(zipPart(a, path.startsWith('/') ? path.substring(1) : 'xl/$path'), strings, formats, from1904),
  ];
}

enum _Format { number, date, clock12 }

List<_Format> _formats(XmlDocument styles) {
  final codes = {for (final f in _all(styles, 'numFmt')) int.tryParse(_attr(f, 'numFmtId') ?? ''): _attr(f, 'formatCode') ?? ''};
  _Format of(int id) {
    if (codes[id] case final code?) {
      if (RegExp('am/pm|a/p', caseSensitive: false).hasMatch(code)) return _Format.clock12;
      final bare = code.replaceAll(RegExp(r'"[^"]*"|\\.|_.|\*.|\[(?!h+\]|m+\]|s+\])[^\]]*\]', caseSensitive: false), '');
      return RegExp('[ymdhs]', caseSensitive: false).hasMatch(bare) ? _Format.date : _Format.number;
    }
    if (id == 18 || id == 19) return _Format.clock12;
    final date = (id >= 14 && id <= 22) || (id >= 27 && id <= 36) || (id >= 45 && id <= 47) || (id >= 50 && id <= 58);
    return date ? _Format.date : _Format.number;
  }

  final xfs = _all(styles, 'cellXfs').firstOrNull;
  return xfs == null ? const [] : [for (final x in _kids(xfs, 'xf')) of(int.tryParse(_attr(x, 'numFmtId') ?? '') ?? 0)];
}

({int row, int col})? _ref(String? s) {
  final m = RegExp(r'^\$?([A-Z]{1,3})\$?(\d{1,7})$').firstMatch(s ?? '');
  if (m == null) return null;
  return (row: int.parse(m[2]!) - 1, col: m[1]!.codeUnits.fold(0, (a, c) => a * 26 + c - 64) - 1);
}

Grid _sheet(XmlDocument x, List<String> strings, List<_Format> formats, bool from1904) {
  final cells = <int, Map<int, String>>{};
  var r = -1;
  for (final row in _all(x, 'row')) {
    r = (int.tryParse(_attr(row, 'r') ?? '') ?? r + 2) - 1;
    if (r >= _maxRows) break;
    var c = -1;
    for (final cell in _kids(row, 'c')) {
      c = _ref(_attr(cell, 'r'))?.col ?? c + 1;
      if (c >= _maxCols) break;
      final v = _kids(cell, 'v').firstOrNull?.innerText ?? '';
      final text = switch (_attr(cell, 't')) {
        's' => strings.elementAtOrNull(int.tryParse(v) ?? -1) ?? '',
        'inlineStr' => _text(cell),
        'str' => v,
        'd' => v.replaceFirst('T', ' '),
        'b' => v == '1' ? 'x' : '',
        'e' => '',
        _ => _number(v, formats.elementAtOrNull(int.tryParse(_attr(cell, 's') ?? '') ?? 0) ?? _Format.number, from1904),
      };
      if (text.trim().isNotEmpty) (cells[r] ??= {})[c] = text.trim();
    }
  }
  for (final m in _all(x, 'mergeCell')) {
    final ends = (_attr(m, 'ref') ?? '').split(':');
    final a = _ref(ends.first), b = _ref(ends.last);
    if (a == null || b == null) continue;
    final text = cells[a.row]?[a.col];
    if (text == null) continue;
    for (var i = a.row; i <= min(b.row, _maxRows - 1); i++) {
      for (var j = a.col; j <= min(b.col, _maxCols - 1); j++) {
        (cells[i] ??= {})[j] = text;
      }
    }
  }
  if (cells.isEmpty) return [];
  final rows = cells.keys.reduce(max) + 1;
  final cols = cells.values.expand((c) => c.keys).reduce(max) + 1;
  return _even([for (var i = 0; i < rows; i++) [for (var j = 0; j < cols; j++) cells[i]?[j] ?? '']]);
}

/// Excel keeps dates as days since 1900 and times as part of a day.
String _number(String v, _Format f, bool from1904) {
  final n = double.tryParse(v);
  if (n == null) return v;
  if (f == _Format.number || n < 0 || n > 200000) return n == n.roundToDouble() && n.abs() < 1e15 ? '${n.round()}' : v;
  final minutes = (n * 1440).round();
  final day = minutes ~/ 1440, m = minutes % 1440;
  String two(int x) => '$x'.padLeft(2, '0');
  final h = m ~/ 60;
  final time = f == _Format.clock12
      ? '${h % 12 == 0 ? 12 : h % 12}:${two(m % 60)} ${h < 12 ? 'AM' : 'PM'}'
      : '$h:${two(m % 60)}';
  if (day == 0) return time;
  final d = DateTime.utc(from1904 ? 1904 : 1899, from1904 ? 1 : 12, (from1904 ? 1 : 30) + day);
  final date = '${d.year}-${two(d.month)}-${two(d.day)}';
  return m == 0 ? date : '$date $time';
}

// Calendar files ---------------------------------------------------------------------------

typedef _Prop = ({Map<String, String> params, String value});

ScheduleRead _calendar(String text, DateTime now) {
  tz_data.initializeTimeZones();
  final today = dateOnly(now);
  final found = <ClassDraft>[];
  var past = 0;
  Map<String, _Prop>? event;
  var inner = 0;
  for (final line in text.replaceAll(RegExp(r'\r?\n[ \t]'), '').split(RegExp(r'\r?\n'))) {
    final colon = RegExp(r'^((?:[^":]|"[^"]*")+):(.*)$').firstMatch(line);
    if (colon == null) continue;
    final head = colon[1]!.split(';'), value = colon[2]!;
    final name = head.first.toUpperCase();
    if (name == 'BEGIN') {
      if (value.trim().toUpperCase() == 'VEVENT') {
        event = {};
        inner = 0;
      } else if (event != null) {
        inner++; // An alarm has a summary of its own.
      }
    } else if (name == 'END') {
      if (event != null && inner > 0) {
        inner--;
      } else if (event != null) {
        final d = _event(event, today);
        d == null ? null : d.over ? past++ : found.add(d.draft);
        event = null;
      }
    } else if (event != null && inner == 0) {
      event.putIfAbsent(name, () => (
            params: {
              for (final p in head.skip(1))
                if (p.contains('=')) p.split('=').first.toUpperCase(): p.substring(p.indexOf('=') + 1).replaceAll('"', ''),
            },
            value: value,
          ));
    }
  }
  final t = tidyDrafts(found, now);
  return ScheduleRead(drafts: t.drafts, past: t.past + past);
}

/// [at] as shown on this phone, and how many days that moved it.
({DateTime at, bool timed, int moved})? _moment(_Prop? p) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$').firstMatch(p?.value.trim() ?? '');
  if (m == null) return null;
  int n(int i) => int.parse(m[i] ?? '0');
  final day = DateTime.utc(n(1), n(2), n(3));
  if (m[4] == null) return (at: DateTime(n(1), n(2), n(3)), timed: false, moved: 0);
  final wall = DateTime(n(1), n(2), n(3), n(4), n(5));
  DateTime at = wall;
  if (m[7] != null) {
    at = DateTime.utc(n(1), n(2), n(3), n(4), n(5)).toLocal();
  } else if (tz.timeZoneDatabase.locations[p!.params['TZID']] case final zone?) {
    at = DateTime.fromMillisecondsSinceEpoch(tz.TZDateTime(zone, n(1), n(2), n(3), n(4), n(5)).millisecondsSinceEpoch);
  }
  return (at: at, timed: true, moved: DateTime.utc(at.year, at.month, at.day).difference(day).inDays);
}

({ClassDraft draft, bool over})? _event(Map<String, _Prop> e, DateTime today) {
  final from = _moment(e['DTSTART']);
  if (from == null || e.containsKey('RECURRENCE-ID') || e['STATUS']?.value.trim().toUpperCase() == 'CANCELLED') return null;
  String clean(String? s) => (s ?? '').replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!.toLowerCase() == 'n' ? '\n' : m[1]!);
  final title = _title([clean(e['SUMMARY']?.value), clean(e['LOCATION']?.value)]);

  final start = from.timed ? from.at.hour * 60 + from.at.minute : null;
  int? end;
  if (start != null) {
    if (_moment(e['DTEND']) case final to? when to.timed) {
      end = start + to.at.difference(from.at).inMinutes;
    } else if (RegExp(r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?)?').firstMatch(e['DURATION']?.value ?? '') case final m?) {
      int n(int i) => int.parse(m[i] ?? '0');
      end = start + n(1) * 1440 + n(2) * 60 + n(3);
    }
    if (end != null) end = end <= start ? null : min(1440, end);
  }
  final rule = {
    for (final p in (e['RRULE']?.value ?? '').split(';'))
      if (p.contains('=')) p.split('=').first.toUpperCase(): p.split('=').last.trim().toUpperCase(),
  };
  final every = int.tryParse(rule['INTERVAL'] ?? '') ?? 1;
  final weekly = rule['FREQ'] == 'WEEKLY' || (rule['FREQ'] == 'DAILY' && (every == 1 || every == 7));
  ClassDraft make({int weekdays = 0, DateTime? date}) => ClassDraft(
      title: title,
      weekdays: weekdays,
      date: date,
      start: start,
      end: end ?? (start == null ? null : min(1440, start + 60)),
      guessedEnd: start != null && end == null,
      everyOther: weekdays != 0 && rule['FREQ'] == 'WEEKLY' && every > 1);
  if (!weekly) return (draft: make(date: dateOnly(from.at)), over: false);

  const names = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
  var days = 0;
  for (final d in (rule['BYDAY'] ?? '').split(',')) {
    final i = names.indexWhere(d.endsWith);
    if (i >= 0) days |= 1 << ((i + from.moved) % 7);
  }
  if (days == 0) days = rule['FREQ'] == 'DAILY' && every == 1 ? 127 : 1 << (from.at.weekday - 1);
  var last = _moment((params: const {}, value: rule['UNTIL'] ?? ''))?.at;
  if (int.tryParse(rule['COUNT'] ?? '') case final count?) {
    final perWeek = days.toRadixString(2).replaceAll('0', '').length;
    final weeks = (count / perWeek).ceil() * (rule['FREQ'] == 'WEEKLY' ? every : 1);
    last = from.at.add(Duration(days: weeks * 7 - 1));
  }
  return (draft: make(weekdays: days), over: last != null && last.isBefore(today));
}
