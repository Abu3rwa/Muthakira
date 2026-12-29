/// CSV export: the same contract the importer reads, written from the library
/// that exists on the device.
///
/// Every row carries its full path, because a spreadsheet row cannot express
/// "this column is not about me" — an empty `unit_description` on a lesson row
/// is an instruction to clear that description, so the exporter repeats the
/// parent values it wants kept. Nodes with no children are written as explicit
/// `row_kind` rows so a book with no lessons yet survives the round trip.
library;

import 'dart:convert';

import 'import_model.dart';
import 'study_csv.dart';
import 'study_entities.dart';

/// Spreadsheet-safe CSV for one subject's whole library.
String exportStudyLibrary({
  required LibrarySnapshot snapshot,
  required Subject subject,
}) {
  final _Paths paths = _Paths(snapshot);
  final List<Book> books = paths.booksOf(subject.id);
  final List<Map<String, String?>> rows = <Map<String, String?>>[];

  if (books.isEmpty) {
    rows.add(<String, String?>{
      ..._identityCells(),
      ..._subjectCells(subject),
      'row_kind': 'subject',
    });
    return encodeCsv(ImportKind.book, rows);
  }

  for (final Book book in books) {
    final List<StudyUnit> units = paths.unitsOf(book.id);
    if (units.isEmpty) {
      rows.add(<String, String?>{
        ..._identityCells(),
        ..._subjectCells(subject),
        ..._bookCells(book),
        'row_kind': 'book',
      });
      continue;
    }
    for (final StudyUnit unit in units) {
      final List<Chapter> chapters = paths.chaptersOf(unit.id);
      if (chapters.isEmpty) {
        rows.add(<String, String?>{
          ..._identityCells(),
          ..._subjectCells(subject),
          ..._bookCells(book),
          ..._unitCells(unit),
          'row_kind': 'unit',
        });
        continue;
      }
      for (final Chapter chapter in chapters) {
        final List<Lesson> lessons = paths.lessonsOf(chapter.id);
        if (lessons.isEmpty) {
          rows.add(<String, String?>{
            ..._identityCells(),
            ..._subjectCells(subject),
            ..._bookCells(book),
            ..._unitCells(unit),
            ..._chapterCells(chapter),
            'row_kind': 'chapter',
          });
          continue;
        }
        for (final Lesson lesson in lessons) {
          rows.add(<String, String?>{
            ..._identityCells(),
            ..._subjectCells(subject),
            ..._bookCells(book),
            ..._unitCells(unit),
            ..._chapterCells(chapter),
            ..._lessonCells(lesson),
            'row_kind': 'lesson',
          });
        }
      }
    }
  }
  return encodeCsv(ImportKind.book, rows);
}

/// Spreadsheet-safe CSV for one subject's cards, with the lesson each card was
/// made from spelled out in path columns.
String exportStudyCards({
  required LibrarySnapshot snapshot,
  required Subject subject,
}) {
  final _Paths paths = _Paths(snapshot);
  final List<Map<String, String?>> rows = <Map<String, String?>>[];
  final List<Flashcard> cards = _ordered(
    snapshot.cards
        .where((Flashcard card) => card.subjectId == subject.id)
        .toList(growable: false),
    position: (Flashcard card) => 0,
    title: (Flashcard card) => card.front,
  );
  for (final Flashcard card in cards) {
    final Lesson? lesson = card.lessonId == null
        ? null
        : paths.lessonById(card.lessonId!);
    rows.add(<String, String?>{
      'schema_version': '$csvSchemaVersion',
      'text_escape': csvEscapeMarker,
      ..._subjectCells(subject),
      ..._cardPathCells(paths, lesson),
      'lesson': lesson?.title,
      'lesson_external_id': lesson == null
          ? null
          : (lesson.externalId ?? lesson.portableId),
      'front': card.front,
      'back': card.back,
      'hint': card.hint,
      'tags': _listCell(card.tags),
      'card_external_id': card.portableId,
      'source': cardSourceName(card.source),
    });
  }
  return encodeCsv(ImportKind.cards, rows);
}

Map<String, String?> _identityCells() => <String, String?>{
  'schema_version': '$csvSchemaVersion',
  'text_escape': csvEscapeMarker,
};

Map<String, String?> _subjectCells(Subject subject) => <String, String?>{
  'subject': subject.name,
  'subject_external_id': subject.portableId,
  'class_level': subject.classLevel,
  'stream': subject.stream,
  'language': subject.language,
};

Map<String, String?> _bookCells(Book book) => <String, String?>{
  'book_title': book.title,
  'book_external_id': book.portableId,
  'book_author': book.author,
  'book_edition': book.edition,
  'book_publisher': book.publisher,
  'book_year': _number(book.year),
  'book_total_pages': _number(book.totalPages),
};

Map<String, String?> _unitCells(StudyUnit unit) => <String, String?>{
  'unit': unit.title,
  'unit_external_id': unit.portableId,
  'unit_order': _number(unit.position),
  'unit_description': unit.description,
};

