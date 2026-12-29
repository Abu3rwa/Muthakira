import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/import_plan.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_export.dart';

final DateTime t0 = DateTime.utc(2026, 5, 1, 9);

const ImportDefaults profile = ImportDefaults(language: 'ar', classLevel: '3');

const String flat = 'subject,book_title,unit,lesson';

int _sequence = 0;

String nextId() => 'gen${++_sequence}';

ImportPlan planBook(
  String text, {
  LibrarySnapshot snapshot = LibrarySnapshot.empty,
  ImportDefaults defaults = profile,
  int studyRevision = 0,
}) => planBookImport(
  document: parseCsvDocument(text: text, kind: ImportKind.book),
  snapshot: snapshot,
  defaults: defaults,
  now: t0,
  newId: nextId,
  fingerprint: 'fingerprint-book',
  studyRevision: studyRevision,
);

ImportPlan planCards(
  String text, {
  LibrarySnapshot snapshot = LibrarySnapshot.empty,
  int studyRevision = 0,
}) => planCardImport(
  document: parseCsvDocument(text: text, kind: ImportKind.cards),
  snapshot: snapshot,
  defaults: profile,
  now: t0,
  newId: nextId,
  fingerprint: 'fingerprint-cards',
  studyRevision: studyRevision,
);

List<CsvIssueCode> codes(List<CsvIssue> issues) =>
    issues.map((CsvIssue item) => item.code).toList();

/// What a repository would write if it applied the plan, so a second plan can
/// be built against the result.
LibrarySnapshot materialise(ImportPlan plan) => LibrarySnapshot(
  subjects: plan.subjects
      .map((PlannedNode<Subject> node) => node.value)
      .toList(growable: false),
  books: plan.books
      .map((PlannedNode<Book> node) => node.value)
      .toList(growable: false),
  units: plan.units
      .map((PlannedNode<StudyUnit> node) => node.value)
      .toList(growable: false),
  chapters: plan.chapters
      .map((PlannedNode<Chapter> node) => node.value)
      .toList(growable: false),
  lessons: plan.lessons
      .map((PlannedNode<Lesson> node) => node.value)
      .toList(growable: false),
  cards: plan.cards
      .map((PlannedNode<Flashcard> node) => node.value)
      .toList(growable: false),
);

String quoted(String value) => '"${value.replaceAll('"', '""')}"';

String segmentsJson(List<(int, String)> pages) =>
    jsonEncode(<Map<String, Object>>[
      for (final (int page, String text) in pages)
        <String, Object>{'page': page, 'text': text},
    ]);

Subject mathsSubject({String name = 'رياضيات', String? stream}) => Subject(
  id: 's1',
  portableId: 'ps1',
  name: name,
  classLevel: '3',
  language: 'ar',
  stream: stream,
  iconKey: 'book',
  color: 0xFF173F48,
  createdAt: t0,
  updatedAt: t0,
);

/// One subject, one book with one unit, one implicit chapter, one lesson with a
/// two-page transcription whose body is the transcription itself — the only
/// shape a consistent import can produce.
LibrarySnapshot oneLessonLibrary() {
  final Subject subject = mathsSubject();
  final Book book = Book(
    id: 'b1',
    portableId: 'pb1',
    subjectId: 's1',
    title: 'الكتاب',
    createdAt: created,
    updatedAt: created,
    totalPages: 100,
  );
  const StudyUnit unit = StudyUnit(
    id: 'u1',
    portableId: 'pu1',
    bookId: 'b1',
    title: 'الوحدة ١',
    position: 0,
  );
  const Chapter chapter = Chapter(
    id: 'c1',
    portableId: 'pc1',
    unitId: 'u1',
    title: '',
    position: 0,
    isImplicit: true,
    pageStart: 10,
    pageEnd: 11,
  );
  final Lesson lesson = Lesson(
    id: 'l1',
    portableId: 'pl1',
    chapterId: 'c1',
    title: 'المعادلات',
    position: 0,
    pageStart: 10,
    pageEnd: 11,
    content: 'أ\n\nب',
    topicKeys: const <String>['ط1'],
    pageSegments: const <PageSegment>[
      PageSegment(page: 10, text: 'أ'),
      PageSegment(page: 11, text: 'ب'),
    ],
    revision: 3,
    completedAt: t0,
  );
  final Book emptyBook = Book(
    id: 'b2',
    portableId: 'pb2',
    subjectId: 's1',
    title: 'الكتب الثاني',
    createdAt: created,
    updatedAt: created,
  );
  return LibrarySnapshot(
    subjects: <Subject>[subject],
    books: <Book>[book, emptyBook],
    units: <StudyUnit>[unit],
    chapters: <Chapter>[chapter],
    lessons: <Lesson>[lesson],
  );
}

