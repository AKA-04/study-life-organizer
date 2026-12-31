import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/db/database.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import 'text_extractor.dart';

/// Private app folder for original files. Tests replace it.
final filesRootProvider = FutureProvider<Directory>((_) async =>
    Directory(p.join((await getApplicationDocumentsDirectory()).path, 'documents')));

/// Reads text from an image on the device. ML Kit knows Latin letters only;
/// Arabic pages need the AI reader.
abstract class ImageReader {
  Future<String> read(String path);
}

class MlKitReader implements ImageReader {
  @override
  Future<String> read(String path) async {
    final r = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      return (await r.processImage(InputImage.fromFilePath(path))).text;
    } finally {
      await r.close();
    }
  }
}

final imageReaderProvider = Provider<ImageReader>((_) => MlKitReader());

/// Largest file taken in. Bigger ones would fill the phone unnoticed.
const maxFileBytes = 500 << 20;

/// Files being read: document id to progress from 0 to 1.
final readingProvider = StateProvider<Map<String, double>>((_) => const {});

typedef Placement = ({String? folderId, String? subjectId, String? lessonId});

class DocumentService {
  DocumentService(this.ref);
  final Ref ref;
  Repository get _repo => ref.read(repoProvider);
  AppDatabase get _db => _repo.db;
  Future<void> _queue = Future.value();

  Future<File> fileOf(Document d) async =>
      File(p.join((await ref.read(filesRootProvider.future)).path, d.id, d.fileName));

  /// Copies files into the app. Returns the ids added and the names refused.
  Future<({List<String> added, List<String> refused})> add(
      List<({String name, String path})> files, Placement at) async {
    final added = <String>[], refused = <String>[];
    for (final f in files) {
      final kind = DocKind.ofFile(f.name);
      final source = File(f.path);
      if (kind == null || !await source.exists()) {
        refused.add(f.name);
        continue;
      }
      final size = await source.length();
      if (size == 0 || size > maxFileBytes) {
        refused.add(f.name);
        continue;
      }
      final id = Repository.newId();
      final name = safeFileName(f.name);
      final dir = Directory(p.join((await ref.read(filesRootProvider.future)).path, id));
      try {
        await dir.create(recursive: true);
        await source.copy(p.join(dir.path, name));
      } on FileSystemException {
        if (await dir.exists()) await dir.delete(recursive: true);
        refused.add(f.name);
        continue;
      }
      await _repo.put(
          _db.documents,
          DocumentsCompanion.insert(
              id: id,
              updatedAt: 0,
              title: p.basenameWithoutExtension(f.name),
              kind: kind.name,
              fileName: name,
              size: Value(size),
              folderId: Value(at.folderId),
              subjectId: Value(at.subjectId),
              lessonId: Value(at.lessonId),
              textState: Value(kind == DocKind.audio || kind == DocKind.video ? 'none' : 'pending'),
              addedAt: _repo.now()));
      added.add(id);
    }
    unawaited(readPending());
    return (added: added, refused: refused);
  }

  /// Reads every file still waiting, one at a time to keep memory low.
  Future<void> readPending() => _queue = _queue.then((_) async {
        final waiting = await (_db.select(_db.documents)
              ..where((t) => t.textState.equals('pending') & t.deleted.not()))
            .get();
        for (final d in waiting) {
          await _read(d);
        }
      });

  Future<void> readAgain(String id) async {
    await _repo.edit(_db.documents, id, const DocumentsCompanion(textState: Value('pending')));
    await readPending();
  }

  void _progress(String id, double? v) {
    final m = {...ref.read(readingProvider)};
    v == null ? m.remove(id) : m[id] = v;
    ref.read(readingProvider.notifier).state = m;
  }

  Future<void> _read(Document d) async {
    final file = await fileOf(d);
    // Added on another device and not downloaded yet: its text arrives by sync.
    if (!await file.exists()) return;
    _progress(d.id, 0);
    try {
      final kind = DocKind.of(d.kind);
      final (pages, count, ocr) = switch (kind) {
        DocKind.pdf => await _pdf(d.id, file),
        DocKind.image => await _image(file),
        DocKind.audio || DocKind.video => (const <PageText>[], 0, const <int>{}),
        _ => await () async {
            final list = await compute(extractOffice, (kind: kind, bytes: await file.readAsBytes()));
            return (list, list.length, const <int>{});
          }(),
      };
      final full = pages.where((x) => x.content.isNotEmpty).toList();
      await savePages(d.id, full, ocr: ocr);
      await _repo.edit(
          _db.documents,
          d.id,
          DocumentsCompanion(
              pageCount: Value(count),
              textState: Value(full.isEmpty ? 'none' : full.length < count ? 'partial' : 'ready')));
    } on Object {
      await _repo.edit(_db.documents, d.id, const DocumentsCompanion(textState: Value('failed')));
    } finally {
      _progress(d.id, null);
    }
  }

