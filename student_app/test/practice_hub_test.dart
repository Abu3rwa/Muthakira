import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/practice_hub_screen.dart';

class _MockServices extends Mock implements AppServices {}

class _MockLocale extends Mock implements LocaleController {}

class _MockExams extends Mock implements ExamRepository {}

class _MockPractice extends Mock implements PracticeRepository {}

class _MockPrefs extends Mock implements PrefsStore {}

const ExamSummary _summary = ExamSummary(
  id: 'exam-1',
  examKey: 'exam-key',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: '3',
  subject: 'رياضيات',
  language: 'ar',
);

AttemptView _attempt(AttemptStatus status) => AttemptView(
  attempt: Attempt(
    id: 'att-1',
    examId: 'exam-1',
    status: status,
    answersCount: 2,
    correctCount: 1,
    awardedMarks: 2,
    startedAt: null,
    lastActivityAt: null,
  ),
  answers: const <AnswerRecord>[],
);

void main() {
  late _MockServices services;
  late _MockLocale locale;
  late _MockExams exams;
  late _MockPractice practice;
  late _MockPrefs prefs;

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    exams = _MockExams();
    practice = _MockPractice();
    prefs = _MockPrefs();
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.practiceRepository).thenReturn(practice);
    when(() => services.prefs).thenReturn(prefs);
    when(() => services.locale).thenReturn(locale);
    when(() => locale.languageCode).thenReturn('ar');
    when(
      () => prefs.lastAttempts,
    ).thenReturn(const <String, String>{'exam-1': 'att-1'});
    when(() => exams.myUnlocks()).thenAnswer(
      (_) async => const <UnlockedExam>[
        UnlockedExam(examId: 'exam-1', creditsSpent: 0),
      ],
    );
    when(
      () => exams.detail('exam-1'),
    ).thenAnswer((_) async => const ExamDetail(summary: _summary));
  });

  Future<void> pumpHub(WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (_, _) => const PracticeHubScreen()),
        GoRoute(
          path: '/practice/session/:attemptId',
          builder: (_, GoRouterState state) => Scaffold(
            body: Text('SESSION ${state.pathParameters['attemptId']}'),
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
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(PracticeHubScreen)));

  testWidgets('an open attempt is offered and resumes the same session', (
    tester,
  ) async {
    when(
      () => practice.fetch('att-1'),
    ).thenAnswer((_) async => _attempt(AttemptStatus.open));
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.continueLabel), findsOneWidget);
    expect(find.text(l10n.continueBody(_summary.subject)), findsOneWidget);

    await tester.tap(find.text(l10n.continueLabel));
    await tester.pumpAndSettle();
    expect(find.text('SESSION att-1'), findsOneWidget);
  });

  testWidgets('a closed attempt gets no continue card', (tester) async {
    when(
      () => practice.fetch('att-1'),
    ).thenAnswer((_) async => _attempt(AttemptStatus.closed));
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.continueLabel), findsNothing);
    expect(find.text(l10n.yourOpenPapers), findsOneWidget);
  });

  testWidgets('an unverifiable attempt is not shown as open', (tester) async {
    when(() => practice.fetch('att-1')).thenThrow(const AppFailure.network());
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.continueLabel), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
