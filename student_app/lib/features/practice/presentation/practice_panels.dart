/// Shared practice surfaces: question context, answer status and feedback.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/bidi.dart';
import '../../../shared/widgets/celebration.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/motion.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../exams/domain/exam_models.dart';
import '../../subjects/domain/study_figure.dart';
import '../../subjects/presentation/blocks/study_stored_figure.dart';
import '../domain/practice_models.dart';

TextStyle _reading(String text) => AppTheme.reading(
  scale: text.length > 600 ? AppType.readingSizeLong / AppType.readingSize : 1,
);

String _stimulusFigureKey(Stimulus stimulus) {
  final String key = stimulus.figureKey?.trim() ?? '';
  if (key.isNotEmpty) return key;
  final String text = stimulus.text.trim();
  return figureTokenPattern.firstMatch(text)?.group(1)?.trim() ?? text;
}

class FigureStimulusChip extends StatelessWidget {
  const FigureStimulusChip({super.key, required this.stimulus});

  final Stimulus stimulus;

  @override
  Widget build(BuildContext context) {
    if (stimulus.kind != 'figure') return const SizedBox.shrink();
    final String key = _stimulusFigureKey(stimulus);
    final StudyFigure? figure = FigureOverrideScope.maybeOf(context)?[key];
    final bool isMap = RegExp(r'خريط|map', caseSensitive: false).hasMatch(
      <String?>[
        stimulus.title,
        figure?.title,
        figure?.altText,
        key,
      ].whereType<String>().join(' '),
    );
    final Widget chip = ActionChip(
      avatar: Icon(isMap ? Icons.map_outlined : Icons.image_outlined, size: 18),
      label: Text(isMap ? context.l10n.figureViewMap : context.l10n.figureView),
      onPressed: figure == null ? null : () => openStudyFigure(context, figure),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        children: <Widget>[
          if (figure == null)
            Tooltip(message: context.l10n.figureMissing, child: chip)
          else
            chip,
        ],
      ),
    );
  }
}

/// Section headings and the shared passage, preserved as written.
class QuestionContext extends StatelessWidget {
  const QuestionContext({super.key, required this.sections, this.stimulus});

