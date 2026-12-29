import '../../../core/utils/parse.dart';

export 'adaptive_models.dart';
export 'answer_models.dart';

enum AttemptStatus {
  open,
  closed,
  unknown;

  static AttemptStatus parse(Object? raw) => switch (raw) {
    'open' => AttemptStatus.open,
    'closed' => AttemptStatus.closed,
    _ => AttemptStatus.unknown,
  };
}

enum MarkingStatus {
  marked,
  pendingSelf,
  pendingAi,
  unknown;

  static MarkingStatus parse(Object? raw) => switch (raw) {
    'marked' => MarkingStatus.marked,
    'pending_self' => MarkingStatus.pendingSelf,
    'pending_ai' => MarkingStatus.pendingAi,
    _ => MarkingStatus.unknown,
  };
}

/// How open-ended answers of one attempt are marked. The mode is fixed when
/// the attempt starts: a session keeps the contract and price it began with.
enum AiGradingMode {
  perAnswer,
  batch,
  unknown;

  static AiGradingMode parse(Object? raw) => switch (raw) {
    'batch' => AiGradingMode.batch,
    'per_answer' => AiGradingMode.perAnswer,
    _ => AiGradingMode.unknown,
  };

  String get wire => switch (this) {
    AiGradingMode.perAnswer => 'per_answer',
    AiGradingMode.batch => 'batch',
    AiGradingMode.unknown => 'per_answer',
  };
}

/// End-of-attempt marking state, mirroring the server's `ai_batch` document.
/// One flat price is charged only when the whole set has been marked.
class AiBatchState {
  const AiBatchState({
    this.status = 'idle',
    this.priceCredits,
    this.operationId,
    this.startedAt,
    this.finishedAt,
    this.charged = false,
    this.chargedAt,
    this.totalOpen = 0,
    this.gradedCount = 0,
    this.failedCount = 0,
    this.errorCode,
  });

  static const AiBatchState idle = AiBatchState();

  final String status;
  final int? priceCredits;
  final String? operationId;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final bool charged;
  final DateTime? chargedAt;
  final int totalOpen;
  final int gradedCount;
  final int failedCount;
  final String? errorCode;

  bool get isIdle => status == 'idle';
  bool get isGrading => status == 'grading';

  /// The server has stopped working on the set, whether or not it succeeded.
  bool get isSettled => !isIdle && !isGrading;

  /// Every open answer has a mark (or there was nothing to mark).
  bool get isComplete => status == 'graded';

  /// Some answers are still waiting because the marking run broke off.
  bool get needsRetry => status == 'failed' || (isSettled && failedCount > 0);

  /// The open answers still waiting that a retry would pick up.
  int get remainingCount => failedCount > 0 ? failedCount : 0;

  int get doneCount => gradedCount;

  static AiBatchState? parse(Object? raw) {
    if (raw is! Map) return null;
    final Map<String, Object?> json = raw.cast<String, Object?>();
    final String status = Parse.string(json['status']);
    if (status.isEmpty) return null;
    return AiBatchState(
      status: status,
      priceCredits: Parse.integerOrNull(json['price_credits']),
      operationId: Parse.stringOrNull(json['operation_id']),
      startedAt: Parse.date(json['started_at']),
      finishedAt: Parse.date(json['finished_at']),
      charged: Parse.boolean(json['charged']),
      chargedAt: Parse.date(json['charged_at']),
      totalOpen: Parse.integer(json['total_open']),
      gradedCount: Parse.integer(json['graded_count']),
      failedCount: Parse.integer(json['failed_count']),
      errorCode: Parse.stringOrNull(json['error_code']),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'status': status,
    'price_credits': priceCredits,
    'operation_id': operationId,
    'started_at': startedAt?.toIso8601String(),
    'finished_at': finishedAt?.toIso8601String(),
    'charged': charged,
    'charged_at': chargedAt?.toIso8601String(),
    'total_open': totalOpen,
    'graded_count': gradedCount,
    'failed_count': failedCount,
    'error_code': errorCode,
  };
}

class Attempt {
  const Attempt({
    required this.id,
    required this.examId,
    required this.status,
    required this.answersCount,
    required this.correctCount,
    required this.awardedMarks,
    required this.startedAt,
    required this.lastActivityAt,
    this.closedAt,
    this.aiMarkingConsent = false,
    this.aiMarkingCredits,
    this.aiGradingMode = AiGradingMode.perAnswer,
    this.aiBatch = AiBatchState.idle,
    this.showModelAnswer = false,
  });

