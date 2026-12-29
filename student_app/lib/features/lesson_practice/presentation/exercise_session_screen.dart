/// One lesson's textbook exercises as a clean, one-question-at-a-time session.
///
/// Objective answers are marked by the server the moment they are submitted.
/// Open answers are saved unmarked and only cost credits when the student asks
/// for an AI check; consent is recorded per session at the price the server
/// quotes.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/audio/sound_controller.dart';
import '../../../core/config/constants.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/celebration.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/motion.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../exams/domain/exam_models.dart';
import '../../practice/domain/answer_models.dart';
import '../../practice/presentation/ai_grade_panel.dart';
import '../../practice/presentation/answer_input.dart';
import '../../practice/presentation/practice_panels.dart';
import '../../subjects/domain/study_entities.dart';
import '../domain/exercise_models.dart';
import 'exercise_session_view_model.dart';

class ExerciseSessionScreen extends StatefulWidget {
  const ExerciseSessionScreen({
    super.key,
    required this.subjectId,
    required this.lessonId,
  });

  final String subjectId;
  final String lessonId;

  @override
  State<ExerciseSessionScreen> createState() => _ExerciseSessionScreenState();
}

class _ExerciseSessionScreenState extends State<ExerciseSessionScreen> {
  late final ExerciseSessionViewModel _vm = ExerciseSessionViewModel(
    repository: context.services.exerciseRepository,
    lessonId: widget.lessonId,
    resolveLessonId: () async {
      if (!mounted) return null;
      final Lesson? lesson = await context.studyLibrary.findLesson(
        widget.lessonId,
      );
      return lesson?.libraryLessonId;
    },
  )..addListener(_rebuild);
  final Map<String, Object?> _drafts = <String, Object?>{};
  final Set<String> _noModelAnswer = <String>{};

  /// Answers submitted while the session switch is on: their paid check runs
  /// once, without a second button or a dialog.
  final Set<String> _autoCheck = <String>{};

  /// Owned by the screen, not the dialog: the dialog's exit animation still
  /// reads it after the route pops, so it must outlive that pop.
  TextEditingController? _reportController;
  String? _lessonTitle;

  @override
  void initState() {
    super.initState();
    _vm.load();
    _loadTitle();
  }

  Future<void> _loadTitle() async {
    try {
      final Lesson? lesson = await context.studyLibrary.findLesson(
        widget.lessonId,
      );
      if (mounted && lesson != null) {
        setState(() => _lessonTitle = lesson.title);
      }
    } on Object {
      // The server response still names the session; the title is cosmetic.
    }
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _reportController?.dispose();
    _vm.removeListener(_rebuild);
    _vm.dispose();
    super.dispose();
  }

  List<String> get _letters =>
      Localizations.localeOf(context).languageCode == 'en'
      ? AppConstants.englishLetters
      : AppConstants.arabicLetters;

  Question _questionOf(LessonExercise exercise) => Question(
    id: exercise.id,
    path: '',
    type: exercise.type,
    text: exercise.text,
    options: exercise.options,
    marks: exercise.marks,
    keyStatus: 'official',
    markingMethod: exercise.markingMethod,
  );

