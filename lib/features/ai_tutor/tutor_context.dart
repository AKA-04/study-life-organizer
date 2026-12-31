import 'dart:convert';

import '../revision/revision_logic.dart' show normalise;

/// A piece of the student's own material the tutor may use. Its place in the
/// list is the number the tutor quotes it by.
class Passage {
  const Passage(this.title, this.text, {this.documentId, this.page});
  final String title, text;
  final String? documentId;
  final int? page;
}

typedef SourceRef = ({int n, String title, String? documentId, int? page});

const _common = {
  'the', 'and', 'for', 'are', 'was', 'what', 'how', 'why', 'this', 'that', 'with', 'from', 'can', 'you', 'explain',
  'في', 'من', 'على', 'الى', 'عن', 'ما', 'هو', 'هي', 'هذا', 'هذه', 'كيف', 'ليش', 'شو', 'اشرح', 'لي',
};

Set<String> _words(String s) => {
      for (final w in normalise(s).split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
        if (w.length > 1 && !_common.contains(w)) w.startsWith('ال') && w.length > 4 ? w.substring(2) : w,
    };

/// When everything doesn't fit in [limit] characters, keeps the passages that
/// share the most words with the question, and the page after each of them.
/// The original order is kept.
List<Passage> pickPassages(String question, List<Passage> all, {int limit = 60000}) {
  final full = [for (final p in all) if (p.text.trim().isNotEmpty) p];
  if (full.fold(0, (a, p) => a + p.text.length) <= limit) return full;
  final want = _words(question);
  final found = [for (final p in full) _words('${p.title} ${p.text}')];
  // A word that is on every page says nothing about which page to read.
  final weight = {
    for (final w in want) w: 1 / (1 + found.where((f) => f.contains(w)).length),
  };
  final score = [
    for (final f in found) want.where(f.contains).fold(0.0, (a, w) => a + weight[w]!),
  ];
  final order = List.generate(full.length, (i) => i)
    ..sort((a, b) => score[b] != score[a] ? score[b].compareTo(score[a]) : a.compareTo(b));
  final use = <int>{};
  var room = limit;
  void take(int i) {
    if (i < full.length && !use.contains(i) && full[i].text.length <= room) {
      use.add(i);
      room -= full[i].text.length;
    }
  }

  for (final i in order) {
    take(i);
    if (score[i] > 0 && i + 1 < full.length && full[i + 1].documentId == full[i].documentId) take(i + 1);
  }
  return [for (var i = 0; i < full.length; i++) if (use.contains(i)) full[i]];
}

/// The passages as one text, each under its number.
String numbered(List<Passage> all) => [
      for (final (i, p) in all.indexed) '[[${i + 1}]] ${p.title}${p.page == null ? '' : ', page ${p.page}'}\n${p.text}',
    ].join('\n\n');

/// Keeps only citations of passages that were really given, renumbered from 1.
({String text, List<SourceRef> sources}) readCitations(String answer, List<Passage> given) {
  final order = <int>[];
  final text = answer.replaceAllMapped(RegExp(r'\s*\[\[(\d+)\]\]'), (m) {
    final n = int.parse(m[1]!);
    if (n < 1 || n > given.length) return '';
    if (!order.contains(n)) order.add(n);
    return ' [${order.indexOf(n) + 1}]';
  });
  return (
    text: text.trim(),
    sources: [
      for (final (i, n) in order.indexed)
        (n: i + 1, title: given[n - 1].title, documentId: given[n - 1].documentId, page: given[n - 1].page),
    ]
  );
}

String encodeSources(List<SourceRef> s) => jsonEncode([
      for (final x in s) {'n': x.n, 'title': x.title, 'documentId': x.documentId, 'page': x.page},
    ]);

List<SourceRef> decodeSources(String json) {
  try {
    return [
      for (final x in jsonDecode(json) as List)
        if (x case {'title': final String title})
          (n: x['n'] as int? ?? 0, title: title, documentId: x['documentId'] as String?, page: x['page'] as int?),
    ];
  } on Object {
    return const [];
  }
}

List<String> documentIdsOf(String json) {
  try {
    return [for (final x in jsonDecode(json) as List) if (x is String) x];
  } on Object {
    return const [];
  }
}
