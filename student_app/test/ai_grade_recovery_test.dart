import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:student_app/core/config/constants.dart';
import 'package:student_app/core/errors/error_codes.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/network/api_client.dart';
import 'package:student_app/core/storage/cache_store.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/features/materials/data/api_materials_repository.dart';
import 'package:student_app/features/materials/domain/material_models.dart';
import 'package:student_app/features/practice/data/api_practice_repository.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';

class _MockApi extends Mock implements ApiClient {}

class _MockCache extends Mock implements CacheStore {}

class _MockScope extends Mock implements UserScope {}

AnswerRecord _stored({
  MarkingStatus status = MarkingStatus.marked,
  bool inflight = false,
}) => AnswerRecord(
  id: 'a1',
  questionId: 'q1',
  markingStatus: status,
  correct: status == MarkingStatus.marked ? false : null,
  awardedMarks: status == MarkingStatus.marked ? 2.5 : null,
  attemptsCount: 1,
  answeredAt: null,
  answer: 'إجابة الطالب',
  markingMethod: 'ai_rubric',
  aiFeedback: status == MarkingStatus.marked ? 'ينقصك تعريف المصطلح.' : null,
  missingPoints: status == MarkingStatus.marked
      ? const <String>['تعريف المصطلح']
      : const <String>[],
  aiInflight: inflight,
);

Map<String, Object?> _attemptJson(AnswerRecord record) => <String, Object?>{
  'attempt': <String, Object?>{'id': 'att1', 'exam_id': 'e1', 'status': 'open'},
  'answers': <Map<String, Object?>>[record.toJson()],
};

Map<String, Object?> _runJson({
  String status = 'succeeded',
  String? errorCode,
}) => <String, Object?>{
  'operation_id': 'op1',
  'operation_key': 'generation-key-0001',
  'feature': 'generation',
  'status': status,
  'stage': 'done',
  'error_code': errorCode,
  'credits_charged': 0,
  'result': status == 'succeeded'
      ? <String, Object?>{'job_id': 'gen1', 'exam_id': 'e1'}
      : null,
};

