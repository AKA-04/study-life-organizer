import 'dart:convert';
import 'dart:math';
import 'dart:ui';

enum StudioShape { text, table, map, timeline, blocks, chart }

/// Everything the studio can make. The names are stored and sent to the AI
/// server, so they must not change.
enum StudioKind {
  summaryDetailed(StudioShape.text),
  summaryShort(StudioShape.text),
  summaryExam(StudioShape.text),
  summaryChapter(StudioShape.text),
  summaryPages(StudioShape.text),
  formulaSheet(StudioShape.text),
  definitions(StudioShape.text),
  questionsAnswers(StudioShape.text),
  comparisonTable(StudioShape.table),
  mindMap(StudioShape.map),
  conceptMap(StudioShape.map),
  flowchart(StudioShape.map),
  diagram(StudioShape.map),
  timeline(StudioShape.timeline),
  infographic(StudioShape.blocks),
  illustrated(StudioShape.blocks),
  comparisonChart(StudioShape.chart);

  const StudioKind(this.shape);
  final StudioShape shape;

  static StudioKind of(String s) => values.asNameMap()[s] ?? summaryShort;
}

/// A box, event, picture block or bar, depending on the shape.
class StudioNode {
  const StudioNode({
    required this.id,
    this.text = '',
    this.detail = '',
    this.icon = '',
    this.value,
    this.color,
    this.at,
  });

  final String id, text, detail;

  /// A key of studioIcons for blocks, or 'decision' in a flowchart.
  final String icon;
  final double? value;
  final int? color;

  /// Set once the user moves the box; otherwise the layout decides.
  final Offset? at;

  StudioNode copy({String? text, String? detail, String? icon, double? value, int? color, Offset? at, bool resetAt = false}) =>
      StudioNode(
          id: id,
          text: text ?? this.text,
          detail: detail ?? this.detail,
          icon: icon ?? this.icon,
          value: value ?? this.value,
          color: color ?? this.color,
          at: resetAt ? null : at ?? this.at);

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'detail': detail,
        'icon': icon,
        'value': value,
        'color': color,
        if (at != null) 'x': at!.dx,
        if (at != null) 'y': at!.dy,
      };
}

typedef StudioLink = ({String from, String to, String text});

/// The content of a studio item. Each shape uses only the fields it needs.
class StudioDoc {
  const StudioDoc({
    this.text = '',
    this.columns = const [],
    this.rows = const [],
    this.nodes = const [],
    this.links = const [],
    this.unit = '',
    this.color,
  });

  final String text, unit;
  final List<String> columns;
  final List<List<String>> rows;
  final List<StudioNode> nodes;
  final List<StudioLink> links;
  final int? color;

  StudioDoc copy({
    String? text,
    List<String>? columns,
    List<List<String>>? rows,
    List<StudioNode>? nodes,
    List<StudioLink>? links,
    String? unit,
    int? color,
  }) =>
      StudioDoc(
          text: text ?? this.text,
          columns: columns ?? this.columns,
          rows: rows ?? this.rows,
          nodes: nodes ?? this.nodes,
          links: links ?? this.links,
          unit: unit ?? this.unit,
          color: color ?? this.color);

  bool isEmpty(StudioShape shape) => switch (shape) {
        StudioShape.text => text.trim().isEmpty,
        StudioShape.table => columns.isEmpty,
        _ => nodes.isEmpty,
      };

  Map<String, Object?> toJson() => {
        'text': text,
        'columns': columns,
        'rows': rows,
        'nodes': [for (final n in nodes) n.toJson()],
        'links': [for (final x in links) {'from': x.from, 'to': x.to, 'text': x.text}],
        'unit': unit,
        'color': color,
      };

  String encode() => jsonEncode(toJson());

  static StudioDoc decode(String s) {
    try {
      return parse(jsonDecode(s) as Map<String, dynamic>);
    } on Object {
      return const StudioDoc();
    }
  }

  /// Accepts stored or AI-made JSON and repairs what can be repaired: rows
  /// get the width of the header, doubled ids and links to nothing are
  /// dropped. Never throws on wrong field types.
  static StudioDoc parse(Map<String, dynamic> j) {
    String str(Object? v) => v is String ? v : v is num || v is bool ? '$v' : '';
    List<dynamic> list(Object? v) => v is List ? v : const [];
    final columns = [for (final c in list(j['columns'])) str(c)];
    final seen = <String>{};
    final nodes = <StudioNode>[
      for (final n in list(j['nodes']))
        if (n is Map && str(n['id']).isNotEmpty && seen.add(str(n['id'])))
          StudioNode(
              id: str(n['id']),
              text: str(n['text']),
              detail: str(n['detail']),
              icon: str(n['icon']),
              value: switch (n['value']) { final num v when v.isFinite => v.toDouble(), _ => null },
              color: n['color'] is int ? n['color'] as int : null,
              at: n['x'] is num && n['y'] is num
                  ? Offset((n['x'] as num).toDouble(), (n['y'] as num).toDouble())
                  : null),
    ];
    final linked = <(String, String)>{};
    return StudioDoc(
      text: str(j['text']),
      columns: columns,
      rows: [
        for (final r in list(j['rows']))
          if (r is List) [for (var i = 0; i < columns.length; i++) i < r.length ? str(r[i]) : ''],
      ],
      nodes: nodes,
      links: [
        for (final x in list(j['links']))
          if (x is Map &&
              x['from'] != x['to'] &&
              seen.contains(str(x['from'])) &&
              seen.contains(str(x['to'])) &&
              linked.add((str(x['from']), str(x['to']))))
            (from: str(x['from']), to: str(x['to']), text: str(x['text'])),
      ],
      unit: str(j['unit']),
      color: j['color'] is int ? j['color'] as int : null,
    );
  }

