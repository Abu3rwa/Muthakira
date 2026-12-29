import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/audio/sound_controller.dart';
import 'package:student_app/core/config/constants.dart';
import 'package:student_app/core/errors/error_codes.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/network/api_client.dart';
import 'package:student_app/core/network/connectivity_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/lesson_practice/data/api_exercise_repository.dart';
import 'package:student_app/features/lesson_practice/domain/exercise_models.dart';
import 'package:student_app/features/lesson_practice/domain/exercise_repository.dart';
import 'package:student_app/features/lesson_practice/presentation/exercise_result_screen.dart';
import 'package:student_app/features/lesson_practice/presentation/exercise_session_screen.dart';
import 'package:student_app/features/lesson_practice/presentation/exercise_session_view_model.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_library_sync.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';
import 'package:student_app/features/subjects/presentation/lesson_reader_screen.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';
import 'package:student_app/shared/widgets/primary_button.dart';

class _MockServices extends Mock implements AppServices {}

class _MockSound extends Mock implements SoundController {}

class _MockLocale extends Mock implements LocaleController {}

class _MockConnectivity extends Mock implements ConnectivityController {}

class _MockWallet extends Mock implements WalletController {}

class _MockPrefs extends Mock implements PrefsStore {}

class _MockApi extends Mock implements ApiClient {}

/// The session payload the server returns after a check has been stored.
Map<String, Object?> _gradedAttemptJson() => <String, Object?>{
  'attempt': <String, Object?>{
    'id': 'attempt-1',
    'lesson_id': 'lesson-1',
    'subject_id': 'subject-1',
    'status': 'open',
    'answers_count': 2,
    'correct_count': 1,
    'awarded_marks': 5,
    'total_marks': 6,
    'started_at': '2026-01-01T00:00:00.000Z',
  },
  'exercises': <Map<String, Object?>>[
    <String, Object?>{
      'id': 'ex-2',
      'lesson_id': 'lesson-1',
      'position': 2,
      'type': 'essay',
      'text': 'اشرح وظيفة النواة في الخلية.',
      'marks': 4,
      'marking_method': 'ai_rubric',
      'content_revision': 1,
      'updated_at': '2026-01-01T00:00:00.000Z',
    },
  ],
  'answers': <Map<String, Object?>>[
    <String, Object?>{
      'id': 'answer-ex-2',
      'exercise_id': 'ex-2',
      'answer': 'النواة تنظم نشاط الخلية.',
      'marking_status': 'marked',
      'correct': false,
      'awarded_marks': 3,
      'attempts_count': 1,
      'marking_method': 'ai_rubric',
      'ai_feedback': 'إجابة جيدة، ينقصها المثال.',
      'ai_missing_points': <String>['مثال'],
      'ai_criterion_scores': <Object?>[],
      'ai_inflight': false,
      'model_answer_revealed': false,
    },
  ],
  'ai_grading': <String, Object?>{'enabled': true, 'credits': 2},
};

List<LessonExercise> _exercises() => <LessonExercise>[
  LessonExercise(
    id: 'ex-1',
    portableId: 'managed-ex-1',
    lessonId: 'lesson-1',
    position: 1,
    type: 'mcq',
    text: 'ما عاصمة السودان؟',
    options: const <String>['الخرطوم', 'كسلا', 'دنقلا', 'بورتسودان'],
    marks: 2,
    updatedAt: DateTime.utc(2026),
  ),
  LessonExercise(
    id: 'ex-2',
    portableId: 'managed-ex-2',
    lessonId: 'lesson-1',
    position: 2,
    type: 'essay',
    text: 'اشرح وظيفة النواة في الخلية.',
    marks: 4,
    markingMethod: 'ai_rubric',
    updatedAt: DateTime.utc(2026),
  ),
];

/// A server stand-in that follows the same contract: objective answers are
/// marked free on submit, open answers wait for an explicitly consented check.
class _FakeExerciseRepository implements ExerciseRepository {
  _FakeExerciseRepository({
    this.failStart,
    this.raisePriceOnce = false,
    this.seed = const <ExerciseAnswer>[],
    this.batch = false,
  });

  final AppFailure? failStart;
  final bool raisePriceOnce;
  final List<ExerciseAnswer> seed;

  /// Batch sessions mark every open answer once at the end; the default fake
  /// keeps the per-answer sessions an older install resumes.
  final bool batch;

  final List<String> calls = <String>[];
  final Map<String, ExerciseAnswer> answers = <String, ExerciseAnswer>{};
  int starts = 0;
  int aiGrades = 0;
  bool consent = false;
  bool closed = false;
  String? lastStartLessonId;
  AiGradingMode? lastStartMode;
  int batchGrades = 0;
  AiBatchState batchState = AiBatchState.idle;
  bool _priceRaised = false;

  LessonExercise get essay => _exercises().last;

  ExerciseAttempt _attempt() => ExerciseAttempt(
    id: 'attempt-1',
    lessonId: 'lesson-1',
    subjectId: 'subject-1',
    status: closed ? 'closed' : 'open',
    answersCount: answers.length,
    correctCount: answers.values
        .where((ExerciseAnswer answer) => answer.correct == true)
        .length,
    awardedMarks: answers.values.fold<double>(
      0,
      (double total, ExerciseAnswer answer) =>
          total + (answer.awardedMarks ?? 0),
    ),
    totalMarks: 6,
    startedAt: DateTime.utc(2026),
    aiMarkingConsent: consent,
    aiMarkingCredits: consent ? (batch ? 5 : 2) : null,
    aiGradingMode: batch ? AiGradingMode.batch : AiGradingMode.perAnswer,
    aiBatch: batchState,
  );