Map<String, String?> _chapterCells(Chapter chapter) => <String, String?>{
  'chapter': chapter.title,
  'chapter_external_id': chapter.portableId,
  'chapter_order': _number(chapter.position),
  'chapter_implicit': chapter.isImplicit ? 'true' : 'false',
  'chapter_page_start': _number(chapter.pageStart),
  'chapter_page_end': _number(chapter.pageEnd),
};

Map<String, String?> _lessonCells(Lesson lesson) => <String, String?>{
  'lesson': lesson.title,
  'lesson_external_id': lesson.externalId ?? lesson.portableId,
  'lesson_order': _number(lesson.position),
  'page_start': _number(lesson.pageStart),
  'page_end': _number(lesson.pageEnd),
  'content': lesson.content,
  'topic_keys': _listCell(lesson.topicKeys),
  'page_segments_json': _segmentsCell(lesson.pageSegments),
};

Map<String, String?> _cardPathCells(_Paths paths, Lesson? lesson) {
  if (lesson == null) return const <String, String?>{};
  final Chapter? chapter = paths.chapterById(lesson.chapterId);
  if (chapter == null) return const <String, String?>{};
  final StudyUnit? unit = paths.unitById(chapter.unitId);
  if (unit == null) return const <String, String?>{};
  final Book? book = paths.bookById(unit.bookId);
  return <String, String?>{
    'book_title': book?.title,
    'book_external_id': book?.portableId,
    'unit': unit.title,
    'unit_external_id': unit.portableId,
    'chapter': chapter.title,
    'chapter_external_id': chapter.portableId,
  };
}

String? _number(int? value) => value == null ? null : '$value';

/// An empty list is written as a blank cell, not `[]`, so a file that says
/// nothing about tags and a file that says "no tags" stay distinguishable to a
/// human reading it; both mean the same thing to the importer.
String? _listCell(List<String> values) =>
    values.isEmpty ? null : jsonEncode(values);

String? _segmentsCell(List<PageSegment> segments) {
  final List<PageSegment> usable = segments
      .where((PageSegment item) => item.text.trim().isNotEmpty)
      .toList();
  if (usable.isEmpty) return null;
  return jsonEncode(
    usable.map((PageSegment item) => item.toJson()).toList(growable: false),
  );
}

List<T> _ordered<T>(
  List<T> items, {
  required int Function(T) position,
  required String Function(T) title,
}) {
  final List<T> out = <T>[...items];
  out.sort((T a, T b) {
    final int byPosition = position(a).compareTo(position(b));
    if (byPosition != 0) return byPosition;
    return title(a).compareTo(title(b));
  });
  return out;
}

/// Id and path lookups for the export walk, built once per export.
class _Paths {
  _Paths(LibrarySnapshot snapshot)
    : _booksBySubject = snapshot.booksBySubject,
      _unitsByBook = snapshot.unitsByBook,
      _chaptersByUnit = snapshot.chaptersByUnit,
      _lessonsByChapter = snapshot.lessonsByChapter,
      _chaptersById = <String, Chapter>{
        for (final Chapter item in snapshot.chapters) item.id: item,
      },
      _unitsById = <String, StudyUnit>{
        for (final StudyUnit item in snapshot.units) item.id: item,
      },
      _booksById = <String, Book>{
        for (final Book item in snapshot.books) item.id: item,
      },
      _lessonsById = <String, Lesson>{
        for (final Lesson item in snapshot.lessons) item.id: item,
      };

  final Map<String, List<Book>> _booksBySubject;
  final Map<String, List<StudyUnit>> _unitsByBook;
  final Map<String, List<Chapter>> _chaptersByUnit;
  final Map<String, List<Lesson>> _lessonsByChapter;
  final Map<String, Chapter> _chaptersById;
  final Map<String, StudyUnit> _unitsById;
  final Map<String, Book> _booksById;
  final Map<String, Lesson> _lessonsById;

  List<Book> booksOf(String subjectId) => _ordered(
    List<Book>.from(_booksBySubject[subjectId] ?? const <Book>[]),
    position: (Book book) => 0,
    title: (Book book) => book.title,
  );

  List<StudyUnit> unitsOf(String bookId) => _ordered(
    List<StudyUnit>.from(_unitsByBook[bookId] ?? const <StudyUnit>[]),
    position: (StudyUnit unit) => unit.position,
    title: (StudyUnit unit) => unit.title,
  );

  List<Chapter> chaptersOf(String unitId) => _ordered(
    List<Chapter>.from(_chaptersByUnit[unitId] ?? const <Chapter>[]),
    position: (Chapter chapter) => chapter.position,
    title: (Chapter chapter) => chapter.title,
  );

  List<Lesson> lessonsOf(String chapterId) => _ordered(
    List<Lesson>.from(_lessonsByChapter[chapterId] ?? const <Lesson>[]),
    position: (Lesson lesson) => lesson.position,
    title: (Lesson lesson) => lesson.title,
  );

  Chapter? chapterById(String id) => _chaptersById[id];

  StudyUnit? unitById(String id) => _unitsById[id];

  Book? bookById(String id) => _booksById[id];

  Lesson? lessonById(String id) => _lessonsById[id];
}
