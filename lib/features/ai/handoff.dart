import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/localization.dart';
import '../../core/widgets/forms.dart';
import 'ai_client.dart';
import 'handoff_request.dart';

/// Lets the user carry each request to their own ChatGPT and bring the answer
/// back. Needs no key, and the app never sees the ChatGPT account.
class ChatGptHandoff implements AiClient {
  const ChatGptHandoff(this.navigator);
  final GlobalKey<NavigatorState> navigator;

  @override
  AiError? get blocked => null;
  @override
  bool get manual => true;

  Future<Map<String, dynamic>> _ask(String job, Map<String, Object?> input) async {
    final request = handoffRequest(job, input);
    final context = navigator.currentContext;
    if (request == null || context == null) throw const AiException(AiError.server);
    final answer = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        // A stray tap or swipe must not throw away a request that is on its way.
        isDismissible: false,
        enableDrag: false,
        showDragHandle: false,
        builder: (_) => HandoffSheet(request));
    return answer ?? (throw const AiException(AiError.cancelled));
  }

  @override
  Future<Map<String, dynamic>> job(String name, Map<String, Object?> input) async {
    final r = await _ask(name, input);
    // Studio items keep their title apart from the text.
    return (name == 'studio' || name == 'translate') && r['body'] is String ? {...r, 'text': r['body']} : r;
  }

  @override
  Stream<String> chat(Map<String, Object?> input) async* {
    yield (await _ask('chat', input))['text'] as String;
  }
}

class HandoffSheet extends StatefulWidget {
  const HandoffSheet(this.request, {super.key});
  final HandoffRequest request;
  @override
  State<HandoffSheet> createState() => _HandoffSheetState();
}

class _HandoffSheetState extends State<HandoffSheet> {
  Directory? _folder;
  var _sent = false, _busy = false;
  String? _problem;

  HandoffRequest get _r => widget.request;

  @override
  void dispose() {
    _folder?.delete(recursive: true).ignore();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _r.text));
    if (!mounted) return;
    setState(() {
      _sent = true;
      _problem = null;
    });
  }

  Future<void> _send() async {
    final l = context.l;
    final box = context.findRenderObject() as RenderBox?;
    setState(() => _busy = true);
    try {
      // Also copied, because an app that takes a picture may drop the words.
      await _copy();
      final files = <XFile>[];
      if (_r.images.isNotEmpty) {
        final folder = _folder ??= await (await getTemporaryDirectory()).createTemp('chatgpt');
        for (final (n, x) in _r.images.indexed) {
          final f = File('${folder.path}/${n + 1}.${x.mime == 'image/jpeg' ? 'jpg' : x.mime.split('/').last}');
          await f.writeAsBytes(x.bytes);
          files.add(XFile(f.path, mimeType: x.mime));
        }
      }
      await SharePlus.instance.share(ShareParams(
          text: _r.text,
          files: files.isEmpty ? null : files,
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
    } on Object {
      if (mounted) setState(() => _problem = l.handoffCantShare);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// For devices without the ChatGPT app.
  Future<void> _website() async {
    final l = context.l;
    await _copy();
    try {
      if (await launchUrl(Uri.https('chatgpt.com'), mode: LaunchMode.externalApplication)) return;
    } on Object {
      // Told below: no browser.
    }
    if (mounted) setState(() => _problem = l.handoffNoBrowser);
  }

  Future<void> _paste() async {
    final l = context.l;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final answer = readPasted(data?.text, _r);
      if (mounted) Navigator.pop(context, answer);
    } on PasteException catch (e) {
      if (!mounted) return;
      setState(() => _problem = switch (e.problem) {
            PasteProblem.empty => l.handoffEmpty,
            PasteProblem.request => l.handoffStillRequest,
            PasteProblem.cutOff => l.handoffCutOff,
            PasteProblem.unreadable => l.handoffUnreadable,
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SheetBody(title: l.handoffTitle, children: [
        Text(l.handoffStep1),
        if (_r.images.isNotEmpty) ...[const SizedBox(height: 8), Muted(l.handoffPicture(_r.images.length))],
        if (_r.text.length > 40000) ...[const SizedBox(height: 8), Muted(l.handoffLong)],
        const SizedBox(height: 12),
        FilledButton.icon(
            onPressed: _busy ? null : _send,
            icon: const Icon(Icons.send_rounded),
            label: Text(l.handoffSend)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: _busy ? null : _website,
            icon: const Icon(Icons.open_in_browser_rounded),
            label: Text(l.handoffWebsite)),
        const SizedBox(height: 4),
        Muted(_r.images.isEmpty ? l.handoffWebsiteHint : l.handoffWebsitePictures),
        const SizedBox(height: 8),
        TextButton.icon(
            onPressed: _busy ? null : _copy,
            icon: const Icon(Icons.copy_rounded),
            label: Text(l.handoffCopy)),
        if (_sent) ...[const SizedBox(height: 8), Muted(l.handoffCopied)],
        const SizedBox(height: 20),
        Text(l.handoffStep2),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
            onPressed: _busy ? null : _paste,
            icon: const Icon(Icons.content_paste_rounded),
            label: Text(l.handoffPaste)),
        if (_problem != null) ...[
          const SizedBox(height: 12),
          Semantics(
              liveRegion: true,
              child: Text(_problem!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
        const SizedBox(height: 12),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
      ]),
    );
  }
}