void main() {
  late _MockApi api;
  late ApiPracticeRepository practice;
  late ApiMaterialsRepository materials;

  setUp(() {
    api = _MockApi();
    practice = ApiPracticeRepository(api, _MockCache(), _MockScope());
    materials = ApiMaterialsRepository(api);
  });

  group('AI grading recovery', () {
    test('waits longer than the server AI timeout on the grade call', () async {
      when(
        () => api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'status': 'marked',
          'credits_charged': 1,
          'awarded_marks': 4,
        },
      );
      await practice.aiGrade('att1', 'a1');
      verify(
        () => api.postJson(
          ApiPaths.answerAiGrade('a1'),
          receiveTimeout: Limits.aiGradeTimeout,
        ),
      ).called(1);
      expect(Limits.aiGradeTimeout, greaterThan(const Duration(seconds: 120)));
    });

    test(
      'a timeout recovers the stored marked result instead of failing',
      () async {
        when(
          () =>
              api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
        ).thenThrow(const AppFailure.timeout());
        when(
          () => api.getJson(ApiPaths.attempt('att1')),
        ).thenAnswer((_) async => _attemptJson(_stored()));

        final AiGradeOutcome outcome = await practice.aiGrade('att1', 'a1');

        expect(outcome.replayed, isTrue);
        expect(outcome.creditsCharged, 0);
        expect(outcome.awardedMarks, 2.5);
        expect(outcome.feedback, 'ينقصك تعريف المصطلح.');
        expect(outcome.missingPoints, <String>['تعريف المصطلح']);
      },
    );

    test('ANSWER_ALREADY_MARKED recovers the stored result for free', () async {
      when(
        () => api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
      ).thenThrow(
        AppFailure.api(code: ErrorCodes.answerAlreadyMarked, status: 409),
      );
      when(
        () => api.getJson(ApiPaths.attempt('att1')),
      ).thenAnswer((_) async => _attemptJson(_stored()));

      final AiGradeOutcome outcome = await practice.aiGrade('att1', 'a1');

      expect(outcome.replayed, isTrue);
      expect(outcome.creditsCharged, 0);
      expect(outcome.awardedMarks, 2.5);
    });

    test(
      'a timeout while the server is still marking surfaces AI_IN_FLIGHT, not a lost payment',
      () async {
        when(
          () =>
              api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
        ).thenThrow(const AppFailure.timeout());
        when(() => api.getJson(ApiPaths.attempt('att1'))).thenAnswer(
          (_) async => _attemptJson(
            _stored(status: MarkingStatus.pendingAi, inflight: true),
          ),
        );

        await expectLater(
          practice.aiGrade('att1', 'a1'),
          throwsA(
            isA<AppFailure>().having(
              (AppFailure f) => f.code,
              'code',
              ErrorCodes.aiInFlight,
            ),
          ),
        );
      },
    );

    test(
      'a real block (insufficient credits) is rethrown without a recovery fetch',
      () async {
        when(
          () =>
              api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
        ).thenThrow(
          AppFailure.api(code: ErrorCodes.insufficientCredits, status: 402),
        );

        await expectLater(
          practice.aiGrade('att1', 'a1'),
          throwsA(
            isA<AppFailure>().having(
              (AppFailure f) => f.code,
              'code',
              ErrorCodes.insufficientCredits,
            ),
          ),
        );
        verifyNever(() => api.getJson(any()));
      },
    );

    test(
      'a timeout with an unreachable attempt still reports in-flight, never a lost payment',
      () async {
        when(
          () =>
              api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
        ).thenThrow(const AppFailure.timeout());
        when(
          () => api.getJson(ApiPaths.attempt('att1')),
        ).thenThrow(const AppFailure.network());

        await expectLater(
          practice.aiGrade('att1', 'a1'),
          throwsA(
            isA<AppFailure>().having(
              (AppFailure f) => f.code,
              'code',
              ErrorCodes.aiInFlight,
            ),
          ),
        );
      },
    );
  });

  group('model-answer preference', () {
    test('stores the reveal choice on the attempt via PATCH', () async {
      when(
        () => api.patchJson(
          ApiPaths.attemptModelAnswer('att1'),
          body: <String, Object?>{'show': true},
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'attempt': <String, Object?>{
            'id': 'att1',
            'exam_id': 'e1',
            'status': 'open',
            'show_model_answer': true,
            'ai_marking_credits': 2,
          },
        },
      );

      final Attempt attempt = await practice.setModelAnswer('att1', true);

      expect(attempt.showModelAnswer, isTrue);
      expect(attempt.aiMarkingCredits, 2);
      verify(
        () => api.patchJson(
          ApiPaths.attemptModelAnswer('att1'),
          body: <String, Object?>{'show': true},
        ),
      ).called(1);
    });
  });

  group('generation recovery', () {
    test(
      'starts the run with a stable operation key and the AI timeout',
      () async {
        when(
          () => api.postJson(
            any(),
            body: any(named: 'body'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).thenAnswer((_) async => _runJson());
        final GenerationRun run = await materials.startGeneration(
          'm1',
          count: 5,
          operationKey: 'generation-key-0001',
        );
        verify(
          () => api.postJson(
            ApiPaths.aiGenerations,
            body: <String, Object?>{
              'materialId': 'm1',
              'count': 5,
              'operationKey': 'generation-key-0001',
            },
            receiveTimeout: Limits.aiGenerationTimeout,
          ),
        ).called(1);
        expect(run.isSucceeded, isTrue);
        expect(run.jobId, 'gen1');
        expect(Limits.aiGenerationTimeout, greaterThan(Limits.aiGradeTimeout));
      },
    );

    test(
      'a lost response resumes the same run by key instead of starting another',
      () async {
        when(
          () => api.postJson(
            any(),
            body: any(named: 'body'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).thenThrow(const AppFailure.network());
        when(
          () => api.getJson(ApiPaths.aiGenerationRun('generation-key-0001')),
        ).thenAnswer((_) async => _runJson());

        final GenerationRun run = await materials.startGeneration(
          'm1',
          count: 5,
          operationKey: 'generation-key-0001',
        );

        expect(run.operationKey, 'generation-key-0001');
        expect(run.jobId, 'gen1');
      },
    );

    test(
      'a lost response with no recoverable run rethrows for a safe retry',
      () async {
        when(
          () => api.postJson(
            any(),
            body: any(named: 'body'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).thenThrow(const AppFailure.network());
        when(() => api.getJson(any())).thenThrow(const AppFailure.network());

        await expectLater(
          materials.startGeneration(
            'm1',
            count: 5,
            operationKey: 'generation-key-0001',
          ),
          throwsA(isA<AppFailure>()),
        );
      },
    );
  });
}
