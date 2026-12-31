import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/db/database.dart';
import '../../core/env.dart';
import '../../data/repository.dart';
import '../../data/store.dart';
import 'document_service.dart';

/// Largest file the cloud bucket takes. Bigger files stay on the phone.
const maxCloudFileBytes = 50 << 20;

/// Copies original files to and from the user's private cloud folder:
/// user id / document id / file name.
class CloudFiles {
  CloudFiles(this.ref);
  final Ref ref;

  StorageFileApi get _bucket => Supabase.instance.client.storage.from('documents');
  String? get _user => Env.hasCloud ? Supabase.instance.client.auth.currentUser?.id : null;

  /// Uploads files that aren't in the cloud yet. Stops at the first failure
  /// and carries on at the next sync.
  Future<void> uploadWaiting() async {
    final user = _user;
    if (user == null) return;
    final repo = ref.read(repoProvider);
    final waiting = await repo
        .live(repo.db.documents, where: (t) => t.uploaded.equals(false) & t.size.isSmallerOrEqualValue(maxCloudFileBytes))
        .first;
    for (final d in waiting) {
      final f = await ref.read(documentServiceProvider).fileOf(d);
      if (!await f.exists()) continue;
      await _bucket.upload('$user/${d.id}/${d.fileName}', f, fileOptions: const FileOptions(upsert: true));
      await repo.edit(repo.db.documents, d.id, const DocumentsCompanion(uploaded: Value(true)));
    }
  }

  Future<bool> download(Document d) async {
    final user = _user;
    if (user == null) return false;
    try {
      final bytes = await _bucket.download('$user/${d.id}/${d.fileName}');
      final f = await ref.read(documentServiceProvider).fileOf(d);
      await f.parent.create(recursive: true);
      // Written beside it first: a half-written file must not look complete.
      final part = await File('${f.path}.part').writeAsBytes(bytes, flush: true);
      await part.rename(f.path);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> remove(Document d) async {
    final user = _user;
    if (user == null || !d.uploaded) return;
    try {
      await _bucket.remove(['$user/${d.id}/${d.fileName}']);
    } on Object {
      // Offline: cleanDeleted removes it at a later sync.
    }
  }

  /// Removes cloud files whose document was deleted.
  Future<void> cleanDeleted() async {
    final user = _user;
    if (user == null) return;
    final repo = ref.read(repoProvider);
    final gone = await (repo.db.select(repo.db.documents)
          ..where((t) => t.deleted.equals(true) & t.uploaded.equals(true)))
        .get();
    if (gone.isEmpty) return;
    await _bucket.remove([for (final d in gone) '$user/${d.id}/${d.fileName}']);
    for (final d in gone) {
      await repo.edit(repo.db.documents, d.id, const DocumentsCompanion(uploaded: Value(false)));
    }
  }

  /// Empties the user's folder, before the account itself is deleted.
  Future<void> removeAll() async {
    final user = _user!;
    while (true) {
      final folders = await _bucket.list(path: user);
      if (folders.isEmpty) return;
      final paths = [
        for (final d in folders)
          for (final f in await _bucket.list(path: '$user/${d.name}')) '$user/${d.name}/${f.name}',
      ];
      if (paths.isEmpty) return;
      await _bucket.remove(paths);
    }
  }
}

final cloudFilesProvider = Provider(CloudFiles.new);
