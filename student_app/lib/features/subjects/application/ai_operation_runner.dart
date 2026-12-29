/// Quote -> submit -> poll -> reconcile, shared by every paid study-AI flow.
///
/// The pending row is written before the POST, so a lost response is recovered
/// by operation key instead of being paid for twice, and a screen that closes
/// mid-request can resume checking later.
library;

import '../../../core/errors/failure.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../domain/study_ai.dart';
import '../domain/study_ai_store.dart';

enum AiFailureKind {
  offline,
  disabled,
  credits,
  budget,
  source,
  quality,
  quote,
  timeout,
  failed,
}

class AiFlowException implements Exception {
  const AiFlowException(this.kind, {this.code});

  final AiFailureKind kind;
  final String? code;

  @override
  String toString() => 'AiFlowException($kind${code == null ? '' : ': $code'})';
}

AiFailureKind aiFailureKind(Object error) => switch (error) {
  AiFlowException() => error.kind,
  AppFailure() when error.isOffline => AiFailureKind.offline,
  _ => AiFailureKind.failed,
};

String aiFailureMessage(AppLocalizations l10n, Object error) {
  if (error is! AiFlowException) {
    return aiFailureKind(error) == AiFailureKind.offline
        ? l10n.aiErrorNetwork
        : l10n.aiErrorFailed('');
  }
  return switch (error.kind) {
    AiFailureKind.offline => l10n.aiErrorNetwork,
    AiFailureKind.disabled => l10n.aiErrorDisabled,
    AiFailureKind.credits => l10n.aiErrorCredits,
    AiFailureKind.budget => l10n.aiErrorBudget,
    AiFailureKind.source => l10n.aiErrorSource,
    AiFailureKind.quality => l10n.aiErrorQuality,
    AiFailureKind.quote => l10n.aiErrorQuote,
    AiFailureKind.timeout => l10n.aiErrorTimeout,
    AiFailureKind.failed => l10n.aiErrorFailed(error.code ?? ''),
  };
}

AiFailureKind aiFailureFromCode(String? code) => switch (code) {
  'AI_INSUFFICIENT_CREDITS' || 'INSUFFICIENT_CREDITS' => AiFailureKind.credits,
  'AI_BUDGET_EXCEEDED' => AiFailureKind.budget,
  'AI_INSUFFICIENT_SOURCE' => AiFailureKind.source,
  'AI_INVALID_OUTPUT' || 'AI_QUALITY_FAILED' => AiFailureKind.quality,
  'AI_QUOTE_NOT_FOUND' ||
  'AI_QUOTE_EXPIRED' ||
  'AI_QUOTE_CLAIMED' ||
  'AI_QUOTE_MISMATCH' ||
  'AI_QUOTE_PRICE_CHANGED' => AiFailureKind.quote,
  'AI_DISABLED' ||
  'AI_FEATURE_UNAVAILABLE' ||
  'AI_PRICE_NOT_CONFIGURED' => AiFailureKind.disabled,
  _ => AiFailureKind.failed,
};

String aiStageMessage(AppLocalizations l10n, String stage) => switch (stage) {
  'checking_source' => l10n.aiStageChecking,
  'generating' => l10n.aiStageGenerating,
  'checking_answers' => l10n.aiStageCheckingAnswers,
  'preparing_practice' => l10n.aiStagePreparing,
  _ => l10n.aiStageWaiting,
};

class AiOperationRunner {
  AiOperationRunner({required this.ai, required this.store});

  final StudyAiRepository ai;
  final StudyAiStore store;

  static String newOperationKey(AiFeature feature) =>
      '${feature.name}-${DateTime.now().toUtc().microsecondsSinceEpoch}';

  Future<AiQuote> quote(AiFeature feature, Map<String, Object?> payload) async {
    try {
      return await ai.quote(feature, payload);
    } on AppFailure catch (error) {
      throw AiFlowException(
        error.isOffline ? AiFailureKind.offline : aiFailureFromCode(error.code),
        code: error.code,
      );
    }
  }

  Future<AiOperation> submit({
    required AiFeature feature,
    required AiQuote quote,
    required String operationKey,
    required Map<String, Object?> payload,
  }) async {
    await store.savePendingAiOperation(
      operationKey: operationKey,
      feature: feature,
      request: payload,
      status: PendingAiStatus.submitted,
      quoteReference: quote.id,
    );
    try {
      final AiOperation operation = await ai.submit(
        feature,
        quoteId: quote.id,
        operationKey: operationKey,
        payload: payload,
      );
      await _record(operationKey, operation);
      return operation;
    } on AppFailure catch (error) {
      if (error.isOffline) {
        try {
          final AiOperation recovered = await ai.operationByKey(
            operationKey,
            feature,
          );
          await _record(operationKey, recovered);
          return recovered;
        } on AppFailure {
          // Keep the pending row; the student can resume checking.
        }
      }
      throw AiFlowException(
        error.isOffline ? AiFailureKind.offline : aiFailureFromCode(error.code),
        code: error.code,
      );
    }
  }

  Future<AiOperation> refresh({
    required AiFeature feature,
    required String operationKey,
  }) async {
    try {
      final AiOperation operation = await ai.operationByKey(
        operationKey,
        feature,
      );
      await _record(operationKey, operation);
      return operation;
    } on AppFailure catch (error) {
      throw AiFlowException(
        error.isOffline ? AiFailureKind.offline : aiFailureFromCode(error.code),
        code: error.code,
      );
    }
  }

  /// Polls the server-side operation. A timeout is never reported as a failure:
  /// the pending row stays open and the student resumes checking later.
  Future<AiOperation> wait({
    required AiFeature feature,
    required String operationKey,
    void Function(AiOperation operation)? onUpdate,
    Duration interval = const Duration(seconds: 2),
    int attempts = 40,
  }) async {
    AiOperation operation = await refresh(
      feature: feature,
      operationKey: operationKey,
    );
    int tries = 0;
    while (operation.isPending && tries < attempts) {
      onUpdate?.call(operation);
      await Future<void>.delayed(interval);
      operation = await refresh(feature: feature, operationKey: operationKey);
      tries += 1;
    }
    if (operation.isPending) throw const AiFlowException(AiFailureKind.timeout);
    return operation;
  }

  /// Throws the server's own reason for a terminal failed operation.
  AiFlowException failureOf(AiOperation operation) => AiFlowException(
    aiFailureFromCode(operation.errorCode),
    code: operation.errorCode,
  );

  Future<void> _record(String operationKey, AiOperation operation) =>
      store.updatePendingAiOperation(
        operationKey,
        status: switch (operation.status) {
          AiOperationStatus.succeeded => PendingAiStatus.ready,
          AiOperationStatus.failed => PendingAiStatus.failed,
          _ => PendingAiStatus.submitted,
        },
        serverOperationId: operation.id,
        serverResultId: operation.resultId,
      );
}
