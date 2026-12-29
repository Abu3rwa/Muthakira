import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/audio/sound_controller.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/exams/presentation/focus_question_card.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/practice_panels.dart';
import 'package:student_app/features/practice/presentation/practice_session_screen.dart';
import 'package:student_app/features/subjects/domain/study_figure.dart';
import 'package:student_app/shared/widgets/app_scaffold.dart';

class _MockServices extends Mock implements AppServices {}

class _MockSound extends Mock implements SoundController {}

class _MockLocale extends Mock implements LocaleController {}

class _MockPractice extends Mock implements PracticeRepository {}

class _MockExams extends Mock implements ExamRepository {}

const ExamSummary _summary = ExamSummary(
  id: 'exam-1',
  examKey: 'exam-key',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: '3',
  subject: 'رياضيات',
  language: 'ar',
);

const ExamDetail _exam = ExamDetail(
  summary: _summary,
  questions: <Question>[
    Question(
      id: 'q1',
      path: '1',
      type: 'short_answer',
      text: 'اكتب إجابتك',
      marks: 2,
      sortOrder: 1,
    ),
    Question(
      id: 'q2',
      path: '2',
      type: 'short_answer',
      text: 'سؤال آخر',
      marks: 2,
      sortOrder: 2,
    ),
  ],
);

const AttemptView _view = AttemptView(
  attempt: Attempt(
    id: 'att-1',
    examId: 'exam-1',
    status: AttemptStatus.open,
    answersCount: 0,
    correctCount: 0,
    awardedMarks: 0,
    startedAt: null,
    lastActivityAt: null,
  ),
  answers: <AnswerRecord>[],
);

