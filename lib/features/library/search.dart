import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository.dart';
import '../revision/revision_logic.dart';

enum HitKind { subject, lesson, document, page, note, definition, formula, studio, card }

class Hit {
  const Hit(this.kind, this.id, this.title, {this.snippet = '', this.page});
  final HitKind kind;
  final String id, title, snippet;
  final int? page;
}

/// SQL that spells a column the way [normalise] does, so أحمد finds احمد.
String _norm(String col) {
  var s = col;
  for (final (from, to) in [
    for (final c in 'أإآٱ'.split('')) (c, 'ا'),
    ('ى', 'ي'),
    ('ة', 'ه'),
    for (var c = 0x64B; c <= 0x652; c++) (String.fromCharCode(c), ''),
    ('\u0640', ''),
    for (var i = 0; i < 10; i++) (String.fromCharCode(0x660 + i), '$i'),
  ]) {
    s = "replace($s,'$from','$to')";
  }
  return s;
}

/// Every word must appear, in any order. Newest and shortest matches first.
Future<List<Hit>> searchAll(Repository repo, String query, {int limit = 60}) async {
  final words = normalise(query).split(' ').where((w) => w.isNotEmpty).take(6).toList();
  if (words.isEmpty) return const [];
  final like = [for (final w in words) '%${w.replaceAllMapped(RegExp(r'[%_\\]'), (m) => '\\${m[0]}')}%'];
  Future<List<QueryRow>> find(String table, List<String> cols, String select, {String extra = ''}) {
    final text = _norm(cols.map((c) => "coalesce($c,'')").join("||' '||"));
    return repo.db.customSelect(
        'SELECT $select FROM $table WHERE deleted = 0 $extra AND '
        "${List.filled(words.length, "$text LIKE ? ESCAPE '\\'").join(' AND ')} "
        'ORDER BY updated_at DESC LIMIT $limit',
        variables: [for (final x in like) Variable(x)]).get();
  }

  String cut(String s) => snippet(s, words);
  return [
    for (final r in await find('subjects', ['name'], 'id, name'))
      Hit(HitKind.subject, r.read('id'), r.read('name')),
    for (final r in await find('lessons', ['title', 'chapter', 'description'], 'subject_id, title, chapter'))
      Hit(HitKind.lesson, r.read('subject_id'), r.read('title'), snippet: r.read('chapter')),
    for (final r in await find('documents', ['title', 'file_name', 'chapter'], 'id, title, chapter'))
      Hit(HitKind.document, r.read('id'), r.read('title'), snippet: r.read('chapter')),
    for (final r in await find('notes', ['title', 'body'], 'id, kind, title, body'))
      Hit(
          switch (r.read<String>('kind')) {
            'definition' => HitKind.definition,
            'formula' => HitKind.formula,
            _ => HitKind.note,
          },
          r.read('id'),
          r.read('title'),
          snippet: cut(r.read('body'))),
    for (final r in await find('studio_items', ['title', 'content', 'personal_note'], 'id, title'))
      Hit(HitKind.studio, r.read('id'), r.read('title')),
    for (final r in await find('flashcards', ['front', 'back'], 'id, front, back'))
      Hit(HitKind.card, r.read('id'), r.read('front'), snippet: cut(r.read('back'))),
    for (final r in await find('document_pages', ['heading', 'content'],
        'document_id, page, content, (SELECT title FROM documents d WHERE d.id = document_id) AS title',
        extra: 'AND document_id IN (SELECT id FROM documents WHERE deleted = 0)'))
      Hit(HitKind.page, r.read('document_id'), r.read('title'), page: r.read('page'), snippet: cut(r.read('content'))),
  ];
}

/// About 120 characters around the first word found.
String snippet(String text, List<String> words) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (flat.length <= 120) return flat;
  final low = flat.toLowerCase();
  // Letter forms can differ from the query; then the start is shown.
  final at = words.map(low.indexOf).where((i) => i >= 0).fold(flat.length, (a, b) => a < b ? a : b);
  if (at == flat.length) return '${flat.substring(0, 120)}…';
  final from = at < 40 ? 0 : flat.lastIndexOf(' ', at - 30).clamp(0, at);
  final to = (from + 120).clamp(0, flat.length);
  return '${from > 0 ? '…' : ''}${flat.substring(from, to).trim()}${to < flat.length ? '…' : ''}';
}

final searchProvider = FutureProvider.autoDispose.family<List<Hit>, String>(
    (ref, q) => searchAll(ref.watch(repoProvider), q));
