/// A 3px gold progress hairline with an optional percentage.
library;

import 'package:flutter/material.dart';

import '../../app/app_context.dart';
import '../../core/theme/manuscript.dart';

class GoldProgress extends StatelessWidget {
  const GoldProgress({
    super.key,
    required this.value,
    this.showLabel = false,
  });

  /// 0–1; clamped so bad data never paints outside the track.
  final double value;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final double progress = value.isFinite ? value.clamp(0.0, 1.0) : 0;
    final String digits = context.fmt.integer((progress * 100).round());
    final String percent = context.l10n.percentOf(digits);
    final Widget track = ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 3,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: ColoredBox(color: theme.rule)),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: progress,
              child: ColoredBox(color: theme.gold),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: context.l10n.completedPercent(digits),
      child: Row(
        children: <Widget>[
          Expanded(child: track),
          if (showLabel) ...<Widget>[
            const SizedBox(width: 6),
            Text(
              percent,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.goldInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
