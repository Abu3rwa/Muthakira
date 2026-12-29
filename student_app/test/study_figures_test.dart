import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_block_view.dart';

StudyBlock _block(String type, Map<String, Object?> data) =>
    StudyBlock(id: 'block-1', type: type, data: data);

Widget _app(Widget child, {double width = 420}) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SizedBox(
      width: width,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: child,
      ),
    ),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  StudyBlock block, {
  double width = 420,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app(StudyBlockView(block), width: width));
  await tester.pumpAndSettle();
}

Map<String, Object?> _series(String label, List<(Object?, double?)> points) =>
    <String, Object?>{
      'id': label,
      'label': label,
      'points': <Map<String, Object?>>[
        for (final (Object?, double?) point in points)
          <String, Object?>{'x': point.$1, 'y': point.$2},
      ],
    };

void main() {
  group('gallery', () {
    testWidgets('a stack keeps each caption and labelled point', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('gallery', <String, Object?>{
          'presentation': 'stack',
          'items': <Map<String, Object?>>[
            <String, Object?>{
              'asset_id': 'img-a',
              'alt': 'خريطة السودان',
              'caption': 'الخرطوم على النيلين',
              'credit': 'وزارة التربية',
              'purpose': 'photo',
              'long_description': 'صورة جوية للعاصمة.',
              'hotspots': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'h1',
                  'label': 'المقرن',
                  'description': 'ملتقى النيلين',
                  'x': 0.5,
                  'y': 0.5,
                },
              ],
            },
            <String, Object?>{
              'asset_id': 'img-b',
              'alt': 'سد مروي',
              'purpose': 'illustration',
            },
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text('خريطة السودان'), findsOneWidget);
      expect(find.text('الخرطوم على النيلين'), findsOneWidget);
      expect(find.text('وزارة التربية'), findsOneWidget);
      expect(find.text('سد مروي'), findsOneWidget);
      expect(find.text(l10n.blockFigurePurposePhoto), findsOneWidget);
      expect(find.text('المقرن'), findsOneWidget);
      expect(find.text('ملتقى النيلين'), findsOneWidget);
      expect(find.text('img-a'), findsOneWidget);
    });

    testWidgets('a grid drops to one column on a narrow screen', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('gallery', <String, Object?>{
          'presentation': 'grid',
          'items': <Map<String, Object?>>[
            <String, Object?>{'asset_id': 'a', 'alt': 'الأول', 'purpose': 'figure'},
            <String, Object?>{'asset_id': 'b', 'alt': 'الثاني', 'purpose': 'figure'},
          ],
        }),
        width: 300,
      );
      final Offset first = tester.getTopLeft(find.text('الأول'));
      final Offset second = tester.getTopLeft(find.text('الثاني'));
      expect(second.dy, greaterThan(first.dy));
    });
  });

  group('diagram', () {
    testWidgets('nodes and connections stay readable as text', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('diagram', <String, Object?>{
          'kind': 'cycle',
          'representation': 'nodes_edges',
          'alt': 'دورة الماء في الطبيعة',
          'long_description': 'تبدأ الدورة بالتبخر ثم التكاثف ثم المطر.',
          'nodes': <Map<String, Object?>>[
            <String, Object?>{'id': 'n1', 'label': 'الماء'},
            <String, Object?>{'id': 'n2', 'label': 'البخار'},
          ],
          'edges': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'e1',
              'from': 'n1',
              'to': 'n2',
              'label': 'تبخّر',
              'direction': 'forward',
            },
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockDiagramKindCycle), findsOneWidget);
      expect(find.text('الماء'), findsOneWidget);
      expect(find.text('البخار'), findsOneWidget);
      expect(find.text('الماء → البخار (تبخّر)'), findsOneWidget);
      expect(find.text('دورة الماء في الطبيعة'), findsOneWidget);
      expect(find.text('تبدأ الدورة بالتبخر ثم التكاثف ثم المطر.'), findsOneWidget);
    });

    testWidgets('a specialist figure falls back to the described image', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('diagram', <String, Object?>{
          'kind': 'specialist_figure',
          'representation': 'asset',
          'asset_id': 'fig-cell',
          'alt': 'تركيب الخلية',
          'long_description': 'النواة في الوسط والسيتوبلازم حولها.',
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockImageUnavailable), findsOneWidget);
      expect(find.text('تركيب الخلية'), findsOneWidget);
      expect(find.text('النواة في الوسط والسيتوبلازم حولها.'), findsOneWidget);
      expect(find.text('fig-cell'), findsOneWidget);
    });
  });

  group('chart', () {
    testWidgets('a bar chart draws and repeats its data as a table', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('chart', <String, Object?>{
          'kind': 'bar',
          'title': 'توزيع السكان',
          'axes': <Map<String, Object?>>[
            <String, Object?>{'label': 'الولاية', 'scale': 'linear'},
            <String, Object?>{
              'label': 'النسبة',
              'unit': '%',
              'scale': 'linear',
            },
          ],
          'series': <Map<String, Object?>>[
            _series('2020', <(Object?, double?)>[('الخرطوم', 30), ('كسلا', 20)]),
            _series('2025', <(Object?, double?)>[('الخرطوم', 36), ('كسلا', 18)]),
          ],
          'legend': true,
          'data_description': 'ارتفعت نسبة العاصمة بين العامين.',
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockChartKindBar), findsOneWidget);
      expect(find.text('توزيع السكان'), findsOneWidget);
      expect(find.text('2020 (%)'), findsOneWidget);
      expect(find.text('2025 (%)'), findsOneWidget);
      expect(find.text('الخرطوم'), findsWidgets);
      expect(find.text('30'), findsOneWidget);
      expect(find.text('36'), findsOneWidget);
      expect(find.text('ارتفعت نسبة العاصمة بين العامين.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('line, area, scatter and pie charts render without error', (
      WidgetTester tester,
    ) async {
      for (final String kind in <String>['line', 'area', 'scatter', 'pie']) {
        await _pump(
          tester,
          _block('chart', <String, Object?>{
            'kind': kind,
            'axes': <Map<String, Object?>>[
              <String, Object?>{'label': 'الشهر', 'scale': 'linear'},
              <String, Object?>{'label': 'القيمة', 'scale': 'log'},
            ],
            'series': <Map<String, Object?>>[
              _series(kind, <(Object?, double?)>[
                (1, 10),
                (2, 40),
                (3, null),
                (4, 90),
              ]),
            ],
            'legend': true,
            'data_description': 'وصف.',
          }),
        );
        expect(tester.takeException(), isNull, reason: kind);
        expect(find.text('10'), findsOneWidget, reason: kind);
      }
    });

    testWidgets('a chart with no points still shows its description', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('chart', <String, Object?>{
          'kind': 'line',
          'series': <Map<String, Object?>>[
            _series('بلا نقاط', const <(Object?, double?)>[]),
          ],
          'data_description': 'لا توجد قياسات بعد.',
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockChartData), findsOneWidget);
      expect(find.text(l10n.blockChartEmpty), findsOneWidget);
      expect(find.text('لا توجد قياسات بعد.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('map', () {
    testWidgets('a map keeps its key, scale, orientation and places', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('map', <String, Object?>{
          'asset_id': 'map-sudan',
          'title': 'السودان 1956',
          'alt': 'خريطة السودان عند الاستقلال',
          'long_description': 'تبين الخريطة الحدود والمدن الرئيسة.',
          'legend': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'l1',
              'label': 'سكة حديد',
              'symbol_asset_id': 'sym-rail',
            },
          ],
          'scale': <String, Object?>{
            'label': 'المقياس',
            'value': 50000,
            'unit': 'مرة',
          },
          'orientation_note': 'الشمال أعلى الخريطة',
          'hotspots': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'p1',
              'label': 'الخرطوم',
              'description': 'العاصمة',
              'x': 0.4,
              'y': 0.6,
            },
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockMapTitle), findsOneWidget);
      expect(find.text('السودان 1956'), findsOneWidget);
      expect(find.text('سكة حديد'), findsOneWidget);
      expect(find.text('sym-rail'), findsOneWidget);
      expect(find.text('المقياس'), findsOneWidget);
      expect(find.text('50000 مرة'), findsOneWidget);
      expect(find.text('الشمال أعلى الخريطة'), findsOneWidget);
      expect(find.text('الخرطوم'), findsOneWidget);
      expect(find.text('العاصمة'), findsOneWidget);
      expect(find.text('تبين الخريطة الحدود والمدن الرئيسة.'), findsOneWidget);
      expect(find.text('map-sudan'), findsOneWidget);
    });
  });

  group('timeline', () {
    Map<String, Object?> entry(String id, String date) => <String, Object?>{
      'id': id,
      'source_date_label': date,
      'title': 'حدث $id',
      'description': 'وصف $id',
      'era': 'الحقبة الحديثة',
      'precision': 'approximate',
      'image_asset_id': 'img-$id',
    };

    testWidgets('a vertical timeline keeps source order and labels', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('timeline', <String, Object?>{
          'presentation': 'vertical',
          'entries': <Map<String, Object?>>[
            entry('1', '1899'),
            entry('2', '1956'),
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockTimelineTitle), findsOneWidget);
      expect(find.text('1899'), findsOneWidget);
      expect(find.text('1956'), findsOneWidget);
      expect(find.text('حدث 1'), findsOneWidget);
      expect(find.text('وصف 2'), findsOneWidget);
      expect(find.text('${l10n.blockTimelineEra}: الحقبة الحديثة'), findsWidgets);
      expect(find.text(l10n.blockTimelineApproximate), findsWidgets);
      expect(find.text('img-1'), findsOneWidget);
      final Offset first = tester.getTopLeft(find.text('حدث 1'));
      final Offset second = tester.getTopLeft(find.text('حدث 2'));
      expect(second.dy, greaterThan(first.dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a horizontal timeline scrolls as one row of cards', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('timeline', <String, Object?>{
          'presentation': 'horizontal',
          'entries': <Map<String, Object?>>[
            entry('1', '1899'),
            entry('2', '1956'),
          ],
        }),
      );
      expect(find.text('حدث 1'), findsOneWidget);
      expect(find.text('حدث 2'), findsOneWidget);
      expect(find.byType(Scrollable), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('document', () {
    testWidgets('a document shows its details, pages and full text', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('document', <String, Object?>{
          'kind': 'letter',
          'asset_id': 'doc-letter',
          'pages': <Map<String, Object?>>[
            <String, Object?>{
              'asset_id': 'page-1',
              'pdf_index': 1,
              'printed_label': 'ص ٣',
            },
          ],
          'metadata': <String, Object?>{
            'title': 'خطاب الاستقلال',
            'author': 'مجلس السيادة',
            'date_label': '1956',
            'issuer': 'وزارة الخارجية',
          },
          'transcription': <Map<String, Object?>>[
            <String, Object?>{
              'id': 't1',
              'type': 'text',
              'data': <String, Object?>{'text': 'نص الخطاب كاملًا.'},
            },
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockDocumentKindLetter), findsOneWidget);
      expect(find.text('خطاب الاستقلال'), findsOneWidget);
      expect(find.text('${l10n.blockDocumentAuthor}: '), findsOneWidget);
      expect(find.text('مجلس السيادة'), findsOneWidget);
      expect(find.text('ص ٣'), findsOneWidget);
      expect(find.text(l10n.blockDocumentFacsimile), findsOneWidget);
      expect(find.text('نص الخطاب كاملًا.'), findsOneWidget);
      expect(find.text('page-1'), findsNothing);
    });
  });

  group('image', () {
    testWidgets('an image shows purpose, long description and points', (
      WidgetTester tester,
    ) async {
      await _pump(
        tester,
        _block('image', <String, Object?>{
          'asset_id': 'photo-1',
          'alt': 'سوق الماشية',
          'purpose': 'facsimile',
          'long_description': 'لقطة من سوق الماشية في كسلا.',
          'hotspots': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'h',
              'label': 'البائع',
              'description': 'رجل يعرض أغنامه',
              'x': 0.2,
              'y': 0.3,
            },
          ],
        }),
      );
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(StudyBlockView).first),
      );
      expect(find.text(l10n.blockFigurePurposeFacsimile), findsOneWidget);
      expect(find.text('لقطة من سوق الماشية في كسلا.'), findsOneWidget);
      expect(find.text('البائع'), findsOneWidget);
      expect(find.text('رجل يعرض أغنامه'), findsOneWidget);
    });
  });
}
