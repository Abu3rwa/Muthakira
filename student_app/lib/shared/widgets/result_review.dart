/// The result review shared by exam practice and lesson exercises: one score
/// block, a credit line, status filters and one card per question. Both
/// screens feed this surface so a finished attempt reads the same everywhere.
library;

import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../app/app_context.dart';
import '../../core/theme/semantic_colors.dart';
import '../../core/theme/tokens.dart';
import '../../features/subjects/domain/study_figure.dart';
import '../../features/subjects/presentation/blocks/study_stored_figure.dart';
import 'celebration.dart';
import 'content_text.dart';
import 'motion.dart';
import 'primary_button.dart';

enum ReviewStatus { correct, partial, wrong, blank, pending, failed }

/// One rubric line the marker scored.
class ReviewCriterion {
  const ReviewCriterion({
    required this.text,
    required this.awarded,
    required this.maximum,
  });

  final String text;
  final double awarded;
  final double maximum;
}

/// One choice of an objective question, and how the student answered it.
class ReviewOption {
  const ReviewOption({
    required this.text,
    required this.chosen,
    required this.correct,
  });

  final String text;
  final bool chosen;
  final bool correct;
}

/// Everything one review card needs, already resolved by the caller.
class ReviewItem {
  const ReviewItem({
    required this.number,
    required this.text,
    required this.maximumMarks,
    required this.status,
    this.sectionTitle,
    this.stimulus,
    this.options = const <ReviewOption>[],
    this.answerText,
    this.awardedMarks,
    this.criteria = const <ReviewCriterion>[],
    this.feedback,
    this.modelAnswer,
    this.resultExplanation,
    this.markedByAi = false,
    this.canReport = false,
  });

  final int number;
  final String text;
  final double maximumMarks;
  final ReviewStatus status;

  /// Exam questions grouped under a section show a header when it changes.
  final String? sectionTitle;
  final String? stimulus;
  final List<ReviewOption> options;
  final String? answerText;
  final double? awardedMarks;
  final List<ReviewCriterion> criteria;
  final String? feedback;
  final String? modelAnswer;
  final String? resultExplanation;
  final bool markedByAi;
  final bool canReport;

  bool get isSettled =>
      status != ReviewStatus.pending && status != ReviewStatus.failed;
}

/// One row of the exam section breakdown.
class ReviewSectionLine {
  const ReviewSectionLine({
    required this.title,
    required this.awarded,
    required this.maximum,
  });

  final String title;
  final double awarded;
  final double maximum;
}

class ResultReview extends StatefulWidget {
  const ResultReview({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.provisional,
    required this.grading,
    required this.gradedOpen,
    required this.totalOpen,
    required this.autoMarked,
    this.creditLine,
    this.sections = const <ReviewSectionLine>[],
    this.figures = const <String, StudyFigure>{},
    this.onRetry,
    this.onReport,
    this.primaryLabel,
    this.onPrimary,
    this.backLabel,
    this.onBack,
    this.primaryBusy = false,
  });

  final String title;
  final String subtitle;
  final List<ReviewItem> items;

  /// Any pending or failed answer keeps the score provisional.
  final bool provisional;

  /// The batch run is working right now.
  final bool grading;
  final int gradedOpen;
  final int totalOpen;

  /// Objective questions the code marked the moment they were submitted.
  final int autoMarked;
  final String? creditLine;

  /// Figures referenced by delivered tokens, keyed by figure key.
  final Map<String, StudyFigure> figures;

  /// Exams only; empty for a lesson.
  final List<ReviewSectionLine> sections;

  /// Starts (or resumes) the one marking run. Shown on failed cards and while
  /// nothing has been sent yet.
  final Future<void> Function()? onRetry;
  final void Function(ReviewItem item)? onReport;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? backLabel;
  final VoidCallback? onBack;
  final bool primaryBusy;

  @override
  State<ResultReview> createState() => _ResultReviewState();
}

class _ResultReviewState extends State<ResultReview> {
  ReviewStatus? _filter;
  bool _retrying = false;

