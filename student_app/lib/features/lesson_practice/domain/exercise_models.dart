/// The textbook's own exercises: the server owns marking, keys and prices.
///
/// The device copy of an exercise never carries its key, model answer or
/// rubric, so everything here is a server response or a visible field.
library;

import '../../../core/utils/parse.dart';
import '../../practice/domain/practice_models.dart';
import '../../subjects/domain/study_blocks.dart';
import '../../subjects/domain/study_entities.dart';

/// One practice session over a lesson's exercises. The server keeps a single
/// open session per lesson, so starting twice resumes instead of duplicating.
class ExerciseAttempt {
  const ExerciseAttempt({
    required this.id,
    required this.lessonId,
    required this.subjectId,
    required this.status,
    required this.answersCount,
    required this.correctCount,
    required this.awardedMarks,
    required this.totalMarks,
    required this.startedAt,
    this.lastActivityAt,
    this.closedAt,
    this.aiMarkingConsent = false,
    this.aiMarkingCredits,
    this.aiGradingMode = AiGradingMode.perAnswer,
    this.aiBatch = AiBatchState.idle,
  });

  final String id;
  final String lessonId;
  final String subjectId;

  /// `open` or `closed`.
  final String status;
  final int answersCount;
  final int correctCount;
  final double awardedMarks;
  final double totalMarks;
  final DateTime startedAt;
  final DateTime? lastActivityAt;
  final DateTime? closedAt;

  /// The student turned AI checking on for this session at the given price.
  final bool aiMarkingConsent;
  final int? aiMarkingCredits;

  /// How open-ended exercises of this session are marked.
  final AiGradingMode aiGradingMode;
  final AiBatchState aiBatch;

  bool get isOpen => status == 'open';
  bool get isBatch => aiGradingMode == AiGradingMode.batch;

  factory ExerciseAttempt.fromJson(Map<String, Object?> json) => ExerciseAttempt(
    id: Parse.string(json['id']),
    lessonId: Parse.string(json['lesson_id']),
    subjectId: Parse.string(json['subject_id']),
    status: Parse.string(json['status'], fallback: 'open'),
    answersCount: Parse.integer(json['answers_count']),
    correctCount: Parse.integer(json['correct_count']),
    awardedMarks: Parse.decimal(json['awarded_marks']),
    totalMarks: Parse.decimal(json['total_marks']),
    startedAt: Parse.date(json['started_at']) ?? DateTime.now().toUtc(),
    lastActivityAt: Parse.date(json['last_activity_at']),
    closedAt: Parse.date(json['closed_at']),
    aiMarkingConsent: Parse.boolean(json['ai_marking_consent']),
    aiMarkingCredits: json['ai_marking_credits'] is num
        ? (json['ai_marking_credits'] as num).round()
        : null,
    aiGradingMode: AiGradingMode.parse(json['ai_grading_mode']),
    aiBatch: AiBatchState.parse(json['ai_batch']) ?? AiBatchState.idle,
  );
}

/// One submitted answer. Keys and the authored model answer arrive only once
/// the server allows them.
class ExerciseAnswer {
  const ExerciseAnswer({
    required this.id,
    required this.exerciseId,
    required this.markingStatus,
    required this.attemptsCount,
    this.answer,
    this.correct,
    this.awardedMarks,
    this.answeredAt,
    this.markingMethod,
    this.aiFeedback,
    this.missingPoints = const <String>[],
    this.criterionScores = const <AiCriterionScore>[],
    this.aiBatch,
    this.aiInflight = false,
    this.modelAnswerRevealed = false,
    this.retryOpen = false,
    this.key,
    this.explanation,
    this.modelAnswer,
  });

  final String id;
  final String exerciseId;
  final MarkingStatus markingStatus;
  final int attemptsCount;
  final Object? answer;
  final bool? correct;
  final double? awardedMarks;
  final DateTime? answeredAt;

  /// `ai_rubric` or the automatic method the server used.
  final String? markingMethod;
  final String? aiFeedback;
  final List<String> missingPoints;
  final List<AiCriterionScore> criterionScores;

  /// Progress of this answer inside the end-of-session marking run.
  final AnswerBatchState? aiBatch;
  final bool aiInflight;
  final bool modelAnswerRevealed;

  /// The student chose to answer this exercise again; the form is shown until
  /// the new answer replaces the stored one.
  final bool retryOpen;
  final Object? key;
  final String? explanation;
  final String? modelAnswer;

  bool get marked => markingStatus == MarkingStatus.marked;
  bool get pendingAi => markingStatus == MarkingStatus.pendingAi;

