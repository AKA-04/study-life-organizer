/// Reads days, dates and times the way people write them in schedules, in
/// English and Arabic.
library;

/// Western digits instead of Arabic or Persian ones. The length stays the same.
String westernDigits(String s) => s.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
      final c = m[0]!.codeUnitAt(0);
      return '${c - (c >= 0x6F0 ? 0x6F0 : 0x660)}';
    });

/// Lower case, without vowel marks and with one form for look-alike letters.
String plain(String s) => westernDigits(s)
    .toLowerCase()
    .replaceAll(RegExp('[\u064B-\u0652\u0640\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .trim();

// Days --------------------------------------------------------------------------

const _dayNames = <String, int>{
  'monday': 1, 'mon': 1, 'اثنين': 1, 'اتنين': 1, 'لاثنين': 1, //
  'tuesday': 2, 'tue': 2, 'tues': 2, 'ثلاثاء': 2, 'ثلاثا': 2, 'تلاتاء': 2,
  'wednesday': 3, 'wed': 3, 'weds': 3, 'اربعاء': 3, 'اربعا': 3,
  'thursday': 4, 'thu': 4, 'thur': 4, 'thurs': 4, 'خميس': 4,
  'friday': 5, 'fri': 5, 'جمعه': 5,
  'saturday': 6, 'sat': 6, 'سبت': 6,
  'sunday': 7, 'sun': 7, 'احد': 7, 'حد': 7,
};

/// The letters universities use, such as MWF, TTh and ح ث خ.
const _dayCodes = <String, int>{
  'mo': 1, 'tu': 2, 'we': 3, 'th': 4, 'fr': 5, 'sa': 6, 'su': 7, //
  'm': 1, 't': 2, 'w': 3, 'r': 4, 'f': 5, 's': 7, 'u': 7,
  'ن': 1, 'ث': 2, 'ر': 3, 'خ': 4, 'ج': 5, 'س': 6, 'ح': 7,
};
final _latinCodes = RegExp(r'^(?:T[Hh]|T[Uu]|S[Uu]|S[Aa]|M[Oo]|W[Ee]|F[Rr]|[MTWRFSU])+$');
final _latinCode = RegExp('T[Hh]|T[Uu]|S[Uu]|S[Aa]|M[Oo]|W[Ee]|F[Rr]|[MTWRFSU]');
final _arabicCodes = RegExp(r'^[نثرخجسح]+$');
const _aroundDays = {'and', 'و', 'every', 'each', 'كل', 'يوم', 'ايام', 'day', 'days', 'on'};
const _until = {'to', 'till', 'until', 'الي', 'حتي', 'لغايه'};

int? _dayName(String word) {
  for (final w in [word, if (word.startsWith('و')) word.substring(1)]) {
    final d = _dayNames[w] ?? (w.startsWith('ال') ? _dayNames[w.substring(2)] : null);
    if (d != null) return d;
  }
  return null;
}

/// The weekdays a cell names, as bits, or 0 when it says anything else too.
/// [codes] also accepts letters such as MWF.
int daysIn(String cell, {bool codes = false}) {
  if (cell.length > 80) return 0;
  final days = <int>[];
  var range = false;
  for (final raw in westernDigits(cell).split(RegExp(r'[^\p{L}\p{M}]+', unicode: true))) {
    final w = plain(raw);
    if (w.isEmpty || _aroundDays.contains(w)) continue;
    if (_until.contains(w)) {
      range = true;
      continue;
    }
    final d = _dayName(w);
    if (d != null) {
      days.add(d);
    } else if (codes && _latinCodes.hasMatch(raw)) {
      days.addAll(_latinCode.allMatches(raw).map((m) => _dayCodes[m[0]!.toLowerCase()]!));
    } else if (codes && _arabicCodes.hasMatch(w)) {
      days.addAll(w.split('').map((c) => _dayCodes[c]!));
    } else {
      return 0;
    }
  }
  if (days.length == 2) {
    final span = (days[1] - days[0]) % 7;
    // "Sun - Thu" is the whole week, "Sun - Tue" two days.
    if (range || (span >= 4 && RegExp(r'\p{L}\s*[-–—]\s*\p{L}', unicode: true).hasMatch(cell))) {
      return [for (var i = 0; i <= span; i++) 1 << ((days[0] - 1 + i) % 7)].fold(0, (a, b) => a | b);
    }
  }
  return days.fold(0, (a, d) => a | 1 << (d - 1));
}

// Dates -------------------------------------------------------------------------

const _months = <String, int>{
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  'يناير': 1, 'فبراير': 2, 'مارس': 3, 'ابريل': 4, 'مايو': 5, 'يونيو': 6,
  'يوليو': 7, 'اغسطس': 8, 'سبتمبر': 9, 'اكتوبر': 10, 'نوفمبر': 11, 'ديسمبر': 12,
  'شباط': 2, 'اذار': 3, 'نيسان': 4, 'ايار': 5, 'حزيران': 6, 'تموز': 7, 'اب': 8, 'ايلول': 9,
};
final _ymd = RegExp(r'(?<!\d)(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?!\d)');
final _dmy = RegExp(r'(?<!\d)(\d{1,2})[-/.](\d{1,2})[-/.](\d{4}|\d{2})(?!\d)');
final _dm = RegExp(r'(?<![\d/])(\d{1,2})/(\d{1,2})(?![\d/])');
final _dayMonth = RegExp(r'(?<!\d)(\d{1,2})(?:st|nd|rd|th)?[\s-]+(\p{L}+)\.?(?:[\s,-]+(\d{4}))?', unicode: true);
final _monthDay = RegExp(r'(\p{L}+)\.?\s+(\d{1,2})(?:st|nd|rd|th)?(?![\d:])(?:[\s,]+(\d{4}))?', unicode: true);

int? _month(String w) =>
    _months[w] ??
    switch (w) {
      'كانون' => null, // January or December: needs its second word.
      _ => RegExp(r'^(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)(uary|ruary|ch|il|e|y|ust|t|tember|ober|ember)?$').hasMatch(w)
          ? _months[w.substring(0, 3)]
          : null,
    };

/// A date anywhere in the cell. Day before month, as in the region; a missing
/// year is the one that brings the date closest to now.
DateTime? dateIn(String cell, DateTime now) {
  final s = plain(cell).replaceAll('كانون الثاني', 'يناير').replaceAll('كانون الاول', 'ديسمبر')
      .replaceAll('تشرين الاول', 'اكتوبر').replaceAll('تشرين الثاني', 'نوفمبر');
  DateTime? make(int? y, int? m, int d) {
    if (m == null) return null;
    if (y == null) {
      y = now.year;
      final days = DateTime(y, m, d).difference(now).inDays;
      if (days < -183) y++;
      if (days > 200) y--;
    }
    if (y < 100) y += 2000;
    final t = DateTime(y, m, d);
    return t.month == m && t.day == d && y > 2000 && y < 2100 ? t : null;
  }

  int n(RegExpMatch m, int i) => int.parse(m[i]!);
  if (_ymd.firstMatch(s) case final m?) return make(n(m, 1), n(m, 2), n(m, 3));
  if (_dmy.firstMatch(s) case final m?) {
    return make(n(m, 3), n(m, 2), n(m, 1)) ?? make(n(m, 3), n(m, 1), n(m, 2));
  }
  if (_dm.firstMatch(s) case final m?) return make(null, n(m, 2), n(m, 1));
  for (final m in _dayMonth.allMatches(s)) {
    if (_month(m[2]!) case final x?) return make(m[3] == null ? null : n(m, 3), x, n(m, 1));
  }
  for (final m in _monthDay.allMatches(s)) {
    if (_month(m[1]!) case final x?) return make(m[3] == null ? null : n(m, 3), x, n(m, 2));
  }
  return null;
}

// Times -------------------------------------------------------------------------

/// A time as written: [marked] when AM or PM was given.
typedef Clock = ({int min, bool marked});
typedef Span = ({Clock start, Clock? end});

const _clock = r'(?<![\d.:/])(\d{1,2})(?:[:.](\d{2})(?::\d{2})?)?(?![\d:/]|\.\d)'
    r'\s*((?:a\.?m\.?|p\.?m\.?|صباحا|صباحًا|صباحاً|مساء|مساءً|ظهرا|ظهراً|عصرا|عصراً|ص|م)(?!\p{L}))?';
const _dash = r'\s*(?:-|–|—|~|to|till|until|إلى|الى|الي|حتى|لغاية)\s*';
final _single = RegExp('^(?:at|from|من|الساعة|الساعه)?\\s*$_clock\\s*\$', unicode: true, caseSensitive: false);
final _range = RegExp('(?:(?:from|من|الساعة|الساعه)\\s*)?$_clock$_dash$_clock(?!\\s*[-–]\\s*\\d)', unicode: true, caseSensitive: false);

Clock? _read(RegExpMatch m, int g) {
  final h = int.parse(m[g]!), min = int.parse(m[g + 1] ?? '0');
  final mark = m[g + 2]?.toLowerCase();
  if (h > 24 || min > 59 || (h == 24 && min > 0)) return null;
  if (mark == null || h > 12) return (min: h * 60 + min, marked: false);
  final pm = !mark.startsWith('a') && !mark.startsWith('ص');
  return (min: h % 12 * 60 + min + (pm ? 720 : 0), marked: true);
}

/// The time or time range that fills the whole cell. A lone number such as 8
/// may be a period, so it only counts with [bare].
Span? timeOnly(String cell, {bool bare = false}) {
  final s = westernDigits(cell).replaceAll(RegExp('[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '').trim();
  final r = _range.firstMatch(s);
  if (r != null && r.start == 0 && r.end == s.length) {
    final a = _read(r, 1), b = _read(r, 4);
    return a == null || b == null ? null : (start: a, end: b);
  }
  final m = _single.firstMatch(s);
  if (m == null || (!bare && m[2] == null && m[3] == null)) return null;
  final a = _read(m, 1);
  return a == null ? null : (start: a, end: null);
}

/// A time range among other words, and the words without it.
({Span span, String rest})? timeInside(String cell) {
  final s = westernDigits(cell);
  for (final m in _range.allMatches(s)) {
    // "Chapter 8-9" isn't a time.
    if (m[2] == null && m[3] == null && m[5] == null && m[6] == null) continue;
    final a = _read(m, 1), b = _read(m, 4);
    if (a == null || b == null) continue;
    return (span: (start: a, end: b), rest: '${cell.substring(0, m.start)}\n${cell.substring(m.end)}');
  }
  return null;
}

/// Works out AM and PM where the schedule doesn't say. With [h24] every time
/// is taken as written.
({int start, int? end}) settleSpan(Span s, {required bool h24}) {
  var a = s.start.min;
  final end = s.end;
  if (end == null) return (start: h24 || s.start.marked ? a : _daytime(a), end: null);
  var b = end.min;
  if (b == 0) b = 1440;
  if (h24) return (start: a, end: b);
  if (!s.start.marked) {
    if (end.marked) {
      if (a < 720 && a + 720 < b) a += 720;
    } else {
      a = _daytime(a);
    }
  }
  if (!end.marked && b <= a && b + 720 <= 1440) b += 720;
  // Written right to left the two can end up the wrong way round.
  if (!s.start.marked && !end.marked && b - a > 600) {
    final x = _daytime(end.min), y = s.start.min <= x ? s.start.min + 720 : s.start.min;
    if (y - x > 0 && y - x <= 240) return (start: x, end: y);
  }
  return (start: a, end: b);
}

/// Nobody has a class at 2 in the morning.
int _daytime(int m) => m < 420 && m >= 60 ? m + 720 : m;

/// The times down the side of a timetable, which only ever get later.
List<({int start, int? end})?> settleAxis(List<Span?> axis, {required bool h24}) {
  final given = [for (final s in axis) ?s];
  final early = given.length > 1 &&
      given.first.start.min >= 300 && given.first.start.min < 420 &&
      given[1].start.min > given.first.start.min && given[1].start.min < 720;
  int? last;
  return [
    for (final s in axis)
      if (s == null)
        null
      else
        () {
          var x = settleSpan(s, h24: h24);
          final raw = s.start.min;
          if (!h24 && !s.start.marked) {
            final a = last == null ? (early ? raw : _daytime(raw)) : raw <= last! && raw + 720 > last! && raw < 720 ? raw + 720 : raw;
            var b = s.end?.min;
            if (b != null && b <= a && b + 720 <= 1440) b += 720;
            // Keep the settled range when it was turned round or marked.
            if (x.end == null || b == null || (b > a && !s.end!.marked && b - a <= 600)) x = (start: a, end: b);
          }
          last = x.start;
          return x;
        }(),
  ];
}
