import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Text of one page, slide or part, with its first heading.
typedef PageText = ({int page, String heading, String content});

enum DocKind {
  pdf({'pdf'}),
  image({'png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif', 'heic'}),
  docx({'docx'}),
  pptx({'pptx'}),
  audio({'mp3', 'm4a', 'wav', 'ogg', 'flac', 'aac', 'opus'}),
  video({'mp4', 'webm', 'mkv', 'mov', '3gp'}),
  text({'txt', 'md', 'csv'});

  const DocKind(this.extensions);
  final Set<String> extensions;

  static DocKind? ofFile(String name) {
    final ext = name.split('.').last.toLowerCase();
    return values.where((k) => k.extensions.contains(ext)).firstOrNull;
  }

  static DocKind of(String s) => values.asNameMap()[s] ?? text;
  static List<String> get allExtensions => [for (final k in values) ...k.extensions];
}

/// A file that is damaged or isn't what its name says.
class UnreadableFile implements Exception {}

/// Reads Word, PowerPoint and plain text files. Runs in an isolate.
List<PageText> extractOffice(({DocKind kind, Uint8List bytes}) f) {
  try {
    return switch (f.kind) {
      DocKind.docx => _docx(f.bytes),
      DocKind.pptx => _pptx(f.bytes),
      _ => splitText(decodeText(f.bytes)),
    };
  } on Object {
    throw UnreadableFile();
  }
}

/// UTF-8, UTF-16 with a mark, or else the Arabic Windows code page that Excel
/// uses for CSV files.
String decodeText(Uint8List b) {
  if (b.length > 1 && b[0] == 0xFF && b[1] == 0xFE) {
    return String.fromCharCodes([for (var i = 2; i + 1 < b.length; i += 2) b[i] | b[i + 1] << 8]);
  }
  try {
    final s = utf8.decode(b);
    return s.startsWith('\uFEFF') ? s.substring(1) : s;
  } on FormatException {
    return String.fromCharCodes([for (final x in b) x < 128 ? x : _windows1256.codeUnitAt(x - 128)]);
  }
}

const _windows1256 =
    '\u20AC\u067E\u201A\u0192\u201E\u2026\u2020\u2021\u02C6\u2030\u0679\u2039\u0152\u0686\u0698\u0688'
    '\u06AF\u2018\u2019\u201C\u201D\u2022\u2013\u2014\u06A9\u2122\u0691\u203A\u0153\u200C\u200D\u06BA'
    '\u00A0\u060C\u00A2\u00A3\u00A4\u00A5\u00A6\u00A7\u00A8\u00A9\u06BE\u00AB\u00AC\u00AD\u00AE\u00AF'
    '\u00B0\u00B1\u00B2\u00B3\u00B4\u00B5\u00B6\u00B7\u00B8\u00B9\u061B\u00BB\u00BC\u00BD\u00BE\u061F'
    '\u06C1\u0621\u0622\u0623\u0624\u0625\u0626\u0627\u0628\u0629\u062A\u062B\u062C\u062D\u062E\u062F'
    '\u0630\u0631\u0632\u0633\u0634\u0635\u0636\u00D7\u0637\u0638\u0639\u063A\u0640\u0641\u0642\u0643'
    '\u00E0\u0644\u00E2\u0645\u0646\u0647\u0648\u00E7\u00E8\u00E9\u00EA\u00EB\u0649\u064A\u00EE\u00EF'
    '\u064B\u064C\u064D\u064E\u00F4\u064F\u0650\u00F7\u0651\u00F9\u0652\u00FB\u00FC\u200E\u200F\u06D2';

/// Reads one XML file inside an Office file.
XmlDocument zipPart(Archive a, String name) {
  final f = a.findFile(name);
  if (f == null) throw UnreadableFile();
  // A tiny archive can hold a gigantic part; stop before it fills memory.
  if (f.size > 60 << 20) throw UnreadableFile();
  return XmlDocument.parse(utf8.decode(f.content as List<int>, allowMalformed: true));
}

String _runs(XmlElement p) {
  final out = StringBuffer();
  for (final e in p.descendantElements) {
    switch (e.name.local) {
      case 't':
        out.write(e.innerText);
      case 'tab':
        out.write('\t');
      case 'br' || 'cr':
        out.write('\n');
    }
  }
  return out.toString().trim();
}

