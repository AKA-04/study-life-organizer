import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../features/settings/prefs.dart';
import '../widgets/common.dart';

final _arabic = RegExp('[\u0600-\u06FF]');

/// What should be said: no markdown signs, links, formulas or source numbers.
String speakable(String markdown) => markdown
    .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
    .replaceAll(RegExp(r'\[\[\d+\]\]'), '')
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => m[1]!)
    .replaceAll(RegExp(r'^\s*\|?[\s:|-]+\|[\s:|-]*$', multiLine: true), '')
    .replaceAll(RegExp(r'^\s*(#{1,6}|>|[-*+])\s+', multiLine: true), '')
    .replaceAll(RegExp(r'[*_`|$\\]+'), ' ')
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .trim();

/// Splits at sentence ends: Android refuses very long texts, and one long
/// text can't switch between Arabic and English voices.
List<String> speechParts(String text, {int max = 600}) {
  final out = <String>[];
  for (final s in text.split(RegExp(r'(?<=[.!?؟\n])\s+'))) {
    if (s.trim().isEmpty) continue;
    final same = out.isNotEmpty && _arabic.hasMatch(out.last) == _arabic.hasMatch(s);
    if (same && out.last.length + s.length < max) {
      out.last = '${out.last} $s';
    } else {
      for (var i = 0; i < s.length; i += max) {
        out.add(s.substring(i, i + max < s.length ? i + max : s.length));
      }
    }
  }
  return out;
}

/// Reads text aloud with the phone's own voices. State: id of what is being
/// read, or null.
class Speaker extends Notifier<String?> {
  final _tts = FlutterTts();
  var _run = 0;

  @override
  String? build() {
    ref.onDispose(() => unawaited(_tts.stop().catchError((_) => null)));
    return null;
  }

  Future<void> stop() async {
    _run++;
    state = null;
    await _tts.stop();
  }

  /// False when the phone has no voice for the language.
  Future<bool> speak(String id, String markdown) async {
    await stop();
    final run = _run;
    state = id;
    try {
      await _tts.awaitSpeakCompletion(true);
      for (final p in speechParts(speakable(markdown))) {
        if (run != _run) return true;
        final tag = _arabic.hasMatch(p) ? 'ar' : 'en-US';
        if (await _tts.isLanguageAvailable(tag) != true) return false;
        await _tts.setLanguage(tag);
        if (run != _run) return true;
        await _tts.speak(p);
      }
      return true;
    } on Object {
      return false;
    } finally {
      if (run == _run) state = null;
    }
  }
}

final speakerProvider = NotifierProvider<Speaker, String?>(Speaker.new);

/// Listens and fills [controller] while the user speaks. A long press chooses
/// between Arabic and English.
class MicButton extends ConsumerStatefulWidget {
  const MicButton({super.key, required this.controller, this.onDone});
  final TextEditingController controller;
  final VoidCallback? onDone;
  @override
  ConsumerState<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends ConsumerState<MicButton> {
  final _speech = SpeechToText();
  var _on = false;

  @override
  void dispose() {
    if (_on) unawaited(_speech.cancel());
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_on) {
      await _speech.stop();
      if (mounted) setState(() => _on = false);
      return;
    }
    final l = context.l;
    final arabic = ref.read(prefsProvider).voiceArabic(Localizations.localeOf(context).languageCode);
    void off([String? message]) {
      if (!mounted || !_on) return;
      setState(() => _on = false);
      if (message != null) showMessage(context, message);
    }

    try {
      final ok = await _speech.initialize(
          onError: (e) => off(e.errorMsg.contains('no_match') || e.errorMsg.contains('timeout') ? l.heardNothing : l.micFailed),
          onStatus: (s) {
            if (s == SpeechToText.doneStatus) off();
          });
      if (!mounted) return;
      if (!ok) {
        // Refused, or the device has nothing that turns speech into text.
        final allowed = await _speech.hasPermission;
        if (mounted) showMessage(context, allowed ? l.micNone : l.micOff);
        return;
      }
      final before = widget.controller.text.trimRight();
      setState(() => _on = true);
      final locales = await _speech.locales();
      final want = arabic ? 'ar' : 'en';
      final locale = locales.where((x) => x.localeId.replaceAll('_', '-') == (arabic ? 'ar-JO' : 'en-US')).firstOrNull ??
          locales.where((x) => x.localeId.startsWith(want)).firstOrNull;
      await _speech.listen(
          onResult: (r) {
            if (!mounted) return;
            final t = before.isEmpty ? r.recognizedWords : '$before ${r.recognizedWords}';
            widget.controller.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
            if (r.finalResult) {
              off();
              widget.onDone?.call();
            }
          },
          listenOptions: SpeechListenOptions(
              localeId: locale?.localeId ?? (arabic ? 'ar-JO' : 'en-US'),
              cancelOnError: true,
              listenFor: const Duration(seconds: 60),
              pauseFor: const Duration(seconds: 4)));
    } on Object catch (e) {
      off();
      final none = e is PlatformException && e.code == 'recognizerNotAvailable';
      if (mounted) showMessage(context, none ? l.micNone : l.micFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return IconButton(
      onLongPress: () async {
        final v = await showDialog<String>(
            context: context,
            builder: (context) => SimpleDialog(title: Text(l.voiceLanguage), children: [
                  for (final (id, name) in [('ar', 'العربية'), ('en', 'English')])
                    SimpleDialogOption(onPressed: () => Navigator.pop(context, id), child: Text(name)),
                ]));
        if (v != null) ref.read(prefsProvider.notifier).set('voice', v);
      },
      tooltip: _on ? l.stopListening : l.speak,
      isSelected: _on,
      color: _on ? context.colors.error : null,
      onPressed: _toggle,
      icon: Icon(_on ? Icons.mic_rounded : Icons.mic_none_rounded),
    );
  }
}
