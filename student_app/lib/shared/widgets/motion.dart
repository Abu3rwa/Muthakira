/// Gentle, honest motion: entrance fades, score count-up and reduce-motion
/// handling. Every animation plays once on a real event and never blocks input.
library;

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// True when the platform or the user asks for less motion. Celebrations fall
/// back to an instant/crossfade state instead of particles or count-ups.
bool reduceMotionOf(BuildContext context) {
  final MediaQueryData media = MediaQuery.of(context);
  return media.disableAnimations || media.accessibleNavigation;
}

/// Fades and rises its child once when first inserted. [delay] staggers a
/// group of siblings. With reduce-motion the child appears immediately.
class EntranceFade extends StatefulWidget {
  const EntranceFade({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 12,
    this.duration = const Duration(milliseconds: 320),
  });

  final Widget child;
  final Duration delay;
  final double offset;
  final Duration duration;

  @override
  State<EntranceFade> createState() => _EntranceFadeState();
}

class _EntranceFadeState extends State<EntranceFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppDurations.curve,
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
      animation: _curve,
      builder: (BuildContext context, Widget? child) {
        final double t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Counts a number up to [target] once, easing out. The final frame is always
/// exactly [target]; with reduce-motion the value is shown immediately.
class CountUp extends StatefulWidget {
  const CountUp({
    super.key,
    required this.target,
    required this.builder,
    this.duration = AppDurations.countUp,
  });

  final double target;
  final Duration duration;
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context) || widget.target <= 0) {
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? _) {
        final double t = AppDurations.curve.transform(_controller.value);
        return widget.builder(context, widget.target * t);
      },
    );
  }
}