/// Word files don't store page numbers, so a page starts at a page break that
/// Word recorded, or else after a comfortable amount of text.
List<PageText> _docx(Uint8List bytes) {
  final doc = zipPart(ZipDecoder().decodeBytes(bytes), 'word/document.xml');
  final body = doc.rootElement.childElements.firstWhere((e) => e.name.local == 'body');
  final pages = <List<String>>[[]];
  final headings = <int, String>{};
  void line(String s) {
    if (s.isNotEmpty) pages.last.add(s);
  }

  void read(XmlElement e) {
    switch (e.name.local) {
      case 'p':
        final breaks = e.descendantElements.any((x) =>
            x.name.local == 'lastRenderedPageBreak' ||
            (x.name.local == 'br' && x.attributes.any((a) => a.name.local == 'type' && a.value == 'page')));
        if (breaks && pages.last.isNotEmpty) pages.add([]);
        final style = e.descendantElements
            .where((x) => x.name.local == 'pStyle')
            .expand((x) => x.attributes)
            .where((a) => a.name.local == 'val')
            .map((a) => a.value.toLowerCase())
            .firstOrNull;
        final text = _runs(e);
        if (text.isEmpty) return;
        final heading = style != null && (style.contains('heading') || style == 'title' || RegExp(r'^[1-6]$').hasMatch(style));
        if (heading) headings.putIfAbsent(pages.length - 1, () => text);
        line(heading ? '# $text' : text);
      case 'tbl':
        for (final row in e.childElements.where((x) => x.name.local == 'tr')) {
          line(row.childElements.where((x) => x.name.local == 'tc').map(_runs).join(' | '));
        }
      case 'sdt':
        e.childElements.where((x) => x.name.local == 'sdtContent').expand((x) => x.childElements).forEach(read);
    }
  }

  body.childElements.forEach(read);
  if (pages.length == 1) return splitText(pages.first.join('\n'));
  return [
    for (final (i, p) in pages.indexed)
      (page: i + 1, heading: headings[i] ?? '', content: p.join('\n')),
  ];
}

List<PageText> _pptx(Uint8List bytes) {
  final a = ZipDecoder().decodeBytes(bytes);
  Map<String, String> rels(String path) => {
        for (final r in zipPart(a, path).rootElement.childElements)
          r.getAttribute('Id') ?? '': r.getAttribute('Target') ?? '',
      };
  final order = rels('ppt/_rels/presentation.xml.rels');
  final ids = zipPart(a, 'ppt/presentation.xml').descendantElements.where((e) => e.name.local == 'sldId').map((e) => e.attributes
      .firstWhere((x) => x.name.local == 'id' && x.name.prefix != null)
      .value);
  final out = <PageText>[];
  for (final (i, id) in ids.indexed) {
    final target = order[id] ?? '';
    final path = target.startsWith('/') ? target.substring(1) : 'ppt/$target';
    final slide = zipPart(a, path);
    var title = '';
    final lines = <String>[];
    for (final shape in slide.descendantElements.where((e) => e.name.local == 'sp' || e.name.local == 'tbl')) {
      final isTitle = shape.descendantElements.any((e) =>
          e.name.local == 'ph' && const {'title', 'ctrTitle'}.contains(e.getAttribute('type')));
      final text = shape.descendantElements
          .where((e) => e.name.local == 'p')
          .map(_runs)
          .where((s) => s.isNotEmpty)
          .join('\n');
      if (text.isEmpty) continue;
      if (isTitle && title.isEmpty) {
        title = text.replaceAll('\n', ' ');
        lines.insert(0, '# $title');
      } else {
        lines.add(text);
      }
    }
    out.add((page: i + 1, heading: title, content: lines.join('\n')));
  }
  return out;
}

/// Cuts long text into numbered parts at line ends, near [size] characters.
List<PageText> splitText(String text, {int size = 3000}) {
  final out = <PageText>[];
  var part = StringBuffer();
  void close() {
    final s = part.toString().trim();
    if (s.isNotEmpty) out.add((page: out.length + 1, heading: headingOf(s), content: s));
    part = StringBuffer();
  }

  for (var line in text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n')) {
    while (line.length > size) {
      final cut = line.lastIndexOf(' ', size);
      final at = cut < size ~/ 2 ? size : cut;
      part.writeln(line.substring(0, at));
      close();
      line = line.substring(at);
    }
    if (part.length + line.length > size) close();
    part.writeln(line);
  }
  close();
  return out;
}

final _headingLine = RegExp(
    r'^(#{1,6}\s+.+|(chapter|unit|lesson|section|part|الفصل|الوحدة|الدرس|الباب|القسم)\s+\S.*|\d+(\.\d+)*[.)]?\s+\S.*)$',
    caseSensitive: false);

/// The first short line near the top that looks like a heading.
String headingOf(String text) {
  for (final raw in text.split('\n').where((x) => x.trim().isNotEmpty).take(6)) {
    final s = raw.trim();
    if (s.length <= 90 && _headingLine.hasMatch(s) && !RegExp(r'^[\d\s.]+$').hasMatch(s)) {
      return s.replaceFirst(RegExp(r'^#+\s*'), '');
    }
  }
  return '';
}

/// Tidies text taken from a PDF: joins words split by a hyphen at a line end
/// and removes characters that carry no text.
String cleanPdfText(String s) => s
    .replaceAll('\r\n', '\n')
    .replaceAll(RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]'), '')
    .replaceAllMapped(RegExp(r'(\p{Ll})-\n(\p{Ll})', unicode: true), (m) => '${m[1]}${m[2]}')
    .replaceAll(RegExp(r'[ \t]+\n'), '\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