  ExerciseSessionView _view() {
    for (final ExerciseAnswer seeded in seed) {
      answers.putIfAbsent(seeded.exerciseId, () => seeded);
    }
    return ExerciseSessionView(
      attempt: _attempt(),
      exercises: _exercises(),
      answers: answers.values.toList(growable: false),
      aiGrading: const AiMarkingOffer(enabled: true, credits: 2),
      aiGradingBatch: const AiMarkingOffer(enabled: true, credits: 5),
    );
  }

  @override
  Future<ExerciseSessionView> start(
    String lessonId, {
    bool aiMarking = false,
    AiGradingMode aiGradingMode = AiGradingMode.batch,
  }) async {
    starts += 1;
    calls.add('start');
    lastStartLessonId = lessonId;
    lastStartMode = aiGradingMode;
    final AppFailure? failure = failStart;
    if (failure != null) throw failure;
    for (final ExerciseAnswer answer in seed) {
      answers.putIfAbsent(answer.exerciseId, () => answer);
    }
    return _view();
  }

  @override
  Future<ExerciseSessionView> fetch(String attemptId) async => _view();

  @override
  Future<ExerciseAttempt> setAiMarking(
    String attemptId, {
    required bool enabled,
  }) async {
    calls.add('consent:$enabled');
    consent = enabled;
    return _attempt();
  }

  @override
  Future<ExerciseAttempt> close(String attemptId) async {
    calls.add('close');
    closed = true;
    return _attempt();
  }

  @override
  Future<ExerciseSubmitResult> submit(
    String attemptId, {
    required String exerciseId,
    required Object answer,
  }) async {
    final LessonExercise exercise = _exercises().firstWhere(
      (LessonExercise item) => item.id == exerciseId,
    );
    final bool right = answer == 'أ';
    final ExerciseAnswer stored = exercise.isObjective
        ? ExerciseAnswer(
            id: 'answer-$exerciseId',
            exerciseId: exerciseId,
            markingStatus: MarkingStatus.marked,
            attemptsCount: 1,
            answer: answer,
            correct: right,
            awardedMarks: right ? exercise.marks : 0,
            markingMethod: 'auto_exact',
            key: 'أ',
          )
        : ExerciseAnswer(
            id: 'answer-$exerciseId',
            exerciseId: exerciseId,
            markingStatus: MarkingStatus.pendingAi,
            attemptsCount: 1,
            answer: answer,
            markingMethod: 'ai_rubric',
          );
    answers[exerciseId] = stored;
    return ExerciseSubmitResult(
      answer: stored,
      feedback: stored.feedback,
      attempt: _attempt(),
    );
  }

  @override
  Future<ExerciseReveal> reveal(String answerId) async => const ExerciseReveal(
    modelAnswer: 'نموذج الإجابة',
    explanation: 'التوضيح',
  );

  @override
  Future<ExerciseRetry> retry(String answerId) async {
    calls.add('retry');
    final ExerciseAnswer current = answers.values.firstWhere(
      (ExerciseAnswer answer) => answer.id == answerId,
    );
    if (!current.marked) return ExerciseRetry(answer: current, retried: false);
    final ExerciseAnswer reopened = current.copyWith(retryOpen: true);
    answers[reopened.exerciseId] = reopened;
    return ExerciseRetry(answer: reopened, retried: true);
  }

  @override
  Future<void> reportGrade(String answerId, String reason) async {
    calls.add('report:$reason');
  }

  @override
  Future<ExerciseGradeResult> aiGrade(String attemptId, String answerId) async {
    aiGrades += 1;
    calls.add('grade');
    if (!consent) {
      throw AppFailure.api(
        code: ErrorCodes.aiMarkingConsentRequired,
        status: 403,
      );
    }
    if (raisePriceOnce && !_priceRaised) {
      _priceRaised = true;
      throw AppFailure.api(
        code: ErrorCodes.aiMarkingRenewalRequired,
        status: 409,
      );
    }
    final ExerciseAnswer current = answers.values.firstWhere(
      (ExerciseAnswer answer) => answer.id == answerId,
    );
    final ExerciseAnswer graded = current.copyWith(
      markingStatus: MarkingStatus.marked,
      correct: false,
      awardedMarks: 3,
      aiFeedback: 'إجابة جيدة، ينقصها المثال.',
      missingPoints: const <String>['مثال'],
    );
    answers[graded.exerciseId] = graded;
    return ExerciseGradeResult(
      outcome: const AiGradeOutcome(
        creditsCharged: 2,
        awardedMarks: 3,
        correct: false,
        feedback: 'إجابة جيدة، ينقصها المثال.',
        missingPoints: <String>['مثال'],
      ),
      answer: graded,
      attempt: _attempt(),
    );
  }

  @override
  Future<ExerciseBatchGradeResult> gradeBatch(String attemptId) async {
    batchGrades += 1;
    calls.add('gradeBatch');
    final List<ExerciseAnswer> open = answers.values
        .where((ExerciseAnswer answer) => !answer.marked)
        .toList(growable: false);
    for (final ExerciseAnswer answer in open) {
      answers[answer.exerciseId] = ExerciseAnswer(
        id: answer.id,
        exerciseId: answer.exerciseId,
        markingStatus: MarkingStatus.marked,
        attemptsCount: answer.attemptsCount,
        answer: answer.answer,
        correct: false,
        awardedMarks: 3,
        markingMethod: 'ai_rubric',
        aiFeedback: 'إجابة جيدة، ينقصها المثال.',
        aiBatch: const AnswerBatchState(status: 'marked'),
      );
    }
    batchState = AiBatchState(
      status: 'graded',
      priceCredits: 5,
      totalOpen: open.length,
      gradedCount: open.length,
      charged: true,
    );
    return ExerciseBatchGradeResult(
      attempt: _attempt(),
      batch: batchState,
      started: true,
    );
  }
}

