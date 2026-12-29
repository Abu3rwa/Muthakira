/// Source-grounded study AI over the authenticated API. Requests carry only the
/// material the student selected; nothing is persisted server-side beyond the
/// operation result the student asked for.
library;

import '../../../core/config/constants.dart';
import '../../../core/errors/failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/study_ai.dart';

class ApiStudyAiRepository implements StudyAiRepository {
  ApiStudyAiRepository(this._api);

  final ApiClient _api;

  @override
  Future<AiCapabilities> capabilities() async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.aiStudyCapabilities,
    );
    return AiCapabilities.fromJson(json);
  }

  @override
  Future<AiQuote> quote(AiFeature feature, Map<String, Object?> payload) async {
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.aiQuotes,
      body: <String, Object?>{
        'feature': aiFeatureName(feature),
        'payload': payload,
      },
    );
    return AiQuote.fromJson(json);
  }

  @override
  Future<AiOperation> submit(
    AiFeature feature, {
    required String quoteId,
    required String operationKey,
    required Map<String, Object?> payload,
  }) async {
    final Map<String, Object?> body = <String, Object?>{
      'quoteId': quoteId,
      'operationKey': operationKey,
      'payload': payload,
    };
    try {
      final Map<String, dynamic> json = await _api.postJson(
        _submitPath(feature),
        body: body,
      );
      return AiOperation.fromJson(json);
    } on AppFailure catch (failure) {
      if (!failure.isOffline) rethrow;
      // The operation key is stable, so a lost response is recovered by key
      // rather than resubmitted into a second paid operation.
      final AiOperation? existing = await _byKeyOrNull(operationKey, feature);
      if (existing != null) return existing;
      rethrow;
    }
  }

  @override
  Future<AiOperation> operation(String id) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.aiStudyOperation(id),
    );
    return AiOperation.fromJson(json);
  }

  @override
  Future<AiOperation> operationByKey(
    String operationKey,
    AiFeature feature,
  ) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.aiStudyOperationByKey(operationKey, aiFeatureName(feature)),
    );
    return AiOperation.fromJson(json);
  }

  Future<AiOperation?> _byKeyOrNull(
    String operationKey,
    AiFeature feature,
  ) async {
    try {
      return await operationByKey(operationKey, feature);
    } on AppFailure {
      return null;
    }
  }

  String _submitPath(AiFeature feature) => switch (feature) {
    AiFeature.tutor => ApiPaths.aiTutor,
    AiFeature.flashcards => ApiPaths.aiFlashcards,
    AiFeature.practice => ApiPaths.aiLessonQuizzes,
  };
}
