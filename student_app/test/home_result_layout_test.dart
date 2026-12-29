import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/storage/app_database.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/theme_controller.dart';
import 'package:student_app/core/utils/screen_state.dart';
import 'package:student_app/features/auth/domain/entities.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/home/presentation/balance_chip.dart';
import 'package:student_app/features/home/presentation/home_screen.dart';
import 'package:student_app/features/home/presentation/paper_list.dart';
import 'package:student_app/features/home/presentation/subject_books.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/result_screen.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_library_sync.dart';
import 'package:student_app/features/wallet/domain/entities.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';

class _MockServices extends Mock implements AppServices {}

class _MockAuth extends Mock implements AuthController {}

class _MockWallet extends Mock implements WalletController {}

class _MockStudy extends Mock implements LocalStudyRepository {}

class _MockExams extends Mock implements ExamRepository {}

class _MockPractice extends Mock implements PracticeRepository {}

class _MockPrefs extends Mock implements PrefsStore {}

class _MockTheme extends Mock implements ThemeController {}

const WalletSnapshot _snapshot = WalletSnapshot(
  balance: 120,
  reserved: 0,
  available: 120,
);

final DateTime _stamp = DateTime.utc(2026);

final List<Subject> _subjects = <Subject>[
  Subject(
    id: 's1',
    portableId: 'arabic',
    name: 'اللغة العربية',
    classLevel: '3',
    language: 'ar',
    iconKey: 'book',
    color: 0xFF8E3B52,
    createdAt: _stamp,
    updatedAt: _stamp,
    subjectFamily: 'arabic',
  ),
  Subject(
    id: 's2',
    portableId: 'mathematics',
    name: 'رياضيات',
    classLevel: '3',
    language: 'ar',
    iconKey: 'function',
    color: 0xFF2F5D78,
    createdAt: _stamp,
    updatedAt: _stamp,
    stream: 'science',
    subjectFamily: 'mathematics',
  ),
  Subject(
    id: 's3',
    portableId: 'english',
    name: 'English',
    classLevel: '3',
    language: 'en',
    iconKey: 'translate',
    color: 0xFF5C4B8A,
    createdAt: _stamp,
    updatedAt: _stamp,
    subjectFamily: 'english',
  ),
];

const List<ExamSummary> _papers = <ExamSummary>[
  ExamSummary(
    id: 'e1',
    examKey: 'k1',
    examYear: 2026,
    session: 'الدور الأول',
    classLevel: '3',
    subject: 'رياضيات',
    language: 'ar',
    totalMarks: 20,
    unlockCost: 5,
  ),
  ExamSummary(
    id: 'e2',
    examKey: 'k2',
    examYear: 2025,
    session: 'الدور الثاني',
    classLevel: '3',
    subject: 'اللغة العربية',
    language: 'ar',
    isFree: true,
  ),
];

const ExamSummary _resultSummary = ExamSummary(
  id: 'exam-1',
  examKey: 'k1',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: '3',
  subject: 'رياضيات',
  language: 'ar',
  totalMarks: 20,
);

const ExamDetail _resultExam = ExamDetail(
  summary: _resultSummary,
  questions: <Question>[
    Question(
      id: 'q1',
      path: '1',
      type: 'mcq',
      text: 'اختر الإجابة الصحيحة',
      marks: 10,
      sortOrder: 1,
    ),
    Question(
      id: 'q2',
      path: '2',
      type: 'short_answer',
      text: 'اكتب إجابتك',
      marks: 10,
      sortOrder: 2,
    ),
  ],
);

AttemptView _resultView({required bool pending}) => AttemptView(
  attempt: const Attempt(
    id: 'att-1',
    examId: 'exam-1',
    status: AttemptStatus.closed,
    answersCount: 2,
    correctCount: 2,
    awardedMarks: 18,
    startedAt: null,
    lastActivityAt: null,
  ),
  answers: <AnswerRecord>[
    const AnswerRecord(
      id: 'a1',
      questionId: 'q1',
      markingStatus: MarkingStatus.marked,
      correct: true,
      awardedMarks: 10,
      attemptsCount: 1,
      answeredAt: null,
    ),
    AnswerRecord(
      id: 'a2',
      questionId: 'q2',
      markingStatus: pending ? MarkingStatus.pendingAi : MarkingStatus.marked,
      correct: pending ? null : true,
      awardedMarks: pending ? null : 8,
      attemptsCount: 1,
      answeredAt: null,
    ),
  ],
);