const ExerciseAnswer _markedFirst = ExerciseAnswer(
  id: 'answer-ex-1',
  exerciseId: 'ex-1',
  markingStatus: MarkingStatus.marked,
  attemptsCount: 1,
  answer: 'أ',
  correct: true,
  awardedMarks: 2,
  markingMethod: 'auto_exact',
);

/// A stored AI verdict on the open exercise, below full marks.
const ExerciseAnswer _gradedEssay = ExerciseAnswer(
  id: 'answer-ex-2',
  exerciseId: 'ex-2',
  markingStatus: MarkingStatus.marked,
  attemptsCount: 1,
  answer: 'النواة تنظم نشاط الخلية.',
  correct: false,
  awardedMarks: 3,
  markingMethod: 'ai_rubric',
  aiFeedback: 'إجابة جيدة، ينقصها المثال.',
  missingPoints: <String>['مثال'],
);

/// One published lesson that carries two textbook exercises.
class _ExerciseLibrary implements StudyLibrarySource {
  const _ExerciseLibrary();

  @override
  Future<List<RemoteSubject>> fetchLibrary() async => const <RemoteSubject>[
    RemoteSubject(
      id: 'subject-bio',
      classLevel: '3',
      academicYear: '2026',
      name: 'الأحياء',
      language: 'ar',
      subjectFamily: 'biology',
      units: <RemoteUnit>[
        RemoteUnit(
          id: 'unit-1',
          name: 'الوحدة الأولى',
          position: 1,
          lessons: <RemoteLesson>[
            RemoteLesson(
              id: 'lesson-cells',
              name: 'الخلية',
              position: 1,
              content: 'الخلية هي وحدة بناء الكائن الحي.',
              topicKeys: <String>['cell'],
              revision: 1,
              exercises: <RemoteExercise>[
                RemoteExercise(
                  id: 'ex-1',
                  lessonId: 'lesson-cells',
                  position: 1,
                  type: 'mcq',
                  text: 'ما عاصمة السودان؟',
                  options: <String>['الخرطوم', 'كسلا', 'دنقلا', 'بورتسودان'],
                  marks: 2,
                ),
                RemoteExercise(
                  id: 'ex-2',
                  lessonId: 'lesson-cells',
                  position: 2,
                  type: 'essay',
                  text: 'اشرح وظيفة النواة في الخلية.',
                  marks: 4,
                  markingMethod: 'ai_rubric',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ];
}

void main() {
  late _MockServices services;
  late _MockLocale locale;
  late _MockConnectivity connectivity;
  late _MockWallet wallet;
  late _MockSound sound;
  late _MockPrefs prefs;

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    connectivity = _MockConnectivity();
    wallet = _MockWallet();
    sound = _MockSound();
    prefs = _MockPrefs();
    when(() => services.locale).thenReturn(locale);
    when(() => services.connectivity).thenReturn(connectivity);
    when(() => services.wallet).thenReturn(wallet);
    when(() => services.sound).thenReturn(sound);
    when(() => services.prefs).thenReturn(prefs);
    when(() => locale.languageCode).thenReturn('ar');
    when(() => connectivity.isOffline).thenReturn(false);
    when(() => wallet.refresh()).thenAnswer((_) async {});
    when(() => prefs.stateFor(any())).thenReturn(null);
  });

  group('exercise session view model', () {
    ExerciseSessionViewModel build(_FakeExerciseRepository repository) =>
        ExerciseSessionViewModel(repository: repository, lessonId: 'lesson-1');

    test(
      'load opens a session and resumes at the first unanswered exercise',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository(
          seed: const <ExerciseAnswer>[_markedFirst],
        );
        final ExerciseSessionViewModel vm = build(repository);
        await vm.load();

        expect(vm.status, ExerciseSessionStatus.ready);
        expect(vm.exercises.length, 2);
        expect(vm.index, 1, reason: 'the first exercise is already answered');
        expect(vm.attempt!.aiMarkingConsent, isFalse);
        expect(repository.starts, 1);
        vm.dispose();
      },
    );

    test(
      'a local lesson row starts the platform lesson, not the device id',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository();
        final ExerciseSessionViewModel vm = ExerciseSessionViewModel(
          repository: repository,
          lessonId: 'local-32-hex-row',
          resolveLessonId: () async => 'lesson-cells',
        );
        await vm.load();

        expect(vm.status, ExerciseSessionStatus.ready);
        expect(repository.lastStartLessonId, 'lesson-cells');
        vm.dispose();
      },
    );

    test(
      'a lesson without a platform id reports no exercises instead of sending the device id',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository();
        final ExerciseSessionViewModel vm = ExerciseSessionViewModel(
          repository: repository,
          lessonId: 'local-32-hex-row',
          resolveLessonId: () async => null,
        );
        await vm.load();

        expect(vm.status, ExerciseSessionStatus.failed);
        expect(vm.failure!.code, ErrorCodes.lessonHasNoExercises);
        expect(repository.starts, 0);
        vm.dispose();
      },
    );

    test(
      'a failed start surfaces the server failure instead of an empty session',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository(
          failStart: AppFailure.api(
            code: ErrorCodes.lessonHasNoExercises,
            status: 409,
          ),
        );
        final ExerciseSessionViewModel vm = build(repository);
        await vm.load();

        expect(vm.status, ExerciseSessionStatus.failed);
        expect(vm.failure!.code, ErrorCodes.lessonHasNoExercises);
        vm.dispose();
      },
    );

    test(
      'an objective answer is marked immediately and scores at once',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository();
        final ExerciseSessionViewModel vm = build(repository);
        await vm.load();
        await vm.submit(vm.exercises.first, 'أ');

        final ExerciseAnswer answer = vm.answerFor('ex-1')!;
        expect(answer.marked, isTrue);
        expect(answer.awardedMarks, 2);
        expect(vm.awardedMarks, 2);
        expect(vm.pendingCount, 0);
        expect(
          repository.aiGrades,
          0,
          reason: 'objective answers never cost a check',
        );
        vm.dispose();
      },
    );

    test(
      'an open answer stays pending until the student asks for a check',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository();
        final ExerciseSessionViewModel vm = build(repository);
        await vm.load();
        await vm.submit(vm.exercises.last, 'النواة تنظم نشاط الخلية.');

        expect(vm.answerFor('ex-2')!.pendingAi, isTrue);
        expect(vm.pendingCount, 1);
        expect(vm.allAnswered, isFalse);

        final AiGradeOutcome outcome = await vm.grade('answer-ex-2');
        expect(outcome.awardedMarks, 3);
        expect(vm.pendingCount, 0);
        expect(vm.awardedMarks, 3);
        expect(repository.calls, <String>['start', 'consent:true', 'grade']);
        vm.dispose();
      },
    );

    test(
      'the check records consent first and re-agrees a price rise exactly once',
      () async {
        final _FakeExerciseRepository repository = _FakeExerciseRepository(
          raisePriceOnce: true,
        );
        final ExerciseSessionViewModel vm = build(repository);
        await vm.load();
        await vm.submit(vm.exercises.last, 'النواة تنظم نشاط الخلية.');

        final AiGradeOutcome outcome = await vm.grade('answer-ex-2');
        expect(outcome.awardedMarks, 3);
        expect(
          repository.aiGrades,
          2,
          reason: 'one renewed attempt, never a loop',
        );
        expect(
          repository.calls
              .where((String call) => call == 'consent:true')
              .length,
          2,
        );
        expect(vm.pendingCount, 0);
        vm.dispose();
      },
    );

    test('revealing the model answer attaches it to that one answer', () async {
      final _FakeExerciseRepository repository = _FakeExerciseRepository();
      final ExerciseSessionViewModel vm = build(repository);
      await vm.load();
      await vm.submit(vm.exercises.last, 'النواة تنظم نشاط الخلية.');
      await vm.grade('answer-ex-2');

      await vm.reveal('answer-ex-2');
      final ExerciseAnswer answer = vm.answerFor('ex-2')!;
      expect(answer.modelAnswerRevealed, isTrue);
      expect(answer.modelAnswer, 'نموذج الإجابة');
      expect(vm.answerFor('ex-1'), isNull, reason: 'the reveal is per answer');
      vm.dispose();
    });

    test('retry reopens a marked answer without losing the old mark', () async {
      final _FakeExerciseRepository repository = _FakeExerciseRepository(
        seed: const <ExerciseAnswer>[_markedFirst, _gradedEssay],
      );
      final ExerciseSessionViewModel vm = build(repository);
      await vm.load();

      final ExerciseRetry retry = await vm.retry('answer-ex-2');
      expect(retry.retried, isTrue);
      expect(vm.answerFor('ex-2')!.retryOpen, isTrue);
      expect(
        vm.answerFor('ex-2')!.awardedMarks,
        3,
        reason: 'the old mark stays until the new answer is submitted',
      );
      vm.dispose();
    });

    test('reporting sends the answer id and the reason', () async {
      final _FakeExerciseRepository repository = _FakeExerciseRepository(
        seed: const <ExerciseAnswer>[_markedFirst, _gradedEssay],
      );
      final ExerciseSessionViewModel vm = build(repository);
      await vm.load();

      await vm.report('answer-ex-2', 'الدرجة غير عادلة');
      expect(repository.calls, contains('report:الدرجة غير عادلة'));
      vm.dispose();
    });

    test('finish closes the session and restart opens a fresh one', () async {
      final _FakeExerciseRepository repository = _FakeExerciseRepository(
        seed: const <ExerciseAnswer>[_markedFirst],
      );
      final ExerciseSessionViewModel vm = build(repository);
      await vm.load();
      await vm.finish();

      expect(vm.finished, isTrue);
      expect(repository.closed, isTrue);

      await vm.restart();
      expect(vm.finished, isFalse);
      expect(repository.starts, 2);
      vm.dispose();
    });
  });

  group('exercise session screen', () {
    late _FakeExerciseRepository repository;
    late StudyDatabase database;
    late LocalStudyRepository library;
    late Lesson lesson;

    Future<void> pumpSession(
      WidgetTester tester, {
      String language = 'ar',
      double width = 390,
      double height = 900,
      double scale = 1,
      bool dark = false,
    }) async {
      tester.view.physicalSize = Size(width, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final GoRouter router = GoRouter(
        initialLocation: '/practice',
        routes: <RouteBase>[
          GoRoute(
            path: '/practice',
            builder: (_, _) => ExerciseSessionScreen(
              subjectId: 'subject-1',
              lessonId: lesson.id,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: <Provider<Object>>[
            Provider<AppServices>.value(value: services),
            Provider<Formatters>.value(value: const Formatters()),
          ],
          child: MaterialApp.router(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    AppLocalizations l10nOf(WidgetTester tester) =>
        AppLocalizations.of(tester.element(find.byType(ExerciseSessionScreen)));

    /// The session is one long scroll view, so a control near the end is only
    /// built once the test scrolls to it.
    Future<void> scrollTo(WidgetTester tester, Finder target) async {
      await tester.scrollUntilVisible(
        target,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ExerciseSessionScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    setUp(() async {
      database = StudyDatabase(NativeDatabase.memory());
      final StudyAccess access = StudyAccess()
        ..signIn(const StudyOwner(environmentId: 'test-env', userId: 'user-a'));
      library = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        remote: const _ExerciseLibrary(),
      );
      await library.syncLibrary();
      lesson = (await library.findLessonByPortableId(
        '${managedPortablePrefix}lesson-cells',
      ))!;
      repository = _FakeExerciseRepository();
      when(() => services.exerciseRepository).thenReturn(repository);
      when(() => services.studyRepository).thenReturn(library);
    });

    tearDown(() => database.close());

    testWidgets(
      'the session marks an objective answer, then checks an open one on submit',
      (tester) async {
        await pumpSession(tester);
        expect(
          repository.lastStartLessonId,
          'lesson-cells',
          reason: 'the server knows the platform id, not the device row id',
        );
        final AppLocalizations l10n = l10nOf(tester);

        // The one session switch lives in the header and starts off; turning
        // it on is the only agreement the paid check needs.
        expect(
          find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOff}'),
          findsOneWidget,
        );
        await tester.tap(
          find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOff}'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();
        expect(repository.consent, isTrue);

        expect(find.text('اشرح وظيفة النواة في الخلية.'), findsNothing);
        expect(find.text('ما عاصمة السودان؟'), findsOneWidget);
        expect(find.text(l10n.exerciseProgress(1, 2)), findsOneWidget);

        await tester.tap(find.text('الخرطوم'));
        await tester.pump();
        await tester.tap(find.text(l10n.exerciseSubmit));
        await tester.pumpAndSettle();
        expect(find.text(l10n.correct), findsOneWidget);
        verify(() => sound.playAnswer(true)).called(1);

        await tester.tap(find.text(l10n.nextQuestion));
        await tester.pumpAndSettle();
        expect(find.text('اشرح وظيفة النواة في الخلية.'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).first,
          'النواة تنظم نشاط الخلية.',
        );
        await tester.tap(find.text(l10n.exerciseSubmitAndCheck));
        await tester.pumpAndSettle();
        verify(() => sound.playAnswer(null)).called(1);
        expect(
          repository.aiGrades,
          1,
          reason: 'the session switch is the agreement, so no second tap',
        );
        expect(find.text('إجابة جيدة، ينقصها المثال.'), findsOneWidget);
        expect(find.text(l10n.pendingAi), findsNothing);

        expect(
          find.widgetWithText(PrimaryButton, l10n.exerciseFinish),
          findsOneWidget,
        );
        await tester.tap(find.text(l10n.exerciseFinish));
        await tester.pumpAndSettle();
        expect(find.text(l10n.finalScore), findsOneWidget);
        const Formatters fmt = Formatters();
        expect(
          find.text(l10n.scoreOf(fmt.marks(5), fmt.marks(6))),
          findsOneWidget,
        );
        expect(find.text(l10n.answeredCount(2)), findsOneWidget);
        expect(repository.closed, isTrue);
        verify(() => sound.playComplete()).called(1);
      },
    );

    testWidgets('one session switch, off by default; its description follows', (
      tester,
    ) async {
      await pumpSession(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(
        find.byType(SwitchListTile),
        findsNothing,
        reason: 'the switch is session-level, not repeated on every card',
      );
      await tester.tap(
        find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOff}'),
      );
      await tester.pumpAndSettle();

      final SwitchListTile tile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(tile.value, isFalse);
      expect(find.text(l10n.exerciseAiSwitchSubtitle), findsOneWidget);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(repository.consent, isTrue);
      expect(repository.calls, contains('consent:true'));
      expect(find.byType(SwitchListTile), findsNothing);

      await tester.tap(
        find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOn}'),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.textContaining(l10n.exerciseAiSwitchOn), findsOneWidget);
      expect(
        find.textContaining(l10n.aiQuoteCredits(const Formatters().integer(2))),
        findsOneWidget,
      );
    });

    testWidgets('a marked answer can be retried and its grade reported', (
      tester,
    ) async {
      repository = _FakeExerciseRepository(
        seed: const <ExerciseAnswer>[_markedFirst, _gradedEssay],
      );
      when(() => services.exerciseRepository).thenReturn(repository);
      await pumpSession(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text('اشرح وظيفة النواة في الخلية.'), findsOneWidget);
      await scrollTo(tester, find.text(l10n.exerciseReportGrade));
      await tester.tap(find.text(l10n.exerciseReportGrade));
      await tester.pumpAndSettle();
      expect(find.text(l10n.exerciseReportHint), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, l10n.confirm),
            )
            .onPressed,
        isNull,
        reason: 'a report needs a reason first',
      );

      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'الدرجة غير عادلة',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, l10n.confirm));
      await tester.pumpAndSettle();
      expect(repository.calls, contains('report:الدرجة غير عادلة'));
      expect(find.text(l10n.exerciseReportSent), findsOneWidget);

      await scrollTo(tester, find.text(l10n.exerciseRetry));
      await tester.tap(find.text(l10n.exerciseRetry));
      await tester.pumpAndSettle();
      expect(repository.calls, contains('retry'));
      expect(find.text(l10n.exerciseRetryNote), findsOneWidget);
      expect(
        find.byType(TextField),
        findsOneWidget,
        reason: 'the form reopens for the new answer',
      );
    });

    testWidgets(
      'offline, the paid check says why instead of failing silently',
      (tester) async {
        when(() => connectivity.isOffline).thenReturn(true);
        repository = _FakeExerciseRepository(
          seed: <ExerciseAnswer>[
            const ExerciseAnswer(
              id: 'answer-ex-2',
              exerciseId: 'ex-2',
              markingStatus: MarkingStatus.pendingAi,
              attemptsCount: 1,
              answer: 'النواة تنظم نشاط الخلية.',
              markingMethod: 'ai_rubric',
            ),
          ],
        );
        when(() => services.exerciseRepository).thenReturn(repository);
        await pumpSession(tester);
        final AppLocalizations l10n = l10nOf(tester);

        // The one switch has to be on before any paid check is offered.
        await tester.tap(
          find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOff}'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(SwitchListTile));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.nextQuestion));
        await tester.pumpAndSettle();
        expect(find.text('اشرح وظيفة النواة في الخلية.'), findsOneWidget);
        await scrollTo(
          tester,
          find.widgetWithText(SecondaryButton, l10n.exerciseCheckNow),
        );
        expect(find.text(l10n.aiOfflineNotice), findsOneWidget);
        final SecondaryButton button = tester.widget<SecondaryButton>(
          find.widgetWithText(SecondaryButton, l10n.exerciseCheckNow),
        );
        expect(button.onPressed, isNull);
      },
    );

    testWidgets('the session fits 320-390dp in both languages and themes', (
      tester,
    ) async {
      for (final String language in <String>['ar', 'en']) {
        for (final double width in <double>[320, 360, 390]) {
          for (final double scale in <double>[1, 1.5]) {
            for (final bool dark in <bool>[false, true]) {
              repository = _FakeExerciseRepository();
              when(() => services.exerciseRepository).thenReturn(repository);
              when(() => locale.languageCode).thenReturn(language);
              await pumpSession(
                tester,
                language: language,
                width: width,
                scale: scale,
                dark: dark,
              );
              expect(
                find.byType(ExerciseSessionScreen),
                findsOneWidget,
                reason: '$language ${width}dp x$scale dark=$dark',
              );
            }
          }
        }
      }
    });
  });

  group('exercise AI check recovery', () {
    late _MockApi api;
    late ApiExerciseRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiExerciseRepository(api);
    });

    void stubCheck(Object error) {
      when(
        () => api.postJson(any(), receiveTimeout: any(named: 'receiveTimeout')),
      ).thenThrow(error);
    }

    test(
      'a timeout reads back the stored verdict instead of charging again',
      () async {
        stubCheck(const AppFailure.timeout());
        when(
          () => api.getJson(ApiPaths.exerciseAttempt('attempt-1')),
        ).thenAnswer((_) async => _gradedAttemptJson());

        final ExerciseGradeResult result = await repository.aiGrade(
          'attempt-1',
          'answer-ex-2',
        );

        expect(result.outcome.replayed, isTrue);
        expect(result.outcome.creditsCharged, 0);
        expect(result.outcome.awardedMarks, 3);
        expect(result.answer.marked, isTrue);
        verify(
          () => api.postJson(
            ApiPaths.exerciseAiGrade('answer-ex-2'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).called(1);
      },
    );

    test(
      'a timeout with nothing stored says the check is still running',
      () async {
        stubCheck(const AppFailure.timeout());
        when(
          () => api.getJson(ApiPaths.exerciseAttempt('attempt-1')),
        ).thenAnswer(
          (_) async => <String, Object?>{
            'attempt': <String, Object?>{'id': 'attempt-1'},
            'exercises': <Object?>[],
            'answers': <Object?>[],
          },
        );

        await expectLater(
          repository.aiGrade('attempt-1', 'answer-ex-2'),
          throwsA(
            isA<AppFailure>().having(
              (AppFailure failure) => failure.code,
              'code',
              ErrorCodes.aiInFlight,
            ),
          ),
        );
      },
    );

    test('an already-marked answer replays the stored result', () async {
      stubCheck(
        AppFailure.api(code: ErrorCodes.exerciseAlreadyMarked, status: 409),
      );
      when(
        () => api.getJson(ApiPaths.exerciseAttempt('attempt-1')),
      ).thenAnswer((_) async => _gradedAttemptJson());

      final ExerciseGradeResult result = await repository.aiGrade(
        'attempt-1',
        'answer-ex-2',
      );
      expect(result.outcome.replayed, isTrue);
      expect(result.outcome.feedback, 'إجابة جيدة، ينقصها المثال.');
    });
  });

  group('lesson reader practice tile', () {
    late StudyDatabase database;
    late LocalStudyRepository library;
    late Subject subject;
    late Lesson lesson;

    setUp(() async {
      database = StudyDatabase(NativeDatabase.memory());
      final StudyAccess access = StudyAccess()
        ..signIn(const StudyOwner(environmentId: 'test-env', userId: 'user-a'));
      library = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: const _ExerciseLibrary(),
      );
      await library.syncLibrary();
      subject = (await library.listSubjects()).single;
      lesson = (await library.findLessonByPortableId(
        '${managedPortablePrefix}lesson-cells',
      ))!;
      when(() => services.studyRepository).thenReturn(library);
    });

    tearDown(() => database.close());

    Future<void> pumpReader(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final GoRouter router = GoRouter(
        initialLocation: Routes.lessonOf(subject.id, lesson.id),
        routes: <RouteBase>[
          GoRoute(
            path: '/subjects/:id/lessons/:lessonId',
            builder: (_, GoRouterState state) => LessonReaderScreen(
              subjectId: state.pathParameters['id']!,
              lessonId: state.pathParameters['lessonId']!,
            ),
            routes: <RouteBase>[
              GoRoute(
                path: 'exercises',
                builder: (_, _) => const Scaffold(body: Text('EXERCISES')),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: <Provider<Object>>[
            Provider<AppServices>.value(value: services),
            Provider<Formatters>.value(value: const Formatters()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the reader offers the lesson exercises with their count', (
      tester,
    ) async {
      await pumpReader(tester);
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(LessonReaderScreen)),
      );
      expect(find.text(l10n.lessonPracticeOpen), findsOneWidget);
      expect(find.textContaining(l10n.lessonPracticeCount(2)), findsOneWidget);

      await tester.tap(find.text(l10n.lessonPracticeOpen));
      await tester.pumpAndSettle();
      expect(find.text('EXERCISES'), findsOneWidget);
    });

    testWidgets('offline, the exercises tile waits with a reason', (
      tester,
    ) async {
      when(() => connectivity.isOffline).thenReturn(true);
      await pumpReader(tester);
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(LessonReaderScreen)),
      );

      expect(find.text(l10n.lessonPracticeOffline), findsOneWidget);
      await tester.tap(find.text(l10n.lessonPracticeOpen));
      await tester.pumpAndSettle();
      expect(find.text('EXERCISES'), findsNothing);
    });
  });

  group('exercise batch session and result', () {
    late StudyDatabase database;
    late LocalStudyRepository library;
    late Lesson lesson;
    late Subject subject;
    late _FakeExerciseRepository repository;

    void use(_FakeExerciseRepository fake) {
      repository = fake;
      when(() => services.exerciseRepository).thenReturn(fake);
    }

    const ExerciseAnswer failedEssay = ExerciseAnswer(
      id: 'answer-ex-2',
      exerciseId: 'ex-2',
      markingStatus: MarkingStatus.pendingAi,
      attemptsCount: 1,
      answer: 'النواة تنظم نشاط الخلية.',
      markingMethod: 'ai_rubric',
      aiBatch: AnswerBatchState(status: 'failed', errorCode: 'AI_TIMEOUT'),
    );

    const ExerciseAnswer pendingEssay = ExerciseAnswer(
      id: 'answer-ex-2',
      exerciseId: 'ex-2',
      markingStatus: MarkingStatus.pendingAi,
      attemptsCount: 1,
      answer: 'النواة تنظم نشاط الخلية.',
      markingMethod: 'ai_rubric',
    );

    setUp(() async {
      database = StudyDatabase(NativeDatabase.memory());
      final StudyAccess access = StudyAccess()
        ..signIn(const StudyOwner(environmentId: 'test-env', userId: 'user-a'));
      library = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        remote: const _ExerciseLibrary(),
      );
      await library.syncLibrary();
      lesson = (await library.findLessonByPortableId(
        '${managedPortablePrefix}lesson-cells',
      ))!;
      subject = (await library.listSubjects()).first;
      when(() => services.studyRepository).thenReturn(library);
    });

    tearDown(() => database.close());

    Future<void> pumpSession(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final GoRouter router = GoRouter(
        initialLocation: '/practice',
        routes: <RouteBase>[
          GoRoute(
            path: '/practice',
            builder: (_, _) => ExerciseSessionScreen(
              subjectId: subject.id,
              lessonId: lesson.id,
            ),
          ),
          GoRoute(
            path: Routes.exerciseResult,
            builder: (_, _) => const Scaffold(body: Text('RESULT-STUB')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: <Provider<Object>>[
            Provider<AppServices>.value(value: services),
            Provider<Formatters>.value(value: const Formatters()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pumpResult(
      WidgetTester tester, {
      String language = 'ar',
      double width = 390,
      double scale = 1,
      bool dark = false,
      bool settle = true,
    }) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MultiProvider(
          providers: <Provider<Object>>[
            Provider<AppServices>.value(value: services),
            Provider<Formatters>.value(value: const Formatters()),
          ],
          child: MaterialApp(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (BuildContext context, Widget? child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: ExerciseResultScreen(
              subjectId: subject.id,
              lessonId: lesson.id,
              attemptId: 'attempt-1',
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    AppLocalizations l10nOf(WidgetTester tester) =>
        AppLocalizations.of(tester.element(find.byType(ExerciseResultScreen)));

    testWidgets(
      'finish closes the session, marks the open answers once, then opens the result',
      (tester) async {
        repository = _FakeExerciseRepository(
          batch: true,
          seed: const <ExerciseAnswer>[_markedFirst],
        )..consent = true;
        when(() => services.exerciseRepository).thenReturn(repository);
        await pumpSession(tester);
        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(ExerciseSessionScreen)),
        );

        expect(find.text('اشرح وظيفة النواة في الخلية.'), findsOneWidget);
        expect(
          find.text(l10n.exerciseSubmitAndCheck),
          findsNothing,
          reason: 'a batch session never checks one answer while answering',
        );
        expect(find.text(l10n.exerciseCheckNow), findsNothing);

        await tester.enterText(
          find.byType(TextField).first,
          'النواة تنظم نشاط الخلية.',
        );
        await tester.tap(find.text(l10n.exerciseSubmit));
        await tester.pumpAndSettle();
        expect(repository.aiGrades, 0);
        expect(find.text(l10n.batchQueuedLesson), findsOneWidget);
        expect(find.text(l10n.exerciseCheckNow), findsNothing);

        await tester.tap(find.text(l10n.exerciseFinish));
        await tester.pumpAndSettle();
        expect(find.text('RESULT-STUB'), findsOneWidget);
        expect(repository.calls, <String>['start', 'close', 'gradeBatch']);
        expect(repository.batchGrades, 1);
      },
    );

    testWidgets('the switch sheet quotes the flat price once', (tester) async {
      use(_FakeExerciseRepository(batch: true));
      await pumpSession(tester);
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(ExerciseSessionScreen)),
      );

      await tester.tap(
        find.text('${l10n.exerciseAiSettings}: ${l10n.exerciseAiOff}'),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.exerciseAiBatchSettingsHint), findsOneWidget);
      expect(
        find.text(
          l10n.aiBatchMarkingConsentBody(5, const Formatters().integer(5)),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'a graded result shows the final score, the credit line and both states',
      (tester) async {
        repository = _FakeExerciseRepository(
          batch: true,
          seed: const <ExerciseAnswer>[_markedFirst, _gradedEssay],
        )..consent = true;
        repository.batchState = const AiBatchState(
          status: 'graded',
          priceCredits: 5,
          totalOpen: 1,
          gradedCount: 1,
          charged: true,
        );
        use(repository);
        await pumpResult(tester);
        final AppLocalizations l10n = l10nOf(tester);
        const Formatters fmt = Formatters();

        expect(find.text('الخلية'), findsOneWidget);
        expect(
          find.textContaining(l10n.lessonPracticeCount(2)),
          findsOneWidget,
        );
        expect(find.text(l10n.finalScore), findsOneWidget);
        expect(
          find.textContaining(l10n.scoreOf(fmt.marks(5), fmt.marks(6))),
          findsWidgets,
        );
        expect(
          find.text(
            l10n.batchCreditFinal(1, l10n.batchCreditsAmount(5, fmt.integer(5))),
          ),
          findsOneWidget,
        );
        expect(
          find.text('${l10n.reviewChipCorrect} ${fmt.integer(1)}'),
          findsOneWidget,
        );
        expect(
          find.text('${l10n.reviewChipPartial} ${fmt.integer(1)}'),
          findsOneWidget,
        );
        expect(find.text(l10n.batchHowMarkedAuto), findsOneWidget);
        expect(find.text(l10n.batchHowMarkedAi), findsOneWidget);
        expect(find.text(l10n.batchHowMarkedBlank), findsNothing);
      },
    );

    testWidgets('a failed answer offers a free retry and charges nothing yet', (
      tester,
    ) async {
      repository = _FakeExerciseRepository(
        batch: true,
        seed: const <ExerciseAnswer>[_markedFirst, failedEssay],
      )..consent = true;
      repository.batchState = const AiBatchState(
        status: 'failed',
        priceCredits: 5,
        totalOpen: 1,
        failedCount: 1,
      );
      use(repository);
      await pumpResult(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text(l10n.provisionalScore), findsOneWidget);
      expect(find.text(l10n.batchFailedNote), findsOneWidget);
      expect(find.text(l10n.batchRetryAction), findsWidgets);
      expect(
        find.text(
          l10n.batchCreditPending(
            l10n.batchCreditsAmount(5, const Formatters().integer(5)),
          ),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.batchRetryAction).first);
      await tester.pumpAndSettle();
      expect(repository.calls, contains('gradeBatch'));
      expect(repository.batchGrades, 1);
      expect(find.text(l10n.batchFailedNote), findsNothing);
      expect(find.text(l10n.finalScore), findsOneWidget);
    });

    testWidgets('an unanswered exercise is shown as blank, never sent', (
      tester,
    ) async {
      repository = _FakeExerciseRepository(
        batch: true,
        seed: const <ExerciseAnswer>[_markedFirst],
      )..consent = true;
      repository.batchState = const AiBatchState(
        status: 'graded',
        priceCredits: 5,
      );
      use(repository);
      await pumpResult(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text(l10n.reviewBlankAnswerNote), findsWidgets);
      expect(find.text(l10n.batchHowMarkedBlank), findsWidgets);
      expect(
        find.text(
          l10n.batchCreditPending(
            l10n.batchCreditsAmount(5, const Formatters().integer(5)),
          ),
        ),
        findsNothing,
      );
      expect(
        find.text(
          l10n.batchCreditFinal(
            1,
            l10n.batchCreditsAmount(5, const Formatters().integer(5)),
          ),
        ),
        findsNothing,
      );
      expect(find.text(l10n.batchHowMarkedAuto), findsOneWidget);
    });

    testWidgets(
      'a run under way shows its progress and stops polling on leave',
      (tester) async {
        repository = _FakeExerciseRepository(
          batch: true,
          seed: const <ExerciseAnswer>[_markedFirst, pendingEssay],
        )..consent = true;
        repository.batchState = const AiBatchState(
          status: 'grading',
          priceCredits: 5,
          totalOpen: 1,
        );
        use(repository);
        await pumpResult(tester, settle: false);
        final AppLocalizations l10n = l10nOf(tester);
        const Formatters fmt = Formatters();

        expect(find.text(l10n.provisionalScore), findsOneWidget);
        expect(
          find.text(l10n.batchGradingProgress(fmt.integer(0), fmt.integer(1))),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.batchCreditGrading(
              1,
              l10n.batchCreditsAmount(5, fmt.integer(5)),
            ),
          ),
          findsOneWidget,
        );

        // Leaving the screen cancels the three-second poll.
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('the result fits 320-390dp in both languages and themes', (
      tester,
    ) async {
      repository = _FakeExerciseRepository(
        batch: true,
        seed: const <ExerciseAnswer>[_markedFirst, _gradedEssay],
      )..consent = true;
      repository.batchState = const AiBatchState(
        status: 'graded',
        priceCredits: 5,
        totalOpen: 1,
        gradedCount: 1,
        charged: true,
      );
      use(repository);
      for (final String language in <String>['ar', 'en']) {
        for (final double width in <double>[320, 360, 390]) {
          for (final double scale in <double>[1, 1.5]) {
            for (final bool dark in <bool>[false, true]) {
              await pumpResult(
                tester,
                language: language,
                width: width,
                scale: scale,
                dark: dark,
              );
              expect(
                find.byType(ExerciseResultScreen),
                findsOneWidget,
                reason: '$language ${width}dp x$scale dark=$dark',
              );
            }
          }
        }
      }
    });
  });
}