  /// Replaces the text of the given pages. The id is made from the document
  /// and page, so reading a file again can't leave doubles.
  Future<void> savePages(String id, List<PageText> pages, {Set<int> ocr = const {}, bool keepOthers = false}) =>
      _db.transaction(() async {
        if (!keepOthers) await _repo.removeWhere(_db.documentPages, (x) => x.documentId.equals(id));
        await _repo.putAll(_db.documentPages, [
          for (final x in pages)
            DocumentPagesCompanion.insert(
                id: '$id-${x.page}',
                updatedAt: 0,
                deleted: const Value(false),
                documentId: id,
                page: x.page,
                heading: Value(x.heading),
                content: x.content,
                ocr: Value(ocr.contains(x.page))),
        ]);
      });

  Future<(List<PageText>, int, Set<int>)> _image(File f) async {
    final text = (await ref.read(imageReaderProvider).read(f.path)).trim();
    return ([(page: 1, heading: headingOf(text), content: text)], 1, {1});
  }

  Future<(List<PageText>, int, Set<int>)> _pdf(String id, File f) async {
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openFile(f.path);
    final out = <PageText>[];
    final ocr = <int>{};
    try {
      for (final (i, page) in doc.pages.indexed) {
        var text = cleanPdfText((await page.loadText())?.fullText ?? '');
        if (text.length < 12) {
          final seen = await _ocrPage(page);
          if (seen.length > text.length) {
            text = seen;
            ocr.add(i + 1);
          }
        }
        out.add((page: i + 1, heading: headingOf(text), content: text));
        _progress(id, (i + 1) / doc.pages.length);
      }
      return (out, doc.pages.length, ocr);
    } finally {
      await doc.dispose();
    }
  }

  Future<String> _ocrPage(PdfPage page) async {
    final png = await pagePng(page);
    if (png == null) return '';
    final tmp = File(p.join((await getTemporaryDirectory()).path, 'page_${Repository.newId()}.png'));
    try {
      await tmp.writeAsBytes(png);
      return (await ref.read(imageReaderProvider).read(tmp.path)).trim();
    } on Object {
      return ''; // One unreadable page must not lose the others.
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
  }

  /// A page as a PNG about [width] pixels wide.
  static Future<Uint8List?> pagePng(PdfPage page, {double width = 1500}) async {
    final image = await page.render(fullWidth: width, fullHeight: width * page.height / page.width);
    if (image == null) return null;
    final picture = await image.createImage();
    image.dispose();
    final data = await picture.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    return data?.buffer.asUint8List();
  }

  /// One page of a PDF or a whole image as a PNG or the original bytes.
  Future<({Uint8List bytes, String mime})?> pageImage(Document d, int page) async {
    final f = await fileOf(d);
    if (!await f.exists()) return null;
    if (d.kind == 'image') {
      final ext = p.extension(d.fileName).toLowerCase();
      final mime = switch (ext) {
        '.png' => 'image/png',
        '.webp' => 'image/webp',
        '.gif' => 'image/gif',
        _ => 'image/jpeg',
      };
      return (bytes: await f.readAsBytes(), mime: mime);
    }
    if (d.kind != 'pdf') return null;
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openFile(f.path);
    try {
      if (page < 1 || page > doc.pages.length) return null;
      final png = await pagePng(doc.pages[page - 1]);
      return png == null ? null : (bytes: png, mime: 'image/png');
    } finally {
      await doc.dispose();
    }
  }

  Future<void> delete(Document d) async {
    await _repo.removeDocument(d.id);
    final dir = (await fileOf(d)).parent;
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> eraseFiles() async {
    final root = await ref.read(filesRootProvider.future);
    if (await root.exists()) await root.delete(recursive: true);
  }
}

/// Keeps letters, digits and simple marks, so the name is safe as a path on
/// the device and in cloud storage. The full name stays in the title.
String safeFileName(String name) {
  final ext = p.extension(name).toLowerCase().replaceAll(RegExp('[^a-z0-9.]'), '');
  final base = p
      .basenameWithoutExtension(name)
      .replaceAll(RegExp('[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  final short = base.length > 60 ? base.substring(0, 60) : base;
  return '${short.isEmpty ? 'file' : short}$ext';
}

final documentServiceProvider = Provider(DocumentService.new);

final documentProvider = Provider.family<Document?, String>((ref, id) =>
    (ref.watch(documentsProvider).valueOrNull ?? const <Document>[]).where((d) => d.id == id).firstOrNull);
