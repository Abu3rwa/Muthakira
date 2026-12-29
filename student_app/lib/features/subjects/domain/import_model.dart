/// The import model: what a resolved file looks like before anything is
/// written. Pure Dart — no database, no Flutter — so every merge rule can be
/// unit-tested on its own.
library;

import 'study_csv.dart';
import 'study_entities.dart';

enum PlanAction { create, update, unchanged }

/// Rows describe one of five things; only `lesson` rows carry study content.
enum CsvRowKind { subject, book, unit, chapter, lesson }

CsvRowKind rowKindOf(String? raw) => switch (raw) {
  'subject' => CsvRowKind.subject,
  'book' => CsvRowKind.book,
  'unit' => CsvRowKind.unit,
  'chapter' => CsvRowKind.chapter,
  _ => CsvRowKind.lesson,
};

/// Values a file does not carry. Anything applied here is disclosed in the
/// preview, because a silent default is how a book lands in the wrong grade.
class ImportDefaults {
  const ImportDefaults({required this.language, this.classLevel, this.stream});

  final String language;
  final String? classLevel;
  final String? stream;

  bool get hasClassLevel => classLevel != null && classLevel!.isNotEmpty;
}

class PlannedNode<T> {
  const PlannedNode({
    required this.action,
    required this.portableId,
    required this.value,
    this.previous,
    this.label = '',
  });

  final PlanAction action;

  /// The stable identifier an export writes for this node, so the next import
  /// binds to the row instead of guessing from a title.
  final String portableId;
  final T value;

  /// The row as it existed before, for diffs and honest "nothing changed" copy.
  final T? previous;

  /// Human-readable path shown in the preview.
  final String label;

  bool get isNew => action == PlanAction.create;
}

/// One field an import deliberately clears, so the UI can ask for
/// acknowledgement instead of quietly erasing a textbook author.
class FieldClear {
  const FieldClear({
    required this.entity,
    required this.field,
    required this.lineStart,
  });

  final String entity;
  final String field;
  final int lineStart;
}

/// The library a file is resolved against, already scoped to one owner.
class LibrarySnapshot {
  const LibrarySnapshot({
    this.subjects = const <Subject>[],
    this.books = const <Book>[],
    this.units = const <StudyUnit>[],
    this.chapters = const <Chapter>[],
    this.lessons = const <Lesson>[],
    this.cards = const <Flashcard>[],
  });

  final List<Subject> subjects;
  final List<Book> books;
  final List<StudyUnit> units;
  final List<Chapter> chapters;
  final List<Lesson> lessons;
  final List<Flashcard> cards;

  static const LibrarySnapshot empty = LibrarySnapshot();

  Map<String, List<Book>> get booksBySubject =>
      _groupBy(books, (Book book) => book.subjectId);

  Map<String, List<StudyUnit>> get unitsByBook =>
      _groupBy(units, (StudyUnit unit) => unit.bookId);

  Map<String, List<Chapter>> get chaptersByUnit =>
      _groupBy(chapters, (Chapter chapter) => chapter.unitId);

  Map<String, List<Lesson>> get lessonsByChapter =>
      _groupBy(lessons, (Lesson lesson) => lesson.chapterId);

  static Map<String, List<T>> _groupBy<T>(
    List<T> items,
    String Function(T) key,
  ) {
    final Map<String, List<T>> out = <String, List<T>>{};
    for (final T item in items) {
      out.putIfAbsent(key(item), () => <T>[]).add(item);
    }
    return out;
  }
}

class ImportPlan {
  const ImportPlan({
    required this.fingerprint,
    required this.studyRevision,
    this.subjects = const <PlannedNode<Subject>>[],
    this.books = const <PlannedNode<Book>>[],
    this.units = const <PlannedNode<StudyUnit>>[],
    this.chapters = const <PlannedNode<Chapter>>[],
    this.lessons = const <PlannedNode<Lesson>>[],
    this.cards = const <PlannedNode<Flashcard>>[],
    this.errors = const <CsvIssue>[],
    this.warnings = const <CsvIssue>[],
    this.clears = const <FieldClear>[],
    this.affectedSubjectIds = const <String>[],
  });

  final String fingerprint;

  /// Study-database revision the plan was built against. Apply re-checks it, so
  /// a plan can never be applied over a library that moved in the meantime.
  final int studyRevision;
  final List<PlannedNode<Subject>> subjects;
  final List<PlannedNode<Book>> books;
  final List<PlannedNode<StudyUnit>> units;
  final List<PlannedNode<Chapter>> chapters;
  final List<PlannedNode<Lesson>> lessons;
  final List<PlannedNode<Flashcard>> cards;
  final List<CsvIssue> errors;
  final List<CsvIssue> warnings;
  final List<FieldClear> clears;

  /// Local subject row ids the apply touches, so callers know which cached
  /// trees, stats and due-card counts have to be recomputed afterwards.
  final List<String> affectedSubjectIds;

  bool get canApply => errors.isEmpty;
  bool get hasClears => clears.isNotEmpty;

  int get insertCount => _nodes
      .where((PlannedNode<Object> node) => node.action == PlanAction.create)
      .length;

  int get updateCount => _nodes
      .where((PlannedNode<Object> node) => node.action == PlanAction.update)
      .length;

  int get unchangedCount => _nodes
      .where((PlannedNode<Object> node) => node.action == PlanAction.unchanged)
      .length;

  List<PlannedNode<Object>> get _nodes => <PlannedNode<Object>>[
    ...subjects.cast<PlannedNode<Object>>(),
    ...books.cast<PlannedNode<Object>>(),
    ...units.cast<PlannedNode<Object>>(),
    ...chapters.cast<PlannedNode<Object>>(),
    ...lessons.cast<PlannedNode<Object>>(),
    ...cards.cast<PlannedNode<Object>>(),
  ];
}

/// Conservative identity text: trimmed, whitespace-collapsed, Latin
/// case-folded. Diacritics and Arabic letters are deliberately untouched,
/// because folding them can merge two titles a teacher considers different.
String identityKey(String? value) {
  if (value == null) return '';
  return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}

String squashText(String value) => identityKey(value);

/// A control character that cannot appear in study text, so composite identity
/// keys cannot collide by stitching their parts together.
const String keySeparator = '\u001f';

String identityOf(List<String> parts) => parts.join(keySeparator);

/// djb2-style fingerprint of the file text. It only has to be stable on the
/// device that computed it: its job is to notice that the student picked a
/// different file, or edited it, after the preview was built.
String csvFingerprint(String text) {
  int hash = 5381;
  for (final int rune in text.runes) {
    hash = ((hash * 33) ^ rune) & 0x3fffffff;
  }
  return '${text.runes.length}-${hash.toRadixString(16)}';
}
