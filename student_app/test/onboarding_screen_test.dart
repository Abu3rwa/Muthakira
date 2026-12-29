import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/auth/presentation/screens/onboarding_art.dart';
import 'package:student_app/features/auth/presentation/screens/onboarding_screen.dart';

class _MockServices extends Mock implements AppServices {}

class _MockPrefs extends Mock implements PrefsStore {}

void main() {
  late _MockServices services;
  late _MockPrefs prefs;

  setUp(() {
    services = _MockServices();
    prefs = _MockPrefs();
    when(() => services.prefs).thenReturn(prefs);
    when(() => prefs.setOnboardingDone()).thenAnswer((_) async {});
  });

  Widget app() {
    final GoRouter router = GoRouter(
      initialLocation: Routes.intro,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.intro,
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(
          path: Routes.welcome,
          builder: (_, _) => const Scaffold(body: Text('welcome')),
        ),
        GoRoute(
          path: Routes.signup,
          builder: (_, _) => const Scaffold(body: Text('signup')),
        ),
        GoRoute(
          path: Routes.login,
          builder: (_, _) => const Scaffold(body: Text('login')),
        ),
      ],
    );
    addTearDown(router.dispose);
    return MultiProvider(
      providers: [Provider<AppServices>.value(value: services)],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  Future<void> openDemo(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    for (int page = 0; page < 2; page++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
  }

  Finder demoOption(String label) => find.descendant(
    of: find.byType(OnboardingDemo),
    matching: find.text(label),
  );

  testWidgets('every step states a product promise', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('الدروس كاملة، لا ملخصات'), findsOneWidget);
    expect(
      find.text(
        'كل درس من منهج الشهادة السودانية كما هو في الكتاب المدرسي، بالتفصيل الذي تحتاجه.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('السنوات السابقة بين يديك'), findsOneWidget);

    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('تدرّب بعد كل درس'), findsOneWidget);
    expect(find.text('اختر إجابة واحدة'), findsOneWidget);
  });

  testWidgets('the sample question answers green on the right pick', (
    WidgetTester tester,
  ) async {
    await openDemo(tester);
    await tester.tap(demoOption('مبتدأ مرفوع'));
    await tester.pumpAndSettle();
    expect(find.text('أحسنت! «العلمُ» مبتدأ مرفوع.'), findsOneWidget);
  });

  testWidgets('a wrong pick shows the right answer and can be retried', (
    WidgetTester tester,
  ) async {
    await openDemo(tester);
    await tester.tap(demoOption('فاعل مرفوع'));
    await tester.pumpAndSettle();
    expect(find.text('ليست هذه. الصحيح: «مبتدأ مرفوع».'), findsOneWidget);

    await tester.tap(find.byTooltip('إعادة السؤال'));
    await tester.pumpAndSettle();
    expect(find.text('اختر إجابة واحدة'), findsOneWidget);
    await tester.tap(demoOption('مبتدأ مرفوع'));
    await tester.pumpAndSettle();
    expect(find.text('أحسنت! «العلمُ» مبتدأ مرفوع.'), findsOneWidget);
  });

  testWidgets('skip saves onboarding and opens welcome', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();
    verify(() => prefs.setOnboardingDone()).called(1);
    expect(find.text('welcome'), findsOneWidget);
  });

  testWidgets('the last step hands the student to signup', (
    WidgetTester tester,
  ) async {
    await openDemo(tester);
    await tester.tap(find.text('ابدأ الآن'));
    await tester.pumpAndSettle();
    verify(() => prefs.setOnboardingDone()).called(1);
    expect(find.text('signup'), findsOneWidget);
  });

  testWidgets('a 320dp phone lays out every step without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openDemo(tester);
    expect(find.text('تدرّب بعد كل درس'), findsOneWidget);
    await tester.tap(demoOption('مبتدأ مرفوع'));
    await tester.pumpAndSettle();
    expect(find.text('أحسنت! «العلمُ» مبتدأ مرفوع.'), findsOneWidget);
  });
}
