/// Tiling eight-point star lattice. Stroke only: it reads as a watermark under
/// copy, never as a second loud element. Always wrap usage in
/// [ExcludeSemantics] and [RepaintBoundary].
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

class StarPatternPainter extends CustomPainter {
  const StarPatternPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const double grid = 34;
    const double square = 16;
    for (double y = 0; y <= size.height + grid; y += grid) {
      for (double x = 0; x <= size.width + grid; x += grid) {
        canvas
          ..save()
          ..translate(x, y)
          ..drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: square,
              height: square,
            ),
            paint,
          )
          ..rotate(math.pi / 4)
          ..drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: square,
              height: square,
            ),
            paint,
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(StarPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}
