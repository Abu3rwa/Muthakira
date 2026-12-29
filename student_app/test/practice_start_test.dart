import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/practice_start_screen.dart';

class _MockServices extends Mock implements AppServices {}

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
  ],
);

const Attempt _attempt = Attempt(
  id: 'att-1',
  examId: 'exam-1',
  status: AttemptStatus.open,
  answersCount: 0,
  correctCount: 0,
  awardedMarks: 0,
  startedAt: null,
  lastActivityAt: null,
);

const AttemptView _view = AttemptView(
  attempt: _attempt,
  answers: <AnswerRecord>[],
  aiGrading: AiMarkingOffer(enabled: true, credits: 2),
);

void main() {
  late _MockServices services;
  late _MockLocale locale;
  late _MockPractice practice;
  late _MockExams exams;

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    practice = _MockPractice();
    exams = _MockExams();
    when(() => services.practiceRepository).thenReturn(practice);
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.locale).thenReturn(locale);
    when(() => locale.languageCode).thenReturn('ar');
    when(() => practice.fetch('att-1')).thenAnswer((_) async => _view);
    when(() => exams.detail('exam-1')).thenAnswer((_) async => _exam);
  });

  Future<void> openSetup(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('ROOT')),
        ),
        GoRoute(
          path: '/practice/session/:attemptId/start',
          builder: (_, GoRouterState state) => PracticeStartScreen(
            attemptId: state.pathParameters['attemptId']!,
          ),
        ),
        GoRoute(
          path: '/practice/session/:attemptId',
          builder: (_, _) => const Scaffold(body: Text('SESSION')),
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
    unawaited(router.push<void>(Routes.sessionSetupOf('att-1')));
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(PracticeStartScreen)));

  testWidgets('the setup screen offers both choices and opens the session', (
    tester,
  ) async {
    await openSetup(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.practiceSetupTitle), findsOneWidget);
    expect(find.text(l10n.aiMarkingConsentTitle), findsOneWidget);
    expect(find.text(l10n.modelAnswerToggleTitle), findsOneWidget);

    await tester.tap(find.text(l10n.startPractice));
    await tester.pumpAndSettle();

    expect(find.text('SESSION'), findsOneWidget);
    expect(find.byType(PracticeStartScreen), findsNothing);
  });

  testWidgets('the model-answer choice is stored before the first question', (
    tester,
  ) async {
    when(
      () => practice.setModelAnswer('att-1', true),
    ).thenAnswer((_) async => _attempt.copyWith(showModelAnswer: true));
    await openSetup(tester);
    final AppLocalizations l10n = l10nOf(tester);

    final Finder toggle = find.widgetWithText(
      SwitchListTile,
      l10n.modelAnswerToggleTitle,
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    verify(() => practice.setModelAnswer('att-1', true)).called(1);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
  });

  testWidgets('turning AI marking on asks for consent before charging', (
    tester,
  ) async {
    when(() => practice.setAiMarking('att-1', true)).thenAnswer(
      (_) async => AiMarkingToggleResult(
        attempt: _attempt.copyWith(aiMarkingConsent: true),
        queued: 0,
      ),
    );
    await openSetup(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(
      find.widgetWithText(SwitchListTile, l10n.aiMarkingConsentTitle),
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.aiMarkingConsentConfirmTitle), findsOneWidget);
    verifyNever(() => practice.setAiMarking(any(), any()));

    await tester.tap(
      find.widgetWithText(FilledButton, l10n.aiMarkingConsentTitle),
    );
    await tester.pumpAndSettle();

    verify(() => practice.setAiMarking('att-1', true)).called(1);
  });
}
