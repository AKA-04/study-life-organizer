import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Widest a page of text, forms or single cards gets on a tablet.
const pageWidth = 760.0;

/// Widest a page with two columns gets.
const columnsWidth = 1120.0;

extension Wide on BuildContext {
  double get _width => MediaQuery.sizeOf(this).width;

  /// A tablet, or a phone app window about that wide.
  bool get isWide => _width >= 600;

  /// Room for two columns of cards.
  bool get hasColumns => _width >= 700;

  /// Padding for a scrolling page. The page still scrolls from edge to edge,
  /// but its content stays in the middle at a readable width.
  EdgeInsets page(double top, double bottom, {double max = pageWidth, double side = 16}) =>
      EdgeInsets.fromLTRB(_side(max, side), top, _side(max, side), bottom);

  double _side(double max, double side) => side + (_width > max ? (_width - max) / 2 : 0);
}

/// Keeps a page that is not one scrolling list at a readable width. Inside it
/// the screen counts as that wide, so [Wide.page] doesn't add its margins twice.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, this.max = pageWidth, required this.child});
  final double max;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Center(
      child: SizedBox(
        width: min(max, media.size.width),
        child: MediaQuery(
            data: media.copyWith(size: Size(min(max, media.size.width), media.size.height)), child: child),
      ),
    );
  }
}

/// Cards below each other on a phone, in two columns on a tablet.
class CardColumns extends StatelessWidget {
  const CardColumns(this.children, {super.key, this.across = true});
  final List<Widget> children;

  /// True: the order runs left, right, left. False: down, then the next column.
  final bool across;

  @override
  Widget build(BuildContext context) {
    final gap = context.shape.gap;
    Widget column(Iterable<Widget> list) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, w) in list.indexed) ...[if (i > 0) SizedBox(height: gap), w],
        ]);
    if (!context.hasColumns || children.length < 2) return column(children);
    final half = (children.length / 2).ceil();
    bool first(int i) => across ? i.isEven : i < half;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: column([for (final (i, w) in children.indexed) if (first(i)) w])),
      SizedBox(width: gap),
      Expanded(child: column([for (final (i, w) in children.indexed) if (!first(i)) w])),
    ]);
  }
}