  Future<void> _submit(LessonExercise exercise) async {
    final SoundController sound = context.sound;
    try {
      final ExerciseSubmitResult result = await _vm.submit(
        exercise,
        _drafts[exercise.id],
      );
      sound.playAnswer(result.answer.correct);
      if (mounted) {
        _drafts.remove(exercise.id);
        final bool autoCheck =
            !_vm.batch &&
            !exercise.isObjective &&
            (_vm.attempt?.aiMarkingConsent ?? false) &&
            result.answer.pendingAi;
        if (autoCheck) setState(() => _autoCheck.add(result.answer.id));
      }
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == ErrorCodes.emptyAnswer) {
        context.snack(context.l10n.fieldAnswerRequired);
      } else {
        context.snack(failureMessage(context.l10n, failure));
      }
    }
  }

  Future<void> _setConsent(bool enabled) async {
    try {
      await _vm.setAiMarking(enabled);
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }

  /// One session-level switch, opened from the header. It states its current
  /// position and what each position means before anything is charged.
  Future<void> _openAiSettings() async {
    final bool enabled = _vm.attempt?.aiMarkingConsent ?? false;
    final bool batch = _vm.batch;
    final AiMarkingOffer offer = batch ? _vm.batchOffer : _vm.offer;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final String? price = offer.credits == null
            ? null
            : sheetContext.l10n.aiQuoteCredits(
                sheetContext.fmt.integer(offer.credits!),
              );
        final String subtitle;
        if (!offer.enabled) {
          subtitle = sheetContext.l10n.aiDisabledNotice;
        } else if (enabled) {
          subtitle = <String>[
            batch
                ? sheetContext.l10n.exerciseAiBatchSwitchOn
                : sheetContext.l10n.exerciseAiSwitchOn,
            if (price != null) price,
          ].join('\n');
        } else if (!batch) {
          subtitle = sheetContext.l10n.exerciseAiSwitchSubtitle;
        } else if (offer.credits == null) {
          subtitle = sheetContext.l10n.aiBatchGradeCostNote;
        } else {
          subtitle = sheetContext.l10n.aiBatchMarkingConsentBody(
            offer.credits!,
            sheetContext.fmt.integer(offer.credits!),
          );
        }
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.gutterOf(sheetContext),
              0,
              AppSpacing.gutterOf(sheetContext),
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  sheetContext.l10n.exerciseAiSettings,
                  style: sheetContext.text.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  batch
                      ? sheetContext.l10n.exerciseAiBatchSettingsHint
                      : sheetContext.l10n.exerciseAiSettingsHint,
                  style: sheetContext.text.bodySmall?.copyWith(
                    color: sheetContext.scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: enabled,
                  onChanged: offer.enabled && !_vm.consentBusy
                      ? (bool value) {
                          Navigator.of(sheetContext).pop();
                          _setConsent(value);
                        }
                      : null,
                  title: Text(sheetContext.l10n.exerciseAiSwitchTitle),
                  subtitle: Text(subtitle),
                  isThreeLine: offer.enabled && (batch || price != null),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Reopens a marked exercise. The old mark stays until the new answer is
  /// submitted, so the student can leave the form without losing anything.
  Future<void> _retry(ExerciseAnswer answer) async {
    try {
      final ExerciseRetry result = await _vm.retry(answer.id);
      if (!mounted) return;
      _autoCheck.remove(answer.id);
      if (result.retried) {
        _drafts.remove(answer.exerciseId);
        setState(() {});
      }
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }

  /// Sends a dispute about an automatic mark. The mark itself is untouched;
  /// staff read the report with the answer and the AI's own feedback.
  Future<void> _report(ExerciseAnswer answer) async {
    final TextEditingController controller =
        (_reportController ??= TextEditingController())..clear();
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.exerciseReportGrade),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(dialogContext.l10n.exerciseReportHint),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              autofocus: true,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.cancel),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (BuildContext _, TextEditingValue value, Widget? __) {
              final String text = value.text.trim();
              return FilledButton(
                onPressed: text.length >= 5
                    ? () => Navigator.of(dialogContext).pop(text)
                    : null,
                child: Text(dialogContext.l10n.confirm),
              );
            },
          ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await _vm.report(answer.id, reason);
      if (mounted) context.snack(context.l10n.exerciseReportSent);
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _reveal(ExerciseAnswer answer) async {
    try {
      await _vm.reveal(answer.id);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == ErrorCodes.modelAnswerUnavailable) {
        setState(() => _noModelAnswer.add(answer.id));
        context.snack(context.l10n.exerciseNoModelAnswer);
      } else {
        context.snack(context.l10n.exerciseRevealFailed);
      }
    }
  }

  Future<void> _finish() async {
    final SoundController sound = context.sound;
    try {
      await _vm.finish();
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
      return;
    }
    if (!mounted) return;
    sound.playComplete();
    final ExerciseAttempt? attempt = _vm.attempt;
    if (!_vm.batch || attempt == null) return;
    if (attempt.aiMarkingConsent && _vm.pendingOpenCount > 0) {
      try {
        await _vm.gradeBatch();
      } on AppFailure catch (failure) {
        if (mounted) context.snack(failureMessage(context.l10n, failure));
      }
    }
    if (!mounted) return;
    context.pushReplacement(
      Routes.exerciseResultOf(widget.subjectId, widget.lessonId, attempt.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showFooter =
        _vm.status == ExerciseSessionStatus.ready &&
        !_vm.finished &&
        _vm.exercises.isNotEmpty;
    return AppPage(
      title: _lessonTitle ?? context.l10n.lessonPracticeTitle,
      footer: showFooter ? _Footer(vm: _vm, onFinish: _finish) : null,
      child: switch (_vm.status) {
        ExerciseSessionStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        ExerciseSessionStatus.failed => EmptyView(
          title: context.l10n.errorTitle,
          message: failureMessage(context.l10n, _vm.failure!),
          icon: Icons.error_outline,
          action: PrimaryButton(
            label: context.l10n.retry,
            onPressed: _vm.load,
            expanded: false,
          ),
        ),
        ExerciseSessionStatus.ready =>
          _vm.finished
              ? _Summary(
                  vm: _vm,
                  onBack: () => context.pop(),
                  onRestart: _vm.restart,
                )
              : _body(),
      },
    );
  }

  Widget _body() {
    if (_vm.exercises.isEmpty) {
      return EmptyView(
        title: context.l10n.exerciseEmpty,
        icon: Icons.edit_note_outlined,
        action: PrimaryButton(
          label: context.l10n.exerciseBackToLesson,
          onPressed: () => context.pop(),
          expanded: false,
        ),
      );
    }
    final double gutter = AppSpacing.gutterOf(context);
    final LessonExercise exercise = _vm.current!;
    final ExerciseAnswer? answer = _vm.answerFor(exercise.id);
    final bool aiOn = _vm.attempt?.aiMarkingConsent ?? false;
    // A reopened answer shows the form again; the old mark stays recorded
    // until the new answer is sent.
    final bool showForm = answer == null || answer.retryOpen;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.sm,
        gutter,
        AppSpacing.lg,
      ),
      children: <Widget>[
        _ProgressHeader(
          vm: _vm,
          onOpenAi: _vm.hasOpenEnded ? _openAiSettings : null,
        ),
        const SizedBox(height: AppSpacing.md),
        _ExerciseCard(exercise: exercise),
        const SizedBox(height: AppSpacing.md),
        if (showForm)
          _AnswerForm(
            question: _questionOf(exercise),
            letters: _letters,
            initial: _drafts[exercise.id],
            enabled: !_vm.submitting,
            submitting: _vm.submitting,
            maxLength: Limits.exerciseAnswerLength,
            submitLabel: aiOn && !exercise.isObjective && !_vm.batch
                ? context.l10n.exerciseSubmitAndCheck
                : context.l10n.exerciseSubmit,
            note: answer?.retryOpen == true
                ? (_vm.batch
                      ? context.l10n.exerciseBatchRetryNote
                      : context.l10n.exerciseRetryNote)
                : context.l10n.exerciseLockedNote,
            onChanged: (Object? value) => _drafts[exercise.id] = value,
            onSubmit: () => _submit(exercise),
          )
        else
          _AnsweredView(
            exercise: exercise,
            answer: answer,
            question: _questionOf(exercise),
            letters: _letters,
            attemptId: _vm.attempt!.id,
            offer: _vm.batch ? _vm.batchOffer : _vm.offer,
            aiOn: aiOn,
            batch: _vm.batch,
            autoCheck: aiOn && _autoCheck.contains(answer.id),
            onGrade: () => _vm.grade(answer.id),
            onReveal: () => _reveal(answer),
            onRetry: () => _retry(answer),
            onReport: () => _report(answer),
            noModelAnswer: _noModelAnswer.contains(answer.id),
          ),
      ],
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.vm, this.onOpenAi});

  final ExerciseSessionViewModel vm;

  /// Opens the one session-level checking setting. Null when this lesson has
  /// no open-ended exercise, where the setting means nothing.
  final VoidCallback? onOpenAi;

  @override
  Widget build(BuildContext context) {
    final int total = vm.exercises.length;
    final bool aiOn = vm.attempt?.aiMarkingConsent ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.l10n.exerciseProgress(vm.index + 1, total),
                style: context.text.titleMedium,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: context.scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                context.l10n.answeredCount(vm.answeredCount),
                style: context.text.labelMedium?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (onOpenAi != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onOpenAi,
              icon: Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: aiOn
                    ? context.scheme.primary
                    : context.scheme.onSurfaceVariant,
              ),
              label: Text(
                '${context.l10n.exerciseAiSettings}: '
                '${aiOn ? context.l10n.exerciseAiOn : context.l10n.exerciseAiOff}',
                style: context.text.labelLarge?.copyWith(
                  color: aiOn
                      ? context.scheme.primary
                      : context.scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise});

  final LessonExercise exercise;

  String _typeLabel(BuildContext context) => switch (exercise.type) {
    'mcq' => context.l10n.exerciseTypeMcq,
    'true_false' => context.l10n.exerciseTypeTrueFalse,
    'fill_blank' => context.l10n.exerciseTypeFillBlank,
    'essay' => context.l10n.exerciseTypeEssay,
    _ => context.l10n.exerciseTypeShort,
  };

  @override
  Widget build(BuildContext context) {
    final String? stimulus = exercise.stimulusText?.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: <Widget>[
                _Chip(label: _typeLabel(context)),
                _Chip(
                  label: context.l10n.marksWorthOf(exercise.marks, context.fmt),
                ),
              ],
            ),
            if (stimulus != null && stimulus.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: context.scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: ContentText(stimulus, style: context.text.bodyMedium),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            ContentText(
              exercise.text,
              style: context.text.titleMedium?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: context.text.labelSmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _AnswerForm extends StatelessWidget {
  const _AnswerForm({
    required this.question,
    required this.letters,
    required this.initial,
    required this.enabled,
    required this.submitting,
    required this.maxLength,
    required this.submitLabel,
    required this.note,
    required this.onChanged,
    required this.onSubmit,
  });

  final Question question;
  final List<String> letters;
  final Object? initial;
  final bool enabled;
  final bool submitting;
  final int maxLength;
  final String submitLabel;
  final String note;
  final ValueChanged<Object?> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnswerInput(
          key: ValueKey<String>(question.id),
          question: question,
          letters: letters,
          initial: initial,
          enabled: enabled,
          maxAnswerLength: maxLength,
          onChanged: onChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: submitLabel,
          icon: Icons.check_rounded,
          isLoading: submitting,
          onPressed: submitting ? null : onSubmit,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          note,
          style: context.text.bodySmall?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AnsweredView extends StatelessWidget {
  const _AnsweredView({
    required this.exercise,
    required this.answer,
    required this.question,
    required this.letters,
    required this.attemptId,
    required this.offer,
    required this.aiOn,
    required this.batch,
    required this.autoCheck,
    required this.onGrade,
    required this.onReveal,
    required this.onRetry,
    required this.onReport,
    required this.noModelAnswer,
  });

  final LessonExercise exercise;
  final ExerciseAnswer answer;
  final Question question;
  final List<String> letters;
  final String attemptId;
  final AiMarkingOffer offer;
  final bool aiOn;
  final bool batch;
  final bool autoCheck;
  final Future<AiGradeOutcome> Function() onGrade;
  final VoidCallback onReveal;
  final VoidCallback onRetry;
  final VoidCallback onReport;
  final bool noModelAnswer;

  @override
  Widget build(BuildContext context) {
    final bool objective = exercise.isObjective;
    final bool showReveal =
        answer.marked &&
        !objective &&
        answer.modelAnswer == null &&
        !noModelAnswer;
    final bool aiMarked = answer.marked && answer.markingMethod == 'ai_rubric';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(context.l10n.exerciseYourAnswer, style: context.text.labelLarge),
        const SizedBox(height: AppSpacing.xxs),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: ContentText(
              answerKeyLabel(context, question, answer.answer, letters),
              style: context.text.bodyMedium?.copyWith(height: 1.6),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FeedbackPanel(
          feedback: answer.feedback,
          totalMarks: exercise.marks,
          question: question,
          letters: letters,
        ),
        if (batch && !objective && !answer.marked) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _QueuedNote(text: context.l10n.batchQueuedLesson),
        ],
        if (!batch && (!objective || answer.pendingAi)) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          AiGradePanel(
            attemptId: attemptId,
            record: answer.toRecord(),
            totalMarks: exercise.marks,
            offer: offer,
            onGrade: onGrade,
            // The session switch is the agreement; the panel does not ask a
            // second time or repeat the score the feedback panel already shows.
            confirm: false,
            autoCheck: autoCheck,
            showMarks: false,
            allowManualCheck: aiOn,
            actionLabel: context.l10n.exerciseCheckNow,
          ),
        ],
        if (showReveal) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: context.l10n.exerciseShowModelAnswer,
            icon: Icons.visibility_outlined,
            onPressed: onReveal,
          ),
        ],
        if (answer.marked) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: context.l10n.exerciseRetry,
            icon: Icons.replay_rounded,
            onPressed: onRetry,
          ),
        ],
        if (aiMarked) ...<Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: onReport,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(context.l10n.exerciseReportGrade),
            ),
          ),
        ],
      ],
    );
  }
}

