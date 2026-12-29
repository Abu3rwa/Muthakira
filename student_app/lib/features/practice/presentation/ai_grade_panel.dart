/// Explicit, opt-in AI marking for one submitted open-ended answer.
///
/// Marks and the fee always come from the server. The panel never guesses a
/// price and never marks anything automatically. It stays mounted for every
/// ai_rubric state (pending, in flight, marked) so paid feedback never
/// disappears when the status flips to marked.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/audio/sound_controller.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/bidi.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../exams/domain/exam_models.dart';
import '../domain/practice_models.dart';

class AiGradePanel extends StatefulWidget {
  const AiGradePanel({
    super.key,
    required this.attemptId,
    required this.record,
    required this.totalMarks,
    this.offer = AiMarkingOffer.unknown,
    this.criteria = const [],
    this.onUpdated,
    this.onGrade,
    this.confirm = true,
    this.autoCheck = false,
    this.showMarks = true,
    this.allowManualCheck = true,
    this.actionLabel,
  });

  final String attemptId;
  final AnswerRecord record;
  final double totalMarks;

  /// Server price and switch state for AI marking, read from the attempt
  /// payload so the student never consents to an unknown charge.
  final AiMarkingOffer offer;

  /// The rubric of the question, when the paper is unlocked. Empty for a
  /// locked paper, where criteria stay hidden.
  final List<AnswerCriterion> criteria;
  final ValueChanged<AnswerRecord>? onUpdated;

  /// Where the paid check runs. Practice is the default; another feature can
  /// point the same panel at its own server endpoint.
  final Future<AiGradeOutcome> Function()? onGrade;

  /// Practice asks for one explicit confirmation. A session that already
  /// agreed to checking (the lesson toggle) skips that second gate.
  final bool confirm;

  /// Runs the check as soon as the answer lands, without a second tap.
  final bool autoCheck;

  /// Hide the marks line when the surrounding feedback panel already shows
  /// the score.
  final bool showMarks;

  /// When false, a pending answer offers no paid action; the session-level
  /// switch is the only way to turn checking on.
  final bool allowManualCheck;

  /// Button wording for the paid check, when the default does not fit.
  final String? actionLabel;

  @override
  State<AiGradePanel> createState() => _AiGradePanelState();
}

class _AiGradePanelState extends State<AiGradePanel> {
  bool _busy = false;
  AppFailure? _failure;
  AiGradeOutcome? _outcome;
  bool _autoStarted = false;

  @override
  void initState() {
    super.initState();
    _scheduleAutoCheck();
  }

