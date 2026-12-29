/// Local persistence for AI work that must survive a restart: tutor history,
/// submitted operations that still need reconciliation, and the marker that a
/// server result was already applied so a replay cannot duplicate content.
library;

import 'study_ai.dart';
import 'study_entities.dart';

enum PendingAiStatus {
  submitted,
  ready,
  applied,
  failed,
  abandoned;

  static PendingAiStatus parse(String value) => switch (value) {
    'ready' => PendingAiStatus.ready,
    'applied' => PendingAiStatus.applied,
    'failed' => PendingAiStatus.failed,
    'abandoned' => PendingAiStatus.abandoned,
    _ => PendingAiStatus.submitted,
  };

  bool get isOpen =>
      this == PendingAiStatus.submitted || this == PendingAiStatus.ready;
}

class PendingAiOperation {
  const PendingAiOperation({
    required this.operationKey,
    required this.feature,
    required this.request,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.quoteReference,
    this.serverOperationId,
    this.serverResultId,
  });

  final String operationKey;
  final AiFeature feature;

  /// The exact payload submitted, kept so recovery replays the same work
  /// instead of rebuilding a different request.
  final Map<String, Object?> request;
  final PendingAiStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? quoteReference;
  final String? serverOperationId;
  final String? serverResultId;
}

abstract interface class StudyAiStore {
  Future<List<CardWithState>> cardsWithState(String subjectId);

  Future<List<TutorMessage>> tutorMessages(String subjectId);

  Future<TutorMessage> appendTutorMessage({
    required String subjectId,
    required String role,
    required String text,
    required TutorDelivery delivery,
    List<TutorCitation> citations = const <TutorCitation>[],
    String? operationKey,
    String? pinnedLessonId,
  });

  Future<void> updateTutorMessage(TutorMessage message);

  Future<void> savePendingAiOperation({
    required String operationKey,
    required AiFeature feature,
    required Map<String, Object?> request,
    required PendingAiStatus status,
    String? quoteReference,
    String? serverOperationId,
  });

  Future<void> updatePendingAiOperation(
    String operationKey, {
    PendingAiStatus? status,
    String? serverOperationId,
    String? serverResultId,
  });

  Future<List<PendingAiOperation>> pendingAiOperations();

  Future<PendingAiOperation?> pendingAiOperation(String operationKey);

  Future<bool> aiResultApplied(AiFeature feature, String resultId);

  /// Inserts the batch once. A replayed batch returns an empty list instead of
  /// duplicating cards, and a previously applied batch is never resurrected.
  Future<List<Flashcard>> applyGeneratedCards({
    required String subjectId,
    required String batchId,
    required List<GeneratedCard> cards,
    required Map<String, String> lessonByChunk,
  });
}
