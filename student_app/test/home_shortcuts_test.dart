import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/tokens.dart';
import 'package:student_app/features/home/presentation/home_actions.dart';

class _MockServices extends Mock implements AppServices {}

class _MockPrefs extends Mock implements PrefsStore {}

const List<IconData> _icons = <IconData>[
  Icons.extension_outlined,
  Icons.track_changes_rounded,
  Icons.sticky_note_2_outlined,
  Icons.inventory_2_outlined,
];

void main() {
  Future<(List<String> calls, _MockPrefs prefs)> pumpActions(
    WidgetTester tester, {
    required String language,
    double width = 390,
    double textScale = 1,
    bool dark = false,
    bool seen = true,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final _MockServices services = _MockServices();
    final _MockPrefs prefs = _MockPrefs();
    when(() => prefs.activitiesSeen).thenReturn(seen);
    when(() => prefs.setActivitiesSeen()).thenAnswer((_) async {});
    when(() => services.prefs).thenReturn(prefs);
    final List<String> calls = <String>[];
    await tester.pumpWidget(
      Provider<AppServices>.value(
        value: services,
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: HomeActions(
                    onActivities: () => calls.add('activities'),
                    onAdaptive: () => calls.add('adaptive'),
                    onMaterials: () => calls.add('materials'),
                    onExams: () => calls.add('exams'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (calls, prefs);
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(HomeActions)));

  List<String> labelsOf(AppLocalizations l10n) => <String>[
    l10n.activitiesTitle,
    l10n.homeActionAdaptive,
    l10n.homeActionMaterials,
    l10n.homeActionExamBank,
  ];

  Set<int> rowsOf(WidgetTester tester) => <int>{
    for (final IconData icon in _icons)
      tester.getCenter(find.byIcon(icon)).dy.round(),
  };

  for (final String language in <String>['ar', 'en']) {
    testWidgets('$language four actions fire in order', (
      WidgetTester tester,
    ) async {
      final (List<String> calls, _) = await pumpActions(
        tester,
        language: language,
      );
      final AppLocalizations l10n = l10nOf(tester);
      expect(
        Directionality.of(tester.element(find.byType(HomeActions))),
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      for (final String label in labelsOf(l10n)) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(calls, <String>['activities', 'adaptive', 'materials', 'exams']);
    });

    testWidgets('$language four actions keep one row at 390dp', (
      WidgetTester tester,
    ) async {
      await pumpActions(tester, language: language);
      final AppLocalizations l10n = l10nOf(tester);
      expect(tester.takeException(), isNull);
      expect(rowsOf(tester).length, 1);
      for (final String label in labelsOf(l10n)) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('$language four actions form a 2x2 at 320dp', (
      WidgetTester tester,
    ) async {
      await pumpActions(tester, language: language, width: 320);
      expect(tester.takeException(), isNull);
      final List<double> y = <double>[
        for (final IconData icon in _icons)
          tester.getCenter(find.byIcon(icon)).dy,
      ];
      expect(y[0], moreOrLessEquals(y[1]));
      expect(y[2], moreOrLessEquals(y[3]));
      expect(y[0], isNot(moreOrLessEquals(y[2])));
      expect(find.text(l10nOf(tester).activitiesTitle), findsOneWidget);
    });

    testWidgets('$language four actions form a 2x2 at 2x text', (
      WidgetTester tester,
    ) async {
      await pumpActions(tester, language: language, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(rowsOf(tester).length, 2);
      for (final String label in labelsOf(l10nOf(tester))) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('$language four actions stay legible in dark mode', (
      WidgetTester tester,
    ) async {
      await pumpActions(tester, language: language, dark: true);
      expect(tester.takeException(), isNull);
      const ManuscriptColors colors = ManuscriptColors.dark;
      for (final IconData icon in _icons) {
        expect(tester.widget<Icon>(find.byIcon(icon)).color, colors.ink);
      }
      for (final AnimatedContainer container
          in tester.widgetList<AnimatedContainer>(
            find.byType(AnimatedContainer),
          )) {
        final BoxDecoration decoration = container.decoration! as BoxDecoration;
        expect(decoration.color, colors.paperRaised);
      }
    });
  }

  testWidgets('the new dot stays on Activities until it is opened', (
    WidgetTester tester,
  ) async {
    final (List<String> calls, _MockPrefs prefs) = await pumpActions(
      tester,
      language: 'ar',
      seen: false,
    );
    final AppLocalizations l10n = l10nOf(tester);
    Finder badge() => find.byWidgetPredicate(
      (Widget widget) =>
          widget is Semantics &&
          widget.properties.label ==
              '${l10n.activitiesTitle}، ${l10n.homeNewBadge}',
    );
    expect(badge(), findsOneWidget);

    await tester.tap(find.text(l10n.activitiesTitle));
    await tester.pumpAndSettle();

    expect(calls, <String>['activities']);
    expect(badge(), findsNothing);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Semantics &&
            widget.properties.label == l10n.activitiesTitle,
      ),
      findsOneWidget,
    );
    verify(() => prefs.setActivitiesSeen()).called(1);
  });

  testWidgets('a student who already opened Activities sees no dot', (
    WidgetTester tester,
  ) async {
    await pumpActions(tester, language: 'ar');
    final AppLocalizations l10n = l10nOf(tester);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Semantics &&
            (widget.properties.label?.contains(l10n.homeNewBadge) ?? false),
      ),
      findsNothing,
    );
  });
}
