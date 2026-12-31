import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../authentication/cloud.dart';
import 'handoff.dart';

/// Why an AI request can't be answered, in terms the user can act on.
enum AiError {
  /// This build has no cloud project.
  notSetUp,

  /// The server has no OpenAI key yet.
  noKey,
  signedOut,

  /// The server's owner limits AI to certain accounts.
  notAllowed,
  offline,

  /// Too many requests at once.
  busy,

  /// The user's allowance for today is used.
  limit,

  /// The OpenAI account has no credit left.
  noCredit,
  tooLong,
  refused,
  badAnswer,

  /// The user closed the ChatGPT step without an answer.
  cancelled,
  server;

  static AiError fromCode(Object? code) => switch (code) {
        'not_configured' => noKey,
        'signed_out' => signedOut,
        'not_allowed' => notAllowed,
        'busy' => busy,
        'limit' => limit,
        'no_credit' => noCredit,
        'too_long' => tooLong,
        'refused' => refused,
        'bad_answer' => badAnswer,
        _ => server,
      };
}

class AiException implements Exception {
  const AiException(this.error);
  final AiError error;
  @override
  String toString() => 'AiException(${error.name})';
}

/// The seam to the AI: the user's own ChatGPT, or the server. The app never
/// talks to OpenAI itself and never holds a key.
abstract class AiClient {
  /// Why AI can't be used now, or null when it can.
  AiError? get blocked;

  /// Whether the user carries requests to ChatGPT by hand. Sound can't be
  /// handed over that way.
  bool get manual;

  /// Runs one named job and returns its JSON.
  Future<Map<String, dynamic>> job(String name, Map<String, Object?> input);

  /// Pieces of a tutor answer as they are written. Ends with an error unless
  /// the server says the answer is complete.
  Stream<String> chat(Map<String, Object?> input);
}

class SupabaseAi implements AiClient {
  SupabaseAi({required this.signedIn});
  final bool signedIn;

  @override
  bool get manual => false;

  @override
  AiError? get blocked => !Env.hasCloud ? AiError.notSetUp : !signedIn ? AiError.signedOut : null;

  Future<FunctionResponse> _call(Map<String, Object?> body, Duration limit) async {
    if (blocked case final e?) throw AiException(e);
    try {
      return await Supabase.instance.client.functions.invoke('ai', body: body).timeout(limit);
    } on FunctionException catch (e) {
      throw AiException(errorOf(e.status, e.details));
    } on AuthException {
      throw const AiException(AiError.signedOut);
    } on Object {
      throw const AiException(AiError.offline);
    }
  }

  @override
  Future<Map<String, dynamic>> job(String name, Map<String, Object?> input) async {
    final r = await _call({'job': name, 'input': input}, const Duration(minutes: 3));
    final data = r.data is String ? jsonDecode(r.data as String) : r.data;
    if (data is Map<String, dynamic> && data['result'] is Map<String, dynamic>) {
      return data['result'] as Map<String, dynamic>;
    }
    throw const AiException(AiError.badAnswer);
  }

  @override
  Stream<String> chat(Map<String, Object?> input) async* {
    final r = await _call({'job': 'chat', 'input': input}, const Duration(minutes: 1));
    final data = r.data;
    if (data is! Stream<List<int>>) throw const AiException(AiError.badAnswer);
    yield* readChat(data);
  }
}

AiError errorOf(int status, Object? details) {
  var d = details;
  if (d is String) {
    try {
      d = jsonDecode(d);
    } on FormatException {
      d = null;
    }
  }
  if (d is Map && d['error'] is String) return AiError.fromCode(d['error']);
  // 404: the function isn't deployed.
  return switch (status) { 401 || 403 => AiError.signedOut, 404 => AiError.noKey, 429 => AiError.busy, 413 => AiError.tooLong, _ => AiError.server };
}

/// Reads the server's event stream. A stream that stops without "done" was
/// cut off, and must not pass for a full answer.
Stream<String> readChat(Stream<List<int>> bytes) async* {
  var finished = false;
  try {
    final lines = bytes
        .map((b) => b is Uint8List ? b : Uint8List.fromList(b))
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .timeout(const Duration(seconds: 90));
    await for (final line in lines) {
      if (!line.startsWith('data:')) continue;
      final e = jsonDecode(line.substring(5));
      if (e is! Map) continue;
      if (e['error'] != null) throw AiException(AiError.fromCode(e['error']));
      if (e['delta'] is String) yield e['delta'] as String;
      if (e['done'] == true) {
        finished = true;
        break;
      }
    }
  } on AiException {
    rethrow;
  } on Object {
    throw const AiException(AiError.offline);
  }
  if (!finished) throw const AiException(AiError.offline);
}

final rootNavigatorProvider = Provider((_) => GlobalKey<NavigatorState>());

final aiProvider = Provider<AiClient>((ref) => !Env.aiServer
    ? ChatGptHandoff(ref.watch(rootNavigatorProvider))
    : SupabaseAi(signedIn: ref.watch(cloudProvider.select((c) => c.signedIn))));
