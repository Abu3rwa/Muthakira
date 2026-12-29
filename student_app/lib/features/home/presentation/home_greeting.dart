/// Greeting block: the Naskh headline, the single gold flourish beneath it and
/// the quiet streak/class subline.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import 'manuscript_style.dart';
import 'painters/flourish_painter.dart';

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.name,
    required this.streakDays,
    this.classLine,
    this.motto,
  });

  final String name;
  final int streakDays;

  /// "{class} · {stream}" when known.
  final String? classLine;

  /// Shown instead of the class line when the profile has no class.
  final String? motto;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final String firstName = name.trim().split(RegExp(r'\s+')).first;
    final bool morning = DateTime.now().hour < 12;
    final String headline = firstName.isEmpty
        ? context.l10n.homeTitle
        : morning
        ? context.l10n.homeGreetingMorning(firstName)
        : context.l10n.homeGreetingEvening(firstName);
    final String? secondary = classLine != null && classLine!.trim().isNotEmpty
        ? classLine
        : motto;
    final String streak = localizedCount(
      context,
      context.l10n.homeStreak(streakDays),
    );
    final bool showStreak = streakDays > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          headline,
          style: manuscriptTitleStyle(
            context,
            size: 28,
            color: colors.ink,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              size: const Size(120, 8),
              painter: FlourishPainter(color: colors.gold, rtl: rtl),
            ),
          ),
        ),
        if (secondary != null || showStreak) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              if (showStreak) ...<Widget>[
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 15,
                  color: colors.gold,
                ),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Flexible(
                child: Text(
                  <String>[
                    if (showStreak) streak,
                    if (secondary != null) secondary,
                  ].join(' · '),
                  style: context.text.bodySmall?.copyWith(
                    fontSize: 12,
                    color: colors.inkSoft,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
