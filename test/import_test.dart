import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_life_organizer/features/scheduling/import/class_draft.dart';
import 'package:study_life_organizer/features/scheduling/import/schedule_reader.dart';
import 'package:study_life_organizer/features/scheduling/import/time_words.dart';

const mon = 1, tue = 2, wed = 4, thu = 8, fri = 16, sat = 32, sun = 64;
final now = DateTime(2027, 1, 4, 16, 10); // A Monday.

int hm(int h, [int m = 0]) => h * 60 + m;

ScheduleRead read(String text, {DateTime? at}) =>
    readSchedule((bytes: Uint8List.fromList(utf8.encode(text)), name: 'a.csv', now: at ?? now));

/// "Maths 64 480-540" for a class, with the date for a task.
List<String> brief(ScheduleRead r) => [
      for (final d in r.drafts)
        '${d.title} ${d.once ? d.date!.toIso8601String().substring(0, 10) : d.weekdays} ${d.start}-${d.end}${d.slot.isEmpty ? '' : ' [${d.slot}]'}',
    ];

/// A real workbook: a string is text, a (number, style) pair a styled number.
Uint8List xlsx(Map<String, Object> cells, {List<String> merges = const [], String? hidden}) {
  final rows = <int, List<String>>{};
  cells.forEach((ref, v) {
    final row = int.parse(ref.replaceAll(RegExp('[A-Z]'), ''));
    (rows[row] ??= []).add(switch (v) {
      (final num n, final int style) => '<c r="$ref" s="$style"><v>$n</v></c>',
      final int shared => '<c r="$ref" t="s"><v>$shared</v></c>',
      _ => '<c r="$ref" t="inlineStr"><is><t>$v</t></is></c>',
    });
  });
  const ns = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';
  final files = {
    'xl/workbook.xml': '<workbook $ns xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
        '${hidden == null ? '' : '<sheet name="Old" sheetId="2" state="hidden" r:id="rId2"/>'}'
        '<sheet name="A" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Target="worksheets/sheet2.xml"/></Relationships>',
    'xl/sharedStrings.xml': '<sst $ns><si><t>Biology</t></si><si><r><t>Chem</t></r><r><t>istry</t></r><rPh><t>no</t></rPh></si></sst>',
    'xl/styles.xml': '<styleSheet $ns><numFmts><numFmt numFmtId="164" formatCode="[\$-409]h:mm\\ AM/PM;@"/>'
        '<numFmt numFmtId="165" formatCode="&quot;day&quot; 0"/></numFmts>'
        '<cellXfs><xf numFmtId="0"/><xf numFmtId="20"/><xf numFmtId="164"/><xf numFmtId="14"/><xf numFmtId="22"/><xf numFmtId="165"/></cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml': '<worksheet $ns><sheetData>'
        '${[for (final r in rows.entries) '<row r="${r.key}">${r.value.join()}</row>'].join()}</sheetData>'
        '<mergeCells>${[for (final m in merges) '<mergeCell ref="$m"/>'].join()}</mergeCells></worksheet>',
    'xl/worksheets/sheet2.xml': hidden ?? '<worksheet $ns><sheetData/></worksheet>',
  };
  final a = Archive();
  files.forEach((name, text) => a.addFile(ArchiveFile.bytes(name, utf8.encode(text))));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

ScheduleRead readBook(Uint8List b) => readSchedule((bytes: b, name: 'a.xlsx', now: now));

void main() {
  group('words', () {
    test('days in English and Arabic', () {
      expect(daysIn('Sunday'), sun);
      expect(daysIn('الأحد'), sun);
      expect(daysIn('يوم الإثنين'), mon);
      expect(daysIn('الثلاثاء والخميس'), tue | thu);
      expect(daysIn('Sun, Tue & Thu'), sun | tue | thu);
      expect(daysIn('Sun - Thu'), sun | mon | tue | wed | thu);
      expect(daysIn('من الأحد إلى الخميس') == 0 || daysIn('الأحد إلى الخميس') == (sun | mon | tue | wed | thu), isTrue);
      expect(daysIn('Mon/Wed'), mon | wed);
      expect(daysIn('Sunday market'), 0);
      expect(daysIn('MWF'), 0);
      expect(daysIn('MWF', codes: true), mon | wed | fri);
      expect(daysIn('TTh', codes: true), tue | thu);
      expect(daysIn('ح ث خ', codes: true), sun | tue | thu);
    });

    test('dates', () {
      DateTime? d(String s) => dateIn(s, now);
      expect(d('2027-01-10'), DateTime(2027, 1, 10));
      expect(d('10/1/2027'), DateTime(2027, 1, 10));
      expect(d('1/25/2027'), DateTime(2027, 1, 25));
      expect(d('Sunday 10 January'), DateTime(2027, 1, 10));
      expect(d('Dec 20'), DateTime(2026, 12, 20));
      expect(d('١٠ كانون الثاني ٢٠٢٧'), DateTime(2027, 1, 10));
      expect(d('31/2/2027'), isNull);
      expect(d('Room 12'), isNull);
    });

    test('times', () {
      (int, int?)? t(String s, {bool bare = false}) {
        final x = timeOnly(s, bare: bare);
        if (x == null) return null;
        final y = settleSpan(x, h24: false);
        return (y.start, y.end);
      }

      expect(t('8:00 - 9:30'), (hm(8), hm(9, 30)));
      expect(t('8:00 AM – 9:30 AM'), (hm(8), hm(9, 30)));
      expect(t('11:00-12:30 PM'), (hm(11), hm(12, 30)));
      expect(t('1:00-2:30'), (hm(13), hm(14, 30)));
      expect(t('11-1'), (hm(11), hm(13)));
      expect(t('٨:٠٠ - ٩:٠٠ ص'), (hm(8), hm(9)));
      expect(t('2:00 م'), (hm(14), null));
      expect(t('8.30-10.15'), (hm(8, 30), hm(10, 15)));
      expect(t('8'), isNull);
      expect(t('8', bare: true), (hm(8), null));
      expect(t('25:00'), isNull);
      expect(timeInside('Read chapter 8-9'), isNull);
      expect(timeInside('Maths 8:00-9:00 R1')!.rest.split('\n').map((s) => s.trim()), ['Maths', 'R1']);
    });
  });

  group('week tables', () {
    test('days across, time ranges down', () {
      expect(brief(read('Time,Sunday,Monday,Tuesday\n8:00-9:00,Maths,Physics,Maths\n9:00-10:00,,Break,Art\n12:00-1:00,Lab,-,\n1:00-2:00,Lab,,')), [
        'Physics $mon 480-540',
        'Maths ${sun | tue} 480-540',
        'Art $tue 540-600',
        'Lab $sun 720-840',
      ]);
    });

    test('days down, times across', () {
      expect(brief(read('Day,8:00-9:00,9:00-10:00,10:00-11:00\nSunday,Maths,Maths,\nMonday,,Physics,Art')),
          ['Physics $mon 540-600', 'Art $mon 600-660', 'Maths $sun 480-600']);
    });

    test('Arabic, right to left digits, school day into the afternoon', () {
      expect(brief(read('الوقت;الأحد;الاثنين\n٨:٠٠ - ٩:٠٠;رياضيات;علوم\n١٢:٠٠ - ١:٠٠;استراحة;استراحة\n١:٠٠ - ٢:٠٠;لغة عربية;رسم')), [
        'علوم $mon 480-540',
        'رسم $mon 780-840',
        'رياضيات $sun 480-540',
        'لغة عربية $sun 780-840',
      ]);
    });

    test('periods without times keep their name', () {
      final r = read('Period,Sun,Mon,Tue\n1,Maths,Physics,Art\n2,Art,Maths,Maths');
      expect(brief(r), contains('Physics $mon null-null [Period 1]'));
      expect(brief(r), contains('Maths ${mon | tue} null-null [Period 2]'));
      expect(r.drafts.every((d) => d.issue(now) == DraftIssue.time), isTrue);
    });

    test('hours as bare numbers, and start and end in columns of their own', () {
      expect(brief(read('Hour,Sun,Mon\n8,Maths,\n9,,Art\n10,Bio,')), ['Art $mon 540-600', 'Maths $sun 480-540', 'Bio $sun 600-660']);
      expect(brief(read('From,To,Sun,Mon\n8:00,8:45,Maths,\n8:50,9:35,,Art')), ['Art $mon 530-575', 'Maths $sun 480-525']);
    });

    test('start times only: the next row ends it, and says so', () {
      final r = read('Time,Sun,Mon\n8:00,Maths,\n8:30,Maths,Art\n9:00,,Art');
      expect(brief(r), ['Art $mon 510-570', 'Maths $sun 480-540']);
      expect(r.drafts.every((d) => d.guessedEnd), isTrue);
    });

    test('times written inside the cells', () {
      expect(brief(read('Sunday,Tuesday\n"Maths\n8:00-9:30\nRoom 4","Physics 10:00-11:00"\n"Art 1:00-2:00",')),
          ['Physics $tue 600-660', 'Maths · Room 4 $sun 480-570', 'Art $sun 780-840']);
      expect(brief(read('Course,Sun,Mon,Tue\nMaths,8-9,,8-9\nArt,,10:00-11:00,')), ['Art $mon 600-660', 'Maths ${sun | tue} 480-540']);
    });

    test('classes with the days ticked', () {
      expect(brief(read('Course,Time,S,M,T,W,T\nMaths,8:00-9:00,x,,x,,x\nArt,1:00-2:00,,x,,x,')),
          ['Art ${mon | wed} 780-840', 'Maths ${sun | tue | thu} 480-540']);
    });

    test('a cell spread over several lines', () {
      expect(brief(read('Time,Sun,Mon\n8:00-9:00,Maths,Art\n,Room 4,\n,Dr Sami,\n9:00-10:00,Bio,')),
          ['Art $mon 480-540', 'Maths · Room 4 · Dr Sami $sun 480-540', 'Bio $sun 540-600']);
    });

    test('24-hour times stay as written', () {
      expect(brief(read('Time,Sun,Mon\n8:00-9:00,Maths,\n14:00-15:00,,Art\n6:00-7:00,Gym,')),
          containsAll(['Art $mon 840-900', 'Maths $sun 480-540']));
    });

    test('an exam week has dates, an ordinary week does not', () {
      expect(brief(read('Time,Sunday 10/1/2027,Monday 11/1/2027,Tuesday 12/1/2027\n9:00-11:00,Maths exam,,Art')),
          ['Maths exam 2027-01-10 540-660', 'Art 2027-01-12 540-660']);
      expect(brief(read('Time,Sunday 3/1/2027,Monday 4/1/2027\n9:00-10:00,Maths,Art')), ['Art $mon 540-600', 'Maths $sun 540-600']);
    });
  });

  group('lists', () {
    test('a registration table', () {
      expect(
          brief(read('Course No,Course Name,Section,Days,Time,Room\nCS101,Programming,2,"Sun, Tue",10:00-11:00,B12\nMA102,Calculus,1,MW,12:30-2:00,-')),
          ['Calculus ${mon | wed} 750-840', 'Programming · B12 ${sun | tue} 600-660']);
    });

    test('day and time in one cell, blank cells carry on', () {
      expect(brief(read('Subject,When\nMaths,Sunday 8:00-9:00\nArt,Mon 10:00 AM - 11:00 AM')), ['Art $mon 600-660', 'Maths $sun 480-540']);
      expect(brief(read('Day,Subject,From,To\nSunday,Maths,8,9\n,Art,9,10\nMonday,Bio,1,2')),
          ['Bio $mon 780-840', 'Maths $sun 480-540', 'Art $sun 540-600']);
    });

    test('no headings at all', () {
      expect(brief(read('Sunday,Maths,8:00-9:00\nMonday,Physics,9:00-10:00\nTuesday,Art,10:00-11:00')),
          ['Physics $mon 540-600', 'Art $tue 600-660', 'Maths $sun 480-540']);
    });

    test('dated exams, with the ones that are over counted', () {
      final r = read('المادة,التاريخ,الوقت\nرياضيات,10/1/2027,9:00\nعلوم,12/1/2027,\nقديم,1/12/2026,9:00');
      expect(brief(r), ['رياضيات 2027-01-10 540-600', 'علوم 2027-01-12 null-null']);
      expect(r.past, 1);
      expect(r.drafts.last.issue(now), isNull);
    });

    test('lessons dated every week become a weekly class', () {
      expect(brief(read('Subject,Start Date,Start Time,End Date,End Time\n${[
        for (final d in [27, 3, 10, 17]) 'Maths,$d/${d == 27 ? '12/2026' : '1/2027'},8:00 AM,,9:00 AM',
      ].join('\n')}')), ['Maths $sun 480-540']);
    });

    test('columns chosen by hand', () {
      final g = read('foo,bar,baz\nMaths,Sunday,8\nArt,Monday,9').grid!;
      final r = readColumns((grid: g, pick: const ColumnPick(title: 0, day: 1, start: 2, headerRow: 0), now: now));
      expect(brief(r), ['Art $mon 540-600', 'Maths $sun 480-540']);
    });

    test('something else finds nothing to save', () {
      for (final t in ['', 'hello', 'Name,Phone\nSara,0791\nOmar,0792', '1,2,3\n4,5,6']) {
        expect(read(t).drafts.where((d) => d.issue(now) == null), isEmpty, reason: t);
      }
    });

    test('Excel for Windows in Arabic', () {
      // "الأحد" and "علوم" in Windows-1256.
      final b = Uint8List.fromList([
        ...ascii.encode('Subject;Day;Time\n'), 0xDA, 0xE1, 0xE6, 0xE3, ...ascii.encode(';'), //
        0xC7, 0xE1, 0xC3, 0xCD, 0xCF, ...ascii.encode(';8:00-9:00\n'),
      ]);
      expect(brief(readSchedule((bytes: b, name: 'a.csv', now: now))), ['علوم $sun 480-540']);
    });
  });

  group('Excel', () {
    test('merged cells, shared text and time cells', () {
      final r = readBook(xlsx({
        'A1': 'Fall timetable', //
        'A2': 'Time', 'B2': 'Sunday', 'C2': 'Monday',
        'A3': (8 / 24, 1), 'B3': 0, 'C3': 'Lunch talk',
        'A4': (9 / 24, 1),
        'A5': (13 / 24, 2), 'C5': 1,
      }, merges: ['A1:C1', 'B3:B4']));
      expect(brief(r), ['Lunch talk $mon 480-540', 'Chemistry $mon 780-840', 'Biology $sun 480-600']);
    });

    test('dates as numbers, plain numbers left alone', () {
      final r = readBook(xlsx({
        'A1': 'Exam', 'B1': 'Date', 'C1': 'Start', 'D1': 'End', //
        'A2': 'Maths', 'B2': (46397, 3), 'C2': (.375, 1), 'D2': (.4375, 2),
        'A3': 'Art', 'B3': (46398.5, 4), 'E3': (7, 5),
      }));
      expect(brief(r), ['Maths 2027-01-10 540-630', 'Art 2027-01-11 720-780']);
    });

    test('hidden sheets are left out', () {
      final r = readBook(xlsx({'A1': 'Subject', 'B1': 'Day', 'C1': 'Time', 'A2': 'Maths', 'B2': 'Sunday', 'C2': '8:00-9:00'}, hidden: '<bad'));
      expect(brief(r), ['Maths $sun 480-540']);
    });

    test('files it cannot read say why', () {
      Matcher fails(FileProblem p) => throwsA(isA<ScheduleFileException>().having((e) => e.problem, 'problem', p));
      expect(() => readBook(Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0, 0])), fails(FileProblem.oldExcel));
      expect(() => readBook(Uint8List.fromList([0x50, 0x4B, 3, 4, 9, 9, 9])), fails(FileProblem.unreadable));
      expect(() => readBook(Uint8List(maxScheduleFile + 1)), fails(FileProblem.tooBig));
    });
  });

  group('calendar files', () {
    ScheduleRead ics(String events) => read('BEGIN:VCALENDAR\r\n$events\r\nEND:VCALENDAR');
    String event(String lines) => 'BEGIN:VEVENT\r\n$lines\r\nEND:VEVENT\r\n';

    test('weekly classes, single events and what is over', () {
      final r = ics([
        event('SUMMARY:Maths\\, part 1\r\nLOCATION:Ro\r\n om 4\r\nDTSTART:20260906T080000\r\nDTEND:20260906T093000\r\n'
            'RRULE:FREQ=WEEKLY;BYDAY=SU,TU\r\nBEGIN:VALARM\r\nSUMMARY:no\r\nTRIGGER:-PT5M\r\nEND:VALARM'),
        event('SUMMARY:Lab\r\nDTSTART:20260907T100000\r\nDURATION:PT2H\r\nRRULE:FREQ=WEEKLY;INTERVAL=2'),
        event('SUMMARY:Holiday\r\nDTSTART;VALUE=DATE:20270115'),
        event('SUMMARY:Dentist\r\nDTSTART:20270120T150000'),
        event('SUMMARY:Old course\r\nDTSTART:20250907T100000\r\nRRULE:FREQ=WEEKLY;UNTIL=20251231T000000Z'),
        event('SUMMARY:Short course\r\nDTSTART:20260907T100000\r\nRRULE:FREQ=WEEKLY;COUNT=4'),
        event('SUMMARY:Party\r\nDTSTART:20261001T150000'),
        event('SUMMARY:Gone\r\nSTATUS:CANCELLED\r\nDTSTART:20270120T150000'),
      ].join());
      expect(brief(r), [
        'Lab $mon 600-720',
        'Maths, part 1 · Room 4 ${sun | tue} 480-570',
        'Holiday 2027-01-15 null-null',
        'Dentist 2027-01-20 900-960',
      ]);
      expect(r.drafts.first.everyOther, isTrue);
      expect(r.past, 3);
    });

    test('other time zones become the time here', () {
      final here = DateTime.utc(2027, 1, 20, 9).toLocal();
      final r = ics(event('SUMMARY:A\r\nDTSTART:20270120T090000Z\r\nDTEND:20270120T100000Z') +
          event('SUMMARY:B\r\nDTSTART;TZID=Asia/Tokyo:20270120T180000') +
          event('SUMMARY:C\r\nDTSTART;TZID="Nowhere":20270120T180000'));
      final at = {for (final d in r.drafts) d.title: d.start};
      expect(at['A'], here.hour * 60 + here.minute);
      expect(at['B'], at['A']);
      expect(at['C'], hm(18));
    });
  });

  group('study plans', () {
    const head = 'Date,Weekday,Start,End,Subject,Task,Duration,Break after (min),Notes,Done\n';
    test('subject, task, notes and break each keep their place', () {
      final r = read('$head'
          '2027-01-03,Sunday,09:00,10:00,Geology,Student Book p10–17,1h,15,Round 1,☐\n'
          '2027-01-04,Monday,17:00,18:15,Biology,مراجعة الوحدة p50–52,1h,,,☐\n'
          '2027-01-04,Monday,18:15,18:23,Biology,البكتيريا p49,7m 30s,45,exactly 7m 30s,☐\n');
      expect([for (final d in r.drafts) (d.subject, d.title, d.date!.day, d.start, d.end, d.breakAfter, d.notes)], [
        ('Geology', 'Student Book p10–17', 3, 540, 600, 15, 'Round 1'),
        ('Biology', 'مراجعة الوحدة p50–52', 4, 1020, 1095, 0, ''),
        ('Biology', 'البكتيريا p49', 4, 1095, 1103, 45, 'exactly 7m 30s'),
      ]);
      // What is over stays in the list, so nothing disappears.
      expect([for (final d in r.drafts) d.over(now)], [true, false, false]);
      expect(r.drafts.map((d) => d.issue(now)), everyElement(isNull));
      expect(r.past, 0);
    });

    test('the same task on many days stays a task each day', () {
      final r = read('$head${[for (var d = 5; d < 10; d++) '2027-01-0$d,,09:00,10:00,Biology,Review,1h,,,'].join('\n')}');
      expect((r.drafts.length, r.drafts.every((d) => d.study)), (5, true));
    });

    test('Arabic headings', () {
      final r = read('التاريخ,من,إلى,المادة,المهمة,استراحة,ملاحظات\n2027-01-05,09:00,10:00,الأحياء,الوراثة,15,ص 94\n');
      final d = r.drafts.single;
      expect((d.subject, d.title, d.breakAfter, d.notes), ('الأحياء', 'الوراثة', 15, 'ص 94'));
    });

    test('weekly rows become classes that name the subject', () {
      expect(brief(read('Day,Start,End,Subject,Task\nSunday,09:00,10:00,Biology,Lab\n')), ['Biology · Lab 64 540-600']);
    });
  });

  test('entries say what is missing', () {
    ClassDraft d({String title = 'a', int days = 1, DateTime? date, int? start = 480, int? end = 540}) =>
        ClassDraft(title: title, weekdays: days, date: date, start: start, end: end);
    expect(d().issue(now), isNull);
    expect(d(title: ' ').issue(now), DraftIssue.title);
    expect(d(days: 0).issue(now), DraftIssue.day);
    expect(d(start: null, end: null).issue(now), DraftIssue.time);
    expect(d(end: 480).issue(now), DraftIssue.order);
    expect(d(date: DateTime(2027, 1, 3)).issue(now), DraftIssue.past);
    expect(d(date: DateTime(2027, 1, 5), start: null, end: null).issue(now), isNull);
  });
}
