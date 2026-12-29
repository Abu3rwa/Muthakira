import '../../../core/config/constants.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/parse.dart';
import '../../practice/domain/answer_models.dart';
import '../../practice/domain/practice_models.dart';
import '../domain/exercise_models.dart';
import '../domain/exercise_repository.dart';

/// Lesson exercise API. Unlike practice, nothing is queued offline: a session
/// lives on the server and a lost answer is safer retried than replayed.
class ApiExerciseRepository implements ExerciseRepository {
  ApiExerciseRepository(this._api);

  final ApiClient _api;

  @override
  Future<ExerciseSessionView> start(
    String lessonId, {
    bool aiMarking = false,
    AiGradingMode aiGradingMode = AiGradingMode.batch,
  }) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseStart(lessonId),
      body: <String, Object?>{
        'aiMarking': aiMarking,
        'aiGradingMode': aiGradingMode.wire,
      },
    );
    return ExerciseSessionView.fromJson(json);
  }

  @override
  Future<ExerciseSessionView> fetch(String attemptId) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.exerciseAttempt(attemptId),
    );
    return ExerciseSessionView.fromJson(json);
  }

  @override
  Future<ExerciseAttempt> setAiMarking(
    String attemptId, {
    required bool enabled,
  }) async {
    final Map<String, dynamic> json = await _api.patchJson(
      ApiPaths.exerciseAiMarking(attemptId),
      body: <String, Object?>{'aiMarking': enabled},
    );
    return ExerciseAttempt.fromJson(Parse.map(json['attempt']));
  }

  @override
  Future<ExerciseAttempt> close(String attemptId) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseClose(attemptId),
    );
    return ExerciseAttempt.fromJson(Parse.map(json['attempt']));
  }

  @override
  Future<ExerciseSubmitResult> submit(
    String attemptId, {
    required String exerciseId,
    required Object answer,
  }) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseAnswers(attemptId),
      body: <String, Object?>{'exerciseId': exerciseId, 'answer': answer},
    );
    return ExerciseSubmitResult.fromJson(json);
  }

  @override
  Future<ExerciseReveal> reveal(String answerId) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseReveal(answerId),
    );
    return ExerciseReveal.fromJson(json);
  }

  @override
  Future<ExerciseRetry> retry(String answerId) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseRetry(answerId),
    );
    return ExerciseRetry.fromJson(json);
  }

  @override
  Future<void> reportGrade(String answerId, String reason) async {
    await _api.postJson(
      ApiPaths.exerciseReport(answerId),
      body: <String, Object?>{'reason': reason},
    );
  }

  @override
  Future<ExerciseGradeResult> aiGrade(
    String attemptId,
    String answerId,
  ) async {
    try {
      final Map<String, dynamic> json = await _api.postJson(
        ApiPaths.exerciseAiGrade(answerId),
        receiveTimeout: Limits.aiGradeTimeout,
      );
      return ExerciseGradeResult.fromJson(json);
    } on AppFailure catch (failure) {
      final bool recoverable =
          failure.isTimeout ||
          failure.code == ErrorCodes.exerciseAlreadyMarked ||
          failure.code == ErrorCodes.aiInFlight;
      if (!recoverable) rethrow;
      final ExerciseGradeResult? stored = await _storedOutcome(
        attemptId,
        answerId,
      );
      if (stored != null) return stored;
      if (failure.isTimeout) {
        // The server may still be checking; never invite a second charge.
        throw AppFailure.api(code: ErrorCodes.aiInFlight, status: 409);
      }
      rethrow;
    }
  }

  @override
  Future<ExerciseBatchGradeResult> gradeBatch(String attemptId) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.exerciseBatchGrade(attemptId),
    );
    return ExerciseBatchGradeResult.fromJson(json);
  }

  /// Re-reads the session after a timeout or conflict and rebuilds the outcome
  /// from what the server actually stored. No new AI call is made.
  Future<ExerciseGradeResult?> _storedOutcome(
    String attemptId,
    String answerId,
  ) async {
    try {
      final ExerciseSessionView view = await fetch(attemptId);
      for (final ExerciseAnswer answer in view.answers) {
        if (answer.id != answerId || !answer.marked) continue;
        if (answer.aiFeedback == null) return null;
        return ExerciseGradeResult(
          outcome: AiGradeOutcome(
            creditsCharged: 0,
            awardedMarks: answer.awardedMarks,
            correct: answer.correct,
            feedback: answer.aiFeedback,
            missingPoints: answer.missingPoints,
            criterionScores: answer.criterionScores,
            replayed: true,
          ),
          answer: answer,
          attempt: view.attempt,
        );
      }
      return null;
    } on AppFailure {
      return null;
    }
  }
}
