import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/exams/presentation/focus_question_card.dart';
import 'package:student_app/features/exams/presentation/paper_viewer_screen.dart';
import 'package:student_app/features/practice/presentation/practice_panels.dart';
import 'package:student_app/features/subjects/domain/study_figure.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_stored_figure.dart';

class _Services extends Mock implements AppServices {}

class _Exams extends Mock implements ExamRepository {}

const ExamSummary _summary = ExamSummary(
  id: 'paper',
  examKey: 'paper',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: 'الثالث',
  subject: 'الأحياء',
  language: 'ar',
);
const Question _mcq = Question(
  id: 'q1',
  path: '1.1',
  type: 'mcq',
  text: 'ما مصدر الطاقة؟',
  marks: 2,
  options: <String>['الماء', 'ضوء الشمس', 'التربة'],
);

const StudyFigure _mapFigure = StudyFigure(
  key: 'geo-sudan-map',
  subject: 'الجغرافيا',
  format: 'svg',
  content:
      "<svg viewBox='0 0 100 60'><rect width='100' height='60' fill='#cccccc'/></svg>",
  title: 'خريطة السودان',
  altText: 'خريطة السودان',
);

void main() {
  late _Services services;
  late _Exams exams;
  setUp(() {
    services = _Services();
    exams = _Exams();
    when(() => services.examRepository).thenReturn(exams);
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        unlocked: true,
        questions: <Question>[_mcq],
      ),
    );
  });

  Future<void> open(
    WidgetTester tester, {
    Widget child = const PaperViewerScreen(examId: 'paper'),
    double width = 390,
    double scale = 1,
    bool dark = false,
    Locale locale = const Locale('ar'),
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(
            value: Formatters(
              locale: locale.languageCode,
              digitStyle: locale.languageCode == 'en'
                  ? DigitStyle.western
                  : DigitStyle.arabicIndic,
            ),
          ),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'the reader shows the paper and every option, never its answers',
    (tester) async {
      await open(tester);
      verifyNever(() => exams.keys('paper'));
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(PaperViewerScreen)),
      );
      expect(find.byType(FocusQuestionCard), findsOneWidget);
      expect(find.text('ما مصدر الطاقة؟'), findsOneWidget);
      expect(find.text('أ. الماء'), findsOneWidget);
      expect(find.text('ب. ضوء الشمس'), findsOneWidget);
      expect(find.text('ج. التربة'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('paper-answer-q1')),
        findsNothing,
      );
      expect(find.text(l10n.modelAnswer), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('locked papers never request keys or expose paid answers', (
    tester,
  ) async {
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        questions: <Question>[
          Question(
            id: 'q1',
            path: '1',
            type: 'short_answer',
            text: 'سؤال مدفوع',
            rawKey: 'SECRET KEY',
            modelAnswer: 'SECRET MODEL',
          ),
          Question(
            id: 'q2',
            path: '2',
            type: 'true_false',
            text: 'سؤال مجاني',
            access: 'trial',
            rawKey: false,
          ),
        ],
      ),
    );
    await open(tester);
    verifyNever(() => exams.keys('paper'));
    expect(find.text('SECRET KEY'), findsNothing);
    expect(find.text('SECRET MODEL'), findsNothing);
    expect(find.text('سؤال مدفوع'), findsOneWidget);
    expect(find.text('سؤال مجاني'), findsOneWidget);
  });

  testWidgets('matching context stays visible without revealing the key', (
    tester,
  ) async {
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        unlocked: true,
        stimuli: <Stimulus>[
          Stimulus(id: 's', kind: 'passage', text: 'النص المشترك'),
        ],
        questions: <Question>[
          Question(
            id: 'section',
            path: '1',
            type: 'matching',
            text: 'صِل كل جزء بوظيفته',
            isContainer: true,
            stimulusId: 's',
            options: <String>['التنفس', 'نقل الغذاء'],
          ),
          Question(
            id: 'q1',
            parentId: 'section',
            path: '1.1',
            type: 'matching_item',
            text: 'الرئة',
            rawKey: 'A',
          ),
        ],
      ),
    );
    await open(tester);
    expect(find.text('النص المشترك'), findsOneWidget);
    expect(find.text('صِل كل جزء بوظيفته'), findsOneWidget);
    expect(find.text('الرئة'), findsOneWidget);
    // Choices belong to the paper, so they stay; only the key is gone.
    expect(find.text('أ. التنفس'), findsOneWidget);
    expect(find.text('ب. نقل الغذاء'), findsOneWidget);
    expect(find.byType(FigureStimulusChip), findsNothing);
  });

  testWidgets('a table_fill prompt keeps its skeleton and is never filled', (
    tester,
  ) async {
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        unlocked: true,
        questions: <Question>[
          Question(
            id: 'q1',
            path: '1',
            type: 'table_fill',
            text:
                'أكمل الجدول\n| الجزء | الوظيفة |\n| --- | --- |\n| الورقة | ___ |',
            rawKey: <String, Object?>{'1.1': 'البناء الضوئي'},
          ),
        ],
      ),
    );
    await open(tester, width: 320, scale: 1.6);
    expect(find.textContaining('أكمل الجدول'), findsOneWidget);
    expect(find.textContaining('الورقة'), findsOneWidget);
    expect(find.textContaining('___'), findsOneWidget);
    expect(find.text('البناء الضوئي'), findsNothing);
    expect(find.byType(Table), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unparseable table keeps its original prompt', (tester) async {
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => const ExamDetail(
        summary: _summary,
        questions: <Question>[
          Question(
            id: 'q1',
            path: '1',
            type: 'table_fill',
            text: 'Keep | this source text',
            rawKey: <String, Object?>{'1.1': 'Answer'},
          ),
        ],
      ),
    );
    await open(tester);
    expect(find.text('Keep | this source text'), findsOneWidget);
    expect(find.byType(Table), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final double width in <double>[320, 360, 390]) {
    for (final bool dark in <bool>[false, true]) {
      testWidgets(
        'paper card fits ${width}px, large Arabic text, dark=$dark',
        (tester) async {
          await open(tester, width: width, scale: 1.6, dark: dark);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(find.text('ب. ضوء الشمس'), 120);
          expect(find.text('ب. ضوء الشمس'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'a figure stimulus draws from the paper payload, not a fallback',
    (tester) async {
      when(() => exams.detail('paper')).thenAnswer(
        (_) async => const ExamDetail(
          summary: _summary,
          unlocked: true,
          questions: <Question>[
            Question(
              id: 'q1',
              path: '1.1',
              type: 'mcq',
              stimulusId: 's1',
              text: 'ما الدولة المشار إليها على الخريطة؟',
            ),
          ],
          stimuli: <Stimulus>[
            Stimulus(
              id: 's1',
              kind: 'figure',
              title: 'خريطة السودان',
              text: 'geo-sudan-map',
              figureKey: 'geo-sudan-map',
            ),
          ],
          figures: <StudyFigure>[_mapFigure],
        ),
      );
      await open(tester, width: 360);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.bySemanticsLabel('خريطة السودان'), findsAtLeastNWidgets(1));
      expect(find.text('افتح هذا الشكل من مادته لعرضه.'), findsNothing);
      expect(find.text('geo-sudan-map'), findsNothing);
      final Finder chip = find.descendant(
        of: find.byType(FocusQuestionCard),
        matching: find.byType(ActionChip),
      );
      expect(chip, findsOneWidget);
      final AppLocalizations l10n = AppLocalizations.of(tester.element(chip));
      expect(
        find.descendant(of: chip, matching: find.text(l10n.figureViewMap)),
        findsOneWidget,
      );
      expect(find.text('خريطة السودان'), findsOneWidget);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byTooltip(l10n.close));
      await tester.pumpAndSettle();
      expect(find.byType(FocusQuestionCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('all ten descendant questions retain their figure shortcut', (
    tester,
  ) async {
    when(() => exams.detail('paper')).thenAnswer(
      (_) async => ExamDetail(
        summary: _summary,
        unlocked: true,
        questions: <Question>[
          const Question(
            id: 'section',
            path: '1',
            type: 'container',
            text: 'اقرأ الخريطة',
            isContainer: true,
            stimulusId: 'map',
          ),
          Question.fromJson(<String, Object?>{
            'id': 'nested',
            'parent_id': 'section',
            'path': '1.1',
            'type': 'container',
            'text': 'أجب عن الأسئلة',
            'is_container': true,
            'stimulus_id': '',
          }),
          for (int i = 1; i <= 10; i++)
            Question.fromJson(<String, Object?>{
              'id': 'q$i',
              'parent_id': 'nested',
              'path': '1.1.$i',
              'type': 'short_answer',
              'text': 'سؤال $i',
              if (i == 5) 'stimulus_id': 'own',
              if (i == 6) 'stimulus_id': 'passage',
            }),
          Question.fromJson(<String, Object?>{
            'id': 'unrelated',
            'path': '2',
            'type': 'short_answer',
            'text': 'سؤال مستقل',
          }),
        ],
        stimuli: const <Stimulus>[
          Stimulus(id: 'map', kind: 'figure', text: '[[fig:geo-sudan-map]]'),
          Stimulus(id: 'passage', kind: 'passage', text: 'نص خاص بالسؤال'),
          Stimulus(
            id: 'own',
            kind: 'figure',
            text: 'circuit',
            title: 'دائرة كهربائية',
          ),
        ],
        figures: const <StudyFigure>[
          _mapFigure,
          StudyFigure(
            key: 'circuit',
            format: 'svg',
            content:
                "<svg viewBox='0 0 100 20'><rect width='100' height='20'/></svg>",
          ),
        ],
      ),
    );
    await open(tester, width: 360, scale: 1.3);
    for (int i = 1; i <= 10; i++) {
      final Finder card = find.byWidgetPredicate(
        (Widget widget) =>
            widget is FocusQuestionCard && widget.question.id == 'q$i',
      );
      final Finder chip = find.descendant(
        of: card,
        matching: find.byType(FigureStimulusChip),
      );
      await tester.scrollUntilVisible(chip, 200);
      expect(chip, findsOneWidget);
      expect(
        tester.widget<FigureStimulusChip>(chip).stimulus.id,
        i == 5 ? 'own' : 'map',
      );
      final Finder action = find.descendant(
        of: chip,
        matching: find.byType(ActionChip),
      );
      expect(tester.widget<ActionChip>(action).onPressed, isNotNull);
      final AppLocalizations l10n = AppLocalizations.of(tester.element(chip));
      expect(
        find.descendant(
          of: chip,
          matching: find.text(i == 5 ? l10n.figureView : l10n.figureViewMap),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
    final Finder unrelated = find.byWidgetPredicate(
      (Widget widget) =>
          widget is FocusQuestionCard && widget.question.id == 'unrelated',
    );
    await tester.scrollUntilVisible(unrelated, 200);
    expect(
      find.descendant(of: unrelated, matching: find.byType(FigureStimulusChip)),
      findsNothing,
    );
  });

  testWidgets('a missing figure shortcut is disabled and explained', (
    tester,
  ) async {
    const Stimulus stimulus = Stimulus(
      id: 'missing',
      kind: 'figure',
      text: 'missing-map',
    );
    await open(
      tester,
      width: 360,
      child: const Scaffold(
        body: FigureOverrideScope(
          figures: <String, StudyFigure>{},
          child: FigureStimulusChip(stimulus: stimulus),
        ),
      ),
    );
    expect(
      tester.widget<ActionChip>(find.byType(ActionChip)).onPressed,
      isNull,
    );
    final AppLocalizations l10n = AppLocalizations.of(
      tester.element(find.byType(ActionChip)),
    );
    expect(find.byTooltip(l10n.figureMissing), findsOneWidget);
    expect(find.text(l10n.figureViewMap), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
