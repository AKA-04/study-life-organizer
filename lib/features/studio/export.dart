import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';


/// A4 in logical pixels at the width the content is laid out for.
const _width = 595.0, _height = 842.0, _margin = 36.0, _scale = 2.0;

/// Draws [pieces] on white A4 pages and returns each page as a PNG. The app
/// draws the text itself, so Arabic and formulas look exactly as on screen.
/// A single wide piece, such as a mind map, gets one page of its own size.
Future<List<({Uint8List png, Size size})>> renderPages(BuildContext context, String title, List<Widget> pieces,
    {required bool natural}) async {
  final base = Theme.of(context);
  final light = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: base.colorScheme.primary),
      fontFamily: base.textTheme.bodyMedium?.fontFamily,
      extensions: base.extensions.values);
  final all = [
    Builder(builder: (c) => Text(title, style: Theme.of(c).textTheme.headlineSmall)),
    ...pieces,
  ];
  final keys = [for (final _ in all) GlobalKey()];
  final dir = Directionality.of(context);
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      // Laid out and painted, but off the screen.
      left: 0,
      top: 20000,
      child: MediaQuery.withNoTextScaling(
        child: ExcludeSemantics(
          child: Theme(
            data: light,
            child: Directionality(
              textDirection: dir,
              child: Material(
                color: Colors.white,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final (i, w) in all.indexed)
                    RepaintBoundary(
                        key: keys[i],
                        child: natural && i > 0 ? w : SizedBox(width: _width - 2 * _margin, child: w)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final overlay = Overlay.of(context, rootOverlay: true)..insert(entry);
  assert(overlay.mounted);
  final images = <ui.Image>[];
  try {
    // One frame to lay out, one for anything that settles late.
    await WidgetsBinding.instance.endOfFrame;
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
    for (final k in keys) {
      final box = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      if (box.size.isEmpty) continue;
      // Phones can't make pictures much larger than this.
      final ratio = min(_scale, 6000 / max(box.size.width, box.size.height));
      images.add(await box.toImage(pixelRatio: ratio));
    }
    return await _compose(images, natural: natural);
  } finally {
    entry.remove();
    for (final i in images) {
      i.dispose();
    }
  }
}

Future<List<({Uint8List png, Size size})>> _compose(List<ui.Image> images, {required bool natural}) async {
  const gap = 10 * _scale, margin = _margin * _scale;
  final width = natural
      ? images.map((i) => i.width).reduce(max) + 2 * margin
      : _width * _scale;
  final height = natural
      ? images.fold(0.0, (a, i) => a + i.height + gap) + 2 * margin
      : _height * _scale;
  final out = <({Uint8List png, Size size})>[];
  late ui.PictureRecorder rec;
  late Canvas canvas;
  var y = margin;
  void begin() {
    rec = ui.PictureRecorder();
    canvas = Canvas(rec)..drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = Colors.white);
    y = margin;
  }

  Future<void> end() async {
    final pic = rec.endRecording();
    final img = await pic.toImage(width.ceil(), height.ceil());
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    pic.dispose();
    img.dispose();
    out.add((png: bytes, size: Size(width, height) / _scale));
  }

  begin();
  final paint = Paint()..filterQuality = FilterQuality.medium;
  for (final img in images) {
    var top = 0.0;
    while (top < img.height) {
      final room = height - margin - y, left = img.height - top;
      // Keep a piece whole when a fresh page can hold it.
      if (!natural && left > room && y > margin && (left <= height - 2 * margin || room < 80)) {
        await end();
        begin();
        continue;
      }
      final h = natural ? left : min(left, room);
      canvas.drawImageRect(img, Rect.fromLTWH(0, top, img.width.toDouble(), h),
          Rect.fromLTWH(margin, y, img.width.toDouble(), h), paint);
      top += h;
      y += h;
      if (top < img.height) {
        await end();
        begin();
      }
    }
    y += gap;
  }
  await end();
  return out;
}

Future<Uint8List> pagesToPdf(List<({Uint8List png, Size size})> pages) =>
    compute(_pdf, [for (final p in pages) (p.png, p.size.width, p.size.height)]);

Future<Uint8List> _pdf(List<(Uint8List, double, double)> pages) {
  final doc = pw.Document();
  for (final (png, w, h) in pages) {
    doc.addPage(pw.Page(
        pageFormat: PdfPageFormat(w, h),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
  }
  return doc.save();
}

/// The title as a file name. Arabic is kept: these files only go to the share
/// sheet, never to cloud storage.
String exportName(String title) {
  final clean = title.replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ').trim();
  final short = String.fromCharCodes(clean.runes.take(60)).trim();
  return short.isEmpty ? 'file' : short;
}

Future<void> shareExport(String title, List<({Uint8List png, Size size})> pages, {required bool pdf}) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/export');
  // Only the last export is kept.
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final name = exportName(title);
  final files = <XFile>[];
  if (pdf) {
    final f = await File('${dir.path}/$name.pdf').writeAsBytes(await pagesToPdf(pages));
    files.add(XFile(f.path, mimeType: 'application/pdf'));
  } else {
    for (final (i, p) in pages.indexed) {
      final f = await File('${dir.path}/$name${pages.length == 1 ? '' : ' ${i + 1}'}.png').writeAsBytes(p.png);
      files.add(XFile(f.path, mimeType: 'image/png'));
    }
  }
  await SharePlus.instance.share(ShareParams(files: files, title: title));
}
