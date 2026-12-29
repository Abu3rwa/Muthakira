/// A dotted leader that fills the space between a table-of-contents title and
/// its page number. Mirrors automatically in RTL.
library;

import 'package:flutter/material.dart';

import '../../core/theme/manuscript.dart';

class DottedLeader extends StatelessWidget {
  const DottedLeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8, end: 8, bottom: 4),
      child: SizedBox(
        height: 8,
        child: CustomPaint(
          size: const Size(double.infinity, 8),
          painter: _DottedLeaderPainter(context.manuscript.leader),
        ),
      ),
    );
  }
}

class _DottedLeaderPainter extends CustomPainter {
  const _DottedLeaderPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    const double step = 5;
    const double radius = 0.75;
    final double y = size.height / 2;
    for (double x = 1; x < size.width; x += step) {
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_DottedLeaderPainter oldDelegate) =>
      oldDelegate.color != color;
}