  StudioDoc withoutNode(String id) => copy(
      nodes: nodes.where((n) => n.id != id).toList(),
      links: links.where((x) => x.from != id && x.to != id).toList());

  String newNodeId() {
    var i = nodes.length + 1;
    while (nodes.any((n) => n.id == 'n$i')) {
      i++;
    }
    return 'n$i';
  }
}

/// Places every box: rank by the longest way from a start box, siblings side
/// by side and parents centred over them. Loops can't hang it. Boxes the user
/// moved keep their place. The result has no negative positions.
Map<String, Offset> layoutMap(StudioDoc doc, Map<String, Size> size, {required bool sideways, bool rtl = false}) {
  if (doc.nodes.isEmpty) return const {};
  const gapAcross = 22.0, gapAlong = 64.0;
  final ids = [for (final n in doc.nodes) n.id];
  final out = {for (final id in ids) id: [for (final x in doc.links) if (x.from == id) x.to]};
  final hasParent = {for (final x in doc.links) x.to};

  // Ranks, ignoring links that close a loop.
  final rank = <String, int>{};
  final parent = <String, String?>{};
  final path = <String>{};
  void visit(String id, String? from, int depth) {
    if (path.contains(id) || depth > ids.length) return;
    if (rank.containsKey(id) && rank[id]! >= depth) return;
    rank[id] = depth;
    parent[id] = from;
    path.add(id);
    for (final next in out[id]!) {
      visit(next, id, depth + 1);
    }
    path.remove(id);
  }

  for (final id in ids) {
    if (!hasParent.contains(id)) visit(id, null, 0);
  }
  for (final id in ids) {
    if (!rank.containsKey(id)) visit(id, null, 0);
  }

  double across(String id) => sideways ? size[id]!.height : size[id]!.width;
  double along(String id) => sideways ? size[id]!.width : size[id]!.height;
  final ranks = rank.values.reduce(max) + 1;
  final depthAt = List<double>.filled(ranks + 1, 0);
  for (var r = 0; r < ranks; r++) {
    final widest = ids.where((id) => rank[id] == r).map(along).fold(0.0, max);
    depthAt[r + 1] = depthAt[r] + widest + gapAlong;
  }

  final centre = <String, double>{};
  // The first free position in each rank keeps boxes from overlapping.
  final free = List<double>.filled(ranks, 0);
  void place(String id) {
    final kids = ids.where((k) => parent[k] == id && k != id).toList();
    kids.forEach(place);
    final r = rank[id]!;
    final half = across(id) / 2;
    final wish = kids.isEmpty
        ? free[r] + half
        : (centre[kids.first]! + centre[kids.last]!) / 2;
    final c = max(wish, free[r] + half);
    centre[id] = c;
    free[r] = c + half + gapAcross;
    // Children of later boxes must not slide under this one's parent space.
    for (var d = r + 1; d < ranks; d++) {
      if (kids.isEmpty) free[d] = max(free[d], c - half);
    }
  }

  for (final id in ids) {
    if (parent[id] == null) place(id);
  }

  final pos = <String, Offset>{};
  for (final n in doc.nodes) {
    final c = centre[n.id]!, d = depthAt[rank[n.id]!];
    pos[n.id] = sideways
        ? Offset(rtl ? depthAt.last - d - size[n.id]!.width : d, c - size[n.id]!.height / 2)
        : Offset(c - size[n.id]!.width / 2, d);
  }
  for (final n in doc.nodes) {
    if (n.at != null) pos[n.id] = n.at!;
  }
  final left = pos.values.map((o) => o.dx).reduce(min), top = pos.values.map((o) => o.dy).reduce(min);
  final shift = Offset(min(0, left), min(0, top));
  return {for (final e in pos.entries) e.key: e.value - shift};
}

/// Cuts markdown at blank lines so it can be shown and exported piece by
/// piece. Code and formula blocks stay whole.
List<String> markdownBlocks(String text) {
  final out = <String>[];
  final cur = StringBuffer();
  var code = false, math = false;
  void flush() {
    if (cur.toString().trim().isNotEmpty) out.add(cur.toString().trim());
    cur.clear();
  }

  for (final line in const LineSplitter().convert(text)) {
    final t = line.trim();
    if (t.startsWith('```')) code = !code;
    if (t.startsWith(r'\[')) math = true;
    if (t.isEmpty && !code && !math) {
      flush();
      continue;
    }
    cur.writeln(line);
    if (t.endsWith(r'\]')) math = false;
  }
  flush();
  return out;
}

/// Wraps the selection in [mark], or unwraps it when it already has it.
({String text, int start, int end}) toggleMark(String text, int start, int end, String mark) {
  final n = mark.length;
  if (start >= n && end + n <= text.length && text.substring(start - n, start) == mark && text.substring(end, end + n) == mark) {
    return (text: text.substring(0, start - n) + text.substring(start, end) + text.substring(end + n), start: start - n, end: end - n);
  }
  return (text: text.substring(0, start) + mark + text.substring(start, end) + mark + text.substring(end), start: start + n, end: end + n);
}
