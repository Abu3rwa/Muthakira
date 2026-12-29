/// The single gold flourish under the greeting: one gentle wave from the
/// reading-direction start side, ending in a small dot. Decoration only.
library;

import 'package:flutter/material.dart';

class FlourishPainter extends CustomPainter {
  const FlourishPainter({required this.color, this.rtl = true});

  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final double h = size.height;
    final double x0 = rtl ? size.width : 0;
    final double dir = rtl ? -1 : 1;
    final double w = size.width;
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final Path path = Path()
      ..moveTo(x0, h / 2)
      ..cubicTo(
        x0 + dir * w * 0.34,
        h * 0.05,
        x0 + dir * w * 0.66,
        h * 0.95,
        x0 + dir * w,
        h / 2,
      );
    canvas
      ..drawPath(path, stroke)
      ..drawCircle(
        Offset(x0, h / 2),
        2,
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(FlourishPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.rtl != rtl;
}