/// An open answer saved for the end-of-session run. Batch sessions never offer
/// a per-answer check, so this replaces the check panel until the student
/// finishes.
class _QueuedNote extends StatelessWidget {
  const _QueuedNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.infoContainer,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.schedule_rounded, size: 20, color: colors.info),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: context.text.bodySmall?.copyWith(
                color: colors.info,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Persistent navigation: next and previous never scroll out of reach, and
/// finishing appears only once every exercise has an answer.
class _Footer extends StatelessWidget {
  const _Footer({required this.vm, required this.onFinish});

  final ExerciseSessionViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final bool last = vm.index + 1 >= vm.exercises.length;
    final double gutter = AppSpacing.gutterOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.xs,
        gutter,
        AppSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: vm.index == 0 ? null : vm.previous,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(context.l10n.previousQuestion),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: last ? null : vm.next,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(context.l10n.nextQuestion),
                ),
              ),
            ],
          ),
          if (vm.allAnswered) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            PrimaryButton(
              label: context.l10n.exerciseFinish,
              icon: Icons.flag_rounded,
              isLoading: vm.closing,
              onPressed: vm.closing ? null : onFinish,
            ),
          ],
        ],
      ),
    );
  }
}

/// Closing summary. A score only counts as final once no answer is waiting.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.vm,
    required this.onBack,
    required this.onRestart,
  });

  final ExerciseSessionViewModel vm;
  final VoidCallback onBack;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final bool pending = vm.pendingCount > 0;
    final double total = vm.totalMarks;
    final double ratio = total <= 0 ? 0 : (vm.awardedMarks / total).clamp(0, 1);
    final Widget score = pending
        ? Text(
            context.l10n.scoreOf(
              context.fmt.marks(vm.awardedMarks),
              context.fmt.marks(total),
            ),
            style: context.text.displaySmall?.copyWith(
              color: context.scheme.onPrimaryContainer,
            ),
          )
        : CountUp(
            target: vm.awardedMarks,
            builder: (BuildContext context, double value) => Text(
              context.l10n.scoreOf(
                context.fmt.marks(value.roundToDouble()),
                context.fmt.marks(total),
              ),
              style: context.text.displaySmall?.copyWith(
                color: context.scheme.onPrimaryContainer,
              ),
            ),
          );
    final double gutter = AppSpacing.gutterOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.sm,
        gutter,
        AppSpacing.xl,
      ),
      children: <Widget>[
        BannerPop(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  pending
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
                    score,
                    if (!pending)
                      const Positioned.fill(
                        child: Center(child: SparkleBurst()),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: LinearProgressIndicator(value: ratio, minHeight: 8),
                ),
                if (pending) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    context.l10n.exercisePendingNote,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          context.l10n.exerciseSummaryTitle,
          style: context.text.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          context.l10n.answeredCount(vm.answeredCount),
          style: context.text.bodyMedium?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        if (pending)
          Text(
            context.l10n.exercisePending(vm.pendingCount),
            style: context.text.bodyMedium?.copyWith(
              color: context.semantics.warning,
            ),
          ),
        if (!pending && vm.allAnswered)
          Text(
            context.l10n.exerciseAllDone,
            style: context.text.bodyMedium?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: context.l10n.exerciseBackToLesson,
          onPressed: onBack,
        ),
        const SizedBox(height: AppSpacing.xs),
        SecondaryButton(
          label: context.l10n.exerciseNewSession,
          icon: Icons.replay_rounded,
          onPressed: onRestart,
        ),
      ],
    );
  }
}
