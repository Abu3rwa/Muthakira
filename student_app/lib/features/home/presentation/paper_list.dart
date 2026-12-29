/// The editorial paper list: a light year numeral, hairline rules, and an
/// honest free/cost label on the end side. Loading, error and empty states are
/// kept from the old feed.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/states.dart';
import '../../exams/domain/exam_models.dart';
import 'manuscript_style.dart';

class PaperList extends StatelessWidget {
  const PaperList({
    super.key,
    required this.loading,
    required this.failure,
    required this.papers,
    required this.onRetry,
    required this.onOpen,
    required this.onSeeAll,
  });

  final bool loading;
  final AppFailure? failure;
  final List<ExamSummary> papers;
  final VoidCallback onRetry;
  final ValueChanged<ExamSummary> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final List<ExamSummary> items = papers.take(4).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ManuscriptSectionHeader(
          title: context.l10n.newPapers,
          actionLabel: context.l10n.seeAll,
          onAction: onSeeAll,
        ),
        if (loading)
          const _PaperSkeleton()
        else if (failure != null)
          ErrorView(failure: failure!, onRetry: onRetry, compact: true)
        else if (items.isEmpty)
          EmptyView(
            title: context.l10n.noExams,
            message: context.l10n.noExamsHint,
            icon: Icons.menu_book_outlined,
          )
        else
          Column(
            children: <Widget>[
              const _Rule(),
              for (final ExamSummary exam in items) ...<Widget>[
                _PaperRow(exam: exam, onTap: () => onOpen(exam)),
                const _Rule(),
              ],
            ],
          ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      child: ColoredBox(color: ManuscriptColors.of(context).homeRule),
    );
  }
}

class _PaperRow extends StatelessWidget {
  const _PaperRow({required this.exam, required this.onTap});

  final ExamSummary exam;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    final SemanticColors semantic = context.semantics;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 52,
                child: Text(
                  context.fmt.integer(exam.examYear),
                  maxLines: 1,
                  style: context.text.titleMedium?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w300,
                    color: colors.inkFaint,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ContentText(
                      exam.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      localizedCount(
                        context,
                        context.l10n.homePaperMeta(
                          exam.session,
                          exam.questionCount,
                        ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelSmall?.copyWith(
                        fontSize: 11,
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (exam.isFree)
                Text(
                  context.l10n.free,
                  style: context.text.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: semantic.success,
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.monetization_on_outlined,
                      size: 14,
                      color: colors.gold,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      context.fmt.integer(exam.unlockCost ?? 0),
                      style: context.text.labelMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.goldInk,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaperSkeleton extends StatelessWidget {
  const _PaperSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int index = 0; index < 3; index += 1)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: <Widget>[
                SkeletonBox(width: 44, height: 22),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SkeletonBox(height: 14),
                      SizedBox(height: 6),
                      SkeletonBox(width: 120, height: 10),
                    ],
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                SkeletonBox(width: 48, height: 14),
              ],
            ),
          ),
      ],
    );
  }
}