final DateTime created = DateTime.utc(2026);

void main() {
  setUp(() => _sequence = 0);

  group('a flat four-column file', () {
    test(
      'builds subject, book, unit, implicit chapter and lesson in one pass',
      () {
        final ImportPlan plan = planBook(
          '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\n',
        );

        expect(plan.errors, isEmpty);
        expect(plan.canApply, isTrue);
        expect(plan.insertCount, 5);
        expect(plan.subjects.single.value.name, 'رياضيات');
        expect(plan.subjects.single.value.classLevel, '3');
        expect(plan.books.single.value.title, 'الكتاب');
        expect(plan.units.single.value.position, 0);
        expect(plan.chapters.single.value.isImplicit, isTrue);
        expect(plan.lessons.single.value.title, 'المعادلات');
        expect(plan.lessons.single.value.revision, 1);
        expect(plan.lessons.single.value.content, '');
        expect(plan.lessons.single.value.completedAt, isNull);
      },
    );

    test('two lessons in one unit share a single implicit chapter', () {
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\nرياضيات,الكتاب,الوحدة ١,الدوال\n',
      );

      expect(plan.errors, isEmpty);
      expect(plan.chapters, hasLength(1));
      expect(
        plan.lessons.map((PlannedNode<Lesson> node) => node.value.title),
        <String>['المعادلات', 'الدوال'],
      );
      expect(
        plan.lessons.map((PlannedNode<Lesson> node) => node.value.position),
        <int>[0, 1],
      );
      expect(plan.insertCount, 6);
    });

    test(
      'a chapter column creates a real chapter instead of a synthetic one',
      () {
        final ImportPlan plan = planBook(
          '$flat,chapter\nرياضيات,الكتاب,الوحدة ١,المعادلات,الفصل الأول\n',
        );

        expect(plan.errors, isEmpty);
        expect(plan.chapters.single.value.title, 'الفصل الأول');
        expect(plan.chapters.single.value.isImplicit, isFalse);
      },
    );

    test('profile defaults are disclosed once per column, not once per row', () {
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\nرياضيات,الكتاب,الوحدة ١,الدوال\n',
      );

      final List<CsvIssue> defaults = plan.warnings
          .where((CsvIssue issue) => issue.code == CsvIssueCode.defaultApplied)
          .toList();
      expect(defaults.map((CsvIssue issue) => issue.field), <String>[
        'class_level',
        'language',
      ]);
      expect(defaults.first.value, '3');
      expect(defaults.last.value, 'ar');
    });

    test(
      'a missing grade with no profile default is an error, not a guess',
      () {
        final ImportPlan plan = planBook(
          '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\n',
          defaults: const ImportDefaults(language: 'ar'),
        );

        expect(plan.canApply, isFalse);
        expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.missingValue]);
        expect(plan.errors.single.note, 'no profile default');
      },
    );

    test('rejects a grade the app cannot store', () {
      final ImportPlan plan = planBook(
        '$flat,class_level\nرياضيات,الكتاب,الوحدة ١,المعادلات,7\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.unsupportedClassLevel,
      ]);
    });

    test('rejects a language the app cannot store', () {
      final ImportPlan plan = planBook(
        '$flat,language\nرياضيات,الكتاب,الوحدة ١,المعادلات,fr\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.unsupportedLanguage,
      ]);
    });
  });

  group('page rules', () {
    test('a page end without a page start is rejected', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end\nرياضيات,الكتاب,الوحدة ١,المعادلات,,4\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.pageOrder]);
      expect(plan.canApply, isFalse);
    });

    test('a page range that runs backwards is rejected', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end\nرياضيات,الكتاب,الوحدة ١,المعادلات,9,4\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.pageOrder]);
    });

    test('pages beyond the book are rejected once the total is known', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,book_total_pages\nرياضيات,الكتاب,الوحدة ١,المعادلات,120,100\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.pageBeyondBook]);
      expect(plan.errors.single.value, '120');
      expect(plan.errors.single.note, '100');
    });

    test('pages outside the chapter range are rejected', () {
      final ImportPlan plan = planBook(
        '$flat,chapter,chapter_page_start,chapter_page_end,page_start\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,الفصل,20,30,12\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.pageBeyondChapter,
      ]);
    });

    test('a transcript page outside the lesson range is rejected', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end,page_segments_json\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,10,11,${quoted(segmentsJson(<(int, String)>[(20, 'بعيد')]))}\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.pageBeyondLesson]);
    });
  });

  group('transcription and body', () {
    test('a transcription with no body becomes the body', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end,page_segments_json\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,10,11,'
        '${quoted(segmentsJson(<(int, String)>[(10, 'أ'), (11, 'ب')]))}\n',
      );

      expect(plan.errors, isEmpty);
      expect(plan.lessons.single.value.content, 'أ\n\nب');
      expect(plan.lessons.single.value.pageSegments, hasLength(2));
      expect(plan.lessons.single.value.evidence, LessonEvidence.paginatedText);
    });

    test('a body that disagrees with the transcription is a file bug', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end,page_segments_json,content\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,10,11,'
        '${quoted(segmentsJson(<(int, String)>[(10, 'أ'), (11, 'ب')]))},نص آخر\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.segmentTextConflict,
      ]);
    });

    test(
      'whitespace differences between body and transcription are not a conflict',
      () {
        final ImportPlan plan = planBook(
          '$flat,page_start,page_end,page_segments_json,content\n'
          'رياضيات,الكتاب,الوحدة ١,المعادلات,10,11,'
          '${quoted(segmentsJson(<(int, String)>[(10, 'أ'), (11, 'ب')]))},${quoted('أ\n\n  ب')}\n',
        );

        expect(plan.errors, isEmpty);
      },
    );

    test('two segments claiming the same page are rejected', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end,page_segments_json\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,10,11,'
        '${quoted(segmentsJson(<(int, String)>[(10, 'أ'), (10, 'ب')]))}\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.unknownSegmentPage,
      ]);
      expect(plan.errors.single.note, 'duplicate');
    });
  });

  group('identity', () {
    test(
      'binds a lesson by its stable id and renames it without bumping revision',
      () {
        final ImportPlan plan = planBook(
          'subject,book_title,unit,lesson,lesson_external_id\nرياضيات,الكتاب,الوحدة ١,اسم جديد,pl1\n',
          snapshot: oneLessonLibrary(),
        );

        final PlannedNode<Lesson> node = plan.lessons.single;
        expect(plan.errors, isEmpty);
        expect(node.action, PlanAction.update);
        expect(node.value.id, 'l1');
        expect(node.value.title, 'اسم جديد');
        expect(node.value.revision, 3);
        expect(node.value.content, 'أ\n\nب');
        expect(node.value.completedAt, t0);
      },
    );

    test('a file that renamed a lesson id still binds by title and says so', () {
      final ImportPlan plan = planBook(
        'subject,book_title,unit,lesson,lesson_external_id\nرياضيات,الكتاب,الوحدة ١,المعادلات,صفي-1\n',
        snapshot: oneLessonLibrary(),
      );

      expect(plan.insertCount, 0);
      expect(plan.lessons.single.value.id, 'l1');
      expect(codes(plan.warnings), contains(CsvIssueCode.boundId));
    });

    test('two library nodes sharing a title make the row unresolvable', () {
      final LibrarySnapshot base = oneLessonLibrary();
      final LibrarySnapshot ambiguous = LibrarySnapshot(
        subjects: base.subjects,
        books: base.books,
        units: <StudyUnit>[
          base.units.single,
          const StudyUnit(
            id: 'u2',
            portableId: 'pu2',
            bookId: 'b1',
            title: 'الوحدة ١',
            position: 1,
          ),
        ],
        chapters: base.chapters,
        lessons: base.lessons,
      );
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,معادلات ٢\n',
        snapshot: ambiguous,
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.identityAmbiguous,
      ]);
    });

    test(
      'the same lesson id twice in one file is a duplicate, not a merge',
      () {
        final ImportPlan plan = planBook(
          'subject,book_title,unit,lesson,lesson_external_id\n'
          'رياضيات,الكتاب,الوحدة ١,المعادلات,pl1\n'
          'رياضيات,الكتاب,الوحدة ١,المعادلات,pl1\n',
          snapshot: oneLessonLibrary(),
        );

        expect(codes(plan.errors), <CsvIssueCode>[
          CsvIssueCode.duplicateExternalId,
        ]);
      },
    );

    test('the same lesson title twice in one file is a duplicate row', () {
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\nرياضيات,الكتاب,الوحدة ١,المعادلات\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.duplicateRow]);
    });

    test('two rows disagreeing about a book total stop the import', () {
      final ImportPlan plan = planBook(
        '$flat,book_total_pages\n'
        'رياضيات,الكتاب,الوحدة ١,المعادلات,100\n'
        'رياضيات,الكتاب,الوحدة ٢,الدوال,200\n',
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.conflictingMetadata,
      ]);
      expect(plan.errors.single.value, '100');
      expect(plan.errors.single.note, '200');
    });
  });

  group('clearing versus keeping', () {
    test('a column the file does not carry keeps what is stored', () {
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\n',
        snapshot: oneLessonLibrary(),
      );

      final Lesson lesson = plan.lessons.single.value;
      expect(plan.errors, isEmpty);
      expect(lesson.pageStart, 10);
      expect(lesson.pageEnd, 11);
      expect(lesson.pageSegments, hasLength(2));
      expect(lesson.topicKeys, <String>['ط1']);
      expect(lesson.content, 'أ\n\nب');
      expect(plan.clears, isEmpty);
    });

    test(
      'a present but empty cell clears the field and asks for acknowledgement',
      () {
        final LibrarySnapshot base = oneLessonLibrary();
        final Book original = base.books.firstWhere(
          (Book book) => book.id == 'b1',
        );
        final LibrarySnapshot authored = LibrarySnapshot(
          subjects: base.subjects,
          books: <Book>[
            Book(
              id: original.id,
              portableId: original.portableId,
              subjectId: original.subjectId,
              title: original.title,
              author: 'فلان',
              totalPages: original.totalPages,
              createdAt: original.createdAt,
              updatedAt: original.updatedAt,
            ),
            base.books.last,
          ],
          units: base.units,
          chapters: base.chapters,
          lessons: base.lessons,
        );
        final ImportPlan plan = planBook(
          'subject,book_title,unit,lesson,book_external_id,book_author\n'
          'رياضيات,الكتاب,الوحدة ١,المعادلات,pb1,\n',
          snapshot: authored,
        );

        expect(plan.errors, isEmpty);
        expect(plan.hasClears, isTrue);
        expect(plan.clears.single.field, 'book_author');
        expect(plan.clears.single.entity, 'الكتاب');
        expect(
          plan.books
              .firstWhere((PlannedNode<Book> node) => node.portableId == 'pb1')
              .value
              .author,
          isNull,
        );
      },
    );

    test(
      'emptying a lesson body bumps its revision so old citations can be marked',
      () {
        final ImportPlan plan = planBook(
          '$flat,content\nرياضيات,الكتاب,الوحدة ١,المعادلات,\n',
          snapshot: oneLessonLibrary(),
        );

        final Lesson lesson = plan.lessons.single.value;
        expect(plan.errors, isEmpty);
        expect(lesson.content, '');
        expect(lesson.revision, 4);
        expect(lesson.completedAt, t0);
        expect(
          plan.clears.map((FieldClear clear) => clear.field),
          contains('content'),
        );
      },
    );
  });

  group('re-importing', () {
    test('the same file applied twice creates nothing new', () {
      const String csv = '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\n';
      final ImportPlan first = planBook(csv);
      final ImportPlan second = planBook(csv, snapshot: materialise(first));

      expect(second.errors, isEmpty);
      expect(second.insertCount, 0);
      expect(second.updateCount, 0);
      expect(second.unchangedCount, 5);
      expect(second.affectedSubjectIds, <String>[
        first.subjects.single.value.id,
      ]);
    });

    test('an edited body bumps the revision and keeps completion', () {
      final ImportPlan plan = planBook(
        '$flat,content\nرياضيات,الكتاب,الوحدة ١,المعادلات,نص معدّل\n',
        snapshot: oneLessonLibrary(),
      );

      expect(plan.lessons.single.action, PlanAction.update);
      expect(plan.lessons.single.value.content, 'نص معدّل');
      expect(plan.lessons.single.value.revision, 4);
      expect(plan.lessons.single.value.completedAt, t0);
    });

    test('a whole library export re-imports as all unchanged', () {
      final LibrarySnapshot snapshot = oneLessonLibrary();
      final String csv = exportStudyLibrary(
        snapshot: snapshot,
        subject: snapshot.subjects.single,
      );
      final ImportPlan plan = planBook(csv, snapshot: snapshot);

      expect(plan.errors, isEmpty);
      expect(plan.warnings, isEmpty);
      expect(plan.insertCount, 0);
      expect(plan.updateCount, 0);
      expect(plan.unchangedCount, 6);
    });

    test('a book with no units survives the export round trip', () {
      final LibrarySnapshot snapshot = oneLessonLibrary();
      final String csv = exportStudyLibrary(
        snapshot: snapshot,
        subject: snapshot.subjects.single,
      );

      expect(csv, contains('row_kind'));
      expect(csv, contains('pb2'));
      final ImportPlan plan = planBook(csv, snapshot: snapshot);
      expect(
        plan.books.map((PlannedNode<Book> node) => node.value.title),
        contains('الكتب الثاني'),
      );
      expect(plan.errors, isEmpty);
    });

    test(
      'a subject with no books exports one row and re-imports as unchanged',
      () {
        final Subject subject = mathsSubject();
        final LibrarySnapshot snapshot = LibrarySnapshot(
          subjects: <Subject>[subject],
        );
        final String csv = exportStudyLibrary(
          snapshot: snapshot,
          subject: subject,
        );
        final ImportPlan plan = planBook(csv, snapshot: snapshot);

        expect(plan.errors, isEmpty);
        expect(plan.unchangedCount, 1);
        expect(plan.insertCount, 0);
      },
    );
  });

  group('cards', () {
    const String cardHead = 'subject,front,back';

    test('creates a card against an existing subject', () {
      final ImportPlan plan = planCards(
        '$cardHead\nرياضيات,ما هو الماء؟,H2O\n',
        snapshot: LibrarySnapshot(subjects: <Subject>[mathsSubject()]),
      );

      expect(plan.errors, isEmpty);
      final Flashcard card = plan.cards.single.value;
      expect(card.subjectId, 's1');
      expect(card.lessonId, isNull);
      expect(card.source, CardSource.csv);
      expect(plan.affectedSubjectIds, <String>['s1']);
    });

    test('links a card to a lesson named on the row', () {
      final ImportPlan plan = planCards(
        'subject,lesson,front,back\nرياضيات,المعادلات,ما هو الحل؟,س\n',
        snapshot: oneLessonLibrary(),
      );

      expect(plan.errors, isEmpty);
      expect(plan.cards.single.value.lessonId, 'l1');
    });

    test('a card naming a subject that does not exist is rejected', () {
      final ImportPlan plan = planCards(
        '$cardHead\nفيزياء,س,ج\n',
        snapshot: LibrarySnapshot(subjects: <Subject>[mathsSubject()]),
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.unknownParent]);
    });

    test('a lesson title shared by two lessons is ambiguous', () {
      final LibrarySnapshot base = oneLessonLibrary();
      final LibrarySnapshot snapshot = LibrarySnapshot(
        subjects: base.subjects,
        books: base.books,
        units: base.units,
        chapters: base.chapters,
        lessons: <Lesson>[
          base.lessons.single,
          const Lesson(
            id: 'l2',
            portableId: 'pl2',
            chapterId: 'c1',
            title: 'المعادلات',
            position: 1,
            content: '',
            topicKeys: <String>[],
            pageSegments: <PageSegment>[],
            revision: 1,
          ),
        ],
      );
      final ImportPlan plan = planCards(
        'subject,lesson,front,back\nرياضيات,المعادلات,س,ج\n',
        snapshot: snapshot,
      );

      expect(codes(plan.errors), <CsvIssueCode>[
        CsvIssueCode.identityAmbiguous,
      ]);
    });

    test('the same card twice in one file is a duplicate', () {
      final ImportPlan plan = planCards(
        '$cardHead\nرياضيات,س,ج\nرياضيات,س,ج\n',
        snapshot: LibrarySnapshot(subjects: <Subject>[mathsSubject()]),
      );

      expect(codes(plan.errors), <CsvIssueCode>[CsvIssueCode.duplicateRow]);
    });

    test(
      'a cleared hint is disclosed, and a card export re-imports unchanged',
      () {
        final LibrarySnapshot base = oneLessonLibrary();
        final LibrarySnapshot snapshot = LibrarySnapshot(
          subjects: base.subjects,
          books: base.books,
          units: base.units,
          chapters: base.chapters,
          lessons: base.lessons,
          cards: <Flashcard>[
            Flashcard(
              id: 'k1',
              portableId: 'pk1',
              subjectId: 's1',
              lessonId: 'l1',
              front: 'ما هو الماء؟',
              back: 'H2O',
              hint: 'سائل',
              tags: const <String>['كيمياء'],
              source: CardSource.ai,
              sourceBatchId: 'batch-1',
              createdAt: t0,
              updatedAt: t0,
            ),
          ],
        );

        final String csv = exportStudyCards(
          snapshot: snapshot,
          subject: base.subjects.single,
        );
        final ImportPlan roundTrip = planCards(csv, snapshot: snapshot);
        expect(roundTrip.errors, isEmpty);
        expect(roundTrip.unchangedCount, 1);
        expect(roundTrip.cards.single.value.source, CardSource.ai);
        expect(roundTrip.cards.single.value.sourceBatchId, 'batch-1');
        expect(roundTrip.cards.single.value.lessonId, 'l1');

        final ImportPlan cleared = planCards(
          'subject,front,back,hint,card_external_id\nرياضيات,ما هو الماء؟,H2O,,pk1\n',
          snapshot: snapshot,
        );
        expect(cleared.errors, isEmpty);
        expect(cleared.cards.single.value.hint, isNull);
        expect(cleared.clears.single.field, 'hint');
      },
    );
  });

  group('plan envelope', () {
    test('carries the fingerprint and revision it was built against', () {
      final ImportPlan plan = planBook(
        '$flat\nرياضيات,الكتاب,الوحدة ١,المعادلات\n',
        studyRevision: 17,
      );

      expect(plan.fingerprint, 'fingerprint-book');
      expect(plan.studyRevision, 17);
    });

    test('a plan with errors cannot be applied', () {
      final ImportPlan plan = planBook(
        '$flat,page_start,page_end\nرياضيات,الكتاب,الوحدة ١,المعادلات,9,4\n',
      );

      expect(plan.errors, isNotEmpty);
      expect(plan.canApply, isFalse);
    });
  });
}
