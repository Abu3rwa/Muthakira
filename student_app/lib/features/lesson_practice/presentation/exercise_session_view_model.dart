/// State for one lesson's practice session. Every mark, key and price comes
/// from the server; the view model only sequences calls and mirrors the result.
library;

import 'package:flutter/foundation.dart';

import '../../../core/errors/error_codes.dart';
import '../../../core/errors/failure.dart';
import '../../practice/domain/practice_models.dart';
import '../../subjects/domain/study_entities.dart';
import '../domain/exercise_models.dart';
import '../domain/exercise_repository.dart';

enum ExerciseSessionStatus { loading, ready, failed }

class ExerciseSessionViewModel extends ChangeNotifier {
  ExerciseSessionViewModel({
    required this.repository,
    required this.lessonId,
    this.resolveLessonId,
    this.reloadStudyRevision,
  });

  final ExerciseRepository repository;

  /// The local lesson row id, used to resolve the platform id before starting.
  final String lessonId;

  /// Turns the local row id into the platform lesson id the server knows.
  /// Without it (dev fixtures) [lessonId] is sent as-is.
  final Future<String?> Function()? resolveLessonId;

  /// Called after a write so the library revision refreshes when the admin
  /// edited the exercises since the last sync.
  final Future<void> Function()? reloadStudyRevision;

  ExerciseSessionStatus _status = ExerciseSessionStatus.loading;
  ExerciseSessionView? _view;
  AppFailure? _failure;
  int _index = 0;
  bool _submitting = false;
  bool _consentBusy = false;
  bool _closing = false;
  bool _finished = false;
  bool _disposed = false;

  ExerciseSessionStatus get status => _status;
  ExerciseSessionView? get view => _view;
  AppFailure? get failure => _failure;
  int get index => _index;
  bool get submitting => _submitting;
  bool get consentBusy => _consentBusy;
  bool get closing => _closing;
  bool get finished => _finished;

  ExerciseAttempt? get attempt => _view?.attempt;
  List<LessonExercise> get exercises =>
      _view?.exercises ?? const <LessonExercise>[];
  List<ExerciseAnswer> get answers =>
      _view?.answers ?? const <ExerciseAnswer>[];
  AiMarkingOffer get offer => _view?.aiGrading ?? AiMarkingOffer.unknown;

  /// Flat end-of-session price and switch state for batch sessions.
  AiMarkingOffer get batchOffer =>
      _view?.aiGradingBatch ?? AiMarkingOffer.unknown;

  bool get batch => attempt?.isBatch ?? false;

  /// Open answers that reached the server unmarked, the only ones a batch run
  /// sends to the AI.
  int get pendingOpenCount => exercises
      .where((LessonExercise exercise) => !exercise.isObjective)
      .where((LessonExercise exercise) {
        final ExerciseAnswer? answer = answerFor(exercise.id);
        return answer != null && answer.markingStatus != MarkingStatus.marked;
      })
      .length;

  ExerciseAnswer? answerFor(String exerciseId) => _view?.byExercise[exerciseId];

  LessonExercise? get current => exercises.isEmpty
      ? null
      : exercises[_index.clamp(0, exercises.length - 1)];

  /// True when at least one exercise is open-ended, which is the only case
  /// where the AI switch means anything.
  bool get hasOpenEnded =>
      exercises.any((LessonExercise exercise) => !exercise.isObjective);

  int get answeredCount => answers.length;

  /// Open answers still waiting for a check; the summary never claims a final
  /// score while these exist.
  int get pendingCount => answers
      .where(
        (ExerciseAnswer answer) => answer.markingStatus != MarkingStatus.marked,
      )
      .length;

  double get awardedMarks => answers.fold<double>(
    0,
    (double total, ExerciseAnswer answer) => total + (answer.awardedMarks ?? 0),
  );

  double get totalMarks => attempt?.totalMarks ?? 0;

