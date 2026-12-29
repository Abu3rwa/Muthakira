import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/theme_controller.dart';
import 'package:student_app/core/utils/screen_state.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/exams/presentation/exam_detail_screen.dart';
import 'package:student_app/features/exams/presentation/exam_list_screen.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/wallet/domain/entities.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';
import 'package:student_app/shared/manuscript/library_chip.dart';
import 'package:student_app/shared/manuscript/library_top_bar.dart';
import 'package:student_app/shared/widgets/primary_button.dart';

class _MockServices extends Mock implements AppServices {}

class _MockLocale extends Mock implements LocaleController {}

class _MockExams extends Mock implements ExamRepository {}

class _MockPractice extends Mock implements PracticeRepository {}

class _MockPrefs extends Mock implements PrefsStore {}

class _MockWallet extends Mock implements WalletController {}

class _MockTheme extends Mock implements ThemeController {}

ExamSummary _exam({
  required String id,
  required String subject,
  required int year,
  String session = 'الدور الأول',
  String klass = '3',
  int questions = 10,
  double marks = 100,
  int duration = 120,
  bool free = false,
  int? cost,
  bool practiceEnabled = true,
}) => ExamSummary(
  id: id,
  examKey: 'key-$id',
  examYear: year,
  session: session,
  classLevel: klass,
  subject: subject,
  language: 'ar',
  leafQuestionCount: questions,
  questionCount: questions,
  totalMarks: marks,
  durationMinutes: duration,
  isFree: free,
  unlockCost: cost,
  practiceEnabled: practiceEnabled,
);

const Attempt _attempt = Attempt(
  id: 'att-1',
  examId: 'e1',
  status: AttemptStatus.open,
  answersCount: 0,
  correctCount: 0,
  awardedMarks: 0,
  startedAt: null,
  lastActivityAt: null,
);