  final String id;
  final String examId;
  final AttemptStatus status;
  final int answersCount;
  final int correctCount;
  final double awardedMarks;
  final DateTime? startedAt;
  final DateTime? lastActivityAt;
  final DateTime? closedAt;

  /// One consent per attempt: while true the server marks open-ended answers
  /// automatically on submission, charging the quoted credits per answer.
  final bool aiMarkingConsent;

  /// The fee this session agreed to. In per-answer mode it covers each marked
  /// answer; in batch mode it is the flat price of the whole attempt. A higher
  /// live price waits for a fresh confirmation instead of charging silently.
  final int? aiMarkingCredits;

  /// How this attempt marks its open-ended answers.
  final AiGradingMode aiGradingMode;

  /// Progress of the one end-of-attempt marking run, in batch mode.
  final AiBatchState aiBatch;

  /// The student's choice to see model answers next to submitted answers.
  final bool showModelAnswer;

  bool get isOpen => status == AttemptStatus.open;
  bool get isBatch => aiGradingMode == AiGradingMode.batch;

  factory Attempt.fromJson(Map<String, Object?> json) => Attempt(
    id: Parse.string(json['id']),
    examId: Parse.string(json['exam_id']),
    status: AttemptStatus.parse(json['status']),
    answersCount: Parse.integer(json['answers_count']),
    correctCount: Parse.integer(json['correct_count']),
    awardedMarks: Parse.decimal(json['awarded_marks']),
    startedAt: Parse.date(json['started_at']),
    lastActivityAt: Parse.date(json['last_activity_at']),
    closedAt: Parse.date(json['closed_at']),
    aiMarkingConsent: Parse.boolean(json['ai_marking_consent']),
    aiMarkingCredits: Parse.integerOrNull(json['ai_marking_credits']),
    aiGradingMode: AiGradingMode.parse(json['ai_grading_mode']),
    aiBatch: AiBatchState.parse(json['ai_batch']) ?? AiBatchState.idle,
    showModelAnswer: Parse.boolean(json['show_model_answer']),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'exam_id': examId,
    'status': status.name,
    'answers_count': answersCount,
    'correct_count': correctCount,
    'awarded_marks': awardedMarks,
    'started_at': startedAt?.toIso8601String(),
    'last_activity_at': lastActivityAt?.toIso8601String(),
    'closed_at': closedAt?.toIso8601String(),
    'ai_marking_consent': aiMarkingConsent,
    'ai_marking_credits': aiMarkingCredits,
    'ai_grading_mode': aiGradingMode.wire,
    'ai_batch': aiBatch.toJson(),
    'show_model_answer': showModelAnswer,
  };

  Attempt copyWith({
    AttemptStatus? status,
    int? answersCount,
    int? correctCount,
    double? awardedMarks,
    DateTime? lastActivityAt,
    DateTime? closedAt,
    bool? aiMarkingConsent,
    int? aiMarkingCredits,
    AiGradingMode? aiGradingMode,
    AiBatchState? aiBatch,
    bool? showModelAnswer,
  }) => Attempt(
    id: id,
    examId: examId,
    status: status ?? this.status,
    answersCount: answersCount ?? this.answersCount,
    correctCount: correctCount ?? this.correctCount,
    awardedMarks: awardedMarks ?? this.awardedMarks,
    startedAt: startedAt,
    lastActivityAt: lastActivityAt ?? this.lastActivityAt,
    closedAt: closedAt ?? this.closedAt,
    aiMarkingConsent: aiMarkingConsent ?? this.aiMarkingConsent,
    aiMarkingCredits: aiMarkingCredits ?? this.aiMarkingCredits,
    aiGradingMode: aiGradingMode ?? this.aiGradingMode,
    aiBatch: aiBatch ?? this.aiBatch,
    showModelAnswer: showModelAnswer ?? this.showModelAnswer,
  );
}

class StartAttemptResult {
  const StartAttemptResult({required this.attempt, required this.created});

  final Attempt attempt;
  final bool created;

  factory StartAttemptResult.fromJson(Map<String, Object?> json) =>
      StartAttemptResult(
        attempt: Attempt.fromJson(Parse.map(json['attempt'])),
        created: Parse.boolean(json['created']),
      );
}