  factory ExerciseAnswer.fromJson(Map<String, Object?> json) => ExerciseAnswer(
    id: Parse.string(json['id']),
    exerciseId: Parse.string(json['exercise_id']),
    markingStatus: MarkingStatus.parse(json['marking_status']),
    attemptsCount: Parse.integer(json['attempts_count']),
    answer: json['answer'],
    correct: json['correct'] is bool ? json['correct'] as bool : null,
    awardedMarks: json['awarded_marks'] == null
        ? null
        : Parse.decimal(json['awarded_marks']),
    answeredAt: Parse.date(json['answered_at']),
    markingMethod: Parse.stringOrNull(json['marking_method']),
    aiFeedback: Parse.stringOrNull(json['ai_feedback']),
    missingPoints: Parse.stringList(json['ai_missing_points']),
    criterionScores: AiCriterionScore.parseList(json['ai_criterion_scores']),
    aiBatch: AnswerBatchState.parse(json['ai_batch']),
    aiInflight: Parse.boolean(json['ai_inflight']),
    modelAnswerRevealed: Parse.boolean(json['model_answer_revealed']),
    retryOpen: Parse.boolean(json['retry_open']),
    key: json['key'],
    explanation: Parse.stringOrNull(json['explanation']),
    modelAnswer: Parse.stringOrNull(json['model_answer']),
  );

  /// The practice widgets speak [AnswerRecord]; this is the same answer in
  /// that shape, not a second copy of the server state.
  AnswerRecord toRecord() => AnswerRecord(
    id: id,
    questionId: exerciseId,
    markingStatus: markingStatus,
    correct: correct,
    awardedMarks: awardedMarks,
    attemptsCount: attemptsCount,
    answeredAt: answeredAt,
    answer: answer,
    markingMethod: markingMethod,
    aiFeedback: aiFeedback,
    missingPoints: missingPoints,
    criterionScores: criterionScores,
    aiBatch: aiBatch,
    aiInflight: aiInflight,
    modelAnswer: modelAnswer,
    key: key,
    explanation: explanation,
  );

  AnswerFeedback get feedback => AnswerFeedback(
    markingStatus: markingStatus,
    pending: !marked,
    correct: correct,
    awardedMarks: awardedMarks,
    key: key,
    explanation: explanation,
    modelAnswer: modelAnswer,
  );

  ExerciseAnswer copyWith({
    MarkingStatus? markingStatus,
    bool? correct,
    double? awardedMarks,
    String? markingMethod,
    String? aiFeedback,
    List<String>? missingPoints,
    List<AiCriterionScore>? criterionScores,
    AnswerBatchState? aiBatch,
    bool? aiInflight,
    bool? modelAnswerRevealed,
    bool? retryOpen,
    String? modelAnswer,
  }) => ExerciseAnswer(
    id: id,
    exerciseId: exerciseId,
    markingStatus: markingStatus ?? this.markingStatus,
    attemptsCount: attemptsCount,
    answer: answer,
    correct: correct ?? this.correct,
    awardedMarks: awardedMarks ?? this.awardedMarks,
    answeredAt: answeredAt,
    markingMethod: markingMethod ?? this.markingMethod,
    aiFeedback: aiFeedback ?? this.aiFeedback,
    missingPoints: missingPoints ?? this.missingPoints,
    criterionScores: criterionScores ?? this.criterionScores,
    aiBatch: aiBatch ?? this.aiBatch,
    aiInflight: aiInflight ?? this.aiInflight,
    modelAnswerRevealed: modelAnswerRevealed ?? this.modelAnswerRevealed,
    retryOpen: retryOpen ?? this.retryOpen,
    key: key,
    explanation: explanation,
    modelAnswer: modelAnswer ?? this.modelAnswer,
  );
}

/// One lesson practice session as the server presents it.
class ExerciseSessionView {
  const ExerciseSessionView({
    required this.attempt,
    required this.exercises,
    this.answers = const <ExerciseAnswer>[],
    this.aiGrading = AiMarkingOffer.unknown,
    this.aiGradingBatch = AiMarkingOffer.unknown,
  });

  final ExerciseAttempt attempt;
  final List<LessonExercise> exercises;
  final List<ExerciseAnswer> answers;
  final AiMarkingOffer aiGrading;
  final AiMarkingOffer aiGradingBatch;

  Map<String, ExerciseAnswer> get byExercise => <String, ExerciseAnswer>{
    for (final ExerciseAnswer answer in answers) answer.exerciseId: answer,
  };