  final List<Question> sections;
  final Stimulus? stimulus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final Question section in sections)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: FigureContentText(
              section.text,
              style: context.text.titleSmall,
            ),
          ),
        if (stimulus?.kind == 'figure')
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: StoredFigureView(
                figureKey: _stimulusFigureKey(stimulus!),
                title: (stimulus!.title?.trim().isNotEmpty ?? false)
                    ? stimulus!.title
                    : null,
              ),
            ),
          )
        else if (stimulus != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Container(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: context.scheme.outline, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (stimulus!.title != null) ...<Widget>[
                    ContentText(
                      stimulus!.title!,
                      style: context.text.labelLarge?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                  ],
                  FigureContentText(
                    stimulus!.text,
                    style: _reading(stimulus!.text),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

enum AnswerState { draft, saveFailed, queued, submitted }

/// One honest line about where the current answer lives.
class AnswerStatusLine extends StatelessWidget {
  const AnswerStatusLine({super.key, required this.state});

  final AnswerState state;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final (IconData icon, String label, Color color) = switch (state) {
      AnswerState.draft => (
        Icons.edit_note_rounded,
        context.l10n.savedOnDevice,
        colors.info,
      ),
      AnswerState.saveFailed => (
        Icons.error_outline_rounded,
        context.l10n.draftSaveFailed,
        colors.warning,
      ),
      AnswerState.queued => (
        Icons.cloud_off_rounded,
        context.l10n.waitingToSend,
        colors.warning,
      ),
      AnswerState.submitted => (
        Icons.check_circle_outline_rounded,
        context.l10n.answerSubmitted,
        colors.success,
      ),
    };
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: context.text.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Resolves a revealed key into the words a student can learn from: option
/// letters become their full text, blanks become per-blank answers and grids
/// become row.column lines.
String answerKeyLabel(
  BuildContext context,
  Question question,
  Object? rawKey,
  List<String> letters,
) {
  int indexOf(Object? value) => optionIndexForLetter(value?.toString() ?? '');

  String optionTextOf(Object? value) {
    final String token = value?.toString().trim() ?? '';
    final int index = indexOf(token);
    return index >= 0 && index < question.options.length
        ? question.options[index]
        : token;
  }

  /// Letter and text together: "ج. الدافع إلى العبادة". The letter comes from
  /// the alphabet this screen shows, so a legacy Latin key never leaks through.
  String optionLabelOf(Object? value) {
    final int index = indexOf(value);
    if (index < 0 || index >= question.options.length) {
      return value?.toString().trim() ?? '';
    }
    final String letter = index < letters.length
        ? letters[index]
        : '${index + 1}';
    return '$letter. ${question.options[index]}';
  }

  String joined(Object? value) => value is List
      ? value
            .map(optionTextOf)
            .where((String item) => item.isNotEmpty)
            .join(' · ')
      : optionTextOf(value);

  if (question.type == 'true_false') {
    final bool? flag = rawKey is bool
        ? rawKey
        : switch (rawKey?.toString().toLowerCase()) {
            'true' => true,
            'false' => false,
            _ => null,
          };
    return flag == null
        ? '${rawKey ?? ''}'
        : (flag ? context.l10n.trueLabel : context.l10n.falseLabel);
  }
  if (question.type == 'mcq' || question.type == 'matching_item') {
    return optionLabelOf(rawKey);
  }
  if (question.type == 'ordering') return joined(rawKey);
  if (question.type == 'multi_select') {
    final Iterable<String> tokens = rawKey is List
        ? rawKey.map((Object? item) => item.toString())
        : '${rawKey ?? ''}'.split('||');
    return tokens
        .map(optionLabelOf)
        .where((String item) => item.isNotEmpty)
        .join(' · ');
  }
  if (question.type == 'fill_blank' || question.type == 'language_analysis') {
    if (rawKey is List) {
      return rawKey
          .asMap()
          .entries
          .map((MapEntry<int, Object?> entry) {
            final Object? blank = entry.value;
            final String text = blank is List
                ? blank
                      .map((Object? item) => item.toString())
                      .where((String item) => item.isNotEmpty)
                      .join(' / ')
                : '${blank ?? ''}';
            return '${context.fmt.integer(entry.key + 1)}. $text';
          })
          .join('\n');
    }
    return '${rawKey ?? ''}';
  }
  if (question.type == 'table_fill' && rawKey is Map) {
    return rawKey.entries
        .map(
          (MapEntry<Object?, Object?> entry) =>
              '${entry.key} = ${entry.value is List ? (entry.value as List).join(' / ') : entry.value}',
        )
        .join('\n');
  }
  if ((question.type == 'matrix_input' || question.type == 'truth_table') &&
      rawKey is List) {
    return rawKey
        .map((Object? row) => row is List ? row.join(' | ') : '$row')
        .join('\n');
  }
  return rawKey is bool ? (rawKey ? 'true' : 'false') : '${rawKey ?? ''}';
}

// Isolate prose only: inserting bidi controls inside [[fig:key]] would turn a
// valid reference into an unresolved key or literal token.
String _isolateFigureText(String text) => splitFigureTokens(text)
    .map(
      (FigureTokenPart part) =>
          part.isFigure ? '[[fig:${part.key}]]' : isolateLatinRuns(part.text),
    )
    .join();

class FeedbackPanel extends StatelessWidget {
  const FeedbackPanel({
    super.key,
    required this.feedback,
    required this.totalMarks,
    required this.question,
    required this.letters,
  });

  final AnswerFeedback feedback;
  final double totalMarks;
  final Question question;
  final List<String> letters;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final CreditStatus status = feedback.creditStatus(totalMarks);
    final (
      String label,
      Color color,
      Color background,
      IconData icon,
    ) = switch (status) {
      CreditStatus.pending => (
        feedback.markingStatus == MarkingStatus.pendingAi
            ? context.l10n.pendingAi
            : context.l10n.pendingSelf,
        colors.info,
        colors.infoContainer,
        Icons.schedule_rounded,
      ),
      CreditStatus.full => (
        context.l10n.correct,
        colors.success,
        colors.successContainer,
        Icons.check_circle_outline,
      ),
      CreditStatus.partial => (
        context.l10n.partlyCorrect(
          context.fmt.marks(feedback.awardedMarks ?? 0),
          context.fmt.marks(totalMarks),
        ),
        colors.warning,
        colors.warningContainer,
        Icons.donut_large_rounded,
      ),
      CreditStatus.zero => (
        context.l10n.incorrect,
        context.scheme.error,
        context.scheme.errorContainer,
        Icons.cancel_outlined,
      ),
    };
    final Widget leading = status == CreditStatus.full
        ? CheckBloom(color: color, size: 24)
        : Icon(icon, color: color, size: 20);
    final bool objectiveTag = question.isObjective && !feedback.pending;
    return EntranceFade(
      duration: AppDurations.feedbackRise,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                leading,
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        label,
                        style: context.text.titleSmall?.copyWith(
                          color: color,
                          height: 1.4,
                        ),
                      ),
                      if (objectiveTag) ...<Widget>[
                        const SizedBox(height: AppSpacing.xxs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            context.l10n.objectiveInstantTag,
                            style: context.text.labelSmall?.copyWith(
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (feedback.explanation != null &&
                feedback.explanation!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(context.l10n.explanation, style: context.text.labelLarge),
              const SizedBox(height: 2),
              FigureContentText(
                _isolateFigureText(feedback.explanation!.trim()),
                style: context.text.bodyMedium?.copyWith(height: 1.6),
              ),
            ],
            if (feedback.keyRevealed) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(context.l10n.answerKey, style: context.text.labelLarge),
              const SizedBox(height: 2),
              FigureContentText(
                _isolateFigureText(
                  answerKeyLabel(context, question, feedback.key, letters),
                ),
                style: AppTheme.reading(scale: 0.85),
              ),
            ],
            if (feedback.modelAnswer != null &&
                feedback.modelAnswer!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(context.l10n.modelAnswer, style: context.text.labelLarge),
              const SizedBox(height: 2),
              FigureContentText(
                _isolateFigureText(feedback.modelAnswer!.trim()),
                style: AppTheme.reading(scale: 0.85),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A server-side record without a fresh feedback payload. Pending answers
/// reveal the model answer and resolve via the server self-mark route — for
/// self-mark types, and for open answers when paid AI marking is off.
class MarkedOnlyPanel extends StatefulWidget {
  const MarkedOnlyPanel({
    super.key,
    required this.record,
    required this.totalMarks,
    required this.attemptId,
    required this.onUpdated,
  });

  final AnswerRecord record;
  final double totalMarks;
  final String attemptId;
  final ValueChanged<AnswerRecord> onUpdated;

  @override
  State<MarkedOnlyPanel> createState() => _MarkedOnlyPanelState();
}

class _MarkedOnlyPanelState extends State<MarkedOnlyPanel> {
  bool _busy = false;

  Future<void> _selfMark(double marks) async {
    setState(() => _busy = true);
    try {
      final SelfMarkResult result = await context.services.practiceRepository
          .selfMark(widget.record.id, marks);
      if (!mounted) return;
      widget.onUpdated(
        result.answer.copyWith(
          modelAnswer: result.feedback.modelAnswer ?? widget.record.modelAnswer,
          key: result.feedback.key ?? widget.record.key,
          explanation: result.feedback.explanation ?? widget.record.explanation,
        ),
      );
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final AnswerRecord record = widget.record;

    if (record.markingStatus == MarkingStatus.pendingSelf ||
        record.markingStatus == MarkingStatus.pendingAi) {
      final String? model = record.modelAnswer?.trim();
      final double half = (widget.totalMarks / 2 * 2).roundToDouble() / 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(context.l10n.selfMarkTitle, style: context.text.titleSmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            record.markingStatus == MarkingStatus.pendingAi
                ? context.l10n.selfMarkAiOffHint
                : context.l10n.selfMarkHint,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          if (model != null && model.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(context.l10n.modelAnswer, style: context.text.labelLarge),
            const SizedBox(height: 2),
            FigureContentText(
              _isolateFigureText(model),
              style: AppTheme.reading(scale: 0.85),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: context.l10n.selfMarkGotIt,
            isLoading: _busy,
            onPressed: _busy ? null : () => _selfMark(widget.totalMarks),
          ),
          const SizedBox(height: AppSpacing.xs),
          SecondaryButton(
            label: context.l10n.selfMarkPartial,
            onPressed: _busy ? null : () => _selfMark(half),
          ),
          const SizedBox(height: AppSpacing.xs),
          SecondaryButton(
            label: context.l10n.selfMarkMissed,
            onPressed: _busy ? null : () => _selfMark(0),
          ),
        ],
      );
    }

    final (String label, Color color) = switch (record.creditStatus(
      widget.totalMarks,
    )) {
      CreditStatus.pending => (
        record.markingStatus == MarkingStatus.pendingAi
            ? context.l10n.pendingAi
            : context.l10n.pendingSelf,
        colors.info,
      ),
      CreditStatus.full => (context.l10n.correct, colors.success),
      CreditStatus.partial => (
        context.l10n.partlyCorrect(
          context.fmt.marks(record.awardedMarks ?? 0),
          context.fmt.marks(widget.totalMarks),
        ),
        colors.warning,
      ),
      CreditStatus.zero => (context.l10n.incorrect, context.scheme.error),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: context.text.bodySmall?.copyWith(color: color, height: 1.5),
        ),
        if (record.awardedMarks != null)
          Text(
            context.l10n.marksAwarded(context.fmt.marks(record.awardedMarks!)),
            style: context.text.labelSmall?.copyWith(color: color),
          ),
        if (record.aiMarked &&
            (record.aiFeedback?.trim().isNotEmpty ?? false)) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            isolateLatinRuns(record.aiFeedback!.trim()),
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}
