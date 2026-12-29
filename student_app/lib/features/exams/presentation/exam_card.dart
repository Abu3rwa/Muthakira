/// One exam row, used by home and the catalogue.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/manuscript.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/labels.dart';
import '../../../shared/widgets/content_text.dart';
import '../../subjects/presentation/study_ui.dart';
import '../domain/exam_models.dart';

class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    required this.onTap,
    this.trailing,
  });

  final ExamSummary exam;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final SemanticColors colors = context.semantics;
    final String facts = <String>[
      context.l10n.questionCount(exam.leafQuestionCount),
      context.l10n.totalMarks(context.fmt.marks(exam.totalMarks)),
      if (exam.durationMinutes > 0)
        context.l10n.durationMinutes(exam.durationMinutes),
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: ContentText(
                      exam.subject,
                      style: theme.textTheme.titleLarge,
                      maxLines: 2,
                    ),
                  ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              ContentText(
                '${exam.session} ${exam.examYear}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              ContentText(
                classLabel(context, exam.classLevel) ?? exam.classLevel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                facts,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const Divider(),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: <Widget>[
                  _CostLabel(exam: exam, colors: colors),
                  const Spacer(),
                  Text(
                    context.l10n.viewPaper,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: scheme.primary,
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

class _CostLabel extends StatelessWidget {
  const _CostLabel({required this.exam, required this.colors});

  final ExamSummary exam;
  final SemanticColors colors;

  @override
  Widget build(BuildContext context) {
    final String label = exam.isFree
        ? context.l10n.free
        : context.l10n.creditsCount(exam.unlockCost ?? 0);
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: exam.isFree ? colors.success : colors.credit,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// An exam as an archive record: a subject-coloured tab, the session line and
/// the three facts a student decides on. Never claims an unlock the list API
/// does not report.
class ExamArchiveCard extends StatelessWidget {
  const ExamArchiveCard({super.key, required this.exam, required this.onTap});

  final ExamSummary exam;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final String klass =
        classLabel(context, exam.classLevel) ?? exam.classLevel;
    final String duration = exam.durationMinutes > 0
        ? archiveDurationLabel(context, exam.durationMinutes)
        : '';
    final String status = exam.isFree
        ? context.l10n.free
        : exam.unlockCost == null
        ? ''
        : context.l10n.creditsCount(exam.unlockCost!);
    final List<String> parts = <String>[
      exam.subject,
      exam.session,
      klass,
      context.l10n.questionCount(exam.leafQuestionCount),
      context.l10n.totalMarks(context.fmt.marks(exam.totalMarks)),
      if (duration.isNotEmpty) duration,
      if (status.isNotEmpty) status,
    ];
    return Semantics(
      button: true,
      label: parts.join('، '),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: theme.paperRaised,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: theme.rule),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: ColoredBox(
                  color: bookFamilyForName(
                    exam.subject,
                  ).archiveTab(Theme.of(context).brightness),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(15, 9, 12, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            exam.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.itemTitle,
                          ),
                        ),
                        if (status.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 8),
                          _ArchiveStatus(exam: exam),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text('${exam.session} · $klass', style: theme.meta),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 10,
                      runSpacing: 3,
                      children: <Widget>[
                        _Fact(
                          icon: Icons.format_list_numbered_rounded,
                          label: context.l10n.questionCount(
                            exam.leafQuestionCount,
                          ),
                        ),
                        _Fact(
                          icon: Icons.military_tech_outlined,
                          label: context.l10n.totalMarks(
                            context.fmt.marks(exam.totalMarks),
                          ),
                        ),
                        if (duration.isNotEmpty)
                          _Fact(
                            icon: Icons.schedule_rounded,
                            label: duration,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveStatus extends StatelessWidget {
  const _ArchiveStatus({required this.exam});

  final ExamSummary exam;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    if (exam.isFree) {
      return Text(
        context.l10n.free,
        style: theme.label.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: theme.success,
        ),
      );
    }
    final int? cost = exam.unlockCost;
    if (cost == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          Icons.monetization_on_outlined,
          size: 14,
          color: theme.gold,
        ),
        const SizedBox(width: 2),
        Text(
          context.l10n.creditsCount(cost),
          style: theme.label.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: theme.goldInk,
          ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 13, color: theme.inkMuted),
        const SizedBox(width: 4),
        Text(label, style: theme.meta),
      ],
    );
  }
}
