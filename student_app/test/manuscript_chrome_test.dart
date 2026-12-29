/// The Manuscript chrome: the top bar's menu and theme toggle, the drawer with
/// its groups and shared appearance control, the five-tab shell order, and the
/// drawer's navigation and sign-out wiring.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/theme_controller.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';
import 'package:student_app/features/wallet/domain/wallet_repository.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';
import 'package:student_app/shared/manuscript/library_top_bar.dart';
import 'package:student_app/shared/widgets/app_drawer.dart';
import 'package:student_app/shared/widgets/app_shell.dart';

class _MockServices extends Mock implements AppServices {}

class _MockAuth extends Mock implements AuthController {}

class _MockWalletRepo extends Mock implements WalletRepository {}

class _Tab extends StatelessWidget {
  const _Tab({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return LibraryPage(
      menu: true,
      title: label,
      child: Center(child: Text('$label PAGE')),
    );
  }
}

GoRoute _page(String path, String label) => GoRoute(
  path: path,
  builder: (BuildContext context, GoRouterState state) =>
      Scaffold(body: Center(child: Text(label))),
);

List<RouteBase> _routes() => <RouteBase>[
  StatefulShellRoute.indexedStack(
    builder:
        (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell shell,
        ) => AppShell(shell: shell, location: state.uri.path),
    branches: <StatefulShellBranch>[
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: Routes.home,
            builder: (_, _) => const _Tab(label: 'HOME'),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: Routes.subjects,
            builder: (_, _) => const _Tab(label: 'SUBJECTS'),
            routes: <RouteBase>[
              GoRoute(
                path: ':id',
                builder: (_, GoRouterState state) =>
                    _Tab(label: 'SUBJECT ${state.pathParameters['id']}'),
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: Routes.exams,
            builder: (_, _) => const _Tab(label: 'EXAMS'),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: Routes.practice,
            builder: (_, _) => const _Tab(label: 'PRACTICE'),
            routes: <RouteBase>[
              GoRoute(
                path: 'session/:attemptId',
                builder: (_, GoRouterState state) => Scaffold(
                  body: Center(
                    child: Text('SESSION ${state.pathParameters['attemptId']}'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: Routes.wallet,
            builder: (_, _) => const _Tab(label: 'WALLET'),
          ),
        ],
      ),
    ],
  ),
  _page(Routes.profile, 'PROFILE'),
  _page(Routes.packages, 'PACKAGES'),
  _page(Routes.activities, 'ACTIVITIES'),
  _page(Routes.materials, 'MATERIALS'),
  _page(Routes.payments, 'PAYMENTS'),
  _page(Routes.settings, 'SETTINGS'),
  _page(Routes.language, 'LANGUAGE'),
];

class _Harness {
  _Harness({
    required this.router,
    required this.theme,
    required this.prefs,
    required this.auth,
  });

  final GoRouter router;
  final ThemeController theme;
  final PrefsStore prefs;
  final _MockAuth auth;
}

void main() {
  Future<_Harness> pump(
    WidgetTester tester, {
    String location = Routes.home,
    String themeMode = 'light',
    String language = 'ar',
    double width = 390,
    double scale = 1,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'settings.theme': themeMode,
    });
    final PrefsStore prefs = await PrefsStore.open();
    final ThemeController theme = ThemeController(prefs);
    final LocaleController locale = LocaleController(prefs);
    final _MockAuth auth = _MockAuth();
    when(() => auth.user).thenReturn(null);
    when(() => auth.profile).thenReturn(null);
    when(() => auth.logout()).thenAnswer((_) async {});
    final WalletController wallet = WalletController(
      repository: _MockWalletRepo(),
    );
    final _MockServices services = _MockServices();
    when(() => services.auth).thenReturn(auth);
    when(() => services.theme).thenReturn(theme);
    when(() => services.locale).thenReturn(locale);
    when(() => services.wallet).thenReturn(wallet);

    final GoRouter router = GoRouter(
      initialLocation: location,
      routes: _routes(),
    );
    addTearDown(router.dispose);

    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: Formatters(locale: language)),
        ],
        child: ListenableBuilder(
          listenable: theme,
          builder: (BuildContext context, Widget? _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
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
      ),
    );
    await tester.pumpAndSettle();
    return _Harness(router: router, theme: theme, prefs: prefs, auth: auth);
  }

  AppLocalizations l10nOf(WidgetTester tester) => AppLocalizations.of(
    tester.element(find.byType(AppShell)),
  );

  Finder inDrawer(Finder matching) =>
      find.descendant(of: find.byType(AppDrawer), matching: matching);

  Finder selectedLabel(String label) => find.descendant(
    of: find.byType(AppDrawer),
    matching: find.byWidgetPredicate(
      (Widget widget) =>
          widget is Semantics &&
          widget.properties.selected == true &&
          widget.properties.label == label,
    ),
  );

  bool drawerOpen(WidgetTester tester) => tester
      .state<ScaffoldState>(
        find.byWidgetPredicate(
          (Widget widget) => widget is Scaffold && widget.drawer != null,
          skipOffstage: false,
        ),
      )
      .isDrawerOpen;

  Future<void> openDrawer(WidgetTester tester, AppLocalizations l10n) async {
    await tester.tap(find.byTooltip(l10n.menuOpen).first);
    await tester.pumpAndSettle();
    expect(drawerOpen(tester), isTrue);
  }

  group('top bar', () {
    testWidgets('the menu opens the drawer', (WidgetTester tester) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.byType(AppDrawer), findsNothing);
      await openDrawer(tester, l10n);
      expect(find.text(l10n.drawerStudy), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the toggle flips light and dark and persists the mode', (
      WidgetTester tester,
    ) async {
      final _Harness harness = await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(harness.theme.themeMode, ThemeMode.light);
      expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
      expect(find.byTooltip(l10n.themeSwitchToDark), findsOneWidget);

      await tester.tap(find.byType(ThemeToggleButton));
      await tester.pumpAndSettle();

      expect(harness.theme.themeMode, ThemeMode.dark);
      expect(harness.prefs.themeMode, 'dark');
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(AppShell))).brightness,
        Brightness.dark,
      );

      await tester.tap(find.byType(ThemeToggleButton));
      await tester.pumpAndSettle();

      expect(harness.theme.themeMode, ThemeMode.light);
      expect(harness.prefs.themeMode, 'light');
      expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('long-press offers light, dark and system', (
      WidgetTester tester,
    ) async {
      final _Harness harness = await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);

      await tester.longPress(find.byType(ThemeToggleButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.themeLight), findsOneWidget);
      expect(find.text(l10n.themeDark), findsOneWidget);
      expect(find.text(l10n.themeSystem), findsOneWidget);

      await tester.tap(
        find.widgetWithText(CheckedPopupMenuItem<ThemeMode>, l10n.themeSystem),
      );
      await tester.pumpAndSettle();

      expect(harness.theme.themeMode, ThemeMode.system);
      expect(harness.prefs.themeMode, 'system');
      expect(tester.takeException(), isNull);
    });

    testWidgets('in system mode the icon follows the effective brightness', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final _Harness harness = await pump(tester, themeMode: 'system');
      final AppLocalizations l10n = l10nOf(tester);

      expect(harness.theme.themeMode, ThemeMode.system);
      expect(
        Theme.of(tester.element(find.byType(AppShell))).brightness,
        Brightness.dark,
      );
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
      expect(find.byTooltip(l10n.themeSwitchToLight), findsOneWidget);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();

      expect(harness.theme.themeMode, ThemeMode.system);
      expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('drawer', () {
    testWidgets('renders its three groups and the navigation rows', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      expect(find.text(l10n.drawerStudy), findsOneWidget);
      expect(find.text(l10n.drawerAccount), findsOneWidget);
      expect(find.text(l10n.drawerApp), findsOneWidget);
      expect(inDrawer(find.text(l10n.home)), findsOneWidget);
      expect(inDrawer(find.text(l10n.navSubjects)), findsOneWidget);
      expect(inDrawer(find.text(l10n.exams)), findsOneWidget);
      expect(inDrawer(find.text(l10n.practice)), findsOneWidget);
      expect(inDrawer(find.text(l10n.wallet)), findsOneWidget);
      expect(inDrawer(find.text(l10n.profile)), findsOneWidget);
      expect(inDrawer(find.text(l10n.settingsTitle)), findsOneWidget);
      expect(inDrawer(find.text(l10n.appLanguage)), findsOneWidget);
      expect(find.text(l10n.drawerAppearance), findsOneWidget);
      expect(inDrawer(find.text(l10n.logout)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the selected row follows the current branch', (
      WidgetTester tester,
    ) async {
      await pump(tester, location: Routes.exams);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      expect(selectedLabel(l10n.exams), findsOneWidget);
      expect(selectedLabel(l10n.home), findsNothing);
      expect(selectedLabel(l10n.wallet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the appearance control and top-bar toggle share one mode', (
      WidgetTester tester,
    ) async {
      final _Harness harness = await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      expect(selectedLabel(l10n.themeLight), findsOneWidget);

      await tester.tap(inDrawer(find.text(l10n.themeDark)));
      await tester.pumpAndSettle();

      expect(harness.theme.themeMode, ThemeMode.dark);
      expect(selectedLabel(l10n.themeDark), findsOneWidget);
      expect(selectedLabel(l10n.themeLight), findsNothing);

      await tester.tapAt(const Offset(20, 300));
      await tester.pumpAndSettle();
      expect(drawerOpen(tester), isFalse);
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

      await tester.tap(find.byType(ThemeToggleButton));
      await tester.pumpAndSettle();
      expect(harness.theme.themeMode, ThemeMode.light);

      await openDrawer(tester, l10n);
      expect(selectedLabel(l10n.themeLight), findsOneWidget);
      expect(selectedLabel(l10n.themeDark), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sign-out goes through the shared confirmation', (
      WidgetTester tester,
    ) async {
      final _Harness harness = await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      await tester.tap(inDrawer(find.text(l10n.logout)));
      await tester.pumpAndSettle();

      expect(drawerOpen(tester), isFalse);
      expect(find.text(l10n.logoutConfirmTitle), findsOneWidget);
      verifyNever(() => harness.auth.logout());

      await tester.tap(find.widgetWithText(FilledButton, l10n.logout));
      await tester.pumpAndSettle();

      verify(() => harness.auth.logout()).called(1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('navigation closes the drawer first', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      await tester.tap(inDrawer(find.text(l10n.exams)));
      await tester.pumpAndSettle();

      expect(drawerOpen(tester), isFalse);
      expect(find.text('EXAMS PAGE'), findsOneWidget);
      expect(tester.widget<Semantics>(
            find.descendant(
              of: find.byType(AppShell),
              matching: find.byWidgetPredicate(
                (Widget widget) =>
                    widget is Semantics &&
                    widget.properties.selected == true &&
                    widget.properties.label == l10n.exams,
              ),
            ),
          ).properties.label,
        isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the profile row opens the profile page', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      await tester.tap(inDrawer(find.text(l10n.profile)));
      await tester.pumpAndSettle();
      expect(drawerOpen(tester), isFalse);
      expect(find.text('PROFILE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the drawer fits 320dp with large text in the dark', (
      WidgetTester tester,
    ) async {
      await pump(tester, themeMode: 'dark', width: 320, scale: 2);
      final AppLocalizations l10n = l10nOf(tester);
      await openDrawer(tester, l10n);

      expect(inDrawer(find.text(l10n.wallet)), findsOneWidget);
      expect(find.text(l10n.drawerAppearance), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('shell', () {
    testWidgets('five tabs read right to left in Arabic', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);

      final double home = tester.getCenter(find.text(l10n.home)).dx;
      final double subjects = tester.getCenter(find.text(l10n.navSubjects)).dx;
      final double exams = tester.getCenter(find.text(l10n.exams)).dx;
      final double practice = tester.getCenter(find.text(l10n.practice)).dx;
      final double wallet = tester.getCenter(find.text(l10n.wallet)).dx;
      expect(home, greaterThan(subjects));
      expect(subjects, greaterThan(exams));
      expect(exams, greaterThan(practice));
      expect(practice, greaterThan(wallet));
      expect(tester.takeException(), isNull);
    });

    testWidgets('five tabs read left to right in English', (
      WidgetTester tester,
    ) async {
      await pump(tester, language: 'en');
      final AppLocalizations l10n = l10nOf(tester);

      final double home = tester.getCenter(find.text(l10n.home)).dx;
      final double subjects = tester.getCenter(find.text(l10n.navSubjects)).dx;
      final double exams = tester.getCenter(find.text(l10n.exams)).dx;
      final double practice = tester.getCenter(find.text(l10n.practice)).dx;
      final double wallet = tester.getCenter(find.text(l10n.wallet)).dx;
      expect(home, lessThan(subjects));
      expect(subjects, lessThan(exams));
      expect(exams, lessThan(practice));
      expect(practice, lessThan(wallet));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tab switches branches and marks itself selected', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final AppLocalizations l10n = l10nOf(tester);

      await tester.tap(find.text(l10n.wallet));
      await tester.pumpAndSettle();

      expect(find.text('WALLET PAGE'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.selected == true &&
              widget.properties.label == l10n.wallet,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a deep link opens the subject inside the shell', (
      WidgetTester tester,
    ) async {
      await pump(tester, location: '/subjects/s1');
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text('SUBJECT s1 PAGE'), findsOneWidget);
      expect(find.text(l10n.home), findsOneWidget, reason: 'the tab bar stays');
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.selected == true &&
              widget.properties.label == l10n.navSubjects,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a practice run hides the tab bar', (
      WidgetTester tester,
    ) async {
      await pump(tester, location: '/practice/session/att-1');
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text('SESSION att-1'), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsNothing);
      expect(find.text(l10n.home), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
