import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../../core/providers.dart';
import '../../data/sync_service.dart';
import '../library/cloud_files.dart';

class SupabaseRemote implements RemoteStore {
  SupabaseRemote(this.client);
  final SupabaseClient client;
  static const _page = 500;

  @override
  String get userId => client.auth.currentUser!.id;

  @override
  Future<(List<Map<String, dynamic>>, String?)> pull(
      String table, String? cursor) async {
    final rows = await client
        .from(table)
        .select()
        .gt('rev', int.tryParse(cursor ?? '') ?? 0)
        .order('rev', ascending: true)
        .limit(_page);
    return (rows, rows.isEmpty ? cursor : '${rows.last['rev']}');
  }

  @override
  Future<void> push(String table, List<Map<String, dynamic>> rows) =>
      client.from(table).upsert(rows);
}

enum SyncPhase { idle, syncing, offline, failed, otherAccount }

class CloudState {
  const CloudState({this.email, this.phase = SyncPhase.idle, this.lastSync});
  final String? email;
  final SyncPhase phase;
  final DateTime? lastSync;
  bool get signedIn => email != null;

  CloudState copy({SyncPhase? phase, DateTime? lastSync}) => CloudState(
      email: email,
      phase: phase ?? this.phase,
      lastSync: lastSync ?? this.lastSync);
}

/// Account and sync. The app is fully usable without it.
class CloudController extends Notifier<CloudState> {
  SupabaseClient get _client => Supabase.instance.client;
  Future<void>? _running;

  @override
  CloudState build() {
    if (!Env.hasCloud) return const CloudState();
    final sub = _client.auth.onAuthStateChange.listen((e) {
      final email = e.session?.user.email;
      if (email == state.email) return;
      state = CloudState(email: email);
      if (email != null) sync();
    }, onError: (Object _) {});
    ref.onDispose(sub.cancel);
    return CloudState(email: _client.auth.currentUser?.email);
  }

  Future<void> signIn(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// True when the account still needs the confirmation email.
  Future<bool> signUp(String email, String password) async {
    final r = await _client.auth.signUp(email: email, password: password);
    return r.session == null;
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> deleteAccount() async {
    // Files first: once the account is gone nobody may delete them.
    await ref.read(cloudFilesProvider).removeAll();
    await _client.rpc<void>('delete_my_account');
    await _client.auth.signOut(scope: SignOutScope.local);
  }

  /// Safe to call often: calls made during a sync join it.
  Future<void> sync() {
    if (!Env.hasCloud || !state.signedIn) return Future.value();
    return _running ??= _sync().whenComplete(() => _running = null);
  }

  Future<void> _sync() async {
    state = state.copy(phase: SyncPhase.syncing);
    try {
      await SyncService(ref.read(dbProvider), ref.read(kvProvider))
          .sync(SupabaseRemote(_client));
      final files = ref.read(cloudFilesProvider);
      await files.cleanDeleted();
      await files.uploadWaiting();
      state = state.copy(phase: SyncPhase.idle, lastSync: DateTime.now());
    } on SyncOwnerMismatch {
      state = state.copy(phase: SyncPhase.otherAccount);
    } on PostgrestException {
      state = state.copy(phase: SyncPhase.failed);
    } on StorageException {
      state = state.copy(phase: SyncPhase.failed);
    } on AuthException {
      state = state.copy(phase: SyncPhase.failed);
    } on Object {
      // Everything else is the connection; changes stay queued on the device.
      state = state.copy(phase: SyncPhase.offline);
    }
  }
}

final cloudProvider =
    NotifierProvider<CloudController, CloudState>(CloudController.new);
