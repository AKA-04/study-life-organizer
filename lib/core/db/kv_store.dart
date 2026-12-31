import 'dart:convert';

import 'database.dart';

/// Small key/value store, loaded once at start so preferences and the running
/// timer are available before the first frame.
class KvStore {
  KvStore._(this._db, this._cache);

  final AppDatabase _db;
  final Map<String, String> _cache;

  static Future<KvStore> open(AppDatabase db) async {
    final rows = await db.select(db.kvEntries).get();
    return KvStore._(db, {for (final r in rows) r.key: r.value});
  }

  String? read(String key) => _cache[key];

  Map<String, dynamic>? readJson(String key) {
    final raw = _cache[key];
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      return null; // A damaged value falls back to defaults.
    }
  }

  Future<void> write(String key, String? value) async {
    if (value == null) {
      _cache.remove(key);
      await (_db.delete(_db.kvEntries)..where((t) => t.key.equals(key))).go();
    } else {
      _cache[key] = value;
      await _db.into(_db.kvEntries).insertOnConflictUpdate(
          KvEntriesCompanion.insert(key: key, value: value));
    }
  }

  void clearCache() => _cache.clear();
}
