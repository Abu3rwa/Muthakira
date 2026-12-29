import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/practice/presentation/practice_panels.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_figure.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_block_view.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_stored_figure.dart';

const StudyFigure _cell = StudyFigure(
  key: 'cell',
  subject: 'الأحياء',
  format: 'svg',
  content:
      '<svg viewBox="0 0 10 10"><rect width="10" height="10" '
      'fill="var(--fig-accent)"/></svg>',
  altText: 'رسم الخلية',
  caption: 'شكل ١: الخلية',
);

Widget _app(Widget child, {bool dark = false}) => MaterialApp(
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: child,
    ),
  ),
);

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('ar'));
  final List<StudyFigure> geography = StudyFigure.listFromJson(
    jsonDecode(File('test/fixtures/geography-figures.json').readAsStringSync()),
  );

  void phone(WidgetTester tester, {double width = 360, double height = 800}) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  setUpAll(() async {
    final FontLoader ui = FontLoader('PlexArabic')
      ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
    final FontLoader reading = FontLoader('Naskh')
      ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await Future.wait(<Future<void>>[ui.load(), reading.load(), icons.load()]);
  });

  for (final bool dark in <bool>[false, true]) {
    for (final StudyFigure figure in geography) {
      testWidgets(
        '${figure.key} fills width on ${dark ? 'dark' : 'light'} paper',
        (tester) async {
          phone(tester);
          await tester.pumpWidget(
            _app(
              Card(
                child: StoredFigureView(figureKey: figure.key, figure: figure),
              ),
              dark: dark,
            ),
          );
          await tester.pumpAndSettle();
          final Finder svg = find.byType(SvgPicture);
          expect(svg, findsOneWidget);
          expect(
            tester.getSize(svg).width,
            tester.getSize(find.byType(Card)).width,
          );
          expect(tester.getSize(svg).height, lessThanOrEqualTo(800 * 0.45));
          expect(tester.widget<SvgPicture>(svg).fit, BoxFit.contain);
          expect(
            tester.widget<SvgPicture>(svg).renderingStrategy.name,
            'picture',
          );
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/figures/${figure.key}-${dark ? 'dark' : 'light'}.png',
            ),
          );
          if (figure.key.endsWith('world-map')) {
            await tester.tap(svg);
            await tester.pumpAndSettle();
            final Offset center = tester.getCenter(
              find.byType(InteractiveViewer),
            );
            await tester.tapAt(center);
            await tester.pump(const Duration(milliseconds: 60));
            await tester.tapAt(center);
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(Scaffold).last,
              matchesGoldenFile(
                'goldens/figures/world-zoom-${dark ? 'dark' : 'light'}.png',
              ),
            );
          }
        },
      );
    }
  }

  testWidgets('tall viewBox is contained and centered at the viewport cap', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      _app(
        const StoredFigureView(
          figureKey: 'tall',
          figure: StudyFigure(
            key: 'tall',
            format: 'svg',
            content:
                '<svg viewBox="0 0 100 1000"><rect width="100" height="1000"/></svg>',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(SvgPicture)), const Size(336, 360));
    expect(
      tester.widget<SvgPicture>(find.byType(SvgPicture)).alignment,
      Alignment.center,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('zoom supports focal double tap, pan, reset, rotate and back', (
    tester,
  ) async {
    phone(tester);
    final StudyFigure figure = geography.firstWhere(
      (f) => f.key.endsWith('world-map'),
    );
    await tester.pumpWidget(
      _app(StoredFigureView(figureKey: figure.key, figure: figure)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SvgPicture));
    await tester.pumpAndSettle();
    final Finder viewer = find.byType(InteractiveViewer);
    expect(viewer, findsOneWidget);
    final InteractiveViewer widget = tester.widget<InteractiveViewer>(viewer);
    expect(widget.minScale, 1);
    expect(widget.maxScale, 5);
    final TransformationController controller =
        widget.transformationController!;
    final Offset tap = tester.getTopLeft(viewer) + const Offset(100, 150);
    await tester.tapAt(tap);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(tap);
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), 2.5);
    expect(controller.toScene(const Offset(100, 150)), const Offset(100, 150));
    expect(
      find.byKey(const ValueKey<String>('figure-minimap')),
      findsOneWidget,
    );
    final double before = controller.value.storage[12];
    await tester.drag(viewer, const Offset(-40, -30));
    await tester.pumpAndSettle();
    expect(controller.value.storage[12], lessThan(before));
    await tester.tap(find.byTooltip(l10n.figureReset));
    await tester.pumpAndSettle();
    expect(controller.value.getMaxScaleOnAxis(), 1);
    expect(find.byKey(const ValueKey<String>('figure-minimap')), findsNothing);
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    expect(tester.getSize(viewer).width, 800);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
    await tester.tap(find.text(l10n.figureZoom));
    await tester.pumpAndSettle();
    expect(viewer, findsOneWidget);
    await tester.tap(find.byTooltip(l10n.close));
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('pinch zoom clamps at five times', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      _app(const StoredFigureView(figureKey: 'cell', figure: _cell)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SvgPicture));
    await tester.pumpAndSettle();
    final Finder viewer = find.byType(InteractiveViewer);
    final Offset center = tester.getCenter(viewer);
    final TestGesture a = await tester.startGesture(
      center - const Offset(10, 0),
      pointer: 1,
    );
    final TestGesture b = await tester.startGesture(
      center + const Offset(10, 0),
      pointer: 2,
    );
    await tester.pump();
    await a.moveTo(center - const Offset(30, 0));
    await b.moveTo(center + const Offset(30, 0));
    await tester.pump();
    await a.moveTo(center - const Offset(160, 0));
    await b.moveTo(center + const Offset(160, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    final double scale = tester
        .widget<InteractiveViewer>(viewer)
        .transformationController!
        .value
        .getMaxScaleOnAxis();
    expect(scale, greaterThan(1));
    expect(scale, lessThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an interactive figure keeps its zoom action clear of the canvas', (
    tester,
  ) async {
    phone(tester);
    const StudyFigure interactive = StudyFigure(
      key: 'interactive',
      format: 'interactive',
      content:
          '<!doctype html><html dir="rtl"><head><meta charset="utf-8">'
          '<meta name="viewport" content="width=device-width,initial-scale=1">'
          '</head><body><button>التالي</button></body></html>',
    );
    await tester.pumpWidget(
      _app(
        const StoredFigureView(figureKey: 'interactive', figure: interactive),
      ),
    );
    await tester.pumpAndSettle();
    final Finder action = find.byKey(const ValueKey<String>('figure-zoom-action'));
    expect(action, findsOneWidget);
    expect(
      find.ancestor(of: action, matching: find.byType(PositionedDirectional)),
      findsNothing,
    );
    // The page owns the whole frame, so the action sits below it.
    final Finder frame = find.byType(ClipRRect);
    expect(frame, findsOneWidget);
    expect(
      tester.getRect(action).top,
      greaterThanOrEqualTo(tester.getRect(frame).bottom),
    );
  });

  testWidgets('a static figure keeps its zoom action off the drawing', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      _app(const StoredFigureView(figureKey: 'cell', figure: _cell)),
    );
    await tester.pumpAndSettle();
    final Finder action = find.byKey(
      const ValueKey<String>('figure-zoom-action'),
    );
    expect(
      find.ancestor(of: action, matching: find.byType(PositionedDirectional)),
      findsNothing,
    );
    final Finder frame = find.byType(ClipRRect);
    expect(frame, findsOneWidget);
    expect(
      tester.getRect(action).top,
      greaterThanOrEqualTo(tester.getRect(frame).bottom),
    );
  });

  testWidgets('SVG text stays LTR: an RTL paragraph drops every run', (
    tester,
  ) async {
    phone(tester);
    // flutter_svg decodes text with the ambient direction and silently draws
    // nothing under RTL, so the drawing must keep its own LTR direction even
    // inside the RTL app.
    const StudyFigure arabic = StudyFigure(
      key: 'arabic',
      format: 'svg',
      content:
          '<svg viewBox="0 0 100 40"><text x="50" y="24" font-size="10" '
          'text-anchor="middle">المرحلة (٢)</text></svg>',
    );
    await tester.pumpWidget(
      _app(const StoredFigureView(figureKey: 'arabic', figure: arabic)),
    );
    await tester.pumpAndSettle();
    final Finder nearest = find
        .ancestor(
          of: find.byType(SvgPicture),
          matching: find.byType(Directionality),
        )
        .first;
    expect(
      tester.widget<Directionality>(nearest).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('an Arabic label with a number keeps its reading order', (
    tester,
  ) async {
    phone(tester);
    const StudyFigure label = StudyFigure(
      key: 'mother-hydra',
      format: 'svg',
      content:
          '<svg viewBox="0 0 200 48"><text x="100" y="30" font-size="18" '
          'text-anchor="middle">الهيدرا الأم (٢)</text></svg>',
    );
    await tester.pumpWidget(
      _app(const StoredFigureView(figureKey: 'label', figure: label)),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/figures/arabic-label-light.png'),
    );
  });

  testWidgets('dark theme does not recolor the drawing or its paper', (
    tester,
  ) async {
    phone(tester);
    const Key boundary = ValueKey<String>('drawing-paper');
    Widget drawing() => const RepaintBoundary(
      key: boundary,
      child: StoredFigureView(
        figureKey: 'cell',
        figure: _cell,
        showCaption: false,
      ),
    );
    await tester.pumpWidget(_app(drawing()));
    await tester.pumpAndSettle();
    final image = await tester
        .renderObject<RenderRepaintBoundary>(find.byKey(boundary))
        .toImage();
    await tester.pumpWidget(_app(drawing(), dark: true));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(boundary), matchesReferenceImage(image));
    image.dispose();
  });

  testWidgets('text without a token stays plain', (WidgetTester tester) async {
    await tester.pumpWidget(_app(const FigureContentText('نص عادي')));
    expect(find.text('نص عادي'), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets('a token outside any subject says which figure is missing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const FigureContentText('انظر [[fig:cell]]')));
    expect(find.text(l10n.figureNoSubject), findsOneWidget);
  });

  testWidgets('an inline figure draws and keeps its caption', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(const StoredFigureView(figureKey: 'cell', figure: _cell)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('شكل ١: الخلية'), findsOneWidget);
    expect(find.bySemanticsLabel('رسم الخلية'), findsOneWidget);
  });

  testWidgets('a broken drawing is refused instead of drawn', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const StoredFigureView(
          figureKey: 'broken',
          figure: StudyFigure(
            key: 'broken',
            format: 'svg',
            content: '<svg><rect width="1"/></svg>',
          ),
        ),
      ),
    );
    expect(find.text(l10n.figureUnavailable), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets('a text block renders its figure token as a drawing', (
    WidgetTester tester,
  ) async {
    const StudyBlock block = StudyBlock(
      id: 'block-1',
      type: 'text',
      data: <String, Object?>{
        'text': 'تأمل [[fig:cell]] جيداً',
        'style': 'body',
      },
    );
    await tester.pumpWidget(
      _app(
        const FigureOverrideScope(
          figures: <String, StudyFigure>{'cell': _cell},
          child: StudyBlockView(block),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('تأمل'), findsOneWidget);
    expect(find.textContaining('[[fig:'), findsNothing);
  });

  testWidgets('a figure block resolves through the payload scope', (
    WidgetTester tester,
  ) async {
    const StudyBlock block = StudyBlock(
      id: 'block-2',
      type: 'figure',
      data: <String, Object?>{'figure_key': 'cell', 'display': 'inline'},
    );
    await tester.pumpWidget(
      _app(
        const FigureOverrideScope(
          figures: <String, StudyFigure>{'cell': _cell},
          child: StudyBlockView(block),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('a practice figure stimulus draws the stored figure', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const FigureOverrideScope(
          figures: <String, StudyFigure>{'cell': _cell},
          child: QuestionContext(
            sections: <Question>[
              Question(
                id: 'q-section',
                path: '1',
                type: 'section',
                text: 'اقرأ الشكل [[fig:cell]]',
              ),
            ],
            stimulus: Stimulus(
              id: 's1',
              kind: 'figure',
              title: 'الخلية',
              text: 'cell',
              figureKey: 'cell',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsNWidgets(2));
    expect(find.textContaining('[[fig:'), findsNothing);
  });
}
