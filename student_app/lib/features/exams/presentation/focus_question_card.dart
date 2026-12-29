import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../domain/exam_models.dart';

class FocusQuestionCard extends StatelessWidget {
  const FocusQuestionCard({
    super.key,
    required this.question,
    required this.number,
    required this.children,
    this.fullWidthBody = false,
  });

  final Question question;
  final int number;
  final List<Widget> children;
  final bool fullWidthBody;

  @override
  Widget build(BuildContext context) {
    final String? type = switch (question.type) {
      'mcq' => context.l10n.exerciseTypeMcq,
      'true_false' => context.l10n.exerciseTypeTrueFalse,
      'fill_blank' => context.l10n.exerciseTypeFillBlank,
      'short_answer' => context.l10n.exerciseTypeShort,
      'essay' => context.l10n.exerciseTypeEssay,
      _ => null,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: fullWidthBody ? 0 : AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: fullWidthBody ? AppSpacing.md : 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: context.scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.input),
                    ),
                    child: Text(
                      context.fmt.integer(number),
                      textAlign: TextAlign.center,
                      style: context.text.labelLarge?.copyWith(
                        color: context.scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (type != null)
                          Text(type, style: context.text.labelLarge),
                        if (type == null || question.path.contains('.'))
                          ContentText(
                            question.path,
                            style: context.text.labelSmall?.copyWith(
                              color: context.scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      context.l10n.marksWorthOf(question.marks, context.fmt),
                      textAlign: TextAlign.end,
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}