  bool get allAnswered =>
      exercises.isNotEmpty && answers.length >= exercises.length;

  int get firstUnanswered {
    for (int index = 0; index < exercises.length; index += 1) {
      if (answerFor(exercises[index].id) == null) return index;
    }
    return exercises.length - 1;
  }

  Future<void> load() async {
    _status = ExerciseSessionStatus.loading;
    _failure = null;
    _notify();
    try {
      final String? resolved = resolveLessonId == null
          ? lessonId
          : await resolveLessonId!();
      if (resolved == null || resolved.isEmpty) {
        throw AppFailure.api(
          code: ErrorCodes.lessonHasNoExercises,
          status: 409,
        );
      }
      final ExerciseSessionView view = await repository.start(resolved);
      _view = view;
      _status = ExerciseSessionStatus.ready;
      _index = firstUnanswered.clamp(0, exercises.length - 1);
      await reloadStudyRevision?.call();
    } on AppFailure catch (failure) {
      _failure = failure;
      _status = ExerciseSessionStatus.failed;
    }
    _notify();
  }

  void goTo(int index) {
    if (exercises.isEmpty) return;
    final int next = index.clamp(0, exercises.length - 1);
    if (next == _index) return;
    _index = next;
    _notify();
  }

  void next() => goTo(_index + 1);
  void previous() => goTo(_index - 1);

  Future<ExerciseSubmitResult> submit(
    LessonExercise exercise,
    Object? answer,
  ) async {
    final ExerciseSessionView? view = _view;
    if (view == null) {
      throw const AppFailure.unknown('The session is not ready');
    }
    _submitting = true;
    _notify();
    try {
      final ExerciseSubmitResult result = await repository.submit(
        view.attempt.id,
        exerciseId: exercise.id,
        answer: answer ?? '',
      );
      _applyAnswer(result.answer);
      _view = ExerciseSessionView(
        attempt: result.attempt,
        exercises: view.exercises,
        answers: _view!.answers,
        aiGrading: view.aiGrading,
        aiGradingBatch: view.aiGradingBatch,
      );
      return result;
    } finally {
      _submitting = false;
      _notify();
    }
  }

  /// AI consent is agreed per session at the price the server quoted. The
  /// panel already showed that price, so this records the agreement before
  /// the first paid check.
  Future<void> setAiMarking(bool enabled) async {
    final ExerciseSessionView? view = _view;
    if (view == null) return;
    _consentBusy = true;
    _notify();
    try {
      final ExerciseAttempt updated = await repository.setAiMarking(
        view.attempt.id,
        enabled: enabled,
      );
      _view = ExerciseSessionView(
        attempt: updated,
        exercises: view.exercises,
        answers: _view!.answers,
        aiGrading: view.aiGrading,
        aiGradingBatch: view.aiGradingBatch,
      );
    } finally {
      _consentBusy = false;
      _notify();
    }
  }

  /// Runs one paid AI check. Consent is recorded first when needed, and a
  /// price rise is re-agreed exactly once — never silently.
  Future<AiGradeOutcome> grade(String answerId) async {
    final ExerciseSessionView? view = _view;
    if (view == null) {
      throw const AppFailure.unknown('The session is not ready');
    }
    if (!view.attempt.aiMarkingConsent) {
      await setAiMarking(true);
    }
    try {
      final ExerciseGradeResult result = await repository.aiGrade(
        view.attempt.id,
        answerId,
      );
      _applyGrade(result);
      return result.outcome;
    } on AppFailure catch (failure) {
      final bool renewal =
          failure.code == ErrorCodes.aiMarkingRenewalRequired ||
          failure.code == ErrorCodes.consentRenewalRequired;
      if (!renewal) rethrow;
      final ExerciseSessionView? latest = _view;
      if (latest == null) rethrow;
      await repository.setAiMarking(latest.attempt.id, enabled: true);
      final ExerciseGradeResult result = await repository.aiGrade(
        latest.attempt.id,
        answerId,
      );
      _applyGrade(result);
      return result.outcome;
    }
  }

