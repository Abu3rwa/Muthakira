import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';

/// A book file has four required columns, so the smallest valid header is the
/// one a student gets out of the template.
const String head = 'subject,book_title,unit,lesson';

CsvDocument book(String text) =>
    parseCsvDocument(text: text, kind: ImportKind.book);

CsvDocument cards(String text) =>
    parseCsvDocument(text: text, kind: ImportKind.cards);

List<CsvIssueCode> codesOf(CsvParseException error) =>
    error.issues.map((CsvIssue issue) => issue.code).toList();

Map<String, String?> rowOf(Map<String, String?> cells) => <String, String?>{
  'subject': 'Math',
  'book_title': 'Book',
  'unit': 'Unit',
  'lesson': 'Lesson',
  ...cells,
};

void main() {
  group('parseCsvDocument', () {
    test('reads a file and keeps cells as written', () {
      final CsvDocument document = book(
        '$head\r\nMath,Book 1,Unit 1,Algebra\r\n',
      );
      expect(document.rows, hasLength(1));
      expect(document.rows.first.text('subject'), 'Math');
      expect(document.rows.first.text('lesson'), 'Algebra');
      expect(document.rows.first.cell('content').present, isFalse);
    });

    test(
      'folds spaces, hyphens and case in headers, and accepts Arabic aliases',
      () {
        final CsvDocument document = book(
          'المادة,الكتاب,الوحدة,Page-Start ,LESSON\nMath,B1,U1,4,Algebra\n',
        );
        expect(document.headerLabel('page_start'), 'Page-Start');
        expect(document.headerLabel('subject'), 'المادة');
        expect(document.rows.first.text('page_start'), '4');
      },
    );

    test(
      'strips a byte order mark and keeps counting physical lines from one',
      () {
        final CsvDocument document = book(
          '${String.fromCharCode(0xFEFF)}$head\nMath,B1,U1,Algebra\n',
        );
        expect(document.rows.single.text('subject'), 'Math');
        expect(document.rows.single.lineStart, 2);
      },
    );

    test('takes the first non-blank record as the header', () {
      final CsvDocument document = book('\n\n$head\nMath,B1,U1,Algebra\n');
      expect(document.headerLine, 3);
      expect(document.rows.single.lineStart, 4);
    });

    test('reports unknown headers without failing the file', () {
      final CsvDocument document = book(
        '$head,color\nMath,B1,U1,Algebra,red\n',
      );
      expect(document.unknownHeaders, <String>['color']);
    });

    test('rejects a duplicate header for the same column', () {
      expect(
        () => book('$head,الدرس\nMath,B1,U1,Algebra,Jabar\n'),
        throwsA(
          predicate(
            (Object? error) =>
                error is CsvParseException &&
                codesOf(error).contains(CsvIssueCode.duplicateHeader),
          ),
        ),
      );
    });

    test('rejects a missing required header and a ragged row', () {
      expect(
        () => parseCsvDocument(
          text: 'subject,lesson\nMath,Algebra\nPhys\n',
          kind: ImportKind.book,
        ),
        throwsA(
          predicate(
            (Object? error) =>
                error is CsvParseException &&
                codesOf(error).contains(CsvIssueCode.missingHeader) &&
                codesOf(error).contains(CsvIssueCode.raggedRow),
          ),
        ),
      );
    });

    test('rejects an empty file, a header-only file and an all-blank body', () {
      for (final String text in <String>['', '   \n', '$head\n\n\n']) {
        expect(
          () => book(text),
          throwsA(predicate((Object? error) => error is CsvParseException)),
          reason: text,
        );
      }
    });

    test('gives a multi-line quoted cell its real physical span', () {
      final CsvDocument document = book(
        '$head,content\nMath,B1,U1,Algebra,"one\ntwo\nthree"\n',
      );
      final CsvRow row = document.rows.single;
      expect(row.lineStart, 2);
      expect(row.lineEnd, 4);
      expect(row.lineEnd - row.lineStart + 1, 3);
      expect(readText(document, row, 'content'), 'one\ntwo\nthree');
    });

    test(
      'treats a doubled quote as one quote and CR-only endings as records',
      () {
        final CsvDocument document = book(
          '$head\rMath,B1,U1,"say ""hi"""\rMath,B1,U1,Algebra\r',
        );
        expect(document.rows, hasLength(2));
        expect(readText(document, document.rows.first, 'lesson'), 'say "hi"');
      },
    );

    test(
      'fails loudly on an unterminated quote instead of swallowing the file',
      () {
        expect(
          () => book('$head\nMath,B1,U1,"never closed\nMore,rows,here,now\n'),
          throwsA(
            predicate(
              (Object? error) =>
                  error is CsvParseException &&
                  error.issues.single.code == CsvIssueCode.raggedRow,
            ),
          ),
        );
      },
    );

    test('keeps a bare quote inside an unquoted field as text', () {
      final CsvDocument document = book("$head\nMath,B1,U1,5'11\" tall\n");
      expect(document.rows.single.text('lesson'), '5\'11" tall');
    });

    test('skips blank records', () {
      final CsvDocument document = book('$head\nMath,B1,U1,Algebra\n\n\n,,,\n');
      expect(document.rows, hasLength(1));
    });

    test('counts a file with more rows than the limit allows', () {
      final StringBuffer text = StringBuffer('$head\n');
      for (int index = 0; index <= csvMaxDataRows; index += 1) {
        text.writeln('Math,B1,U1,Lesson ${index + 1}');
      }
      expect(
        () => book(text.toString()),
        throwsA(
          predicate(
            (Object? error) =>
                error is CsvParseException &&
                codesOf(error).contains(CsvIssueCode.tooManyRows),
          ),
        ),
      );
    });
  });

  group('cell readers', () {
    test('distinguishes an absent column from a cleared cell', () {
      final CsvDocument document = book('$head,stream\nMath,B1,U1,Algebra,\n');
      final CsvRow row = document.rows.single;
      expect(row.isPresent('stream'), isTrue);
      expect(row.text('stream'), isNull);
      expect(row.isPresent('unit_description'), isFalse);
    });

    test(
      'reads integers in Arabic-Indic digits and ignores thousands separators',
      () {
        final CsvDocument document = book(
          '$head,page_start,page_end\nMath,B1,U1,Algebra,١٢,"1,200"\n',
        );
        final CsvRow row = document.rows.single;
        expect(readInteger(document, row, 'page_start', minimum: 1), 12);
        expect(readInteger(document, row, 'page_end'), 1200);
      },
    );

    test('reports a page number below one instead of returning it', () {
      final CsvDocument document = book(
        '$head,page_start\nMath,B1,U1,Algebra,0\n',
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readInteger(
          document,
          document.rows.single,
          'page_start',
          issues: issues,
          minimum: 1,
        ),
        isNull,
      );
      expect(issues.single.code, CsvIssueCode.badNumber);
    });

    test('reads booleans three ways: absent, cleared and true', () {
      final CsvDocument document = book(
        '$head,chapter_implicit\nMath,B1,U1,Algebra,YES\n',
      );
      final CsvRow row = document.rows.single;
      expect(readBoolean(document, row, 'chapter_implicit'), isTrue);
      expect(readBoolean(document, row, 'chapter_page_start'), isNull);
    });

    test('rejects a value that is not a boolean', () {
      final CsvDocument document = book(
        '$head,chapter_implicit\nMath,B1,U1,Algebra,perhaps\n',
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readBoolean(
          document,
          document.rows.single,
          'chapter_implicit',
          issues: issues,
        ),
        isNull,
      );
      expect(issues.single.code, CsvIssueCode.badBoolean);
    });

    test('reads tag lists as JSON or as legacy separators', () {
      final CsvDocument document = book(
        '$head,topic_keys\nMath,B1,U1,Algebra,"[""a"",""b""]"\n',
      );
      expect(readList(document, document.rows.single, 'topic_keys'), <String>[
        'a',
        'b',
      ]);

      final CsvDocument legacy = book(
        '$head,topic_keys\nMath,B1,U1,Algebra,a;;b|c\n',
      );
      expect(readList(legacy, legacy.rows.single, 'topic_keys'), <String>[
        'a',
        'b',
        'c',
      ]);
    });

    test('reports more tags than the contract allows without cutting them', () {
      final List<String> tags = List<String>.generate(
        csvMaxTagEntries + 3,
        (int index) => 't${index + 1}',
      );
      final CsvDocument document = book(
        encodeCsv(ImportKind.book, <Map<String, String?>>[
          rowOf(<String, String?>{'topic_keys': jsonEncode(tags)}),
        ]),
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readList(document, document.rows.single, 'topic_keys', issues: issues),
        hasLength(tags.length),
      );
      expect(issues.single.code, CsvIssueCode.tooManyTags);
    });

    test('reports an over-long value without cutting it', () {
      final String long = 'x' * 125;
      final CsvDocument document = book(
        '$head,stream\nMath,B1,U1,Algebra,$long\n',
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readText(
          document,
          document.rows.single,
          'stream',
          issues: issues,
          maxLength: 10,
        ),
        long,
      );
      expect(issues.single.code, CsvIssueCode.textTooLong);
      expect(issues.single.value, '125');
      expect(issues.single.note, '10');
    });

    test('requires a value and reports the column the file actually used', () {
      final CsvDocument document = book(
        'المادة,الكتاب,الوحدة,الدرس\n,B1,U1,Algebra\n',
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readRequiredText(document, document.rows.single, 'subject', issues),
        '',
      );
      expect(issues.single.code, CsvIssueCode.missingValue);
      expect(issues.single.field, 'المادة');
    });

    test('reads page segments and rejects a cell that is not a JSON array', () {
      final CsvDocument document = book(
        '$head,page_segments_json,topic_keys\n'
        'Math,B1,U1,Algebra,"[{""page"":3,""text"":""intro""}]","{""oops"":1}"\n',
      );
      final CsvRow row = document.rows.single;
      final List<ImportedPageSegment> segments = readSegments(
        document,
        row,
        'page_segments_json',
      );
      expect(segments.single.page, 3);
      expect(segments.single.text, 'intro');

      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readSegments(document, row, 'topic_keys', issues: issues),
        isEmpty,
      );
      expect(issues.single.code, CsvIssueCode.badJson);
    });

    test('rejects a segment whose page is below one', () {
      final CsvDocument document = book(
        '$head,page_segments_json\nMath,B1,U1,Algebra,"[{""page"":0,""text"":""a""}]"\n',
      );
      final List<CsvIssue> issues = <CsvIssue>[];
      expect(
        readSegments(
          document,
          document.rows.single,
          'page_segments_json',
          issues: issues,
        ),
        isEmpty,
      );
      expect(issues.single.code, CsvIssueCode.unknownSegmentPage);
    });
  });

  group('formula-safe escaping', () {
    test(
      'canonical export prefixes free text and the importer strips exactly one',
      () {
        final CsvDocument document = book(
          encodeCsv(ImportKind.book, <Map<String, String?>>[
            rowOf(<String, String?>{
              'lesson': '=SUM(A1)',
              'content': "DROP TABLE 'x",
            }),
          ]),
        );
        expect(document.usesTextEscape, isTrue);
        final CsvRow row = document.rows.single;
        expect(readText(document, row, 'lesson'), '=SUM(A1)');
        expect(readText(document, row, 'content'), "DROP TABLE 'x");
      },
    );

    test('a file without the marker keeps the apostrophe a student typed', () {
      final CsvDocument document = book("$head\nMath,B1,U1,'Algebra\n");
      expect(document.usesTextEscape, isFalse);
      expect(readText(document, document.rows.single, 'lesson'), "'Algebra");
    });

    test('an unknown escape convention is disclosed, not guessed', () {
      final CsvDocument document = book(
        '$head,text_escape\nMath,B1,U1,Algebra,tab_prefix_v9\n',
      );
      expect(document.usesTextEscape, isFalse);
      expect(document.escapeMarker, 'tab_prefix_v9');
    });

    test('blank free-text cells stay blank instead of gaining a marker', () {
      final CsvDocument document = book(
        encodeCsv(ImportKind.book, <Map<String, String?>>[
          rowOf(<String, String?>{'stream': ''}),
        ]),
      );
      final CsvRow row = document.rows.single;
      expect(row.isPresent('stream'), isTrue);
      expect(row.cell('stream').isBlank, isTrue);
    });

    test(
      'tag and segment cells are escaped too, because they start with a bracket',
      () {
        final CsvDocument document = book(
          encodeCsv(ImportKind.book, <Map<String, String?>>[
            rowOf(<String, String?>{
              'topic_keys': '["a","b"]',
              'page_segments_json': '[{"page":1,"text":"t"}]',
            }),
          ]),
        );
        expect(readList(document, document.rows.single, 'topic_keys'), <String>[
          'a',
          'b',
        ]);
        expect(
          readSegments(document, document.rows.single, 'page_segments_json'),
          hasLength(1),
        );
      },
    );
  });

  group('encodeCsv', () {
    test('quotes only what needs quoting and doubles embedded quotes', () {
      expect(quoteField('plain'), 'plain');
      expect(quoteField('a,b'), '"a,b"');
      expect(quoteField('say "hi"'), '"say ""hi"""');
      expect(quoteField('line\nbreak'), '"line\nbreak"');
      expect(quoteField(' padded '), '" padded "');
    });

    test('round-trips a hierarchy file with every column', () {
      final CsvDocument document = book(
        encodeCsv(ImportKind.book, <Map<String, String?>>[
          <String, String?>{
            'schema_version': '$csvSchemaVersion',
            'row_kind': 'lesson',
            'subject': 'الأحياء',
            'class_level': '3',
            'language': 'ar',
            'book_title': 'الكتاب',
            'unit': 'الوحدة الأولى',
            'lesson': 'المعادلات',
            'page_start': '12',
            'page_end': '14',
            'content': 'نص\nمتعدد\nالأسطر',
            'topic_keys': '["معادلات","دوال"]',
            'page_segments_json':
                '[{"page":12,"text":"أ"},{"page":13,"text":"ب"}]',
          },
        ]),
      );
      final CsvRow row = document.rows.single;
      expect(document.declaredSchemaVersion, csvSchemaVersion);
      expect(row.text('row_kind'), 'lesson');
      expect(readText(document, row, 'content'), 'نص\nمتعدد\nالأسطر');
      expect(readList(document, row, 'topic_keys'), <String>[
        'معادلات',
        'دوال',
      ]);
      expect(readSegments(document, row, 'page_segments_json'), hasLength(2));
      expect(row.lineEnd - row.lineStart, 2);
    });

    test('refuses a column that is not in the contract', () {
      expect(
        () => encodeCsv(ImportKind.book, <Map<String, String?>>[
          <String, String?>{'nonsense': 'x'},
        ]),
        throwsArgumentError,
      );
    });

    test('writes the full canonical column list', () {
      expect(exportColumns(ImportKind.book), contains('page_segments_json'));
      expect(exportColumns(ImportKind.cards), contains('card_external_id'));
    });
  });

  group('templates', () {
    test('both templates parse against their own contract', () {
      expect(book(bookTemplateCsv()).rows.length, greaterThanOrEqualTo(2));
      expect(cards(cardTemplateCsv()).rows, hasLength(1));
    });

    test('the book template is labelled as synthetic text', () {
      final CsvDocument document = book(bookTemplateCsv());
      expect(
        readText(document, document.rows.first, 'content'),
        contains('مثال صناعي'),
      );
    });

    test('the templates declare the contract they are read with', () {
      final CsvDocument document = book(bookTemplateCsv());
      expect(document.usesTextEscape, isTrue);
      expect(document.declaredSchemaVersion, csvSchemaVersion);
      expect(document.unknownHeaders, isEmpty);
    });

    test('a template row survives the full escape cycle', () {
      final CsvDocument document = book(bookTemplateCsv());
      final CsvRow row = document.rows.first;
      expect(readList(document, row, 'topic_keys'), hasLength(2));
      expect(row.text('unit_order'), '1');
    });
  });

  group('identity helpers', () {
    test('composite keys cannot be stitched into a collision', () {
      expect(
        identityOf(<String>['a', 'b']) == identityOf(<String>['ab']),
        isFalse,
      );
      expect(identityKey('  Math  '), 'math');
      expect(identityKey(null), '');
    });

    test('fingerprint is stable and changes with the text', () {
      expect(csvFingerprint('abc'), csvFingerprint('abc'));
      expect(csvFingerprint('abc') == csvFingerprint('abd'), isFalse);
    });

    test('row kinds default to lesson so legacy files need no new column', () {
      expect(rowKindOf(null), CsvRowKind.lesson);
      expect(rowKindOf('chapter'), CsvRowKind.chapter);
      expect(rowKindOf('whatever'), CsvRowKind.lesson);
    });
  });
}
