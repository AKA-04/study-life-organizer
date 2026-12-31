import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization.dart';
import 'updater.dart';

/// "Update available": downloads the new version, then opens Android's installer.
class UpdateDialog extends ConsumerStatefulWidget {
  const UpdateDialog(this.update, {super.key});
  final AppUpdate update;
  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> {
  StreamSubscription<double>? _download;
  double _done = 0;
  bool _failed = false, _opened = false;

  void _start() {
    setState(() {
      _done = 0;
      _failed = _opened = false;
      _download = ref.read(updaterProvider).install(widget.update).listen(
            (v) => setState(() => _done = v),
            onError: (_) => setState(() {
              _failed = true;
              _download = null;
            }),
            onDone: () {
              if (mounted && !_failed) {
                setState(() {
                  _opened = true;
                  _download = null;
                });
              }
            },
            cancelOnError: true,
          );
    });
  }

  @override
  void dispose() {
    _download?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final busy = _download != null;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        icon: const Icon(Icons.system_update_rounded),
        title: Text(l.updateTitle),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_failed
              ? l.updateFailed
              : _opened
                  ? l.updateOpened
                  : busy
                      ? l.updateDownloading((_done * 100).round())
                      : l.updateBody(widget.update.version, (widget.update.size / 1e6).round())),
          if (busy) ...[const SizedBox(height: 16), LinearProgressIndicator(value: _done)],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(busy ? l.cancel : l.later)),
          if (!busy) FilledButton(onPressed: _start, child: Text(_failed || _opened ? l.tryAgain : l.updateNow)),
        ],
      ),
    );
  }
}
