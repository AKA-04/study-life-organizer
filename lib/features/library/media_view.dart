import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../app/localization.dart';
import '../../app/theme/app_theme.dart';
import '../../core/widgets/common.dart';

/// Plays a stored recording or video.
class MediaView extends StatefulWidget {
  const MediaView(this.file, {super.key, required this.video});
  final File file;
  final bool video;
  @override
  State<MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<MediaView> {
  late final _c = VideoPlayerController.file(widget.file);
  late final Future<void> _ready = _c.initialize();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static String _clock(Duration d) =>
      '${d.inHours > 0 ? '${d.inHours}:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _ready,
        builder: (context, s) {
          final l = context.l;
          if (s.hasError) return EmptyState(icon: Icons.play_disabled_rounded, title: l.cantPlay, body: l.cantPlayBody);
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          return ValueListenableBuilder(
            valueListenable: _c,
            builder: (context, v, _) => Column(children: [
              Expanded(
                child: Center(
                  child: widget.video
                      ? AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(_c))
                      : Icon(Icons.graphic_eq_rounded, size: 120, color: context.colors.primary),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(children: [
                  Slider(
                      value: v.position.inMilliseconds.clamp(0, v.duration.inMilliseconds).toDouble(),
                      max: v.duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                      onChanged: (x) => _c.seekTo(Duration(milliseconds: x.round()))),
                  // Playing time runs left to right in Arabic too.
                  Row(textDirection: TextDirection.ltr, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(_clock(v.position)),
                    IconButton(
                        tooltip: l.back10,
                        onPressed: () => _c.seekTo(v.position - const Duration(seconds: 10)),
                        icon: const Icon(Icons.replay_10_rounded)),
                    IconButton.filled(
                        tooltip: v.isPlaying ? l.pause : l.play,
                        iconSize: 34,
                        onPressed: () => v.isPlaying ? _c.pause() : _c.play(),
                        icon: Icon(v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded)),
                    IconButton(
                        tooltip: l.forward10,
                        onPressed: () => _c.seekTo(v.position + const Duration(seconds: 10)),
                        icon: const Icon(Icons.forward_10_rounded)),
                    Text(_clock(v.duration)),
                  ]),
                  Wrap(spacing: 6, children: [
                    for (final x in const [.75, 1.0, 1.25, 1.5, 2.0])
                      ChoiceChip(
                          label: Text('$x×'), selected: v.playbackSpeed == x, onSelected: (_) => _c.setPlaybackSpeed(x)),
                  ]),
                ]),
              ),
            ]),
          );
        },
      );
}
