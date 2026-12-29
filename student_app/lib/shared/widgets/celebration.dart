/// Real-event celebrations: a check bloom for a correct answer and a one-shot
/// sparkle burst for a finished result. No sound, no repeat, never over wrong
/// or pending states, and never intercepting taps.
library;

import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import 'motion.dart';

/// A tick that draws itself in, then one gentle ring pulse. Plays once when
/// inserted; with reduce-motion it is a static tick.
class CheckBloom extends StatefulWidget {
  const CheckBloom({
    super.key,
    required this.color,
    this.size = 28,
  });

  final Color color;
  final double size;

  @override
  State<CheckBloom> createState() => _CheckBloomState();
}

class _CheckBloomState extends State<CheckBloom>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.ringPulse,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double t = _controller.value;
          final double draw = Curves.easeOut.transform(
            (t / 0.56).clamp(0.0, 1.0),
          );
          final double ring = ((t - 0.3) / 0.7).clamp(0.0, 1.0);
          return CustomPaint(
            painter: _CheckPainter(
              color: widget.color,
              draw: draw,
              ring: Curves.easeOut.transform(ring),
            ),
          );
        },
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.color,
    required this.draw,
    required this.ring,
  });

  final Color color;
  final double draw;
  final double ring;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final Offset center = Offset(size.width / 2, size.height / 2);
    if (ring > 0 && ring < 1) {
      final Paint ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.06
        ..color = color.withValues(alpha: 0.45 * (1 - ring));
      canvas.drawCircle(center, s * (0.34 + 0.26 * ring), ringPaint);
    }
    final Path full = Path()
      ..moveTo(s * 0.24, s * 0.52)
      ..lineTo(s * 0.43, s * 0.71)
      ..lineTo(s * 0.78, s * 0.30);
    final Paint tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (draw >= 1) {
      canvas.drawPath(full, tick);
      return;
    }
    final Path trimmed = Path();
    for (final PathMetric metric in full.computeMetrics()) {
      trimmed.addPath(
        metric.extractPath(0, metric.length * draw),
        Offset.zero,
      );
    }
    canvas.drawPath(trimmed, tick);
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.draw != draw || old.ring != ring || old.color != color;
}

/// Twelve soft particles radiating once from the centre. Purely decorative and
/// pointer-transparent; with reduce-motion it renders nothing.
class SparkleBurst extends StatefulWidget {
  const SparkleBurst({super.key, this.size = 160});

  final double size;

  @override
  State<SparkleBurst> createState() => _SparkleBurstState();
}

class _SparkleBurstState extends State<SparkleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.sparkle,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!reduceMotionOf(context)) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotionOf(context)) return const SizedBox.shrink();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? _) {
            return CustomPaint(
              painter: _SparklePainter(
                t: _controller.value,
                colors: <Color>[
                  scheme.primary,
                  scheme.secondary,
                  scheme.tertiary,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  _SparklePainter({required this.t, required this.colors});

  final double t;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double ease = Curves.easeOut.transform(t);
    final double fade = 1 - t;
    for (int i = 0; i < 12; i++) {
      final double angle = (i / 12) * 2 * math.pi;
      final double radius = size.shortestSide * (0.12 + 0.36 * ease);
      final Offset pos = center +
          Offset(math.cos(angle), math.sin(angle)) * radius;
      final Paint paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.8 * fade);
      canvas.drawCircle(pos, size.shortestSide * 0.022 * fade + 1, paint);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t;
}

/// A warm banner that pops in once: a small scale overshoot (.94 → 1.02 → 1)
/// with a fade. With reduce-motion it appears immediately. Plays once on insert.
class BannerPop extends StatefulWidget {
  const BannerPop({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<BannerPop> createState() => _BannerPopState();
}

class _BannerPopState extends State<BannerPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.bannerPop,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final double t = _controller.value;
        final double scale;
        final double opacity;
        if (t < 0.6) {
          final double p = Curves.easeOut.transform(t / 0.6);
          scale = 0.94 + 0.08 * p;
          opacity = 0.4 + 0.6 * p;
        } else {
          final double p = Curves.easeOut.transform((t - 0.6) / 0.4);
          scale = 1.02 - 0.02 * p;
          opacity = 1;
        }
        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: widget.child,
    );
  }
}