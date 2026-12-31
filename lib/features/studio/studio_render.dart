import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/forms.dart';
import 'studio_doc.dart';
import 'studio_names.dart';

/// Black or white, whichever reads better on [c].

Color nodeColor(BuildContext context, StudioDoc doc, StudioNode n, int i) => Color(n.color ??
    doc.color ??
    subjectColors[i % subjectColors.length]);

/// The document cut into pieces that may be separated by a page break.
List<Widget> studioPieces(StudioKind kind, StudioDoc doc) => switch (kind.shape) {
      StudioShape.text => [for (final b in markdownBlocks(doc.text)) MarkdownView(b)],
      StudioShape.table => [
          TableRowView(doc, null),
          for (var i = 0; i < doc.rows.length; i++) TableRowView(doc, i),
        ],
      StudioShape.map => [MapCanvas(kind, doc)],
      StudioShape.timeline => [for (var i = 0; i < doc.nodes.length; i++) TimelineRow(doc, i)],
      StudioShape.blocks => [
          for (var i = 0; i < doc.nodes.length; i++) BlockView(doc, i, big: kind == StudioKind.illustrated),
        ],
      StudioShape.chart => [for (var i = 0; i < doc.nodes.length; i++) BarRow(doc, i)],
    };

class TableRowView extends StatelessWidget {
  const TableRowView(this.doc, this.row, {super.key, this.onCell});
  final StudioDoc doc;

  /// Null for the header.
  final int? row;
  final void Function(int column)? onCell;

  @override
  Widget build(BuildContext context) {
    final head = row == null;
    final base = doc.color == null ? context.colors.primaryContainer : Color(doc.color!);
    final cells = head ? doc.columns : doc.rows[row!];
    final style = head
        ? context.text.titleSmall?.copyWith(color: inkOn(base))
        : context.text.bodyMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
          color: head ? base : row!.isEven ? context.colors.surfaceContainerLow : null,
          border: Border(bottom: BorderSide(color: context.colors.outlineVariant))),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, c) in cells.indexed)
            Expanded(
              child: InkWell(
                onTap: onCell == null ? null : () => onCell!(i),
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    child: Text(c,
                        semanticsLabel: c.trim().isEmpty ? context.l.emptyCell : null,
                        style: i == 0 && !head ? style?.copyWith(fontWeight: FontWeight.w600) : style)),
              ),
            ),
        ]),
      ),
    );
  }
}

class TimelineRow extends StatelessWidget {
  const TimelineRow(this.doc, this.i, {super.key, this.onTap});
  final StudioDoc doc;
  final int i;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final n = doc.nodes[i], c = nodeColor(context, doc, n, i);
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 28,
            child: Column(children: [
              const SizedBox(height: 4),
              Container(width: 16, height: 16, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              if (i < doc.nodes.length - 1)
                Expanded(child: Container(width: 2, color: context.colors.outlineVariant)),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.text, style: context.text.titleMedium),
                if (n.detail.isNotEmpty) Text(n.detail, style: context.text.bodyMedium),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class BlockView extends StatelessWidget {
  const BlockView(this.doc, this.i, {super.key, this.big = false, this.onTap});
  final StudioDoc doc;
  final int i;
  final bool big;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final n = doc.nodes[i], c = nodeColor(context, doc, n, i);
    final icon = studioIcons[n.icon];
    final words = [
      Text(n.text, style: context.text.titleMedium),
      if (n.detail.isNotEmpty) MarkdownView(n.detail, style: context.text.bodyMedium),
    ];
    final picture = icon == null
        ? null
        : Container(
            width: big ? 88 : 52,
            height: big ? 88 : 52,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(context.shape.radius)),
            child: Icon(icon, size: big ? 48 : 28, color: inkOn(c)));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: c.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(context.shape.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: big
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (picture != null) ...[Center(child: picture), const SizedBox(height: 12)],
                    ...words,
                  ])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (picture != null) ...[picture, const SizedBox(width: 14)],
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: words)),
                  ]),
          ),
        ),
      ),
    );
  }
}

String plainNumber(double v) => v == v.roundToDouble() ? '${v.round()}' : '${double.parse(v.toStringAsFixed(3))}';

class BarRow extends StatelessWidget {
  const BarRow(this.doc, this.i, {super.key, this.onTap});
  final StudioDoc doc;
  final int i;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final n = doc.nodes[i], c = nodeColor(context, doc.color == null ? doc.copy(color: subjectColors.first) : doc, n, i);
    // Bars start at zero, so lengths compare honestly; the sign is in the label.
    final top = doc.nodes.map((n) => (n.value ?? 0).abs()).fold(0.0, max);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(n.text, style: context.text.titleSmall)),
            Text('${plainNumber(n.value ?? 0)} ${doc.unit}'.trim(), style: context.text.titleSmall),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
              value: top == 0 ? 0 : (n.value ?? 0).abs() / top,
              minHeight: 16,
              borderRadius: BorderRadius.circular(4),
              color: c,
              backgroundColor: context.colors.surfaceContainerHighest),
          if (n.detail.isNotEmpty) Muted(n.detail),
        ]),
      ),
    );
  }
}

/// Mind maps, flowcharts, concept maps and diagrams at their natural size.
class MapCanvas extends StatelessWidget {
  const MapCanvas(this.kind, this.doc, {super.key, this.onTap, this.onMove});
  final StudioKind kind;
  final StudioDoc doc;
  final void Function(StudioNode n)? onTap;

  /// Called with the position of every box, so moving one doesn't let the
  /// layout push the others around.
  final void Function(String id, Offset by, Map<String, Offset> all)? onMove;

  static const _pad = 12.0, _maxText = 150.0;

