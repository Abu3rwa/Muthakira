import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_block_view.dart';
import 'package:student_app/features/subjects/presentation/blocks/study_math.dart';

StudyBlock _block(String type, Map<String, Object?> data, {String id = 'b1'}) =>
    StudyBlock(id: id, type: type, data: data);

Widget _app(Widget child, {String language = 'ar', bool dark = false}) =>
    MaterialApp(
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
    );

void main() {
  plainTextTests();

  testWidgets('blocks are drawn in their saved order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('text', <String, Object?>{'text': 'السؤال أولًا'}, id: 'a'),
          _block('quote', <String, Object?>{
            'text': 'ثم الاقتباس',
            'attribution': 'الكتاب',
          }, id: 'b'),
        ]),
      ),
    );

    expect(find.text('السؤال أولًا'), findsOneWidget);
    expect(find.text('ثم الاقتباس'), findsOneWidget);
    expect(find.textContaining('الكتاب'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('السؤال أولًا')).dy,
      lessThan(tester.getTopLeft(find.text('ثم الاقتباس')).dy),
    );
  });

  testWidgets('math renders as math with its plain reading', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('math', <String, Object?>{
            'tex': r'\frac{1}{2} + x^2',
            'plain_text': 'نصف زائد إكس تربيع',
          }),
        ]),
      ),
    );

    expect(find.bySemanticsLabel('نصف زائد إكس تربيع'), findsOneWidget);
    expect(find.textContaining(r'\frac'), findsNothing);
    expect(find.textContaining('^'), findsNothing);
    handle.dispose();
  });

  testWidgets('a table shows every cell, header and caption', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('table', <String, Object?>{
            'headers': <Object?>['العنصر', 'الرمز'],
            'rows': <Object?>[
              <Object?>['الأكسجين', 'O'],
              <Object?>['الهيدروجين', 'H'],
            ],
            'caption': 'جدول العناصر',
          }),
        ]),
      ),
    );

    expect(find.text('العنصر'), findsOneWidget);
    expect(find.text('الرمز'), findsOneWidget);
    expect(find.text('الأكسجين'), findsOneWidget);
    expect(find.text('O'), findsOneWidget);
    expect(find.text('جدول العناصر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unsupported block says so instead of disappearing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('hologram', <String, Object?>{'src': 'clip'}),
        ]),
        language: 'en',
      ),
    );

    expect(find.text('Unsupported content'), findsOneWidget);
    expect(find.textContaining('hologram'), findsOneWidget);
  });

  testWidgets('an image block names its missing asset and alt text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('image', <String, Object?>{
            'asset_id': 'asset-42',
            'alt': 'رسم الخلية',
            'caption': 'شكل ١',
          }),
        ]),
        language: 'en',
      ),
    );

    expect(find.text('Image not available'), findsOneWidget);
    expect(find.text('رسم الخلية'), findsOneWidget);
    expect(find.text('asset-42'), findsOneWidget);
  });

  testWidgets('rich runs keep the plain sentence and stay readable', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('text', <String, Object?>{
            'text': r'الطاقة = mc2',
            'runs': <Object?>[
              <String, Object?>{'text': 'الطاقة', 'style': 'strong'},
              <String, Object?>{'text': ' = '},
              <String, Object?>{'text': 'mc2', 'style': 'math', 'tex': 'mc^2'},
            ],
          }),
        ]),
      ),
    );

    expect(find.bySemanticsLabel(r'الطاقة = mc2'), findsOneWidget);
    expect(find.textContaining('mc^2'), findsNothing);
    handle.dispose();
  });

  testWidgets(
    'canonical marks and references keep the same readable sentence',
    (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          StudyBlockList(<StudyBlock>[
            _block('text', <String, Object?>{
              'text': 'الخلية وحدة البناء.',
              'runs': <Object?>[
                <String, Object?>{
                  'text': 'الخلية',
                  'marks': <String>['strong'],
                },
                <String, Object?>{'text': ' وحدة '},
                <String, Object?>{
                  'kind': 'glossary',
                  'text': 'البناء',
                  'entry_id': 'entry-1',
                },
                <String, Object?>{'text': '.'},
              ],
            }),
          ]),
        ),
      );

      expect(find.bySemanticsLabel('الخلية وحدة البناء.'), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('a canonical heading reads as a heading before the text', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('heading', <String, Object?>{
            'level': 3,
            'text': 'تركيب الخلية',
          }, id: 'h'),
          _block('text', <String, Object?>{'text': 'تتكون من غشاء.'}, id: 't'),
        ]),
      ),
    );

    expect(find.text('تركيب الخلية'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('تركيب الخلية')).dy,
      lessThan(tester.getTopLeft(find.text('تتكون من غشاء.')).dy),
    );
  });

  testWidgets('a canonical numbered list keeps nesting and markers', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('list', <String, Object?>{
            'style': 'decimal',
            'items': <Object?>[
              <String, Object?>{
                'id': 'a',
                'text': 'الغشاء',
                'children': <Object?>[
                  <String, Object?>{'id': 'a1', 'text': 'طبقة مزدوجة'},
                ],
              },
              <String, Object?>{'id': 'b', 'text': 'النواة'},
            ],
          }),
        ]),
      ),
    );

    // The nested list restarts at one, as a numbered sub-list reads.
    expect(find.text('1.'), findsNWidgets(2));
    expect(find.text('2.'), findsOneWidget);
    expect(find.text('الغشاء'), findsOneWidget);
    expect(find.text('طبقة مزدوجة'), findsOneWidget);
    expect(find.text('النواة'), findsOneWidget);
  });

  testWidgets('a callout names its tone and draws its nested blocks', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('callout', <String, Object?>{
            'tone': 'warning',
            'title': 'انتبه',
            'blocks': <Object?>[
              <String, Object?>{
                'id': 'c1',
                'type': 'text',
                'data': <String, Object?>{'text': 'لا تسخّن الأنبوب مباشرة.'},
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('تحذير'), findsOneWidget);
    expect(find.text('انتبه'), findsOneWidget);
    expect(find.text('لا تسخّن الأنبوب مباشرة.'), findsOneWidget);
  });

  testWidgets('a glossary shows the term, meaning, root and forms', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('glossary', <String, Object?>{
            'presentation': 'entries',
            'entries': <Object?>[
              <String, Object?>{
                'id': 'g1',
                'term': 'الفاعل',
                'meaning': 'من قام بالفعل.',
                'root': 'ف ع ل',
                'pattern': 'فَاعِل',
                'forms': <Object?>[
                  <String, Object?>{'label': 'جمع', 'value': 'الفاعلون'},
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('الفاعل'), findsOneWidget);
    expect(find.text('من قام بالفعل.'), findsOneWidget);
    expect(find.textContaining('الجذر'), findsOneWidget);
    expect(find.text('الفاعلون'), findsOneWidget);
  });

  testWidgets('dialogue keeps its speaker labels with each turn', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('dialogue', <String, Object?>{
            'speakers': <Object?>[
              <String, Object?>{'id': 's1', 'label': 'المعلّم'},
              <String, Object?>{'id': 's2', 'label': 'الطالب'},
            ],
            'turns': <Object?>[
              <String, Object?>{
                'id': 't1',
                'speaker_id': 's1',
                'text': 'ما تعريف الخلية؟',
              },
              <String, Object?>{
                'id': 't2',
                'speaker_id': 's2',
                'text': 'وحدة البناء.',
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('المعلّم'), findsOneWidget);
    expect(find.text('الطالب'), findsOneWidget);
    expect(find.text('ما تعريف الخلية؟'), findsOneWidget);
    expect(find.text('وحدة البناء.'), findsOneWidget);
  });

  testWidgets('footnotes and source links keep their labels', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('footnotes', <String, Object?>{
            'notes': <Object?>[
              <String, Object?>{
                'id': 'n1',
                'label': '١',
                'text': 'انظر الصفحة السابقة.',
              },
            ],
          }, id: 'f'),
          _block('source_link', <String, Object?>{
            'label': 'الفصل الثاني',
            'description': 'تفصيل إضافي.',
            'target': <String, Object?>{'kind': 'internal', 'section_id': 's2'},
          }, id: 's'),
        ]),
      ),
    );

    expect(find.text('الحواشي'), findsOneWidget);
    expect(find.text('انظر الصفحة السابقة.'), findsOneWidget);
    expect(find.text('الفصل الثاني'), findsOneWidget);
    expect(find.text('إحالة داخل هذا الكتاب'), findsOneWidget);
  });

  testWidgets('a layout stacks its two sides on a narrow phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('layout', <String, Object?>{
            'variant': 'paired',
            'relationship_label': 'قارن',
            'primary': <Object?>[
              <String, Object?>{
                'id': 'p1',
                'type': 'text',
                'data': <String, Object?>{'text': 'الجانب الأول'},
              },
            ],
            'secondary': <Object?>[
              <String, Object?>{
                'id': 's1',
                'type': 'text',
                'data': <String, Object?>{'text': 'الجانب الثاني'},
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('الجانب الأول'), findsOneWidget);
    expect(find.text('قارن'), findsOneWidget);
    expect(find.text('الجانب الثاني'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('الجانب الأول')).dy,
      lessThan(tester.getTopLeft(find.text('الجانب الثاني')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('everyday blocks stay usable at 320 px and 200% text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('heading', <String, Object?>{
            'level': 3,
            'text': 'عنوان طويل داخل صفحة ضيقة',
          }),
          _block('text', <String, Object?>{
            'text':
                'نص قراءة عربي يبقى مقروءًا عند تكبير الخط إلى مئتي بالمئة.',
          }),
          _block('list', <String, Object?>{
            'style': 'arabic_alpha',
            'items': <Object?>[
              <String, Object?>{'id': 'a', 'text': 'العنصر الأول'},
              <String, Object?>{'id': 'b', 'text': 'العنصر الثاني'},
            ],
          }),
          _block('callout', <String, Object?>{
            'tone': 'tip',
            'blocks': <Object?>[
              <String, Object?>{
                'id': 'c1',
                'type': 'text',
                'data': <String, Object?>{'text': 'نصيحة قصيرة.'},
              },
            ],
          }),
        ]),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('العنصر الأول'), findsOneWidget);
  });

  testWidgets('a canonical table falls back to its typed header row', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('table', <String, Object?>{
            'kind': 'comparison',
            'caption': <String, Object?>{'text': 'مقارنة'},
            'columns': <Object?>[
              <String, Object?>{
                'id': 'c1',
                'label': 'الخاصية',
                'data_kind': 'text',
              },
              <String, Object?>{
                'id': 'c2',
                'label': 'القيمة',
                'data_kind': 'text',
              },
            ],
            'header_rows': <Object?>[
              <Object?>[
                <String, Object?>{
                  'text': <String, Object?>{'text': 'الخاصية'},
                },
                <String, Object?>{
                  'text': <String, Object?>{'text': 'القيمة'},
                },
              ],
            ],
            'rows': <Object?>[
              <String, Object?>{
                'id': 'r1',
                'cells': <Object?>[
                  <String, Object?>{
                    'text': <String, Object?>{'text': 'الطول'},
                  },
                  <String, Object?>{
                    'text': <String, Object?>{'text': '٢ سم'},
                  },
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('الخاصية'), findsOneWidget);
    expect(find.text('القيمة'), findsOneWidget);
    expect(find.text('الطول'), findsOneWidget);
    expect(find.text('٢ سم'), findsOneWidget);
    expect(find.text('مقارنة'), findsOneWidget);
  });

  testWidgets('poetry keeps paired hemistichs, diacritics and stanza order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('poetry', <String, Object?>{
            'form': 'classical_arabic',
            'title': 'قصيدة',
            'author': 'شاعر',
            'meter': 'الطويل',
            'stanzas': <Object?>[
              <String, Object?>{
                'id': 's1',
                'lines': <Object?>[
                  <String, Object?>{
                    'id': 'l1',
                    'first': 'الشَّمسُ تُشرِقُ',
                    'second': 'وَالنَّاسُ تَسعى',
                    'source_number': '١',
                  },
                  <String, Object?>{
                    'id': 'l2',
                    'first': 'وَالعِلمُ نورٌ',
                    'second': 'وَالظُّلمُ داءُ',
                  },
                ],
              },
              <String, Object?>{
                'id': 's2',
                'lines': <Object?>[
                  <String, Object?>{'id': 'l3', 'first': 'بيتٌ ثانٍ'},
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('قصيدة'), findsOneWidget);
    expect(find.text('شاعر · البحر: الطويل'), findsOneWidget);
    expect(find.text('الشَّمسُ تُشرِقُ'), findsOneWidget);
    expect(find.text('وَالنَّاسُ تَسعى'), findsOneWidget);
    expect(find.text('١'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('وَالعِلمُ نورٌ')).dy,
      lessThan(tester.getTopLeft(find.text('بيتٌ ثانٍ')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('poetry keeps a bayt that fits on one line, even on a phone', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('poetry', <String, Object?>{
            'form': 'classical_arabic',
            'stanzas': <Object?>[
              <String, Object?>{
                'id': 's1',
                'lines': <Object?>[
                  <String, Object?>{
                    'id': 'l1',
                    'first': 'الصدر',
                    'second': 'العجز',
                  },
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(
      tester.getTopLeft(find.text('العجز')).dy,
      tester.getTopLeft(find.text('الصدر')).dy,
      reason: 'the two halves of the bayt share one line, book-style',
    );
    expect(
      tester.getTopLeft(find.text('العجز')).dx,
      lessThan(tester.getTopLeft(find.text('الصدر')).dx),
      reason: 'in RTL the صدر sits on the right and the عجز on the left',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('poetry stacks hemistichs too long to shrink legibly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('poetry', <String, Object?>{
            'form': 'classical_arabic',
            'stanzas': <Object?>[
              <String, Object?>{
                'id': 's1',
                'lines': <Object?>[
                  <String, Object?>{
                    'id': 'l1',
                    'first': 'وقدْ أغتدي والطيرُ في وُكناتِها',
                    'second': 'بمنجردٍ قِيدِ الأوابدِ هيكَلِ',
                  },
                  <String, Object?>{
                    'id': 'l2',
                    'first': 'مكرٍّ مفرٍّ مقبلٍ مدبرٍ معًا',
                    'second': 'كجلمودِ صخرٍ حطه السيلِ من علِ',
                  },
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(
      tester.getTopLeft(find.text('بمنجردٍ قِيدِ الأوابدِ هيكَلِ')).dy,
      greaterThan(
        tester.getBottomLeft(find.text('وقدْ أغتدي والطيرُ في وُكناتِها')).dy,
      ),
      reason: 'the halves stack instead of becoming fine print',
    );
    expect(
      tester.getBottomLeft(find.text('بمنجردٍ قِيدِ الأوابدِ هيكَلِ')).dy,
      lessThan(tester.getTopLeft(find.text('مكرٍّ مفرٍّ مقبلٍ مدبرٍ معًا')).dy),
      reason: 'the gap before the next bayt is wider than the gap inside one',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('scripture keeps text, citation and translation distinct', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('scripture', <String, Object?>{
            'kind': 'quran',
            'tradition': 'islamic',
            'text': 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
            'translation': <String, Object?>{
              'language': 'en',
              'text': 'We have given you abundance.',
              'source_ref_id': 's1',
            },
            'attribution': <String, Object?>{
              'surah_number': 108,
              'surah_name': 'الكوثر',
              'ayah_start': 1,
              'ayah_end': 1,
            },
          }),
        ]),
      ),
    );

    expect(find.text('القرآن الكريم'), findsOneWidget);
    expect(find.text('الكوثر 1'), findsOneWidget);
    expect(find.text('إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ'), findsOneWidget);
    expect(find.text('الترجمة · English'), findsOneWidget);
    expect(find.text('We have given you abundance.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a hadith citation keeps its collection and locator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('scripture', <String, Object?>{
            'kind': 'hadith',
            'tradition': 'islamic',
            'text': 'إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ',
            'attribution': <String, Object?>{
              'narrator': 'عمر بن الخطاب',
              'collection': 'صحيح البخاري',
              'locator': 'حديث ١',
            },
          }),
        ]),
      ),
    );

    expect(find.text('حديث'), findsOneWidget);
    expect(find.text('عمر بن الخطاب · صحيح البخاري · حديث ١'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('annotated text marks its cited words and lists the notes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('annotated_text', <String, Object?>{
            'text': 'العلم نور',
            'presentation': 'inline',
            'annotations': <Object?>[
              <String, Object?>{
                'id': 'a1',
                'start': 0,
                'end': 5,
                'category': 'grammar',
                'label': 'مبتدأ',
                'explanation': 'اسم مرفوع.',
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.textContaining('العلم'), findsOneWidget);
    expect(find.text('ملاحظات'), findsOneWidget);
    expect(find.text('مبتدأ'), findsOneWidget);
    expect(find.text('اسم مرفوع.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('linked notes keep the text and the note list', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('annotated_text', <String, Object?>{
            'text': 'العمل عبادة',
            'presentation': 'linked_notes',
            'annotations': <Object?>[
              <String, Object?>{
                'id': 'a1',
                'start': 0,
                'end': 5,
                'category': 'grammar',
                'label': 'مبتدأ',
                'explanation': 'اسم مرفوع.',
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('العمل عبادة'), findsOneWidget);
    expect(find.text('مبتدأ'), findsOneWidget);
    expect(find.text('اسم مرفوع.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a table keeps column and row spans in place', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('table', <String, Object?>{
            'kind': 'comparison',
            'columns': <Object?>[
              <String, Object?>{
                'id': 'c1',
                'label': 'المادة',
                'data_kind': 'text',
              },
              <String, Object?>{
                'id': 'c2',
                'label': 'الفصل',
                'data_kind': 'text',
              },
              <String, Object?>{
                'id': 'c3',
                'label': 'الدرجة',
                'data_kind': 'number',
              },
            ],
            'header_rows': <Object?>[
              <Object?>[
                <String, Object?>{
                  'text': <String, Object?>{'text': 'المادة'},
                  'colspan': 2,
                },
                <String, Object?>{
                  'text': <String, Object?>{'text': 'الدرجة'},
                },
              ],
            ],
            'rows': <Object?>[
              <String, Object?>{
                'id': 'r1',
                'cells': <Object?>[
                  <String, Object?>{
                    'text': <String, Object?>{'text': 'رياضيات'},
                    'rowspan': 2,
                    'header': true,
                  },
                  <String, Object?>{
                    'text': <String, Object?>{'text': 'الأول'},
                  },
                  <String, Object?>{
                    'text': <String, Object?>{'text': '٩٠'},
                  },
                ],
              },
              <String, Object?>{
                'id': 'r2',
                'cells': <Object?>[
                  <String, Object?>{
                    'text': <String, Object?>{'text': 'الثاني'},
                  },
                  <String, Object?>{
                    'text': <String, Object?>{'text': '٨٥'},
                  },
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('المادة'), findsOneWidget);
    expect(find.text('الدرجة'), findsOneWidget);
    expect(find.text('رياضيات'), findsOneWidget);
    expect(find.text('الأول'), findsOneWidget);
    expect(find.text('الثاني'), findsOneWidget);
    expect(find.text('٩٠'), findsOneWidget);
    expect(find.text('٨٥'), findsOneWidget);
    // The header spans two columns, so its third-column neighbour matches the
    // grade column, and the row span pushes the second row past the first cell.
    expect(
      tester.getTopLeft(find.text('الدرجة')).dx,
      moreOrLessEquals(tester.getTopLeft(find.text('٩٠')).dx, epsilon: 1),
    );
    expect(
      tester.getTopLeft(find.text('الثاني')).dx,
      moreOrLessEquals(tester.getTopLeft(find.text('الأول')).dx, epsilon: 1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide table scrolls inside a 320 px page', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('table', <String, Object?>{
            'kind': 'data',
            'columns': <Object?>[
              for (int index = 0; index < 4; index += 1)
                <String, Object?>{
                  'id': 'c$index',
                  'label': 'عمود $index',
                  'data_kind': 'text',
                },
            ],
            'header_rows': <Object?>[
              <Object?>[
                for (int index = 0; index < 4; index += 1)
                  <String, Object?>{
                    'text': <String, Object?>{'text': 'عمود $index'},
                  },
              ],
            ],
            'rows': <Object?>[
              <String, Object?>{
                'id': 'r1',
                'cells': <Object?>[
                  for (int index = 0; index < 4; index += 1)
                    <String, Object?>{
                      'text': <String, Object?>{'text': 'قيمة $index'},
                    },
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('قيمة 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('equation steps keep each formula, label and explanation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('equation_steps', <String, Object?>{
            'mode': 'derivation',
            'steps': <Object?>[
              <String, Object?>{
                'id': 's1',
                'tex': '2x = 6',
                'plain_text': '٢س يساوي ٦',
                'reference_label': '(١)',
                'explanation': 'نبدأ بالمعادلة المعطاة.',
              },
              <String, Object?>{
                'id': 's2',
                'tex': 'x = 3',
                'plain_text': 'س يساوي ٣',
                'explanation': 'نقسم الطرفين على ٢.',
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.byType(MathText), findsNWidgets(2));
    expect(find.text('(١)'), findsOneWidget);
    expect(find.text('نبدأ بالمعادلة المعطاة.'), findsOneWidget);
    expect(find.text('نقسم الطرفين على ٢.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a chemical formula draws counted atoms and states', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('chemistry', <String, Object?>{
            'mode': 'formula',
            'plain_text': 'H2O',
            'tokens': <Object?>[
              <String, Object?>{'kind': 'atom', 'symbol': 'H', 'count': 2},
              <String, Object?>{'kind': 'atom', 'symbol': 'O'},
            ],
          }),
        ]),
      ),
    );

    expect(find.bySemanticsLabel('H2O'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('a reaction separates reactants, conditions and products', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('chemistry', <String, Object?>{
            'mode': 'reaction',
            'arrow': 'forward',
            'plain_text': '2H2 + O2 -> 2H2O',
            'conditions_above': 'شرارة',
            'reactants': <Object?>[
              <String, Object?>{
                'coefficient': 2,
                'tokens': <Object?>[
                  <String, Object?>{'kind': 'atom', 'symbol': 'H', 'count': 2},
                ],
              },
              <String, Object?>{
                'tokens': <Object?>[
                  <String, Object?>{'kind': 'atom', 'symbol': 'O', 'count': 2},
                ],
              },
            ],
            'products': <Object?>[
              <String, Object?>{
                'coefficient': 2,
                'tokens': <Object?>[
                  <String, Object?>{'kind': 'atom', 'symbol': 'H', 'count': 2},
                  <String, Object?>{'kind': 'atom', 'symbol': 'O'},
                ],
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.bySemanticsLabel('2H2 + O2 -> 2H2O'), findsOneWidget);
    expect(find.text('→'), findsOneWidget);
    expect(find.text('شرارة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('a worked example keeps problem, steps, result and check', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('worked_example', <String, Object?>{
            'variant': 'proof',
            'title': 'برهان الزاوية القائمة',
            'problem': <Object?>[
              <String, Object?>{
                'id': 'p1',
                'type': 'text',
                'data': <String, Object?>{'text': 'أثبت أن مجموع الزوايا ١٨٠.'},
              },
            ],
            'givens': <Object?>[
              <String, Object?>{
                'id': 'g1',
                'type': 'text',
                'data': <String, Object?>{'text': 'مثلث أ ب ج.'},
              },
            ],
            'steps': <Object?>[
              <String, Object?>{
                'id': 's1',
                'label': 'نرسم مستقيمًا موازيًا.',
                'blocks': <Object?>[
                  <String, Object?>{
                    'id': 'sb1',
                    'type': 'text',
                    'data': <String, Object?>{'text': 'نمد الضلع ب ج.'},
                  },
                ],
              },
            ],
            'conclusion': <Object?>[
              <String, Object?>{
                'id': 'c1',
                'type': 'text',
                'data': <String, Object?>{'text': 'إذن المجموع ١٨٠ درجة.'},
              },
            ],
            'check': <Object?>[
              <String, Object?>{
                'id': 'k1',
                'type': 'text',
                'data': <String, Object?>{'text': 'تحقق بالقياس.'},
              },
            ],
          }),
        ]),
      ),
    );

    expect(find.text('برهان'), findsOneWidget);
    expect(find.text('برهان الزاوية القائمة'), findsOneWidget);
    expect(find.text('أثبت أن مجموع الزوايا ١٨٠.'), findsOneWidget);
    expect(find.text('مثلث أ ب ج.'), findsOneWidget);
    expect(find.text('نرسم مستقيمًا موازيًا.'), findsOneWidget);
    expect(find.text('نمد الضلع ب ج.'), findsOneWidget);
    expect(find.text('إذن المجموع ١٨٠ درجة.'), findsOneWidget);
    expect(find.text('تحقق بالقياس.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a procedure shows materials, source steps and safety once', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _app(
        StudyBlockList(<StudyBlock>[
          _block('callout', <String, Object?>{
            'tone': 'safety',
            'title': 'السلامة',
            'blocks': <Object?>[
              <String, Object?>{
                'id': 'safety-text',
                'type': 'text',
                'data': <String, Object?>{'text': 'ارتدِ النظارات الواقية.'},
              },
            ],
          }, id: 'safety-1'),
          _block('procedure', <String, Object?>{
            'title': 'تجربة التبخر',
            'materials': <Object?>['ماء مقطر', 'كأس'],
            'safety_block_ids': <Object?>['safety-1'],
            'steps': <Object?>[
              <String, Object?>{
                'id': 'p1',
                'source_number': '١',
                'title': 'التحضير',
                'blocks': <Object?>[
                  <String, Object?>{
                    'id': 'pb1',
                    'type': 'text',
                    'data': <String, Object?>{'text': 'صب الماء في الكأس.'},
                  },
                ],
              },
            ],
            'observations': <Object?>[
              <String, Object?>{
                'id': 'o1',
                'type': 'text',
                'data': <String, Object?>{'text': 'ينخفض المستوى.'},
              },
            ],
          }, id: 'procedure-1'),
        ]),
      ),
    );

    expect(find.text('تجربة التبخر'), findsOneWidget);
    expect(find.text('ماء مقطر'), findsOneWidget);
    expect(find.text('كأس'), findsOneWidget);
    expect(find.text('١'), findsOneWidget);
    expect(find.text('التحضير'), findsOneWidget);
    expect(find.text('صب الماء في الكأس.'), findsOneWidget);
    expect(find.text('ينخفض المستوى.'), findsOneWidget);
    expect(find.text('ارتدِ النظارات الواقية.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void plainTextTests() {
  group('canonical plain text', () {
    test('a nested list keeps every item in reading order', () {
      const StudyBlock block = StudyBlock(
        id: 'b',
        type: 'list',
        data: <String, Object?>{
          'style': 'decimal',
          'items': <Object?>[
            <String, Object?>{
              'id': 'a',
              'text': 'الأول',
              'children': <Object?>[
                <String, Object?>{'id': 'a1', 'text': 'الفرع'},
              ],
            },
            <String, Object?>{'id': 'b', 'text': 'الثاني'},
          ],
        },
      );

      expect(block.plainText, contains('1. الأول'));
      expect(block.plainText, contains('الفرع'));
      expect(block.plainText, contains('2. الثاني'));
    });

    test('quote attribution combines its stored parts', () {
      const StudyBlock block = StudyBlock(
        id: 'q',
        type: 'quote',
        data: <String, Object?>{
          'text': 'العلم نور',
          'attribution': <String, Object?>{
            'author': 'ابن خلدون',
            'work': 'المقدمة',
            'locator': 'ص ١٢',
          },
        },
      );

      expect(block.plainText, 'العلم نور\n— ابن خلدون · المقدمة · ص ١٢');
    });

    test('a layout keeps the relationship and both sides', () {
      const StudyBlock block = StudyBlock(
        id: 'l',
        type: 'layout',
        data: <String, Object?>{
          'relationship_label': 'قارن',
          'primary': <Object?>[
            <String, Object?>{
              'id': 'p',
              'type': 'text',
              'data': <String, Object?>{'text': 'الأول'},
            },
          ],
          'secondary': <Object?>[
            <String, Object?>{
              'id': 's',
              'type': 'text',
              'data': <String, Object?>{'text': 'الثاني'},
            },
          ],
        },
      );

      expect(block.plainText, 'قارن\n\nالأول\n\nالثاني');
    });

    test('poetry projects the title, author, meter and every line', () {
      const StudyBlock block = StudyBlock(
        id: 'p',
        type: 'poetry',
        data: <String, Object?>{
          'title': 'قصيدة',
          'author': 'شاعر',
          'meter': 'الطويل',
          'stanzas': <Object?>[
            <String, Object?>{
              'id': 's1',
              'lines': <Object?>[
                <String, Object?>{'id': 'l1', 'first': 'صدر', 'second': 'عجز'},
              ],
            },
            <String, Object?>{
              'id': 's2',
              'lines': <Object?>[
                <String, Object?>{'id': 'l2', 'first': 'بيت'},
              ],
            },
          ],
        },
      );

      expect(block.plainText, 'قصيدة — شاعر — الطويل\n\nصدر — عجز\n\nبيت');
    });

    test('scripture projects the text, translation and citation', () {
      const StudyBlock block = StudyBlock(
        id: 'sc',
        type: 'scripture',
        data: <String, Object?>{
          'kind': 'quran',
          'text': 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
          'translation': <String, Object?>{
            'language': 'en',
            'text': 'We have given you abundance.',
            'source_ref_id': 's1',
          },
          'attribution': <String, Object?>{
            'surah_name': 'الكوثر',
            'ayah_start': 1,
            'ayah_end': 1,
          },
        },
      );

      expect(
        block.plainText,
        'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ\nWe have given you abundance.\nالكوثر 1',
      );
    });

    test('annotated text appends each note to the cited text', () {
      const StudyBlock block = StudyBlock(
        id: 'a',
        type: 'annotated_text',
        data: <String, Object?>{
          'text': 'العلم نور',
          'annotations': <Object?>[
            <String, Object?>{
              'id': 'a1',
              'start': 0,
              'end': 5,
              'category': 'grammar',
              'label': 'مبتدأ',
              'explanation': 'اسم مرفوع.',
            },
          ],
          'presentation': 'inline',
        },
      );

      expect(block.plainText, 'العلم نور\n\nمبتدأ: اسم مرفوع.');
    });

    test('equation steps keep each label, reading and explanation', () {
      const StudyBlock block = StudyBlock(
        id: 'e',
        type: 'equation_steps',
        data: <String, Object?>{
          'mode': 'derivation',
          'steps': <Object?>[
            <String, Object?>{
              'id': 's1',
              'tex': '2x = 6',
              'plain_text': '٢س يساوي ٦',
              'reference_label': '(١)',
              'explanation': 'نبدأ بالمعادلة.',
            },
          ],
        },
      );

      expect(block.plainText, '(١) — ٢س يساوي ٦ — نبدأ بالمعادلة.');
    });

    test('chemistry projects its readable formula and conditions', () {
      const StudyBlock block = StudyBlock(
        id: 'c',
        type: 'chemistry',
        data: <String, Object?>{
          'mode': 'reaction',
          'plain_text': '2H2 + O2 -> 2H2O',
          'conditions_above': 'شرارة',
          'reactants': <Object?>[],
          'products': <Object?>[],
        },
      );

      expect(block.plainText, '2H2 + O2 -> 2H2O شرارة');
    });

    test('a worked example projects problem, steps, result and check', () {
      const StudyBlock block = StudyBlock(
        id: 'w',
        type: 'worked_example',
        data: <String, Object?>{
          'variant': 'solution',
          'title': 'حل المعادلة',
          'problem': <Object?>[
            <String, Object?>{
              'id': 'p1',
              'type': 'text',
              'data': <String, Object?>{'text': 'أوجد س.'},
            },
          ],
          'steps': <Object?>[
            <String, Object?>{
              'id': 's1',
              'label': 'نقسم على ٢.',
              'blocks': <Object?>[
                <String, Object?>{
                  'id': 'sb1',
                  'type': 'text',
                  'data': <String, Object?>{'text': '٢س = ٦'},
                },
              ],
            },
          ],
          'conclusion': <Object?>[
            <String, Object?>{
              'id': 'c1',
              'type': 'text',
              'data': <String, Object?>{'text': 'س = ٣'},
            },
          ],
          'check': <Object?>[
            <String, Object?>{
              'id': 'k1',
              'type': 'text',
              'data': <String, Object?>{'text': '٢ × ٣ = ٦'},
            },
          ],
        },
      );

      expect(
        block.plainText,
        'حل المعادلة\n\nأوجد س.\n\nنقسم على ٢.: ٢س = ٦\n\nس = ٣\n\n٢ × ٣ = ٦',
      );
    });

    test('a procedure projects materials, numbered steps and observations', () {
      const StudyBlock block = StudyBlock(
        id: 'p',
        type: 'procedure',
        data: <String, Object?>{
          'title': 'تجربة',
          'materials': <Object?>['ماء', 'كأس'],
          'steps': <Object?>[
            <String, Object?>{
              'id': 's1',
              'source_number': '١',
              'title': 'التحضير',
              'blocks': <Object?>[
                <String, Object?>{
                  'id': 'sb1',
                  'type': 'text',
                  'data': <String, Object?>{'text': 'صب الماء.'},
                },
              ],
            },
          ],
          'observations': <Object?>[
            <String, Object?>{
              'id': 'o1',
              'type': 'text',
              'data': <String, Object?>{'text': 'انخفض المستوى.'},
            },
          ],
        },
      );

      expect(
        block.plainText,
        'تجربة\n\nماء\nكأس\n\n١. التحضير صب الماء.\n\nانخفض المستوى.',
      );
    });

    test('the new composite types are supported', () {
      for (final String type in <String>[
        'equation_steps',
        'chemistry',
        'worked_example',
        'procedure',
      ]) {
        expect(
          StudyBlock(id: 'x', type: type).isSupported,
          isTrue,
          reason: type,
        );
      }
    });
  });

  testWidgets(
    'an exercise reference shows its task, stimulus and practice note',
    (WidgetTester tester) async {
      final StudyBlock block = const StudyBlock(
        id: 'ex1',
        type: 'exercise_ref',
        data: <String, Object?>{
          'exercise_ids': <Object?>['ex-1', 'ex-2'],
          'group_label': 'تمارين',
          'instructions': 'أجب عن الأسئلة التالية.',
          'display': 'practice_card',
          'ungraded_task': <String, Object?>{
            'prompt': 'اشرح سبب تغير حالة المادة.',
            'stimulus': <Object?>[
              <String, Object?>{
                'id': 'stim-1',
                'type': 'text',
                'data': <String, Object?>{'text': 'يغلي الماء عند ١٠٠ درجة.'},
              },
            ],
          },
        },
      );
      await tester.pumpWidget(_app(StudyBlockView(block)));

      expect(find.text('تمارين'), findsOneWidget);
      expect(find.text('أجب عن الأسئلة التالية.'), findsOneWidget);
      expect(find.text('اشرح سبب تغير حالة المادة.'), findsOneWidget);
      expect(find.text('يغلي الماء عند ١٠٠ درجة.'), findsOneWidget);
      expect(
        find.text('تُفتح هذه التمارين في تدريبات هذا الدرس.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
    },
  );
}