  factory ExerciseSessionView.fromJson(Map<String, Object?> json) {
    final Object? offer = json['ai_grading'];
    final Object? batchOffer = json['ai_grading_batch'];
    final String lessonId = Parse.string(
      Parse.map(json['attempt'])['lesson_id'],
    );
    return ExerciseSessionView(
      attempt: ExerciseAttempt.fromJson(Parse.map(json['attempt'])),
      exercises: Parse.mapList(json['exercises'])
          .map((Map<String, Object?> exercise) => _exercise(exercise, lessonId))
          .toList(growable: false),
      answers: Parse.mapList(json['answers'])
          .map(ExerciseAnswer.fromJson)
          .toList(growable: false),
      aiGrading: offer is Map
          ? AiMarkingOffer.fromJson(Parse.map(offer))
          : AiMarkingOffer.unknown,
      aiGradingBatch: batchOffer is Map
          ? AiMarkingOffer.fromJson(Parse.map(batchOffer))
          : AiMarkingOffer.unknown,
    );
  }
}

LessonExercise _exercise(Map<String, Object?> json, String lessonId) {
  final String id = Parse.string(json['id']);
  final String type = Parse.string(json['type']);
  return LessonExercise(
    id: id,
    portableId: '$managedPortablePrefix$id',
    lessonId: Parse.string(json['lesson_id'], fallback: lessonId),
    partId: Parse.stringOrNull(json['part_id']),
    position: Parse.integer(json['position']),
    type: type,
    text: Parse.string(json['text']),
    stimulusText: Parse.stringOrNull(json['stimulus_text']),
    options: Parse.stringList(json['options']),
    marks: Parse.decimal(json['marks']),
    markingMethod: Parse.string(json['marking_method'], fallback: 'auto_exact'),
    contentRevision: Parse.integer(json['content_revision'], fallback: 1),
    updatedAt: Parse.date(json['updated_at']) ?? DateTime.now().toUtc(),
  );
}

class ExerciseSubmitResult {
  const ExerciseSubmitResult({
    required this.answer,
    required this.feedback,
    required this.attempt,
  });

  final ExerciseAnswer answer;
  final AnswerFeedback feedback;
  final ExerciseAttempt attempt;

  factory ExerciseSubmitResult.fromJson(Map<String, Object?> json) =>
      ExerciseSubmitResult(
        answer: ExerciseAnswer.fromJson(Parse.map(json['answer'])),
        feedback: AnswerFeedback.fromJson(Parse.map(json['feedback'])),
        attempt: ExerciseAttempt.fromJson(Parse.map(json['attempt'])),
      );
}

/// One AI check: the server's verdict plus the refreshed rows.
class ExerciseGradeResult {
  const ExerciseGradeResult({
    required this.outcome,
    required this.answer,
    required this.attempt,
  });

  final AiGradeOutcome outcome;
  final ExerciseAnswer answer;
  final ExerciseAttempt attempt;

  factory ExerciseGradeResult.fromJson(Map<String, Object?> json) =>
      ExerciseGradeResult(
        outcome: AiGradeOutcome.fromJson(json),
        answer: ExerciseAnswer.fromJson(Parse.map(json['answer'])),
        attempt: ExerciseAttempt.fromJson(Parse.map(json['attempt'])),
      );
}

/// Reopening one marked exercise. [retried] is false when the server found
/// nothing to reopen (the answer is still waiting for a check).
class ExerciseRetry {
  const ExerciseRetry({required this.answer, required this.retried});

  final ExerciseAnswer answer;
  final bool retried;

  factory ExerciseRetry.fromJson(Map<String, Object?> json) => ExerciseRetry(
    answer: ExerciseAnswer.fromJson(Parse.map(json['answer'])),
    retried: Parse.boolean(json['retried']),
  );
}

class ExerciseReveal {
  const ExerciseReveal({this.modelAnswer, this.explanation});

  final String? modelAnswer;
  final String? explanation;

  factory ExerciseReveal.fromJson(Map<String, Object?> json) => ExerciseReveal(
    modelAnswer: Parse.stringOrNull(json['model_answer']),
    explanation: Parse.stringOrNull(json['explanation']),
  );
}

/// Server answer to "mark this closed lesson session": the fresh batch state
/// and whether a new run was actually started.
class ExerciseBatchGradeResult {
  const ExerciseBatchGradeResult({
    required this.attempt,
    required this.batch,
    required this.started,
  });

  final ExerciseAttempt attempt;
  final AiBatchState batch;
  final bool started;

  factory ExerciseBatchGradeResult.fromJson(Map<String, Object?> json) {
    final ExerciseAttempt attempt = ExerciseAttempt.fromJson(
      Parse.map(json['attempt']),
    );
    return ExerciseBatchGradeResult(
      attempt: attempt,
      batch: AiBatchState.parse(json['ai_batch']) ?? attempt.aiBatch,
      started: Parse.boolean(json['started']),
    );
  }
}
