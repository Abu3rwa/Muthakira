import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/tokens.dart';
import 'package:student_app/core/utils/digits.dart';
import 'package:student_app/core/utils/screen_state.dart';
import 'package:student_app/features/home/data/home_progress.dart';
import 'package:student_app/features/home/presentation/balance_chip.dart';
import 'package:student_app/features/home/presentation/resume_card.dart';
import 'package:student_app/features/home/presentation/subject_books.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/wallet/domain/entities.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';

class _MockServices extends Mock implements AppServices {}

class _MockWallet extends Mock implements WalletController {}

const WalletSnapshot _snapshot = WalletSnapshot(
  balance: 120,
  reserved: 0,
  available: 120,
);

final Subject _subject = Subject(
  id: 's1',
  portableId: 'arabic',
  name: 'اللغة العربية',
  classLevel: '3',
  language: 'ar',
  iconKey: 'book',
  color: 0xFF8E3B52,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
  subjectFamily: 'arabic',
);

SubjectStats _stats({int due = 0, int lessons = 0, int done = 0}) =>
    SubjectStats(
      books: 1,
      units: 1,
      lessons: lessons,
      completedLessons: done,
      cards: due,
      newCards: 0,
      dueCards: due,
    );

double _contrast(Color a, Color b) {
  final double high = math.max(a.computeLuminance(), b.computeLuminance());
  final double low = math.min(a.computeLuminance(), b.computeLuminance());
  return (high + 0.05) / (low + 0.05);
}