  static ({Map<String, Offset> at, Map<String, Size> size, Size total}) measure(
      BuildContext context, StudioKind kind, StudioDoc doc) {
    final scaler = MediaQuery.textScalerOf(context), dir = Directionality.of(context);
    Size text(String s, TextStyle style) {
      if (s.isEmpty) return Size.zero;
      final p = TextPainter(text: TextSpan(text: s, style: style), textDirection: dir, textScaler: scaler)
        ..layout(maxWidth: _maxText);
      final size = p.size;
      p.dispose();
      return size;
    }

    final (title, detail) = _styles(context);
    final size = <String, Size>{};
    for (final n in doc.nodes) {
      final a = text(n.text, title), b = text(n.detail, detail);
      final extra = n.icon == 'decision' ? 22.0 : 0.0;
      size[n.id] = Size(max(56, max(a.width, b.width) + _pad * 2 + extra + 3), max(48, a.height + b.height + _pad * 2 + extra + 3));
    }
    final at = layoutMap(doc, size, sideways: kind == StudioKind.mindMap, rtl: dir == TextDirection.rtl);
    var w = 0.0, h = 0.0;
    at.forEach((id, o) {
      w = max(w, o.dx + size[id]!.width);
      h = max(h, o.dy + size[id]!.height);
    });
    return (at: at, size: size, total: Size(w + 1, h + 1));
  }

  static (TextStyle, TextStyle) _styles(BuildContext context) => (
        context.text.titleSmall!.copyWith(height: 1.3),
        context.text.bodySmall!.copyWith(height: 1.3),
      );

  @override
  Widget build(BuildContext context) {
    final m = measure(context, kind, doc);
    final (title, detail) = _styles(context);
    return SizedBox.fromSize(
      size: m.total,
      child: CustomPaint(
        painter: _Links(kind, doc, m.at, m.size,
            line: context.colors.outline,
            paper: context.colors.surface,
            label: context.text.labelSmall!.copyWith(color: context.colors.onSurface),
            dir: Directionality.of(context),
            scaler: MediaQuery.textScalerOf(context)),
        child: Stack(clipBehavior: Clip.none, children: [
          for (final (i, n) in doc.nodes.indexed)
            Positioned.fromRect(
              rect: m.at[n.id]! & m.size[n.id]!,
              child: Builder(builder: (context) {
                final c = nodeColor(context, doc, n, i), ink = inkOn(c);
                return Semantics(
                  button: onTap != null,
                  child: GestureDetector(
                    onTap: onTap == null ? null : () => onTap!(n),
                    onPanUpdate: onMove == null ? null : (d) => onMove!(n.id, d.delta, m.at),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                          color: c,
                          shape: n.icon == 'decision'
                              ? BeveledRectangleBorder(borderRadius: BorderRadius.circular(18))
                              : RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.shape.radius * .6))),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _maxText + 1),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            if (n.text.isNotEmpty)
                              Text(n.text, textAlign: TextAlign.center, style: title.copyWith(color: ink)),
                            if (n.detail.isNotEmpty)
                              Text(n.detail, textAlign: TextAlign.center, style: detail.copyWith(color: ink)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
        ]),
      ),
    );
  }
}

class _Links extends CustomPainter {
  _Links(this.kind, this.doc, this.at, this.size,
      {required this.line, required this.paper, required this.label, required this.dir, required this.scaler});
  final StudioKind kind;
  final StudioDoc doc;
  final Map<String, Offset> at;
  final Map<String, Size> size;
  final Color line, paper;
  final TextStyle label;
  final TextDirection dir;
  final TextScaler scaler;

  /// Where the line from the middle of [r] towards [to] leaves the box.
  static Offset _edge(Rect r, Offset to) {
    final d = to - r.center;
    if (d == Offset.zero) return r.center;
    final s = min(d.dx == 0 ? double.infinity : r.width / 2 / d.dx.abs(),
        d.dy == 0 ? double.infinity : r.height / 2 / d.dy.abs());
    return r.center + d * min(s, 1);
  }

  @override
  void paint(Canvas canvas, Size _) {
    final p = Paint()
      ..color = line
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    for (final x in doc.links) {
      final a = at[x.from]! & size[x.from]!, b = at[x.to]! & size[x.to]!;
      final from = _edge(a, b.center), to = _edge(b, a.center);
      if (kind == StudioKind.mindMap) {
        final right = b.center.dx > a.center.dx;
        final s = Offset(right ? a.right : a.left, a.center.dy), e = Offset(right ? b.left : b.right, b.center.dy);
        final mid = (s.dx + e.dx) / 2;
        canvas.drawPath(
            Path()
              ..moveTo(s.dx, s.dy)
              ..cubicTo(mid, s.dy, mid, e.dy, e.dx, e.dy),
            p);
      } else {
        canvas.drawLine(from, to, p);
        final v = to - from;
        if (v.distance > 1) {
          final u = v / v.distance, side = Offset(-u.dy, u.dx);
          canvas.drawPath(
              Path()..addPolygon([to, to - u * 10 + side * 5, to - u * 10 - side * 5], true),
              Paint()..color = line);
        }
      }
      if (x.text.isNotEmpty) {
        final t = TextPainter(
            text: TextSpan(text: x.text, style: label), textDirection: dir, textScaler: scaler, textAlign: TextAlign.center)
          ..layout(maxWidth: 120);
        final mid = (from + to) / 2 - Offset(t.width / 2, t.height / 2);
        canvas.drawRRect(RRect.fromRectAndRadius((mid & t.size).inflate(3), const Radius.circular(4)), Paint()..color = paper);
        t.paint(canvas, mid);
        t.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_Links old) => true;
}
