/// A finished lesson session: the open answers were marked once at the end,
/// and this screen reads the same review surface as an exam result.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/bidi.dart';
import '../../../shared/widgets/result_review.dart';
import '../../../shared/widgets/states.dart';
import '../../practice/domain/practice_models.dart';
import '../../subjects/domain/study_entities.dart';
import '../../subjects/presentation/blocks/study_stored_figure.dart';
import '../domain/exercise_models.dart';

class ExerciseResultScreen extends StatefulWidget {
  const ExerciseResultScreen({
    super.key,
    required this.subjectId,
    required this.lessonId,
    required this.attemptId,
  });

  final String subjectId;
  final String lessonId;
  final String attemptId;

  @override
  State<ExerciseResultScreen> createState() => _ExerciseResultScreenState();
}

class _ExerciseResultScreenState extends State<ExerciseResultScreen> {
  ExerciseSessionView? _view;
  String? _lessonTitle;
  String? _subjectTitle;
  AppFailure? _failure;
  AppFailure? _pollFailure;
  bool _loading = true;
  bool _gradingBusy = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
      _pollFailure = null;
    });
    unawaited(_loadTitles());
    try {
      final ExerciseSessionView view = await context.services.exerciseRepository
          .fetch(widget.attemptId);
      if (!mounted) return;
      setState(() {
        _view = view;
        _loading = false;
      });
      _afterLoad(view);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _failure = const AppFailure.network();
        _loading = false;
      });
    }
  }

  Future<void> _loadTitles() async {
    final library = context.studyLibrary;
    try {
      final Lesson? lesson = await library.findLesson(widget.lessonId);
      final Subject? subject = await library.findSubject(widget.subjectId);
      if (!mounted) return;
      setState(() {
        _lessonTitle = lesson?.title;
        _subjectTitle = subject?.name;
      });
    } on Object {
      // The attempt payload still carries every question; titles are cosmetic.
    }
  }

  /// A closed batch session whose run never started is started here; a run
  /// already under way is followed. The mark endpoint is idempotent.
  void _afterLoad(ExerciseSessionView view) {
    final ExerciseAttempt attempt = view.attempt;
    if (!attempt.isBatch) return;
    if (attempt.aiBatch.isGrading) {
      _startPolling();
      return;
    }
    if (!attempt.aiMarkingConsent) return;
    if (attempt.aiBatch.isIdle && _openCount(view) > 0) {
      unawaited(_runGrading());
    }
  }

  int _openCount(ExerciseSessionView view) => view.exercises
      .where((LessonExercise exercise) => !exercise.isObjective)
      .where((LessonExercise exercise) {
        final ExerciseAnswer? answer = view.byExercise[exercise.id];
        return answer != null && !_isBlank(answer);
      })
      .length;

  Future<void> _runGrading() async {
    if (_gradingBusy) return;
    setState(() => _gradingBusy = true);
    try {
      await context.services.exerciseRepository.gradeBatch(widget.attemptId);
      if (!mounted) return;
      final ExerciseSessionView view = await context.services.exerciseRepository
          .fetch(widget.attemptId);
      if (!mounted) return;
      setState(() {
        _gradingBusy = false;
        _pollFailure = null;
        _view = view;
      });
      if (view.attempt.aiBatch.isGrading) _startPolling();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _gradingBusy = false);
      context.snack(failureMessage(context.l10n, failure));
    }
  }

  void _startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_poll()),
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll() async {
    try {
      final ExerciseSessionView view = await context.services.exerciseRepository
          .fetch(widget.attemptId);
      if (!mounted) return;
      setState(() {
        _pollFailure = null;
        _view = view;
      });
      if (!view.attempt.aiBatch.isGrading) _stopPolling();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      _stopPolling();
      setState(() => _pollFailure = failure);
    } on Object {
      if (!mounted) return;
      _stopPolling();
      setState(() => _pollFailure = const AppFailure.network());
    }
  }

  void _resumePolling() {
    setState(() => _pollFailure = null);
    unawaited(_poll());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final AppFailure? failure = _failure ?? _pollFailure;
    if (failure != null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          failure: failure,
          onRetry: _failure != null ? _load : _resumePolling,
        ),
      );
    }
    return _buildReview(_view!);
  }

  Widget _buildReview(ExerciseSessionView view) {
    final Map<String, ExerciseAnswer> answers = view.byExercise;
    final List<ReviewItem> items = <ReviewItem>[];
    for (int index = 0; index < view.exercises.length; index += 1) {
      final LessonExercise exercise = view.exercises[index];
      final ExerciseAnswer? answer = answers[exercise.id];
      final bool blank = _isBlank(answer);
      final bool aiMarked =
          answer?.marked == true && answer?.markingMethod == 'ai_rubric';
      final String? stimulus = exercise.stimulusText?.trim();
      items.add(
        ReviewItem(
          number: index + 1,
          text: exercise.text,
          maximumMarks: exercise.marks,
          status: _statusOf(exercise, answer, blank),
          stimulus: stimulus != null && stimulus.isNotEmpty ? stimulus : null,
          options: _optionsOf(exercise, answer),
          answerText: blank ? null : _answerText(exercise, answer?.answer),
          awardedMarks: answer?.awardedMarks,
          criteria: _criteriaOf(answer),
          feedback: answer?.aiFeedback,
          modelAnswer: answer?.modelAnswer,
          resultExplanation: answer?.explanation,
          markedByAi: aiMarked,
          canReport: aiMarked,
        ),
      );
    }

    final ExerciseAttempt attempt = view.attempt;
    final AiBatchState batch = attempt.aiBatch;
    final int totalOpen = batch.totalOpen > 0
        ? batch.totalOpen
        : _openCount(view);
    final int price =
        batch.priceCredits ??
        view.aiGradingBatch.credits ??
        attempt.aiMarkingCredits ??
        0;
    final String creditLine;
    if (totalOpen <= 0 || price <= 0) {
      creditLine = '';
    } else {
      final String credits = context.l10n.batchCreditsAmount(
        price,
        context.fmt.integer(price),
      );
      creditLine = batch.charged && batch.isSettled
          ? context.l10n.batchCreditFinal(totalOpen, credits)
          : batch.needsRetry
          ? context.l10n.batchCreditPending(credits)
          : context.l10n.batchCreditGrading(totalOpen, credits);
    }
    final bool provisional = items.any((ReviewItem item) => !item.isSettled);
    final bool canRetry =
        attempt.aiMarkingConsent &&
        !batch.isGrading &&
        (batch.needsRetry || (provisional && batch.isSettled));
    int autoMarked = 0;
    for (final LessonExercise exercise in view.exercises) {
      if (!exercise.isObjective) continue;
      if (answers[exercise.id]?.marked == true) autoMarked += 1;
    }
    final String subtitle = <String>[
      if (_subjectTitle != null) _subjectTitle!,
      context.l10n.lessonPracticeCount(view.exercises.length),
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.resultTitle),
        actions: <Widget>[
          IconButton(
            onPressed: () =>
                context.go(Routes.lessonOf(widget.subjectId, widget.lessonId)),
            icon: const Icon(Icons.close_rounded),
            tooltip: context.l10n.close,
          ),
        ],
      ),
      body: StudySubjectScope(
        subjectId: widget.subjectId,
        child: ResultReview(
        title: _lessonTitle ?? context.l10n.lessonPracticeTitle,
        subtitle: subtitle,
        items: items,
        provisional: provisional,
        grading: batch.isGrading,
        gradedOpen: batch.gradedCount,
        totalOpen: totalOpen,
        autoMarked: autoMarked,
        creditLine: creditLine.isEmpty ? null : creditLine,
        onRetry: canRetry ? _runGrading : null,
        onReport: (ReviewItem item) => unawaited(_report(view, item)),
        primaryLabel: context.l10n.exerciseNewSession,
        onPrimary: () => context.pushReplacement(
          Routes.exercisesOf(widget.subjectId, widget.lessonId),
        ),
          backLabel: context.l10n.exerciseBackToLesson,
          onBack: () =>
              context.go(Routes.lessonOf(widget.subjectId, widget.lessonId)),
        ),
      ),
    );
  }

  bool _isBlank(ExerciseAnswer? answer) {
    if (answer == null) return true;
    if (answer.aiBatch?.isBlank == true) return true;
    return !hasAnswerContent(answer.answer);
  }

  ReviewStatus _statusOf(
    LessonExercise exercise,
    ExerciseAnswer? answer,
    bool blank,
  ) {
    if (blank || answer == null) return ReviewStatus.blank;
    if (answer.aiBatch?.isFailed == true) return ReviewStatus.failed;
    if (answer.markingStatus != MarkingStatus.marked) {
      return ReviewStatus.pending;
    }
    final double maximum = exercise.marks;
    final double awarded = answer.awardedMarks ?? 0;
    if (maximum <= 0 || awarded >= maximum - 1e-9) {
      return ReviewStatus.correct;
    }
    return awarded > 0 ? ReviewStatus.partial : ReviewStatus.wrong;
  }

  List<ReviewOption> _optionsOf(
    LessonExercise exercise,
    ExerciseAnswer? answer,
  ) {
    if (exercise.type == 'true_false') {
      final bool? chosen = _boolOf(answer?.answer);
      final bool? key = _boolOf(answer?.key);
      return <ReviewOption>[
        ReviewOption(
          text: context.l10n.trueLabel,
          chosen: chosen == true,
          correct: key == true,
        ),
        ReviewOption(
          text: context.l10n.falseLabel,
          chosen: chosen == false,
          correct: key == false,
        ),
      ];
    }
    if (exercise.type != 'mcq' || exercise.options.isEmpty) {
      return const <ReviewOption>[];
    }
    final Set<int> chosen = _optionIndexes(answer?.answer);
    final Set<int> key = _optionIndexes(answer?.key);
    return <ReviewOption>[
      for (int index = 0; index < exercise.options.length; index += 1)
        ReviewOption(
          text: exercise.options[index],
          chosen: chosen.contains(index),
          correct: key.contains(index),
        ),
    ];
  }

  Set<int> _optionIndexes(Object? value) {
    final List<Object?> raw = value is List ? value : <Object?>[value];
    final Set<int> indexes = <int>{};
    for (final Object? item in raw) {
      if (item == null) continue;
      final int index = optionIndexForLetter(item.toString());
      if (index >= 0) indexes.add(index);
    }
    return indexes;
  }

  bool? _boolOf(Object? value) {
    if (value is bool) return value;
    final String text = value?.toString().toLowerCase() ?? '';
    if (text == 'true') return true;
    if (text == 'false') return false;
    return null;
  }

  String? _answerText(LessonExercise exercise, Object? value) {
    if (!hasAnswerContent(value)) return null;
    String optionText(Object? item) {
      final String token = item?.toString() ?? '';
      final int index = optionIndexForLetter(token);
      return exercise.isObjective &&
              index >= 0 &&
              index < exercise.options.length
          ? exercise.options[index]
          : token;
    }

    if (value is List) {
      final List<String> parts = value
          .map(optionText)
          .where((String part) => part.trim().isNotEmpty)
          .toList(growable: false);
      return parts.isEmpty ? null : parts.join(' · ');
    }
    if (value is bool) {
      return value ? context.l10n.trueLabel : context.l10n.falseLabel;
    }
    if (value is Map) {
      return <String>[
        for (final MapEntry<Object?, Object?> entry in value.entries)
          '${entry.key}: ${entry.value}',
      ].join(' · ');
    }
    return optionText(value);
  }

  List<ReviewCriterion> _criteriaOf(ExerciseAnswer? answer) {
    if (answer == null || answer.criterionScores.isEmpty) {
      return const <ReviewCriterion>[];
    }
    return <ReviewCriterion>[
      for (final AiCriterionScore score in answer.criterionScores)
        ReviewCriterion(
          text: score.text?.trim().isNotEmpty == true
              ? score.text!
              : score.criterionId,
          awarded: score.awardedMarks,
          maximum: score.maximumMarks ?? 0,
        ),
    ];
  }

  Future<void> _report(ExerciseSessionView view, ReviewItem item) async {
    final int index = item.number - 1;
    if (index < 0 || index >= view.exercises.length) return;
    final ExerciseAnswer? answer = view.byExercise[view.exercises[index].id];
    if (answer == null) return;
    final TextEditingController controller = TextEditingController();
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
    controller.dispose();
    if (reason == null || !mounted) return;
    try {
      await context.services.exerciseRepository.reportGrade(answer.id, reason);
      if (mounted) context.snack(context.l10n.exerciseReportSent);
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }
}