void main() {
  Future<(_MockServices, _MockWallet)> pump(
    WidgetTester tester, {
    required Widget child,
    String language = 'ar',
    double width = 390,
    bool dark = false,
    ScreenState<WalletSnapshot>? walletState,
  }) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final _MockServices services = _MockServices();
    final _MockWallet wallet = _MockWallet();
    if (walletState != null) {
      when(() => wallet.state).thenReturn(walletState);
    }
    when(() => wallet.available).thenReturn(120);
    when(() => wallet.refresh()).thenAnswer((_) async {});
    when(() => services.wallet).thenReturn(wallet);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return (services, wallet);
  }

  group('ResumeCard', () {
    testWidgets('an open attempt shows subject, segments and both numbers', (
      WidgetTester tester,
    ) async {
      final DateTime at = DateTime.now().subtract(const Duration(minutes: 5));
      int resumptions = 0;
      int starts = 0;
      await pump(
        tester,
        child: ResumeCard(
          resume: HomeResume(
            attemptId: 'a1',
            subject: 'رياضيات',
            session: 'الدور الأول',
            year: 2026,
            classLevel: '3',
            answered: 3,
            total: 10,
            lastActivityAt: at,
          ),
          motto: 'خطوة',
          onResume: () => resumptions += 1,
          onStart: () => starts += 1,
        ),
      );
      final BuildContext context = tester.element(find.byType(ResumeCard));
      final AppLocalizations l10n = AppLocalizations.of(context);
      final String progress = l10n.homeResumeProgress('٣', '١٠');

      expect(tester.takeException(), isNull);
      expect(find.text('رياضيات'), findsOneWidget);
      expect(find.text(l10n.homeResumeLabel), findsOneWidget);
      expect(find.text(l10n.homeResumeCta), findsOneWidget);
      expect(find.text(l10n.homeStartCta), findsNothing);
      expect(
        find.text(toArabicIndicDigits(l10n.homeTimeMinutes(5))),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is RichText && widget.text.toPlainText() == progress,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics && widget.properties.label == progress,
        ),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.homeResumeCta));
      await tester.pump();
      expect(resumptions, 1);
      expect(starts, 0);
    });

    testWidgets('no open attempt offers today practice instead', (
      WidgetTester tester,
    ) async {
      int resumptions = 0;
      int starts = 0;
      await pump(
        tester,
        child: ResumeCard(
          resume: null,
          motto: 'خطوة',
          onResume: () => resumptions += 1,
          onStart: () => starts += 1,
        ),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(ResumeCard)),
      );

      expect(tester.takeException(), isNull);
      expect(find.text(l10n.homeStartTitle), findsOneWidget);
      expect(find.text(l10n.homeStartLabel), findsOneWidget);
      expect(find.text(l10n.homeStartCta), findsOneWidget);
      expect(find.text(l10n.homeResumeLabel), findsNothing);
      expect(find.text('خطوة'), findsOneWidget);

      await tester.tap(find.text(l10n.homeStartCta));
      await tester.pump();
      expect(starts, 1);
      expect(resumptions, 0);
    });

    testWidgets('the loading placeholder is the maroon block with no text', (
      WidgetTester tester,
    ) async {
      await pump(tester, child: const ResumeCardPlaceholder());
      expect(tester.takeException(), isNull);
      expect(find.byType(Text), findsNothing);
      expect(find.byType(CustomPaint), findsWidgets);
    });
  });

  group('BalanceChip', () {
    testWidgets('shows the real amount and its spoken label', (
      WidgetTester tester,
    ) async {
      int topUps = 0;
      await pump(
        tester,
        child: BalanceChip(onTopUp: () => topUps += 1),
        walletState: const ScreenData<WalletSnapshot>(_snapshot),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(BalanceChip)),
      );
      expect(find.text('١٢٠'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.label == l10n.homeBalanceSemantics('١٢٠'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('١٢٠'));
      expect(topUps, 1);
    });

    testWidgets(
      'a failed read shows a dash and an inline retry, never a zero',
      (WidgetTester tester) async {
        final (_, _MockWallet wallet) = await pump(
          tester,
          child: BalanceChip(onTopUp: () {}),
          walletState: const ScreenError<WalletSnapshot>(AppFailure.network()),
        );
        final AppLocalizations l10n = AppLocalizations.of(
          tester.element(find.byType(BalanceChip)),
        );
        expect(find.text('—'), findsOneWidget);
        expect(find.text('٠'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (Widget widget) =>
                widget is Semantics &&
                widget.properties.label == l10n.walletUnavailable,
          ),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip(l10n.retry));
        await tester.pump();
        verify(() => wallet.refresh()).called(1);
      },
    );

    testWidgets('a pending read shows a spinner, not a number', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        child: BalanceChip(onTopUp: () {}),
        walletState: const ScreenLoading<WalletSnapshot>(),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('١٢٠'), findsNothing);
      expect(find.text('—'), findsNothing);
    });
  });

  group('SubjectBook status', () {
    testWidgets('due cards win over lesson progress', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        child: SubjectBook(
          data: SubjectBookData(
            subject: _subject,
            stats: _stats(due: 3, lessons: 10, done: 2),
          ),
          onTap: () {},
        ),
      );
      final BuildContext context = tester.element(find.byType(SubjectBook));
      final AppLocalizations l10n = AppLocalizations.of(context);
      expect(
        find.text(toArabicIndicDigits(l10n.homeBookDue(3))),
        findsOneWidget,
      );
    });

    testWidgets('lesson progress shows when nothing is due', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        child: SubjectBook(
          data: SubjectBookData(
            subject: _subject,
            stats: _stats(lessons: 10, done: 2),
          ),
          onTap: () {},
        ),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(SubjectBook)),
      );
      expect(find.text(l10n.homeBookLessons('٢', '١٠')), findsOneWidget);
    });

    testWidgets('an empty subject shows no status line', (
      WidgetTester tester,
    ) async {
      await pump(
        tester,
        child: SubjectBook(
          data: SubjectBookData(subject: _subject, stats: _stats()),
          onTap: () {},
        ),
      );
      expect(find.textContaining('درس'), findsNothing);
      expect(find.textContaining('للمراجعة'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics && widget.properties.label == _subject.name,
        ),
        findsOneWidget,
      );
    });
  });

  test('manuscript palette keeps its contrast floors', () {
    const ManuscriptColors light = ManuscriptColors.light;
    const ManuscriptColors dark = ManuscriptColors.dark;
    const List<BookPalette> books = <BookPalette>[
      BookPalette.maroon,
      BookPalette.teal,
      BookPalette.indigo,
      BookPalette.ochre,
      BookPalette.plum,
    ];
    for (final BookPalette book in books) {
      expect(
        _contrast(light.cream, book.background),
        greaterThanOrEqualTo(7.0),
        reason: 'cream on ${book.background}',
      );
      expect(
        _contrast(book.muted, book.background),
        greaterThanOrEqualTo(4.5),
        reason: 'muted on ${book.background}',
      );
    }
    expect(_contrast(light.cream, light.resumeBg), greaterThanOrEqualTo(7.0));
    expect(_contrast(dark.cream, dark.resumeBg), greaterThanOrEqualTo(7.0));
    expect(
      _contrast(light.resumeOnGold, light.gold),
      greaterThanOrEqualTo(4.5),
    );
    expect(_contrast(dark.resumeOnGold, dark.gold), greaterThanOrEqualTo(4.5));
  });
}
