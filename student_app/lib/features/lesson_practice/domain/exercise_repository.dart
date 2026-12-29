/// Server access for the textbook's practice sessions. Marks, prices and the
/// answer key are server-owned; nothing here computes a mark.
library;

import '../../practice/domain/answer_models.dart';
import '../../practice/domain/practice_models.dart';
import 'exercise_models.dart';

abstract interface class ExerciseRepository {
  /// Opens (or resumes) the one open session for a lesson. New app sessions
  /// mark open answers in one run at the end; a session already under way
  /// keeps the mode it started with.
  Future<ExerciseSessionView> start(
    String lessonId, {
    bool aiMarking = false,
    AiGradingMode aiGradingMode = AiGradingMode.batch,
  });

  Future<ExerciseSessionView> fetch(String attemptId);

  Future<ExerciseAttempt> setAiMarking(String attemptId, {required bool enabled});

  Future<ExerciseAttempt> close(String attemptId);

  Future<ExerciseSubmitResult> submit(
    String attemptId, {
    required String exerciseId,
    required Object answer,
  });

  Future<ExerciseReveal> reveal(String answerId);

  /// Reopens a marked answer so it can be written again and re-marked.
  Future<ExerciseRetry> retry(String answerId);

  /// Sends the student's dispute about an automatic mark to staff.
  Future<void> reportGrade(String answerId, String reason);

  /// One answer, per-answer sessions only; a batch session is refused.
  Future<ExerciseGradeResult> aiGrade(String attemptId, String answerId);

  /// Marks every waiting open answer of a closed batch session in one run.
  /// The flat price is charged once, only when the whole set is marked.
  Future<ExerciseBatchGradeResult> gradeBatch(String attemptId);
}

/// Shared by the screen and its tests: only open-ended answers may be handed
/// to the AI check, and only once they are waiting for it.
bool exerciseNeedsAiCheck(ExerciseAnswer? answer) =>
    answer != null &&
    (answer.pendingAi || (answer.marked && answer.aiFeedback != null));

/// The offer shown before any paid check, read from the attempt payload.
AiMarkingOffer aiOfferOf(ExerciseSessionView view) => view.aiGrading;
