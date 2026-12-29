import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/audio/sound_controller.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/adaptive_session_screen.dart';

class _MockServices extends Mock implements AppServices {}

class _MockSound extends Mock implements SoundController {}

class _MockLocale extends Mock implements LocaleController {}

class _MockExams extends Mock implements ExamRepository {}

class _MockPractice extends Mock implements PracticeRepository {}

const ExamSummary _summary = ExamSummary(
  id: 'exam-1',
  examKey: 'exam-key',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: '3',
  subject: 'رياضيات',
  language: 'ar',
);

const Question _question = Question(
  id: 'q1',
  path: '1',
  type: 'short_answer',
  text: 'اكتب إجابتك',
  marks: 2,
  sortOrder: 1,
);

const AttemptView _view = AttemptView(
  attempt: Attempt(
    id: 'att-1',
    examId: 'exam-1',
    status: AttemptStatus.open,
    answersCount: 3,
    correctCount: 1,
    awardedMarks: 2,
    startedAt: null,
    lastActivityAt: null,
  ),
  answers: <AnswerRecord>[],
);

void main() {
  late _MockServices services;
  late _MockLocale locale;
  late _MockExams exams;
  late _MockPractice practice;
  late _MockSound sound;

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    exams = _MockExams();
    practice = _MockPractice();
    sound = _MockSound();
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.practiceRepository).thenReturn(practice);
    when(() => services.locale).thenReturn(locale);
    when(() => services.sound).thenReturn(sound);
    when(() => locale.languageCode).thenReturn('ar');
    when(() => practice.fetch('att-1')).thenAnswer((_) async => _view);
    when(
      () => exams.detail('exam-1'),
    ).thenAnswer((_) async => const ExamDetail(summary: _summary));
    when(() => practice.nextAdaptive('att-1')).thenAnswer(
      (_) async => const AdaptiveStep(
        question: _question,
        reasonCode: 'selected',
        remainingCount: 2,
      ),
    );
    when(() => practice.close('att-1')).thenAnswer((_) async => _view.attempt);
  });

  Future<void> openSession(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('ROOT')),
        ),
        GoRoute(
          path: '/practice/adaptive/:attemptId',
          builder: (_, GoRouterState state) => AdaptiveSessionScreen(
            attemptId: state.pathParameters['attemptId']!,
          ),
        ),
        GoRoute(
          path: '/practice/session/:attemptId/result',
          builder: (_, _) => const Scaffold(body: Text('RESULT')),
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
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/practice/adaptive/att-1'));
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(AdaptiveSessionScreen)));

  Future<void> systemBack(WidgetTester tester) async {
    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    await navigator.maybePop<void>();
  }

  testWidgets('finish asks before it closes the attempt', (tester) async {
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.widgetWithText(TextButton, l10n.finishPractice));
    await tester.pumpAndSettle();
    expect(find.text(l10n.finishConfirmTitle), findsOneWidget);
    verifyNever(() => practice.close(any()));

    await tester.tap(find.text(l10n.backToQuestions));
    await tester.pumpAndSettle();
    verifyNever(() => practice.close(any()));

    await tester.tap(find.widgetWithText(TextButton, l10n.finishPractice));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, l10n.finishPractice),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => practice.close('att-1')).called(1);
    expect(find.text('RESULT'), findsOneWidget);
  });

  testWidgets('back asks first and leaves the attempt open', (tester) async {
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await systemBack(tester);
    await tester.pumpAndSettle();
    expect(find.text(l10n.adaptiveLeaveTitle), findsOneWidget);
    expect(find.text(l10n.adaptiveLeaveBody), findsOneWidget);

    await tester.tap(find.text(l10n.adaptiveLeaveAction));
    await tester.pumpAndSettle();

    verifyNever(() => practice.close(any()));
    expect(find.byType(AdaptiveSessionScreen), findsNothing);
    expect(find.text('ROOT'), findsOneWidget);
  });

  testWidgets('staying on the dialog keeps the question in place', (
    tester,
  ) async {
    await openSession(tester);
    final AppLocalizations l10n = l10nOf(tester);

    await systemBack(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();

    expect(find.byType(AdaptiveSessionScreen), findsOneWidget);
    expect(find.text(_question.text), findsOneWidget);
    verifyNever(() => practice.close(any()));
  });
}
