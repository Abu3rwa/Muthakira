import 'practice_models.dart';

abstract interface class PracticeRepository {
  /// [aiMarking] is the student's one consent for this attempt. [aiGradingMode]
  /// is fixed at start: new app attempts mark open answers in one run at the
  /// end; an attempt already under way keeps the mode it started with.
  Future<StartAttemptResult> start(
    String examId, {
    bool aiMarking = false,
    AiGradingMode aiGradingMode = AiGradingMode.batch,
  });

  /// Flips the attempt's automatic-marking consent. Turning it on also queues
  /// the answers already waiting; the server returns how many were queued.
  Future<AiMarkingToggleResult> setAiMarking(String attemptId, bool enabled);

  /// The student's choice to see model answers next to submitted answers.
  /// The server stores it on the attempt and reveals content on the next read.
  Future<Attempt> setModelAnswer(String attemptId, bool show);

  Future<AttemptView> fetch(String attemptId);

  /// This student's attempts on [examId], newest first, so a retake shows the
  /// scores it produced. The server never lists another student's attempts.
  Future<List<Attempt>> attempts(String examId);

  Future<AnswerResult> submit(
    String attemptId,
    String questionId,
    Object answer,
  );

  /// The server's next chosen question for an open attempt. Free, no AI call.
  Future<AdaptiveStep> nextAdaptive(String attemptId);

  /// Requests AI marking for one pending answer (per-answer attempts only; a
  /// batch attempt is refused). On a timeout or an already-marked conflict the
  /// stored result is re-fetched from [attemptId] so a slow request never reads
  /// as a lost payment.
  Future<AiGradeOutcome> aiGrade(String attemptId, String answerId);

  /// Marks every waiting open answer of a closed batch attempt in one run.
  /// The flat price is charged only when the whole set is marked; a repeat
  /// call resumes an unfinished run instead of charging twice.
  Future<BatchGradeResult> gradeBatch(String attemptId);

  /// Resolves a pending_self answer after the model answer was revealed.
  /// The server validates the range 0..max and owns the final marks.
  Future<SelfMarkResult> selfMark(String answerId, double awardedMarks);

  Future<Attempt> close(String attemptId);

  /// [code] is a stable reason code (wrong_key, typo, unclear, other);
  /// [reason] is the human-readable text stored with the report.
  Future<QuestionReport> report(
    String questionId,
    String reason, {
    String? code,
  });

  Future<void> saveDraft(String attemptId, String questionId, Object answer);

  Future<Map<String, Object?>> drafts(String attemptId);

  /// Locally kept answer text; the server only returns marks and status.
  Future<Map<String, Object?>> submittedAnswers(String attemptId);

  Future<int> pendingCount();

  /// Replays answers queued while offline and returns how many were accepted.
  Future<int> flushPending();
}
