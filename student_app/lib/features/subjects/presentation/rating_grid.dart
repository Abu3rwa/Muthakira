/// The four SM-2-inspired ratings, their colours and the exact interval each
/// one stores. Shared by the subject study session and the lesson card round so
/// a label can never disagree between the two.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../domain/srs.dart';

String studyGradeLabel(BuildContext context, SrsGrade grade) => switch (grade) {
  SrsGrade.again => context.l10n.studyRatingAgain,
  SrsGrade.hard => context.l10n.studyRatingHard,
  SrsGrade.good => context.l10n.studyRatingGood,
  SrsGrade.easy => context.l10n.studyRatingEasy,
};

/// Minutes under a day, whole days above it — the same wording the rating
/// buttons have always used.
String studyDelayLabel(BuildContext context, Duration delay) {
  if (delay.inMinutes < Duration.minutesPerDay) {
    return context.l10n.studyMinutes(delay.inMinutes < 1 ? 1 : delay.inMinutes);
  }
  return context.l10n.studyDays(
    (delay.inMinutes / Duration.minutesPerDay).round(),
  );
}

/// Shares [SrsScheduler.preview] with the write path, so the label can never
/// promise an interval the schedule does not store.
String studyIntervalLabel(
  BuildContext context,
  SrsState state,
  SrsGrade grade,
) => studyDelayLabel(context, SrsScheduler.preview(state, grade));

Color studyGradeColor(ColorScheme scheme, SrsGrade grade) => switch (grade) {
  SrsGrade.again => scheme.error,
  SrsGrade.hard => scheme.tertiary,
  SrsGrade.good => scheme.primary,
  SrsGrade.easy => scheme.secondary,
};

/// All four ratings with their next interval. The fallback for anyone who
/// cannot swipe, and the only rating control in the subject study session.
class StudyRatingGrid extends StatelessWidget {
  const StudyRatingGrid({
    super.key,
    required this.state,
    required this.disabled,
    required this.onRate,
  });

  final SrsState state;
  final bool disabled;
  final ValueChanged<SrsGrade> onRate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 520 ? 4 : 2;
        const double gap = AppSpacing.xs;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final SrsGrade grade in SrsGrade.values)
              SizedBox(
                width: width,
                child: StudyRatingButton(
                  grade: grade,
                  label: studyGradeLabel(context, grade),
                  interval: studyIntervalLabel(context, state, grade),
                  disabled: disabled,
                  onPressed: () => onRate(grade),
                ),
              ),
          ],
        );
      },
    );
  }
}

class StudyRatingButton extends StatelessWidget {
  const StudyRatingButton({
    super.key,
    required this.grade,
    required this.label,
    required this.interval,
    required this.disabled,
    required this.onPressed,
  });

  final SrsGrade grade;
  final String label;
  final String interval;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color color = studyGradeColor(context.scheme, grade);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.45)),
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
      ),
      onPressed: disabled ? null : onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            textAlign: TextAlign.center,
            style: context.text.titleSmall?.copyWith(color: color),
          ),
          const SizedBox(height: 2),
          Text(
            interval,
            textAlign: TextAlign.center,
            style: context.text.labelSmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