void main() {
  setUpAll(() => registerFallbackValue(''));

  late _MockServices services;
  late _MockLocale locale;
  late _MockPractice practice;
  late _MockExams exams;
  late _MockSound sound;

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    practice = _MockPractice();
    exams = _MockExams();
    sound = _MockSound();
    when(() => services.practiceRepository).thenReturn(practice);
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.locale).thenReturn(locale);
    when(() => services.sound).thenReturn(sound);
    when(() => locale.languageCode).thenReturn('ar');
    when(() => practice.fetch('att-1')).thenAnswer((_) async => _view);
    when(() => exams.detail('exam-1')).thenAnswer((_) async => _exam);
    when(
      () => practice.drafts('att-1'),
    ).thenAnswer((_) async => const <String, Object?>{});
    when(
      () => practice.saveDraft(any(), any(), any()),
    ).thenAnswer((_) async {});
  });

  Future<void> openSession(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Size? surface,
    double textScale = 1,
  }) async {
    if (surface != null) {
      tester.view.physicalSize = surface;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('ROOT')),
        ),
        GoRoute(
          path: '/practice/session/:attemptId',
          builder: (_, GoRouterState state) => PracticeSessionScreen(
            attemptId: state.pathParameters['attemptId']!,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: textScale == 1
              ? null
              : (BuildContext context, Widget? child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push<void>(Routes.sessionOf('att-1')));
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(PracticeSessionScreen)));

  /// The system back gesture: `maybePop` honours the screen's PopScope guard.
  Future<void> systemBack(WidgetTester tester) async {
    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    await navigator.maybePop<void>();
  }

  testWidgets(
    'figure context is full bleed and its shortcut follows each practice question',
    (tester) async {
      when(() => exams.detail('exam-1')).thenAnswer(
        (_) async => ExamDetail(
          summary: _summary,
          questions: <Question>[
            const Question(
              id: 'section',
              path: '1',
              type: 'container',
              text: 'أسئلة الخريطة',
              isContainer: true,
              stimulusId: 'map',
            ),
            for (int i = 1; i <= 2; i++)
              Question.fromJson(<String, Object?>{
                'id': 'q$i',
                'parent_id': 'section',
                'path': '1.$i',
                'type': 'short_answer',
                'text': 'سؤال $i',
              }),
          ],
          stimuli: const <Stimulus>[
            Stimulus(
              id: 'map',
              kind: 'figure',
              title: 'خريطة السؤال',
              text: '[[fig:practice-map]]',
            ),
          ],
          figures: const <StudyFigure>[
            StudyFigure(
              key: 'practice-map',
              title: 'عنوان المخزن',
              format: 'svg',
              content:
                  "<svg viewBox='0 0 100 40'><rect width='100' height='40'/></svg>",
            ),
          ],
        ),
      );
      await openSession(tester, surface: const Size(360, 900));
      final AppLocalizations l10n = l10nOf(tester);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(SectionCard), findsNothing);
      expect(find.text('خريطة السؤال'), findsOneWidget);
      expect(find.text('عنوان المخزن'), findsNothing);
      expect(find.textContaining('[[fig:'), findsNothing);
      expect(find.text('practice-map'), findsNothing);
      expect(
        tester.getSize(find.byType(SvgPicture)).width,
        closeTo(tester.getSize(find.byType(FocusQuestionCard)).width, 0.01),
      );
      expect(
        tester
            .widget<FocusQuestionCard>(find.byType(FocusQuestionCard))
            .fullWidthBody,
        isFalse,
      );
      final Finder chip = find.descendant(
        of: find.byType(FocusQuestionCard),
        matching: find.byType(ActionChip),
      );
      expect(chip, findsOneWidget);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip(l10n.close));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.nextQuestion));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FocusQuestionCard>(find.byType(FocusQuestionCard))
            .question
            .id,
        'q2',
      );
      expect(chip, findsOneWidget);
      expect(find.text(l10n.figureViewMap), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('passage context retains its SectionCard and quote inset', (
    tester,
  ) async {
    when(() => exams.detail('exam-1')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        questions: <Question>[
          Question(
            id: 'q1',
            path: '1',
            type: 'short_answer',
            text: 'اقرأ',
            stimulusId: 'passage',
          ),
        ],
        stimuli: <Stimulus>[
          Stimulus(
            id: 'passage',
            kind: 'passage',
            title: 'عنوان النص',
            text: 'النص المشترك',
          ),
        ],
      ),
    );
    await openSession(tester, surface: const Size(360, 900));
    expect(
      find.descendant(
        of: find.byType(SectionCard),
        matching: find.text('النص المشترك'),
      ),
      findsOneWidget,
    );
    expect(find.text('عنوان النص'), findsOneWidget);
    expect(find.byType(FigureStimulusChip), findsNothing);
    final Iterable<Container> containers = tester.widgetList<Container>(
      find.ancestor(
        of: find.text('النص المشترك'),
        matching: find.byType(Container),
      ),
    );
    expect(
      containers.any(
        (Container widget) =>
            widget.padding == const EdgeInsetsDirectional.only(start: 16),
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a draft typed just before leaving is written, not cancelled', (
    tester,
  ) async {
    await openSession(tester);

    await tester.enterText(find.byType(TextField).first, 'إجابتي');
    await tester.pump();
    await systemBack(tester);
    await tester.pumpAndSettle();

    verify(() => practice.saveDraft('att-1', 'q1', 'إجابتي')).called(1);
    expect(find.byType(PracticeSessionScreen), findsNothing);
    expect(find.text('ROOT'), findsOneWidget);
  });

  testWidgets('a failed draft write keeps the page open and says so', (
    tester,
  ) async {
    when(
      () => practice.saveDraft(any(), any(), any()),
    ).thenThrow(const AppFailure.unknown());
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.enterText(find.byType(TextField).first, 'إجابتي');
    await tester.pump();
    await systemBack(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(PracticeSessionScreen), findsOneWidget);
    expect(find.text(l10n.draftSaveFailed), findsWidgets);
  });

  testWidgets(
    'the status line stops claiming the draft is saved after a failure',
    (tester) async {
      when(
        () => practice.saveDraft(any(), any(), any()),
      ).thenThrow(const AppFailure.unknown());
      await openSession(tester);
      final AppLocalizations l10n = l10nOf(tester);

      await tester.enterText(find.byType(TextField).first, 'إجابتي');
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text(l10n.savedOnDevice), findsNothing);
      expect(find.text(l10n.draftSaveFailed), findsOneWidget);
    },
  );

  testWidgets('question and answer share the Focus Card', (tester) async {
    await openSession(tester);
    expect(find.byType(FocusQuestionCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FocusQuestionCard),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(FocusQuestionCard),
        matching: find.text('اكتب إجابتك'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the answer screen fits a 320px phone in Arabic at large text', (
    tester,
  ) async {
    await openSession(tester, surface: const Size(320, 680), textScale: 1.3);

    expect(find.byType(PracticeSessionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the answer screen fits a 320px phone in English at large text', (
    tester,
  ) async {
    when(() => locale.languageCode).thenReturn('en');
    await openSession(
      tester,
      locale: const Locale('en'),
      surface: const Size(320, 680),
      textScale: 1.3,
    );

    expect(find.byType(PracticeSessionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session choices live in a sheet, not on the question page', (
    tester,
  ) async {
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.aiMarkingConsentTitle), findsNothing);
    expect(find.text(l10n.modelAnswerToggleTitle), findsNothing);

    await tester.tap(find.byTooltip(l10n.sessionOptionsTitle));
    await tester.pumpAndSettle();

    expect(find.text(l10n.aiMarkingConsentTitle), findsOneWidget);
    expect(find.text(l10n.modelAnswerToggleTitle), findsOneWidget);
    expect(find.text(l10n.sessionOptionsHint), findsOneWidget);
  });

  testWidgets('the model-answer switch stores the choice on the server', (
    tester,
  ) async {
    bool revealed = false;
    when(() => practice.fetch('att-1')).thenAnswer(
      (_) async => revealed
          ? AttemptView(
              attempt: _view.attempt.copyWith(showModelAnswer: true),
              answers: const <AnswerRecord>[],
            )
          : _view,
    );
    when(() => practice.setModelAnswer('att-1', true)).thenAnswer((_) async {
      revealed = true;
      return _view.attempt.copyWith(showModelAnswer: true);
    });
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.byTooltip(l10n.sessionOptionsTitle));
    await tester.pumpAndSettle();

    final Finder toggle = find.widgetWithText(
      SwitchListTile,
      l10n.modelAnswerToggleTitle,
    );
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    verify(() => practice.setModelAnswer('att-1', true)).called(1);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(find.text(l10n.modelAnswerToggleHint), findsOneWidget);
  });

  testWidgets('with AI marking off, a waiting open answer can be self-marked', (
    tester,
  ) async {
    const AnswerRecord waiting = AnswerRecord(
      id: 'a1',
      questionId: 'q1',
      markingStatus: MarkingStatus.pendingAi,
      correct: null,
      awardedMarks: null,
      attemptsCount: 1,
      answeredAt: null,
      answer: 'إجابتي',
      markingMethod: 'ai_rubric',
    );
    const AttemptView aiOff = AttemptView(
      attempt: Attempt(
        id: 'att-1',
        examId: 'exam-1',
        status: AttemptStatus.open,
        answersCount: 1,
        correctCount: 0,
        awardedMarks: 0,
        startedAt: null,
        lastActivityAt: null,
      ),
      answers: <AnswerRecord>[waiting],
      aiGrading: AiMarkingOffer(enabled: false, reason: 'AI_DISABLED'),
    );
    when(() => practice.fetch('att-1')).thenAnswer((_) async => aiOff);
    // One question only: the session resumes at the first unanswered one, so
    // a second question would move the screen away from the answered q1.
    const ExamDetail single = ExamDetail(
      summary: _summary,
      questions: <Question>[
        Question(
          id: 'q1',
          path: '1',
          type: 'short_answer',
          text: 'اكتب إجابتك',
          marks: 2,
          sortOrder: 1,
        ),
      ],
    );
    when(() => exams.detail('exam-1')).thenAnswer((_) async => single);
    when(() => practice.selfMark('a1', 2)).thenAnswer(
      (_) async => SelfMarkResult(
        answer: waiting.copyWith(
          markingStatus: MarkingStatus.marked,
          markingMethod: 'self_mark',
          correct: true,
          awardedMarks: 2,
        ),
        feedback: const AnswerFeedback(
          markingStatus: MarkingStatus.marked,
          pending: false,
          correct: true,
          awardedMarks: 2,
          modelAnswer: 'الإجابة النموذجية',
        ),
      ),
    );
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.scrollUntilVisible(
      find.text(l10n.selfMarkTitle),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(l10n.selfMarkAiOffHint), findsOneWidget);
    expect(find.text(l10n.selfMarkTitle), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FocusQuestionCard),
        matching: find.text(l10n.selfMarkTitle),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text(l10n.selfMarkGotIt));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.selfMarkGotIt));
    await tester.pumpAndSettle();

    verify(() => practice.selfMark('a1', 2)).called(1);
    expect(find.text(l10n.selfMarkAiOffHint), findsNothing);
  });
}