  Future<void> _retry() async {
    final Future<void> Function()? action = widget.onRetry;
    if (action == null || _retrying) return;
    setState(() => _retrying = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double gutter = AppSpacing.gutterOf(context);
    final List<ReviewItem> items = widget.items;
    final Map<ReviewStatus, int> counts = <ReviewStatus, int>{};
    for (final ReviewItem item in items) {
      counts[item.status] = (counts[item.status] ?? 0) + 1;
    }
    final List<ReviewItem> visible = _filter == null
        ? items
        : items.where((ReviewItem item) => item.status == _filter).toList();
    final List<Widget> rows = _visibleRows(visible);

    return FigureOverrideScope(
      figures: widget.figures,
      child: CustomScrollView(
        slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpacing.sm,
            gutter,
            AppSpacing.xs,
          ),
          sliver: SliverList.list(children: _header(context)),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _ChipsHeader(
            background: context.scheme.surface,
            gutter: gutter,
            child: _FilterChips(
              items: items,
              counts: counts,
              selected: _filter,
              onSelected: (ReviewStatus? status) =>
                  setState(() => _filter = status),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 0),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (BuildContext context, int index) => rows[index],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpacing.md,
            gutter,
            AppSpacing.xl,
          ),
          sliver: SliverList.list(
            children: <Widget>[
              if (widget.onPrimary != null && widget.primaryLabel != null)
                SecondaryButton(
                  label: widget.primaryLabel!,
                  icon: Icons.replay_rounded,
                  isLoading: widget.primaryBusy,
                  onPressed: widget.primaryBusy ? null : widget.onPrimary,
                ),
              if (widget.onBack != null &&
                  widget.backLabel != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  onPressed: widget.onBack,
                  child: Text(widget.backLabel!),
                ),
              ],
            ],
          ),
        ),
      ],
      ),
    );
  }

  /// Cards in paper order with a section header whenever the section changes.
  List<Widget> _visibleRows(List<ReviewItem> visible) {
    final List<Widget> rows = <Widget>[];
    String? section;
    for (final ReviewItem item in visible) {
      final String? title = item.sectionTitle;
      if (title != null && title != section) {
        section = title;
        rows.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xs,
            ),
            child: Text(
              title,
              style: context.text.labelLarge?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      rows.add(
        Padding(
          key: ValueKey<int>(item.number),
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _ReviewCard(
            item: item,
            retrying: _retrying,
            onRetry: widget.onRetry == null ? null : _retry,
            onReport: widget.onReport == null
                ? null
                : () => widget.onReport!(item),
          ),
        ),
      );
    }
    return rows;
  }

  List<Widget> _header(BuildContext context) {
    final List<ReviewItem> items = widget.items;
    final double total = items.fold<double>(
      0,
      (double sum, ReviewItem item) => sum + item.maximumMarks,
    );
    final double awarded = items
        .where((ReviewItem item) => item.isSettled)
        .fold<double>(
          0,
          (double sum, ReviewItem item) => sum + (item.awardedMarks ?? 0),
        );
    final double full = items
        .where((ReviewItem item) => item.status == ReviewStatus.correct)
        .fold<double>(
          0,
          (double sum, ReviewItem item) => sum + (item.awardedMarks ?? 0),
        );
    final double partial = items
        .where((ReviewItem item) => item.status == ReviewStatus.partial)
        .fold<double>(
          0,
          (double sum, ReviewItem item) => sum + (item.awardedMarks ?? 0),
        );
    final int pendingCount = items.where((ReviewItem item) {
      return item.status == ReviewStatus.pending ||
          item.status == ReviewStatus.failed;
    }).length;
    final double ratio = total <= 0 ? 0 : (awarded / total).clamp(0.0, 1.0);
    final String score = context.l10n.scoreOf(
      context.fmt.marks(awarded),
      context.fmt.marks(total),
    );
    final String scoreLine = total <= 0
        ? score
        : '$score · ${context.l10n.percentOf(context.fmt.integer((ratio * 100).round()))}';

    return <Widget>[
      ContentText(widget.title, style: context.text.titleMedium),
      const SizedBox(height: AppSpacing.xxs),
      ContentText(
        widget.subtitle,
        style: context.text.bodySmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: context.scheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.provisional
                  ? context.l10n.provisionalScore
                  : context.l10n.finalScore,
              textAlign: TextAlign.center,
              style: context.text.labelLarge?.copyWith(
                color: context.scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Stack(
              alignment: Alignment.center,
              children: <Widget>[
                if (widget.provisional)
                  Text(
                    scoreLine,
                    textAlign: TextAlign.center,
                    style: context.text.displaySmall?.copyWith(
                      color: context.scheme.onPrimaryContainer,
                    ),
                  )
                else
                  CountUp(
                    target: awarded,
                    builder: (BuildContext context, double value) {
                      final double shown = value >= awarded
                          ? awarded
                          : value.roundToDouble();
                      final String countText = total <= 0
                          ? context.l10n.scoreOf(
                              context.fmt.marks(shown),
                              context.fmt.marks(total),
                            )
                          : '${context.l10n.scoreOf(context.fmt.marks(shown), context.fmt.marks(total))} · ${context.l10n.percentOf(context.fmt.integer((ratio * 100).round()))}';
                      return Text(
                        countText,
                        textAlign: TextAlign.center,
                        style: context.text.displaySmall?.copyWith(
                          color: context.scheme.onPrimaryContainer,
                        ),
                      );
                    },
                  ),
                if (!widget.provisional)
                  const Positioned.fill(child: Center(child: SparkleBurst())),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _ScoreBar(
              full: total <= 0 ? 0 : full / total,
              partial: total <= 0 ? 0 : partial / total,
            ),
            if (widget.grading && widget.totalOpen > 0) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              _GradingCard(
                graded: widget.gradedOpen,
                total: widget.totalOpen,
                autoMarked: widget.autoMarked,
              ),
            ] else if (pendingCount > 0) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l10n.batchPendingNote(pendingCount),
                style: context.text.bodySmall?.copyWith(
                  color: context.scheme.onPrimaryContainer,
                  height: 1.5,
                ),
              ),
              if (widget.onRetry != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _retrying ? null : _retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(context.l10n.batchRetryAction),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      if (!widget.provisional) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        _TierBanner(ratio: ratio),
      ],
      if (widget.creditLine != null) ...<Widget>[
        const SizedBox(height: AppSpacing.sm),
        Text(
          widget.creditLine!,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
      ],
      if (widget.sections.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l10n.sectionBreakdown,
          style: context.text.labelLarge?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: context.scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: context.scheme.outlineVariant),
          ),
          child: Column(
            children: <Widget>[
              for (final ReviewSectionLine line in widget.sections)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: ContentText(
                          line.title,
                          style: context.text.bodyMedium,
                        ),
                      ),
                      Text(
                        context.l10n.scoreOf(
                          context.fmt.marks(line.awarded),
                          context.fmt.marks(line.maximum),
                        ),
                        style: context.text.labelMedium,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    ];
  }
}

class _ScoreBar extends StatelessWidget {
  const _ScoreBar({required this.full, required this.partial});

  final double full;
  final double partial;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: SizedBox(
        height: 8,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            return ColoredBox(
              color: context.scheme.primary.withValues(alpha: 0.16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(
                    width: width * full.clamp(0.0, 1.0),
                    child: ColoredBox(color: colors.success),
                  ),
                  SizedBox(
                    width: width * partial.clamp(0.0, 1.0),
                    child: ColoredBox(color: colors.warning),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GradingCard extends StatelessWidget {
  const _GradingCard({
    required this.graded,
    required this.total,
    required this.autoMarked,
  });

  final int graded;
  final int total;
  final int autoMarked;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final double value = total <= 0 ? 0 : (graded / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.infoContainer,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (autoMarked > 0) ...<Widget>[
            Text(
              context.l10n.batchAutoGraded(autoMarked),
              style: context.text.bodySmall?.copyWith(
                color: colors.onInfo,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          Text(
            context.l10n.batchGradingProgress(
              context.fmt.integer(graded),
              context.fmt.integer(total),
            ),
            style: context.text.bodySmall?.copyWith(
              color: colors.onInfo,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: colors.info,
              backgroundColor: colors.onInfo.withValues(alpha: 0.16),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierBanner extends StatelessWidget {
  const _TierBanner({required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    final (String message, IconData icon) = ratio >= 0.8
        ? (context.l10n.resultBannerHigh, Icons.auto_awesome_rounded)
        : ratio >= 0.5
        ? (context.l10n.resultBannerMid, Icons.trending_up_rounded)
        : (context.l10n.resultBannerLow, Icons.eco_rounded);
    return BannerPop(
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: scheme.onPrimaryContainer, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: context.text.titleSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.items,
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final List<ReviewItem> items;
  final Map<ReviewStatus, int> counts;
  final ReviewStatus? selected;
  final ValueChanged<ReviewStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final List<(ReviewStatus?, String, int, Color?)> chips =
        <(ReviewStatus?, String, int, Color?)>[
          (null, context.l10n.reviewFilterAll, items.length, null),
          for (final ReviewStatus status in ReviewStatus.values)
            if ((counts[status] ?? 0) > 0)
              (
                status,
                _statusStyle(context, status).label,
                counts[status] ?? 0,
                _statusStyle(context, status).color,
              ),
        ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final (ReviewStatus?, String, int, Color?) chip in chips)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.xxs),
              child: _FilterChip(
                label: chip.$2,
                count: chip.$3,
                dot: chip.$4,
                selected: selected == chip.$1,
                onTap: () => onSelected(chip.$1),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  final String label;
  final int count;
  final Color? dot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color ink = selected
        ? context.scheme.onPrimary
        : context.scheme.onSurface;
    return Material(
      color: selected ? context.scheme.primary : context.scheme.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? context.scheme.primary
              : context.scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (dot != null) ...<Widget>[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dot,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
              ],
              Text(
                '$label ${context.fmt.integer(count)}',
                style: context.text.labelSmall?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipsHeader extends SliverPersistentHeaderDelegate {
  const _ChipsHeader({
    required this.child,
    required this.background,
    required this.gutter,
  });

  final Widget child;
  final Color background;
  final double gutter;

  @override
  double get minExtent => 56;

  @override
  double get maxExtent => 56;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: background,
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.xs,
        gutter,
        AppSpacing.xs,
      ),
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    );
  }

  @override
  bool shouldRebuild(_ChipsHeader oldDelegate) =>
      oldDelegate.child != child || oldDelegate.background != background;
}

class _ReviewCard extends StatefulWidget {
  const _ReviewCard({
    required this.item,
    required this.retrying,
    this.onRetry,
    this.onReport,
  });

  final ReviewItem item;
  final bool retrying;
  final VoidCallback? onRetry;
  final VoidCallback? onReport;

  @override
  State<_ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<_ReviewCard> {
  late bool _expanded = widget.item.status == ReviewStatus.blank;

  @override
  Widget build(BuildContext context) {
    final ReviewItem item = widget.item;
    final _StatusStyle style = _statusStyle(context, item.status);
    final bool failed = item.status == ReviewStatus.failed;
    final bool pending = item.status == ReviewStatus.pending;
    final String marks = item.isSettled
        ? '${context.fmt.marks(item.awardedMarks ?? 0)} / ${context.fmt.marks(item.maximumMarks)}'
        : '— / ${context.fmt.marks(item.maximumMarks)}';
    final Widget body = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.scheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: failed ? Colors.transparent : context.scheme.outlineVariant,
        ),
      ),
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: SizedBox(width: 5, child: ColoredBox(color: style.color)),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          context.l10n.reviewQuestionNumber(
                            context.fmt.integer(item.number),
                          ),
                          style: context.text.labelMedium?.copyWith(
                            color: context.scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: style.background,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(style.icon, size: 13, color: style.color),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  style.label,
                                  style: context.text.labelSmall?.copyWith(
                                    color: style.color,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      marks,
                      style: context.text.labelMedium?.copyWith(
                        color: style.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (item.stimulus != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  FigureContentText(
                    item.stimulus!,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxs),
                FigureContentText(
                  item.text,
                  style: context.text.bodyLarge?.copyWith(height: 1.7),
                ),
                if (item.options.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  for (final ReviewOption option in item.options)
                    _OptionRow(option: option),
                ] else if (item.answerText != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  _AnswerBox(
                    text: item.answerText!,
                    background: style.background,
                  ),
                ] else if (item.status == ReviewStatus.blank) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  _AnswerBox(
                    label: context.l10n.reviewStatusBlank,
                    text: context.l10n.reviewBlankAnswerNote,
                    background: context.scheme.surfaceContainerHighest,
                    muted: true,
                  ),
                ],
                if (pending) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  const _SkeletonLine(widthFactor: 0.85),
                  const SizedBox(height: AppSpacing.xxs),
                  const _SkeletonLine(widthFactor: 0.6),
                ] else if (failed) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    context.l10n.batchFailedNote,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  if (widget.onRetry != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton(
                        onPressed: widget.retrying ? null : widget.onRetry,
                        child: Text(context.l10n.batchRetryAction),
                      ),
                    ),
                  ],
                ] else ...<Widget>[
                  if (item.criteria.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      context.l10n.reviewMarkingPoints,
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    for (final ReviewCriterion criterion in item.criteria)
                      _CriterionRow(criterion: criterion),
                  ],
                  if (item.feedback != null &&
                      item.feedback!.trim().isNotEmpty &&
                      (item.status == ReviewStatus.partial ||
                          item.status == ReviewStatus.wrong)) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: context.semantics.warningContainer,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: context.semantics.warning,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              item.feedback!,
                              style: context.text.bodySmall?.copyWith(
                                color: context.scheme.onSurface,
                                height: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (item.modelAnswer != null ||
                      item.resultExplanation != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    _Expandable(
                      label: item.markedByAi || item.criteria.isNotEmpty
                          ? context.l10n.modelAnswer
                          : context.l10n.explanation,
                      expanded: _expanded,
                      onToggle: () => setState(() => _expanded = !_expanded),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: context.semantics.successContainer,
                          borderRadius: BorderRadius.circular(AppRadii.card),
                        ),
                        child: FigureContentText(
                          item.modelAnswer ?? item.resultExplanation!,
                          style: context.text.bodyMedium?.copyWith(height: 1.7),
                        ),
                      ),
                    ),
                  ],
                ],
                if (item.canReport &&
                    widget.onReport != null &&
                    !pending &&
                    !failed)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: widget.onReport,
                      icon: const Icon(Icons.flag_outlined, size: 16),
                      label: Text(context.l10n.exerciseReportGrade),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  _howLine(context, item),
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!failed) return body;
    return CustomPaint(painter: const _DashedBorderPainter(), child: body);
  }

  static String _howLine(BuildContext context, ReviewItem item) {
    return switch (item.status) {
      ReviewStatus.pending => '',
      ReviewStatus.failed => '',
      ReviewStatus.blank => context.l10n.batchHowMarkedBlank,
      _ =>
        item.markedByAi
            ? context.l10n.batchHowMarkedAi
            : context.l10n.batchHowMarkedAuto,
    };
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option});

  final ReviewOption option;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final Color border = option.correct
        ? colors.success
        : option.chosen
        ? context.scheme.error
        : context.scheme.outlineVariant;
    final Color background = option.correct
        ? colors.successContainer
        : option.chosen
        ? context.scheme.errorContainer
        : Colors.transparent;
    final Color ink = option.correct
        ? colors.success
        : option.chosen
        ? context.scheme.error
        : context.scheme.onSurface;
    final String? tag = option.correct && option.chosen
        ? context.l10n.reviewOptionYourCorrect
        : option.correct
        ? context.l10n.answerKey
        : option.chosen
        ? context.l10n.yourAnswer
        : null;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xxs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: FigureContentText(
              option.text,
              style: context.text.bodyMedium?.copyWith(
                color: ink,
                fontWeight: option.correct || option.chosen
                    ? FontWeight.w600
                    : null,
              ),
            ),
          ),
          if (tag != null)
            Text(
              tag,
              style: context.text.labelSmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _AnswerBox extends StatelessWidget {
  const _AnswerBox({
    required this.text,
    required this.background,
    this.label,
    this.muted = false,
  });

  final String text;
  final String? label;
  final Color background;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label ?? context.l10n.yourAnswer,
            style: context.text.labelSmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          ContentText(
            text,
            style: context.text.bodyMedium?.copyWith(
              color: muted ? context.scheme.onSurfaceVariant : null,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({required this.criterion});

  final ReviewCriterion criterion;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final bool full =
        criterion.maximum <= 0 || criterion.awarded >= criterion.maximum - 1e-9;
    final bool none = criterion.awarded <= 0;
    final (Color color, IconData icon) = full
        ? (colors.success, Icons.check_rounded)
        : none
        ? (context.scheme.error, Icons.close_rounded)
        : (colors.warning, Icons.circle_outlined);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 18,
            height: 18,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 12, color: Colors.white),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              criterion.text,
              style: context.text.bodySmall?.copyWith(height: 1.6),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '${context.fmt.marks(criterion.awarded)} / ${context.fmt.marks(criterion.maximum)}',
            style: context.text.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Expandable extends StatelessWidget {
  const _Expandable({
    required this.label,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String label;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Row(
              children: <Widget>[
                AnimatedRotation(
                  turns: !expanded
                      ? 0
                      : Directionality.of(context) == TextDirection.rtl
                      ? 0.25
                      : -0.25,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: context.scheme.primary,
                  ),
                ),
                Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded) child,
      ],
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

/// Draws the failed card's dashed outline, the only dashed border in the app.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final RRect rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      const Radius.circular(AppRadii.card),
    );
    final Path path = Path()..addRRect(rect);
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double end = (distance + 6).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}

class _StatusStyle {
  const _StatusStyle({
    required this.label,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData icon;
}

_StatusStyle _statusStyle(BuildContext context, ReviewStatus status) {
  final SemanticColors colors = context.semantics;
  return switch (status) {
    ReviewStatus.correct => _StatusStyle(
      label: context.l10n.reviewChipCorrect,
      color: colors.success,
      background: colors.successContainer,
      icon: Icons.check_rounded,
    ),
    ReviewStatus.partial => _StatusStyle(
      label: context.l10n.reviewChipPartial,
      color: colors.warning,
      background: colors.warningContainer,
      icon: Icons.circle_outlined,
    ),
    ReviewStatus.wrong => _StatusStyle(
      label: context.l10n.reviewChipWrong,
      color: context.scheme.error,
      background: context.scheme.errorContainer,
      icon: Icons.close_rounded,
    ),
    ReviewStatus.blank => _StatusStyle(
      label: context.l10n.reviewStatusBlank,
      color: context.scheme.onSurfaceVariant,
      background: context.scheme.surfaceContainerHighest,
      icon: Icons.remove_rounded,
    ),
    ReviewStatus.pending => _StatusStyle(
      label: context.l10n.reviewChipPending,
      color: colors.info,
      background: colors.infoContainer,
      icon: Icons.schedule_rounded,
    ),
    ReviewStatus.failed => _StatusStyle(
      label: context.l10n.reviewChipFailed,
      color: context.scheme.onSurfaceVariant,
      background: context.scheme.surfaceContainerHighest,
      icon: Icons.report_gmailerrorred_rounded,
    ),
  };
}