void main() {
  late _MockServices services;
  late _MockLocale locale;
  late _MockExams exams;
  late _MockPractice practice;
  late _MockPrefs prefs;
  late _MockWallet wallet;
  late _MockTheme theme;

  setUpAll(() {
    registerFallbackValue(const ExamFilter());
  });

  setUp(() {
    services = _MockServices();
    locale = _MockLocale();
    exams = _MockExams();
    practice = _MockPractice();
    prefs = _MockPrefs();
    wallet = _MockWallet();
    theme = _MockTheme();
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.practiceRepository).thenReturn(practice);
    when(() => services.prefs).thenReturn(prefs);
    when(() => services.locale).thenReturn(locale);
    when(() => services.theme).thenReturn(theme);
    when(() => services.wallet).thenReturn(wallet);
    when(() => locale.languageCode).thenReturn('ar');
    when(() => theme.themeMode).thenReturn(ThemeMode.light);
    when(() => wallet.state).thenReturn(
      const ScreenData<WalletSnapshot>(
        WalletSnapshot(balance: 120, reserved: 0, available: 120),
      ),
    );
    when(() => wallet.available).thenReturn(120);
    when(() => wallet.isRefreshing).thenReturn(false);
    when(() => wallet.refresh()).thenAnswer((_) async {});
    when(
      () => prefs.setLastAttempt(any(), any()),
    ).thenAnswer((_) async {});
    when(
      () => practice.attempts(any()),
    ).thenAnswer((_) async => <Attempt>[]);
    when(
      () => exams.catalogue(),
    ).thenAnswer(
      (_) async => const CatalogueValues(
        subjects: <String>['رياضيات', 'الأحياء'],
        sessions: <String>['الدور الأول'],
        years: <int>[2026, 2025],
      ),
    );
  });

  Future<GoRouter> pump(
    WidgetTester tester,
    String location,
    List<RouteBase> routes, {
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
    final GoRouter router = GoRouter(initialLocation: location, routes: routes);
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
    return router;
  }

  List<RouteBase> listRoutes() => <RouteBase>[
    GoRoute(
      path: Routes.exams,
      builder: (_, _) => const ExamListScreen(),
      routes: <RouteBase>[
        GoRoute(
          path: ':id',
          builder: (_, GoRouterState state) =>
              Text('EXAM ${state.pathParameters['id']}'),
        ),
      ],
    ),
  ];

  List<RouteBase> detailRoutes() => <RouteBase>[
    GoRoute(
      path: '/exams/:id',
      builder: (_, GoRouterState state) =>
          ExamDetailScreen(examId: state.pathParameters['id']!),
      routes: <RouteBase>[
        GoRoute(
          path: 'paper',
          builder: (_, _) => const Text('PAPER'),
        ),
        GoRoute(
          path: 'practice',
          builder: (_, _) => const Text('PRACTICE'),
        ),
      ],
    ),
    GoRoute(
      path: '/practice/session/:attemptId/start',
      builder: (_, GoRouterState state) =>
          Text('SETUP ${state.pathParameters['attemptId']}'),
    ),
    GoRoute(
      path: Routes.session,
      builder: (_, GoRouterState state) =>
          Text('SESSION ${state.pathParameters['attemptId']}'),
    ),
    GoRoute(
      path: Routes.result,
      builder: (_, GoRouterState state) =>
          Text('RESULT ${state.pathParameters['attemptId']}'),
    ),
    GoRoute(path: Routes.packages, builder: (_, _) => const Text('PACKAGES')),
  ];

  AppLocalizations l10nOf(WidgetTester tester, Type screen) =>
      AppLocalizations.of(tester.element(find.byType(screen)));

  group('the archive', () {
    testWidgets('groups by year, newest first, and appends pages into a group', (
      tester,
    ) async {
      final List<ExamSummary> page1 = <ExamSummary>[
        _exam(id: 'e1', subject: 'رياضيات', year: 2026),
        _exam(id: 'e2', subject: 'الأحياء', year: 2025),
      ];
      final List<ExamSummary> page2 = <ExamSummary>[
        _exam(id: 'e3', subject: 'فيزياء', year: 2026),
      ];
      when(
        () => exams.list(
          any(),
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
        ),
      ).thenAnswer((Invocation call) async {
        final int skip = call.namedArguments[#skip] as int;
        if (skip == 0) {
          return const ExamPage(items: <ExamSummary>[], total: 3, limit: 20, skip: 0)
              .copyWithItems(page1);
        }
        return const ExamPage(items: <ExamSummary>[], total: 3, limit: 20, skip: 2)
            .copyWithItems(page2);
      });

      await pump(tester, Routes.exams, listRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamListScreen);
      final Formatters fmt = Provider.of<Formatters>(
        tester.element(find.byType(ExamListScreen)),
        listen: false,
      );
      final Finder year2026 = find.text(fmt.integer(2026));
      final Finder year2025 = find.text(fmt.integer(2025));

      expect(year2026, findsOneWidget);
      expect(year2025, findsOneWidget);
      expect(
        tester.getTopLeft(year2026).dy,
        lessThan(tester.getTopLeft(year2025).dy),
      );
      expect(find.text(l10n.examsInYear(1)), findsNWidgets(2));

      await tester.tap(find.widgetWithText(PrimaryButton, l10n.seeAll));
      await tester.pumpAndSettle();

      expect(find.text('فيزياء'), findsOneWidget);
      expect(
        find.text(l10n.examsInYear(2)),
        findsOneWidget,
        reason: 'the new page joins the 2026 group',
      );
      expect(
        tester.getTopLeft(year2025).dy,
        greaterThan(tester.getTopLeft(find.text('فيزياء')).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a subject chip sets the filter and lights the filter dot', (
      tester,
    ) async {
      when(
        () => exams.list(
          any(),
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
        ),
      ).thenAnswer(
        (_) async => const ExamPage(
          items: <ExamSummary>[],
          total: 0,
          limit: 20,
          skip: 0,
        ).copyWithItems(<ExamSummary>[
          _exam(id: 'e1', subject: 'رياضيات', year: 2026),
        ]),
      );

      await pump(tester, Routes.exams, listRoutes());
      final Finder dot = find.byWidgetPredicate(
        (Widget widget) =>
            widget is TopBarAction && widget.icon == Icons.tune_rounded,
      );
      expect(tester.widget<TopBarAction>(dot).badge, isFalse);

      await tester.tap(find.widgetWithText(LibraryChip, 'الأحياء'));
      await tester.pumpAndSettle();

      final VerificationResult calls = verify(
        () => exams.list(
          captureAny(),
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
        ),
      );
      final ExamFilter applied = calls.captured.last as ExamFilter;
      expect(applied.subject, 'الأحياء');
      expect(tester.widget<TopBarAction>(dot).badge, isTrue);
      expect(
        tester
            .widget<LibraryChip>(find.widgetWithText(LibraryChip, 'الأحياء'))
            .selected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a free paper is labelled free and a paid one shows its cost, '
        'never an unlock claim', (tester) async {
      when(
        () => exams.list(
          any(),
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
        ),
      ).thenAnswer(
        (_) async => const ExamPage(
          items: <ExamSummary>[],
          total: 0,
          limit: 20,
          skip: 0,
        ).copyWithItems(<ExamSummary>[
          _exam(id: 'e1', subject: 'رياضيات', year: 2026, free: true),
          _exam(id: 'e2', subject: 'الأحياء', year: 2026, cost: 40),
        ]),
      );

      await pump(tester, Routes.exams, listRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamListScreen);

      expect(find.text(l10n.free), findsOneWidget);
      expect(find.text(l10n.creditsCount(40)), findsOneWidget);
      expect(find.byIcon(Icons.lock_open_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the archive keeps its shape at 320dp with large text', (
      tester,
    ) async {
      when(
        () => exams.list(
          any(),
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
        ),
      ).thenAnswer(
        (_) async => const ExamPage(
          items: <ExamSummary>[],
          total: 0,
          limit: 20,
          skip: 0,
        ).copyWithItems(<ExamSummary>[
          _exam(
            id: 'e1',
            subject: 'اللغة العربية وأدبها في السودان',
            year: 2026,
            cost: 120,
          ),
        ]),
      );

      await pump(
        tester,
        Routes.exams,
        listRoutes(),
        width: 320,
        scale: 2,
        dark: true,
      );

      expect(find.byType(ExamListScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the archive record', () {
    testWidgets('a free paper starts practice and shows its facts', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        free: true,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer((_) async => ExamDetail(summary: summary));
      when(
        () => practice.start('e1'),
      ).thenAnswer(
        (_) async => const StartAttemptResult(attempt: _attempt, created: true),
      );

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);

      expect(find.text('رياضيات'), findsOneWidget);
      expect(find.text('2026'), findsOneWidget);
      expect(find.text(l10n.statQuestions), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text(l10n.statDuration), findsOneWidget);
      expect(find.text(l10n.hoursShort(2)), findsOneWidget);
      expect(find.text(l10n.startPractice), findsOneWidget);
      expect(find.text(l10n.viewKeys), findsNothing);

      await tester.tap(find.text(l10n.startPractice));
      await tester.pumpAndSettle();

      verify(
        () => practice.start('e1'),
      ).called(1);
      expect(find.text('SETUP att-1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a locked paper offers the unlock sheet and names the cost', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        cost: 30,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer(
        (_) async => ExamDetail(
          summary: summary,
          unlockCost: 30,
          instructions: 'اقرأ كل سؤال قبل الإجابة.',
        ),
      );

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);
      final Formatters fmt = Provider.of<Formatters>(
        tester.element(find.byType(ExamDetailScreen)),
        listen: false,
      );

      expect(find.text(l10n.unlockFor(fmt.integer(30))), findsOneWidget);
      expect(find.byIcon(Icons.monetization_on_outlined), findsOneWidget);
      expect(find.text(l10n.instructions), findsOneWidget);
      expect(find.text(l10n.startPractice), findsNothing);
      expect(find.text(l10n.locked), findsOneWidget);

      await tester.tap(find.text(l10n.unlockFor(fmt.integer(30))));
      await tester.pumpAndSettle();

      expect(find.text(l10n.unlockConfirmTitle), findsOneWidget);
      expect(find.text(fmt.integer(30)), findsOneWidget);
      expect(find.text(l10n.availableCredits), findsOneWidget);
      expect(find.text(fmt.integer(120)), findsOneWidget);

      await tester.tap(find.text(l10n.cancel));
      await tester.pumpAndSettle();
      expect(find.text(l10n.unlockConfirmTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unlocked paper starts practice and reads the paper', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        cost: 30,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer(
        (_) async => ExamDetail(
          summary: summary,
          unlocked: true,
          instructions: 'اقرأ كل سؤال قبل الإجابة.',
        ),
      );

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);

      expect(find.text(l10n.startPractice), findsOneWidget);
      expect(find.text(l10n.paperViewer), findsOneWidget);
      expect(find.text(l10n.viewKeys), findsNothing);
      expect(find.text(l10n.unlockFor('30')), findsNothing);
      expect(find.text(l10n.locked), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('disabled practice shows the hint and cannot start a run', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        free: true,
        practiceEnabled: false,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer((_) async => ExamDetail(summary: summary));

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);

      expect(find.text(l10n.startPractice), findsOneWidget);
      expect(find.text(l10n.practiceDisabledHint), findsOneWidget);
      final InkWell button = tester.widget<InkWell>(
        find.ancestor(
          of: find.text(l10n.startPractice),
          matching: find.byType(InkWell),
        ),
      );
      expect(button.onTap, isNull);

      await tester.tap(find.text(l10n.startPractice), warnIfMissed: false);
      await tester.pumpAndSettle();
      verifyNever(
        () => practice.start('e1'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('retakes list newest first with their score and open a result', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        cost: 30,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer(
        (_) async => ExamDetail(summary: summary, unlocked: true),
      );
      when(() => practice.attempts('e1')).thenAnswer(
        (_) async => <Attempt>[
          Attempt(
            id: 'att-2',
            examId: 'e1',
            status: AttemptStatus.closed,
            answersCount: 10,
            correctCount: 7,
            awardedMarks: 18,
            startedAt: DateTime(2026, 12, 3),
            lastActivityAt: DateTime(2026, 12, 3),
            closedAt: DateTime(2026, 12, 4),
          ),
          Attempt(
            id: 'att-1',
            examId: 'e1',
            status: AttemptStatus.closed,
            answersCount: 10,
            correctCount: 5,
            awardedMarks: 12.5,
            startedAt: DateTime(2026, 11, 20),
            lastActivityAt: DateTime(2026, 11, 20),
            closedAt: DateTime(2026, 11, 21),
          ),
        ],
      );

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);
      final Formatters fmt = Provider.of<Formatters>(
        tester.element(find.byType(ExamDetailScreen)),
        listen: false,
      );
      final Finder newest = find.text(
        l10n.attemptScore(fmt.marks(18), fmt.marks(summary.totalMarks)),
      );
      final Finder oldest = find.text(
        l10n.attemptScore(fmt.marks(12.5), fmt.marks(summary.totalMarks)),
      );

      expect(find.text(l10n.attemptHistory), findsOneWidget);
      expect(newest, findsOneWidget);
      expect(oldest, findsOneWidget);
      expect(
        tester.getTopLeft(newest).dy,
        lessThan(tester.getTopLeft(oldest).dy),
      );

      await tester.tap(newest);
      await tester.pumpAndSettle();
      expect(find.text('RESULT att-2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an open attempt shows as running and resumes its session', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        free: true,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer((_) async => ExamDetail(summary: summary));
      when(() => practice.attempts('e1')).thenAnswer(
        (_) async => <Attempt>[
          Attempt(
            id: 'att-9',
            examId: 'e1',
            status: AttemptStatus.open,
            answersCount: 3,
            correctCount: 2,
            awardedMarks: 4,
            startedAt: DateTime(2026, 12, 5),
            lastActivityAt: DateTime(2026, 12, 5),
          ),
        ],
      );

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);

      expect(find.text(l10n.attemptInProgress), findsOneWidget);

      await tester.tap(find.text(l10n.attemptInProgress));
      await tester.pumpAndSettle();
      expect(find.text('SESSION att-9'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a history the server cannot list never hides the paper', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'رياضيات',
        year: 2026,
        free: true,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer((_) async => ExamDetail(summary: summary));
      when(
        () => practice.attempts('e1'),
      ).thenThrow(const AppFailure.network());

      await pump(tester, '/exams/e1', detailRoutes());
      final AppLocalizations l10n = l10nOf(tester, ExamDetailScreen);

      expect(find.text(l10n.startPractice), findsOneWidget);
      expect(find.text(l10n.attemptHistory), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the record survives 320dp with large text in the dark', (
      tester,
    ) async {
      final ExamSummary summary = _exam(
        id: 'e1',
        subject: 'اللغة العربية وأدبها في السودان',
        year: 2026,
        cost: 30,
      );
      when(
        () => exams.detail('e1'),
      ).thenAnswer(
        (_) async => ExamDetail(
          summary: summary,
          instructions:
              'اقرأ كل سؤال قبل الإجابة ثم اكتب إجابتك كاملة في المكان المخصص.',
        ),
      );
      when(() => practice.attempts('e1')).thenAnswer(
        (_) async => <Attempt>[
          Attempt(
            id: 'att-2',
            examId: 'e1',
            status: AttemptStatus.closed,
            answersCount: 10,
            correctCount: 7,
            awardedMarks: 18,
            startedAt: DateTime(2026, 12, 3),
            lastActivityAt: DateTime(2026, 12, 3),
            closedAt: DateTime(2026, 12, 4),
          ),
          Attempt(
            id: 'att-1',
            examId: 'e1',
            status: AttemptStatus.closed,
            answersCount: 10,
            correctCount: 5,
            awardedMarks: 12.5,
            startedAt: DateTime(2026, 11, 20),
            lastActivityAt: DateTime(2026, 11, 20),
            closedAt: DateTime(2026, 11, 21),
          ),
        ],
      );

      await pump(
        tester,
        '/exams/e1',
        detailRoutes(),
        width: 320,
        scale: 2,
        dark: true,
      );

      expect(find.byType(ExamDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

extension on ExamPage {
  ExamPage copyWithItems(List<ExamSummary> items) =>
      ExamPage(items: items, total: total, limit: limit, skip: skip);
}