  /// One automatic check per mounted answer. The post-frame wait lets the
  /// first layout (and the wallet state) settle before the paid call starts.
  void _scheduleAutoCheck() {
    if (!widget.autoCheck) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _autoStarted || !_eligible) return;
      _autoStarted = true;
      _request(skipConfirm: true);
    });
  }

  bool get _eligible =>
      widget.record.markingStatus == MarkingStatus.pendingAi &&
      !widget.record.aiInflight &&
      !_busy &&
      _outcome == null;

  /// The breakdown of the verdict, taken from the freshest source available:
  /// the answer of this request, otherwise the stored result of the answer.
  List<AiCriterionScore> get _scores {
    final List<AiCriterionScore> fresh = _outcome?.criterionScores ?? const <AiCriterionScore>[];
    if (fresh.isNotEmpty) return fresh;
    return widget.record.criterionScores;
  }

  /// True while the server still owes this answer an automatic mark.
  bool get _autoRunning =>
      widget.record.aiInflight ||
      (widget.record.aiAuto?.isQueued == true &&
          widget.record.markingStatus == MarkingStatus.pendingAi);

  @override
  void didUpdateWidget(covariant AiGradePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool reopened =
        oldWidget.record.markingStatus == MarkingStatus.marked &&
        widget.record.markingStatus == MarkingStatus.pendingAi;
    if (oldWidget.record.id != widget.record.id || reopened) {
      _failure = null;
      _outcome = null;
      _autoStarted = false;
    } else if (oldWidget.record != widget.record) {
      _failure = null;
      // Once the parent holds the server truth, render from the record so the
      // feedback survives rebuilds instead of living only in panel state.
      if (widget.record.aiMarked) {
        _outcome = null;
      }
    }
    if (!oldWidget.autoCheck && widget.autoCheck) _scheduleAutoCheck();
  }

  Future<void> _request({bool skipConfirm = false}) async {
    if (!skipConfirm && widget.confirm) {
      final bool confirmed =
          await showDialog<bool>(
            context: context,
            builder: (BuildContext dialogContext) => AlertDialog(
              title: Text(dialogContext.l10n.aiGradeConfirmTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(dialogContext.l10n.aiGradeBody),
                  if (widget.offer.credits != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      dialogContext.l10n.aiQuoteCredits(
                        dialogContext.fmt.integer(widget.offer.credits!),
                      ),
                      style: dialogContext.text.titleSmall,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    dialogContext.l10n.aiGradeCostNote,
                    style: dialogContext.text.bodySmall?.copyWith(
                      color: dialogContext.scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    dialogContext.l10n.aiGradeUnofficial,
                    style: dialogContext.text.labelMedium?.copyWith(
                      color: dialogContext.semantics.warning,
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(dialogContext.l10n.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(dialogContext.l10n.aiGradeTitle),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _busy = true;
      _failure = null;
    });
    final SoundController sound = context.sound;
    try {
      final AiGradeOutcome outcome = await (widget.onGrade?.call() ??
          context.services.practiceRepository.aiGrade(
            widget.attemptId,
            widget.record.id,
          ));
      if (!mounted) return;
      sound.playAnswer(outcome.correct);
      setState(() => _outcome = outcome);
      widget.onUpdated?.call(_apply(outcome));
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      // The server may have charged (or released) even when the response was
      // lost, so the balance is re-read after every attempt, never assumed.
      if (mounted) await context.refreshWalletAfterAi();
      if (mounted) setState(() => _busy = false);
    }
  }

  AnswerRecord _apply(AiGradeOutcome outcome) => AnswerRecord(
    id: widget.record.id,
    questionId: widget.record.questionId,
    markingStatus: MarkingStatus.marked,
    correct: outcome.correct,
    awardedMarks: outcome.awardedMarks,
    attemptsCount: widget.record.attemptsCount,
    answeredAt: widget.record.answeredAt,
    answer: widget.record.answer,
    markingMethod: 'ai_rubric',
    aiFeedback: outcome.feedback,
    missingPoints: outcome.missingPoints,
  );

  @override
  Widget build(BuildContext context) {
    if (_busy) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Note(
            icon: Icons.hourglass_top_rounded,
            color: context.semantics.info,
            title: context.l10n.aiGradeInProgress,
            body: context.l10n.aiGradeInProgressHint,
          ),
          const SizedBox(height: AppSpacing.xs),
          const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
            child: LinearProgressIndicator(minHeight: 4),
          ),
        ],
      );
    }
    if (_outcome != null) {
      return _Note(
        icon: Icons.auto_awesome_outlined,
        color: context.semantics.info,
        title: context.l10n.aiGradeUnofficial,
        body: _outcome!.feedback ?? '',
        extra: _outcome!.creditsCharged > 0
            ? context.l10n.aiGradeCharged(_outcome!.creditsCharged)
            : (_outcome!.replayed ? context.l10n.aiGradeRecovered : null),
        marks: widget.showMarks ? _marksLine(_outcome!.awardedMarks) : null,
        missingPoints: _outcome!.missingPoints,
        criterionScores: _scores,
        criteria: widget.criteria,
      );
    }
    final String? stored = widget.record.aiFeedback;
    if (widget.record.aiMarked && stored != null && stored.trim().isNotEmpty) {
      return _Note(
        icon: Icons.auto_awesome_outlined,
        color: context.semantics.info,
        title: context.l10n.aiGradeUnofficial,
        body: stored,
        marks: widget.showMarks ? _marksLine(widget.record.awardedMarks) : null,
        missingPoints: widget.record.missingPoints,
        criterionScores: _scores,
        criteria: widget.criteria,
      );
    }
    if (_autoRunning) {
      return _Note(
        icon: Icons.hourglass_top_rounded,
        color: context.semantics.info,
        title: context.l10n.aiGradeInProgress,
        body: context.l10n.aiGradeInProgressHint,
      );
    }
    if (!_eligible || !widget.allowManualCheck) return const SizedBox.shrink();
    final String? blocked = _blockedReason();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.record.aiAuto?.isFailed == true) ...<Widget>[
          _Note(
            icon: Icons.error_outline_rounded,
            color: context.semantics.warning,
            title: context.l10n.aiAutoFailedTitle,
            body: _autoFailureReason(),
            extra: context.l10n.aiAutoFailedBody,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        SecondaryButton(
          label: widget.actionLabel ?? context.l10n.aiGradeTitle,
          icon: Icons.auto_awesome_outlined,
          isLoading: _busy,
          onPressed: _busy || blocked != null ? null : _request,
        ),
        const SizedBox(height: AppSpacing.xxs),
        if (blocked != null)
          Text(
            blocked,
            style: context.text.bodySmall?.copyWith(
              color: context.semantics.warning,
            ),
          )
        else ...<Widget>[
          if (widget.offer.credits != null)
            Text(
              context.l10n.aiQuoteCredits(
                context.fmt.integer(widget.offer.credits!),
              ),
              style: context.text.labelMedium,
            ),
          Text(
            context.l10n.aiGradeCostNote,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
        if (_failure != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _failureMessage(_failure!),
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.error,
            ),
          ),
          if (_failure!.code == ErrorCodes.insufficientCredits)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => context.push<void>(Routes.packages),
                child: Text(context.l10n.addCredit),
              ),
            ),
        ],
      ],
    );
  }

  /// Why the paid action is not available, or null when it is.
  String? _blockedReason() {
    if (!widget.offer.enabled) {
      return widget.offer.reason == 'AI_PRICE_NOT_CONFIGURED'
          ? context.l10n.aiPriceNotConfigured
          : context.l10n.aiDisabledNotice;
    }
    if (context.services.connectivity.isOffline) {
      return context.l10n.aiOfflineNotice;
    }
    return null;
  }

  /// Why the automatic mark did not run, in the student's own terms.
  String _autoFailureReason() {
    final String code = widget.record.aiAuto?.errorCode ?? '';
    if (code == ErrorCodes.insufficientCredits) {
      return context.l10n.errorInsufficientCredits;
    }
    if (code == ErrorCodes.consentRequired) {
      return context.l10n.aiAutoConsentRequired;
    }
    if (code == ErrorCodes.consentRenewalRequired) {
      return context.l10n.aiAutoConsentRenewal;
    }
    if (code == 'AI_DISABLED') return context.l10n.aiDisabledNotice;
    if (code == 'AI_PRICE_NOT_CONFIGURED') {
      return context.l10n.aiPriceNotConfigured;
    }
    return context.l10n.aiGradeFailed;
  }

  String? _marksLine(double? awarded) {
    if (awarded == null) return null;
    if (awarded >= widget.totalMarks) {
      return context.l10n.marksAwarded(context.fmt.marks(awarded));
    }
    return context.l10n.partlyCorrect(
      context.fmt.marks(awarded),
      context.fmt.marks(widget.totalMarks),
    );
  }

  String _failureMessage(AppFailure failure) {
    if (failure.isTimeout) return context.l10n.aiGradeTimeoutHint;
    return switch (failure.code) {
      ErrorCodes.insufficientCredits => context.l10n.errorInsufficientCredits,
      ErrorCodes.aiInFlight => context.l10n.errorAiInFlight,
      ErrorCodes.aiDisabled ||
      ErrorCodes.aiNotConfigured ||
      ErrorCodes.aiBudgetExceeded ||
      ErrorCodes.aiInvalidOutput ||
      ErrorCodes.aiUpstreamError ||
      ErrorCodes.aiTimeout => failureMessage(context.l10n, failure),
      _ => context.l10n.aiGradeFailed,
    };
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    this.extra,
    this.marks,
    this.missingPoints = const <String>[],
    this.criterionScores = const <AiCriterionScore>[],
    this.criteria = const <AnswerCriterion>[],
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final String? extra;
  final String? marks;
  final List<String> missingPoints;

  /// The rubric lines the AI scored, with the marks each one earned.
  final List<AiCriterionScore> criterionScores;

  /// The question rubric, used to name each criterion. Empty when the paper
  /// is still locked.
  final List<AnswerCriterion> criteria;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.semantics.infoContainer,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(icon, size: 20, color: color),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: context.text.titleSmall?.copyWith(
                    color: color,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (body.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            ContentText(
              isolateLatinRuns(body.trim()),
              style: context.text.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
          if (marks != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              marks!,
              style: context.text.labelMedium?.copyWith(color: color),
            ),
          ],
          if (missingPoints.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.aiGradeMissingPoints,
              style: context.text.labelLarge,
            ),
            for (final String point in missingPoints)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: ContentText('• $point', style: context.text.bodySmall),
              ),
          ],
          if (criterionScores.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l10n.aiCriterionBreakdown,
              style: context.text.labelLarge,
            ),
            for (int index = 0; index < criterionScores.length; index += 1)
              _CriterionRow(
                index: index,
                score: criterionScores[index],
                criterion: _criterionNamed(criteria, criterionScores[index].criterionId),
              ),
          ],
          if (extra != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              extra!,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One rubric line of the AI verdict: what it was worth and what earned it.
class _CriterionRow extends StatelessWidget {
  const _CriterionRow({
    required this.index,
    required this.score,
    this.criterion,
  });

  final int index;
  final AiCriterionScore score;

  /// The rubric line this score belongs to, when the paper is unlocked.
  final AnswerCriterion? criterion;

  @override
  Widget build(BuildContext context) {
    final String label =
        criterion?.text ?? context.l10n.aiCriterionLabel('${index + 1}');
    final double? maximum = criterion?.marks ?? score.maximumMarks;
    final String marks = maximum == null
        ? context.fmt.marks(score.awardedMarks)
        : context.l10n.aiCriterionMarks(
            context.fmt.marks(score.awardedMarks),
            context.fmt.marks(maximum),
          );
    final String? evidence = score.evidence;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: ContentText('• $label', style: context.text.bodySmall),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(marks, style: context.text.labelSmall),
            ],
          ),
          if (evidence != null && evidence.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ContentText(
                evidence,
                style: context.text.bodySmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The rubric line with this id, or null when the paper is locked.
AnswerCriterion? _criterionNamed(List<AnswerCriterion> criteria, String id) {
  for (final AnswerCriterion criterion in criteria) {
    if (criterion.id == id) return criterion;
  }
  return null;
}
