import 'package:drift/drift.dart';

import '../core/db/database.dart';
import '../core/db/kv_store.dart';

/// The cloud side, reduced to what sync needs. Tests use an in-memory one.
abstract class RemoteStore {
  String get userId;

  /// Rows changed after [cursor] in server order, and the new cursor.
  Future<(List<Map<String, dynamic>>, String?)> pull(String table, String? cursor);
  Future<void> push(String table, List<Map<String, dynamic>> rows);
}

/// Local data on this device belongs to a different account.
class SyncOwnerMismatch implements Exception {}

/// Offline-first sync. The device database is what the app reads; this copies
/// changes both ways. The newest edit of a row wins, and a deletion is an edit.
class SyncService {
  SyncService(this.db, this.kv);
  final AppDatabase db;
  final KvStore kv;

  Future<void> sync(RemoteStore remote) async {
    final owner = kv.read('syncOwner');
    if (owner != null && owner != remote.userId) throw SyncOwnerMismatch();
    await kv.write('syncOwner', remote.userId);
    for (final table in db.syncTables) {
      await _pull(remote, table);
      await _push(remote, table);
    }
  }

  Future<void> _pull(RemoteStore remote, TableInfo table) async {
    final key = 'cursor_${table.actualTableName}';
    while (true) {
      final (rows, cursor) =
          await remote.pull(table.actualTableName, kv.read(key));
      if (rows.isEmpty) return;
      await db.transaction(() async {
        for (final row in rows) {
          await _applyRemote(table, row);
        }
      });
      if (cursor == null || cursor == kv.read(key)) return;
      await kv.write(key, cursor);
    }
  }

  Future<void> _applyRemote(TableInfo table, Map<String, dynamic> row) async {
    final cols = table.$columns.where((c) => c.name != 'dirty').toList();
    final names = [...cols.map((c) => c.name), 'dirty'];
    final updates = names
        .where((n) => n != 'id')
        .map((n) => '"$n" = excluded."$n"')
        .join(', ');
    await db.customInsert(
      'INSERT INTO "${table.actualTableName}" '
      '(${names.map((n) => '"$n"').join(', ')}) '
      'VALUES (${List.filled(names.length, '?').join(', ')}) '
      'ON CONFLICT(id) DO UPDATE SET $updates '
      'WHERE excluded.updated_at > "${table.actualTableName}".updated_at',
      variables: [
        for (final c in cols) Variable(_toLocal(c, row[c.name])),
        const Variable(false),
      ],
      updates: {table},
    );
  }

  Future<void> _push(RemoteStore remote, TableInfo table) async {
    final name = table.actualTableName;
    while (true) {
      final rows = await db
          .customSelect('SELECT * FROM "$name" WHERE dirty = 1 LIMIT 200')
          .get();
      if (rows.isEmpty) return;
      final cols = table.$columns.where((c) => c.name != 'dirty');
      await remote.push(name, [
        for (final r in rows)
          {for (final c in cols) c.name: _toRemote(c, r.data[c.name])},
      ]);
      // An edit made during the upload has a newer stamp and stays dirty.
      await db.transaction(() async {
        for (final r in rows) {
          await db.customUpdate(
            'UPDATE "$name" SET dirty = 0 WHERE id = ? AND updated_at = ?',
            variables: [
              Variable(r.data['id'] as String),
              Variable(r.data['updated_at'] as int),
            ],
          );
        }
      });
    }
  }

  static Object? _toRemote(GeneratedColumn c, Object? v) => switch (c.type) {
        _ when v == null => null,
        DriftSqlType.bool => v == 1,
        DriftSqlType.dateTime =>
          DateTime.fromMillisecondsSinceEpoch((v as int) * 1000, isUtc: true)
              .toIso8601String(),
        _ => v,
      };

  static Object? _toLocal(GeneratedColumn c, Object? v) => switch (c.type) {
        _ when v == null => null,
        DriftSqlType.bool => v,
        DriftSqlType.dateTime => DateTime.parse(v as String).toLocal(),
        _ => v,
      };
}
