import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/providers.dart';
import '../../settings/prefs.dart';
import '../domain/timer_run.dart';
import '../timer_controller.dart';

String segmentName(AppLocalizations l, Segment s) =>
    s.isBreak ? l.breakTime : (s.label.isEmpty ? l.focusTime : s.label);

/// Rounded up, so a 25-minute timer opens on 25:00 and 0:00 means finished.
String clockText(int ms) {
  final s = (ms / 1000).ceil();
  final h = s ~/ 3600, m = s % 3600 ~/ 60;
  String two(int n) => '$n'.padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s % 60)}' : '${two(m)}:${two(s % 60)}';
}

/// Rebuilds while the timer runs, reading the clock each time.
class _Ticking extends ConsumerStatefulWidget {
  const _Ticking({required this.run, required this.smooth, required this.builder});
  final TimerRun run;

  /// Every frame when true; otherwise only when the shown second changes.
  final bool smooth;
  final Widget Function(BuildContext, int remainingMs, double fraction) builder;

  @override
  ConsumerState<_Ticking> createState() => _TickingState();
}

class _TickingState extends ConsumerState<_Ticking> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) {
    final ms = widget.run.remainingMs(ref.read(clockProvider)());
    if (widget.smooth || (ms / 1000).ceil() != _shown) setState(() {});
  });
  int _shown = -1;

  void _sync() {
    if (widget.run.isRunning && !_ticker.isActive) _ticker.start();
    if (!widget.run.isRunning && _ticker.isActive) _ticker.stop();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Ticking old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(clockProvider)();
    final ms = widget.run.remainingMs(now);
    _shown = (ms / 1000).ceil();
    return widget.builder(context, ms, widget.run.fraction(now));
  }
}

class RemainingText extends StatelessWidget {
  const RemainingText({super.key, required this.run, this.style});
  final TimerRun run;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => _Ticking(
        run: run,
        smooth: false,
        builder: (context, ms, _) => Text(clockText(ms),
            textDirection: TextDirection.ltr,
            style: (style ?? const TextStyle())
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      );
}

/// The visual countdown: a solid colour that empties with the time left.
class TimerFace extends ConsumerWidget {
  const TimerFace({super.key, required this.run, required this.shape, this.showTime = true});
  final TimerRun run;
  final TimerShape shape;
  final bool showTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider);
    final color = Color(run.current.isBreak ? prefs.breakColor : prefs.focusColor);
    final c = context.colors;
    final face = RepaintBoundary(
      child: _Ticking(
        run: run,
        smooth: true,
        builder: (_, _, fraction) => CustomPaint(
          painter: _FacePainter(shape, fraction, color,
              Color.alphaBlend(color.withValues(alpha: .16), c.surface)),
          child: const SizedBox.expand(),
        ),
      ),
    );
    if (!showTime) return face;
    final time = FittedBox(
      child: RemainingText(
          run: run,
          style: context.text.displayLarge
              ?.copyWith(fontWeight: FontWeight.w700, height: 1.1)),
    );
    // The digits sit beside or on a plate over the shape, never on the moving
    // edge, so they stay readable at every moment.
    return switch (shape) {
      TimerShape.circle => AspectRatio(
          aspectRatio: 1,
          child: Stack(alignment: Alignment.center, children: [
            face,
            FractionallySizedBox(
              widthFactor: .62,
              heightFactor: .62,
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                child: Padding(padding: const EdgeInsets.all(26), child: time),
              ),
            ),
          ]),
        ),
      TimerShape.vertical => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          AspectRatio(aspectRatio: .42, child: face),
          const SizedBox(width: 28),
          Flexible(child: time),
        ]),
      TimerShape.horizontal => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: SizedBox(height: 120, child: time)),
          const SizedBox(height: 28),
          SizedBox(height: 84, child: face),
        ]),
    };
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.shape, this.fraction, this.color, this.track);
  final TimerShape shape;
  final double fraction;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final full = Paint()..color = track;
    final fill = Paint()..color = color;
    switch (shape) {
      case TimerShape.circle:
        final circle = Rect.fromCircle(center: rect.center, radius: size.shortestSide / 2);
        canvas.drawOval(circle, full);
        // Empties clockwise: what is left always ends at twelve o'clock.
        const turn = 6.283185307179586;
        canvas.drawArc(circle, -turn / 4 + turn * (1 - fraction), turn * fraction, true, fill);
      case TimerShape.vertical || TimerShape.horizontal:
        final r = Radius.circular(size.shortestSide * .24);
        canvas.clipRRect(RRect.fromRectAndRadius(rect, r));
        canvas.drawRect(rect, full);
        canvas.drawRect(
            shape == TimerShape.vertical
                ? Rect.fromLTRB(0, size.height * (1 - fraction), size.width, size.height)
                : Rect.fromLTWH(0, 0, size.width * fraction, size.height),
            fill);
    }
  }

  @override
  bool shouldRepaint(_FacePainter o) =>
      o.fraction != fraction || o.color != color || o.track != track || o.shape != shape;
}

/// All the floating window shows: the running timer.
class FloatingTimer extends ConsumerWidget {
  const FloatingTimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(timerProvider);
    return Material(
      color: context.colors.surface,
      child: Center(
        child: run == null || run.status == TimerStatus.finished
            ? const Icon(Icons.check_circle_outline_rounded, size: 48)
            : Padding(
                padding: const EdgeInsets.all(8),
                child: FittedBox(
                  child: SizedBox.square(dimension: 240, child: TimerFace(run: run, shape: TimerShape.circle)),
                ),
              ),
      ),
    );
  }
}