  /// Reopens one marked answer. The previous mark stays recorded until the new
  /// answer is submitted, so leaving the form loses nothing.
  Future<ExerciseRetry> retry(String answerId) async {
    final ExerciseRetry result = await repository.retry(answerId);
    _applyAnswer(result.answer);
    _notify();
    return result;
  }

  /// Reports a wrong automatic mark to staff. Nothing about the mark changes
  /// here; a person reviews the report.
  Future<void> report(String answerId, String reason) =>
      repository.reportGrade(answerId, reason);

  Future<void> reveal(String answerId) async {
    final ExerciseReveal reveal = await repository.reveal(answerId);
    final ExerciseSessionView? view = _view;
    if (view == null) return;
    _view = ExerciseSessionView(
      attempt: view.attempt,
      exercises: view.exercises,
      answers: view.answers
          .map(
            (ExerciseAnswer answer) => answer.id == answerId
                ? answer.copyWith(
                    modelAnswerRevealed: true,
                    modelAnswer: reveal.modelAnswer,
                  )
                : answer,
          )
          .toList(growable: false),
      aiGrading: view.aiGrading,
        aiGradingBatch: view.aiGradingBatch,
    );
    _notify();
  }

  /// One paid run for the whole session. A repeat call resumes an unfinished
  /// run instead of charging again; retries cover only failed answers.
  Future<ExerciseBatchGradeResult> gradeBatch() async {
    final ExerciseSessionView? view = _view;
    if (view == null) {
      throw const AppFailure.unknown('The session is not ready');
    }
    final ExerciseBatchGradeResult result = await repository.gradeBatch(
      view.attempt.id,
    );
    _view = ExerciseSessionView(
      attempt: result.attempt,
      exercises: view.exercises,
      answers: _view!.answers,
      aiGrading: view.aiGrading,
      aiGradingBatch: view.aiGradingBatch,
    );
    _notify();
    return result;
  }

  /// Ends the session so the next visit starts clean. Marks stay recorded.
  Future<void> finish() async {
    final ExerciseSessionView? view = _view;
    if (view == null) return;
    _closing = true;
    _notify();
    try {
      final ExerciseAttempt closed = await repository.close(view.attempt.id);
      _view = ExerciseSessionView(
        attempt: closed,
        exercises: view.exercises,
        answers: _view!.answers,
        aiGrading: view.aiGrading,
        aiGradingBatch: view.aiGradingBatch,
      );
      _finished = true;
    } finally {
      _closing = false;
      _notify();
    }
  }

  /// Leaves the summary and opens a fresh session on the same lesson.
  Future<void> restart() async {
    _finished = false;
    _view = null;
    _index = 0;
    await load();
  }

  void _applyAnswer(ExerciseAnswer answer) {
    final ExerciseSessionView? view = _view;
    if (view == null) return;
    final List<ExerciseAnswer> answers = <ExerciseAnswer>[
      for (final ExerciseAnswer existing in view.answers)
        if (existing.id != answer.id) existing,
      answer,
    ];
    _view = ExerciseSessionView(
      attempt: view.attempt,
      exercises: view.exercises,
      answers: answers,
      aiGrading: view.aiGrading,
        aiGradingBatch: view.aiGradingBatch,
    );
  }

  void _applyGrade(ExerciseGradeResult result) {
    _view = ExerciseSessionView(
      attempt: result.attempt,
      exercises: _view!.exercises,
      answers: <ExerciseAnswer>[
        for (final ExerciseAnswer existing in _view!.answers)
          if (existing.id != result.answer.id) existing,
        result.answer,
      ],
      aiGrading: _view!.aiGrading,
      aiGradingBatch: _view!.aiGradingBatch,
    );
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
