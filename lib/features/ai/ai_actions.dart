import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization.dart';
import '../../core/widgets/common.dart';
import 'ai_client.dart';

String aiErrorText(AppLocalizations l, AiError e) => switch (e) {
      AiError.notSetUp || AiError.noKey => l.aiNotSetUp,
      AiError.signedOut => l.aiSignedOut,
      AiError.notAllowed => l.aiNotAllowed,
      AiError.offline => l.aiOffline,
      AiError.busy => l.aiBusy,
      AiError.limit => l.aiLimit,
      AiError.noCredit => l.aiNoCredit,
      AiError.tooLong => l.aiTooLong,
      AiError.refused => l.aiRefused,
      AiError.badAnswer => l.aiBadAnswer,
      AiError.cancelled => l.handoffCancelled,
      AiError.server => l.aiServer,
    };

/// Explains what is missing when AI can't be used. True when it can.
Future<bool> aiReady(BuildContext context, WidgetRef ref) async {
  final e = ref.read(aiProvider).blocked;
  if (e == null) return true;
  final l = context.l;
  if (e != AiError.signedOut) {
    await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(l.aiOffTitle),
              content: Text(aiErrorText(l, e)),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close))],
            ));
  } else if (await confirm(context, l.aiOffTitle, aiErrorText(l, e), l.signIn) && context.mounted) {
    unawaited(context.push('/account'));
  }
  return false;
}

/// Runs an AI job behind a dialog that can be cancelled. Returns null when it
/// was cancelled or failed; failures are explained to the user.
Future<T?> runAi<T>(BuildContext context, WidgetRef ref, String working, Future<T> Function() job) async {
  if (!await aiReady(context, ref) || !context.mounted) return null;
  final l = context.l;
  // With ChatGPT the wait is only for getting the request ready.
  final waiting = ref.read(aiProvider).manual ? l.handoffPreparing : working;
  final nav = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
            content: Row(children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(child: Text(waiting)),
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
          ));
  unawaited(nav.push(route));
  void close() {
    if (route.isActive) nav.removeRoute(route);
  }

  try {
    final result = await job();
    final cancelled = !route.isActive;
    close();
    return cancelled ? null : result;
  } on AiException catch (e) {
    if (!route.isActive) return null;
    close();
    if (context.mounted && e.error != AiError.cancelled) showMessage(context, aiErrorText(l, e.error));
  } on Object {
    if (!route.isActive) return null;
    close();
    if (context.mounted) showMessage(context, aiErrorText(l, AiError.server));
  }
  return null;
}