void main() {
  late _MockServices services;
  late _MockAuth auth;
  late _MockWallet wallet;
  late _MockStudy study;
  late _MockExams exams;
  late _MockPractice practice;

  setUpAll(() {
    registerFallbackValue(const ExamFilter());
  });

  setUp(() {
    services = _MockServices();
    auth = _MockAuth();
    wallet = _MockWallet();
    study = _MockStudy();
    exams = _MockExams();
    practice = _MockPractice();

    when(() => services.auth).thenReturn(auth);
    when(() => services.wallet).thenReturn(wallet);
    when(() => services.studyRepository).thenReturn(study);
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.practiceRepository).thenReturn(practice);

    final _MockTheme theme = _MockTheme();
    when(() => theme.themeMode).thenReturn(ThemeMode.system);
    when(() => services.theme).thenReturn(theme);

    when(() => auth.user).thenReturn(const AppUser(id: 'u1', name: 'سارة'));
    when(
      () => auth.profile,
    ).thenReturn(const StudentProfile(classLevel: '3', stream: 'science'));

    when(
      () => wallet.state,
    ).thenReturn(const ScreenData<WalletSnapshot>(_snapshot));
    when(() => wallet.snapshot).thenReturn(_snapshot);
    when(() => wallet.available).thenReturn(120);
    when(() => wallet.isRefreshing).thenReturn(false);

    when(() => study.listSubjects()).thenAnswer((_) async => _subjects);
    when(() => study.syncLibrary()).thenAnswer(
      (_) async =>
          const LibrarySyncResult(subjects: 3, lessons: 0, changed: false),
    );
    when(() => exams.list(any(), limit: any(named: 'limit'))).thenAnswer(
      (_) async => const ExamPage(items: _papers, total: 2, limit: 6, skip: 0),
    );
    when(() => exams.detail('exam-1')).thenAnswer((_) async => _resultExam);
    when(
      () => practice.submittedAnswers('att-1'),
    ).thenAnswer((_) async => <String, Object?>{});
    when(
      () => study.statsFor(any()),
    ).thenAnswer((_) async => SubjectStats.empty);
    final _MockPrefs prefs = _MockPrefs();
    when(() => prefs.activitiesSeen).thenReturn(true);
    when(() => prefs.setActivitiesSeen()).thenAnswer((_) async {});
    when(() => services.prefs).thenReturn(prefs);
    when(() => services.scope).thenReturn(UserScope());
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required Widget screen,
    required String language,
    required double width,
    double textScale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final GoRouter router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[GoRoute(path: '/', builder: (_, _) => screen)],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp.router(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(language),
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
  }

  for (final String language in <String>['ar', 'en']) {
    for (final double width in <double>[320, 360, 390]) {
      for (final double scale in <double>[1, 1.5]) {
        testWidgets(
          '$language home fits ${width.toInt()}dp at ${scale}x text',
          (WidgetTester tester) async {
            await pumpScreen(
              tester,
              screen: const HomeScreen(),
              language: language,
              width: width,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final BuildContext context = tester.element(
              find.byType(HomeScreen),
            );
            expect(
              Directionality.of(context),
              language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            );
            expect(find.byType(SubjectBooks), findsOneWidget);
            expect(find.byType(BalanceChip), findsOneWidget);
            expect(find.byType(PaperList), findsOneWidget);
          },
        );

        testWidgets(
          '$language result fits ${width.toInt()}dp at ${scale}x text',
          (WidgetTester tester) async {
            when(
              () => practice.fetch('att-1'),
            ).thenAnswer((_) async => _resultView(pending: false));
            await pumpScreen(
              tester,
              screen: const ResultScreen(attemptId: 'att-1'),
              language: language,
              width: width,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final BuildContext context = tester.element(
              find.byType(ResultScreen),
            );
            final AppLocalizations l10n = AppLocalizations.of(context);
            expect(find.text(l10n.resultBannerHigh), findsOneWidget);
            expect(find.text(l10n.finalScore), findsOneWidget);
          },
        );
      }
    }

    testWidgets('$language home stays intact in dark at 390dp, 1.5x text', (
      WidgetTester tester,
    ) async {
      await pumpScreen(
        tester,
        screen: const HomeScreen(),
        language: language,
        width: 390,
        textScale: 1.5,
        dark: true,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SubjectBooks), findsOneWidget);
    });

    testWidgets('$language pending result stays calm at 320dp', (
      WidgetTester tester,
    ) async {
      when(
        () => practice.fetch('att-1'),
      ).thenAnswer((_) async => _resultView(pending: true));
      await pumpScreen(
        tester,
        screen: const ResultScreen(attemptId: 'att-1'),
        language: language,
        width: 320,
      );
      expect(tester.takeException(), isNull);
      final BuildContext context = tester.element(find.byType(ResultScreen));
      final AppLocalizations l10n = AppLocalizations.of(context);
      expect(find.text(l10n.provisionalScore), findsOneWidget);
      expect(find.text(l10n.resultBannerHigh), findsNothing);
      expect(find.text(l10n.resultBannerMid), findsNothing);
      expect(find.text(l10n.resultBannerLow), findsNothing);
    });
  }

  testWidgets('home falls back to the start card when resume cannot be read', (
    WidgetTester tester,
  ) async {
    final UserScope scope = UserScope()..set('u1');
    when(() => services.scope).thenReturn(scope);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db
        .into(db.answerDrafts)
        .insert(
          AnswerDraftsCompanion.insert(
            userId: 'u1',
            attemptId: 'att-broken',
            questionId: 'q1',
            payload: '{}',
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    when(() => services.database).thenReturn(db);
    when(
      () => practice.fetch('att-broken'),
    ).thenThrow(const AppFailure.network());
    await pumpScreen(
      tester,
      screen: const HomeScreen(),
      language: 'ar',
      width: 360,
    );
    final AppLocalizations l10n = AppLocalizations.of(
      tester.element(find.byType(HomeScreen)),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(l10n.homeStartLabel), findsOneWidget);
    expect(find.text(l10n.homeResumeLabel), findsNothing);
  });
}
