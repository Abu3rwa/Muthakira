/// Read-only preview of a platform-library card. Managed content is authored in
/// the dashboard, so the student can inspect every face but never edit it.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import '../domain/study_taxonomy.dart';
import 'blocks/study_block_view.dart';
import 'blocks/study_stored_figure.dart';

Future<void> showCardPreview(
  BuildContext context, {
  required CardWithState item,
  String? lessonTitle,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (BuildContext context) =>
      CardPreviewSheet(item: item, lessonTitle: lessonTitle),
);

class CardPreviewSheet extends StatelessWidget {
  const CardPreviewSheet({super.key, required this.item, this.lessonTitle});

  final CardWithState item;
  final String? lessonTitle;

  @override
  Widget build(BuildContext context) {
    final Flashcard card = item.card;
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final List<StudyBlock> hintBlocks = card.displayHintBlocks;
    return StudySubjectScope(
      subjectId: card.subjectId,
      child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutterOf(context),
          AppSpacing.xs,
          AppSpacing.gutterOf(context),
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.lock_outline_rounded, size: 18),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    context.l10n.cardPreviewTitle,
                    style: context.text.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.cardManagedNotice,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            if (lessonTitle != null &&
                lessonTitle!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              ContentText(
                lessonTitle!.trim(),
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _Face(
              title: context.l10n.cardFaceFront,
              blocks: card.displayFrontBlocks,
            ),
            if (hintBlocks.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _Face(title: context.l10n.cardFaceHint, blocks: hintBlocks),
            ],
            const SizedBox(height: AppSpacing.md),
            _Face(
              title: context.l10n.cardFaceBack,
              blocks: card.displayBackBlocks,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                _Tag(
                  label: taxonomyLabel(
                    studyFormats,
                    card.studyFormat,
                    arabic: arabic,
                  ),
                ),
                if (card.assessmentAction != null)
                  _Tag(
                    label: taxonomyLabel(
                      assessmentActions,
                      card.assessmentAction!,
                      arabic: arabic,
                    ),
                  ),
                for (final String kind in card.knowledgeKinds)
                  _Tag(
                    label: taxonomyLabel(knowledgeKinds, kind, arabic: arabic),
                  ),
                for (final String tag in card.tags) _Tag(label: tag),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(context.l10n.close),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.title, required this.blocks});

  final String title;
  final List<StudyBlock> blocks;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          title,
          style: context.text.labelMedium?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        StudyBlockList(blocks, compact: true),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: ContentText(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.labelSmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
