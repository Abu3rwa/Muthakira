/// Book and card CSV files resolved into an [ImportPlan].
///
/// The planner never writes: it reads the file, matches it against the library
/// that exists now, and says what would change. Applying a plan is a separate
/// repository call that re-checks ownership and revision first.
library;

import '../../../core/utils/digits.dart';
import 'import_model.dart';
import 'study_blocks.dart';
import 'study_csv.dart';
import 'study_entities.dart';

ImportPlan planBookImport({
  required CsvDocument document,
  required LibrarySnapshot snapshot,
  required ImportDefaults defaults,
  required DateTime now,
  required String Function() newId,
  required String fingerprint,
  int studyRevision = 0,
}) => _BookPlanner(
  document: document,
  snapshot: snapshot,
  defaults: defaults,
  now: now,
  newId: newId,
  fingerprint: fingerprint,
  studyRevision: studyRevision,
).run();

ImportPlan planCardImport({
  required CsvDocument document,
  required LibrarySnapshot snapshot,
  required ImportDefaults defaults,
  required DateTime now,
  required String Function() newId,
  required String fingerprint,
  int studyRevision = 0,
}) => _CardPlanner(
  document: document,
  snapshot: snapshot,
  defaults: defaults,
  now: now,
  newId: newId,
  fingerprint: fingerprint,
  studyRevision: studyRevision,
).run();

/// One entity the file touches, holding the field values its rows agree on.
///
/// `sets` records a value, `cleared` records a deliberate blank. A key in
/// neither was never mentioned, which is what keeps an export's empty columns
/// from wiping fields the student filled in by hand.
class _Node {
  _Node({
    required this.portableId,
    required this.existing,
    required this.lineStart,
    required this.natural,
  });

  final String portableId;
  final Object? existing;
  final int lineStart;

  /// The conservative identity this row claimed, so later rows in the same file
  /// can find the node this one created instead of inventing a twin.
  final String natural;
  String label = '';

  final Map<String, Object?> sets = <String, Object?>{};
  final Set<String> cleared = <String>{};
  final Map<String, int> originLine = <String, int>{};
  final Map<String, String> originField = <String, String>{};

  bool get isNew => existing == null;
}

/// Existing rows indexed two ways, because resolution is stable id first and
/// conservative natural identity second.
class _Index {
  final Map<String, Object> byId = <String, Object>{};
  final Map<String, Object> byNatural = <String, Object>{};
  final Set<String> ambiguous = <String>{};

  void add(String portableId, String natural, Object entity) {
    byId[portableId] = entity;
    if (byNatural.containsKey(natural)) {
      byNatural.remove(natural);
      ambiguous.add(natural);
    } else {
      byNatural[natural] = entity;
    }
  }

  Object? matchNatural(String natural) =>
      ambiguous.contains(natural) ? null : byNatural[natural];

  /// A second id that also names this row. Lessons carry the student's own
  /// `external_id` beside the id this app issued, and an export writes whichever
  /// one exists, so both have to resolve to the same row.
  void addAlias(String id, Object entity) => byId.putIfAbsent(id, () => entity);
}

/// Fallback identities. Missing values normalise to the empty string so a book
/// recorded without an author and the same book re-exported without one still
/// resolve to the same row.
String subjectNatural(
  String name,
  String classLevel,
  String? stream,
  String language,
) => identityOf(<String>[
  identityKey(name),
  classLevel,
  identityKey(stream),
  language,
]);

String bookNatural(
  String subjectPortable,
  String title,
  String? edition,
  String? author,
  String? publisher,
  int? year,
) => identityOf(<String>[
  subjectPortable,
  identityKey(title),
  identityKey(edition),
  identityKey(author),
  identityKey(publisher),
  year?.toString() ?? '',
]);

String unitNatural(String bookPortable, String title) =>
    identityOf(<String>[bookPortable, identityKey(title)]);

String chapterNatural(String unitPortable, bool isImplicit, String title) =>
    identityOf(<String>[
      unitPortable,
      isImplicit ? 'implicit' : 'explicit',
      identityKey(title),
    ]);

String lessonNatural(String chapterPortable, String title) =>
    identityOf(<String>[chapterPortable, identityKey(title)]);

String cardNatural(
  String subjectPortable,
  String? lessonPortable,
  String front,
  String back,
) => identityOf(<String>[
  subjectPortable,
  lessonPortable ?? '',
  identityKey(front),
  identityKey(back),
]);

/// Shared machinery: issue reporting, cross-row field agreement and two-step
/// identity resolution. Subclasses own the row walk and the final diff.
class _Planner {
  _Planner({
    required this.document,
    required this.snapshot,
    required this.defaults,
    required this.now,
    required this.newId,
    required this.fingerprint,
    required this.studyRevision,
  });

  final CsvDocument document;
  final LibrarySnapshot snapshot;
  final ImportDefaults defaults;
  final DateTime now;
  final String Function() newId;
  final String fingerprint;
  final int studyRevision;

  final List<CsvIssue> errors = <CsvIssue>[];
  final List<CsvIssue> warnings = <CsvIssue>[];
  final List<FieldClear> clears = <FieldClear>[];

  final Map<String, _Node> subjects = <String, _Node>{};
  final Map<String, _Node> books = <String, _Node>{};
  final Map<String, _Node> units = <String, _Node>{};
  final Map<String, _Node> chapters = <String, _Node>{};
  final Map<String, _Node> lessons = <String, _Node>{};
  final Map<String, _Node> cards = <String, _Node>{};

  final _Index subjectIndex = _Index();
  final _Index bookIndex = _Index();
  final _Index unitIndex = _Index();
  final _Index chapterIndex = _Index();
  final _Index lessonIndex = _Index();
  final _Index cardIndex = _Index();

  /// Append position per parent, so rows that say nothing about order still
  /// land in the order the student wrote them.
  final Map<String, int> nextPosition = <String, int>{};

  late final Map<String, String> subjectPortables = <String, String>{
    for (final Subject item in snapshot.subjects) item.id: item.portableId,
  };
  late final Map<String, String> bookPortables = <String, String>{
    for (final Book item in snapshot.books) item.id: item.portableId,
  };
  late final Map<String, String> unitPortables = <String, String>{
    for (final StudyUnit item in snapshot.units) item.id: item.portableId,
  };
  late final Map<String, String> chapterPortables = <String, String>{
    for (final Chapter item in snapshot.chapters) item.id: item.portableId,
  };
  late final Map<String, String> lessonPortables = <String, String>{
    for (final Lesson item in snapshot.lessons) item.id: item.portableId,
  };

  /// Indexes the library once. Positions continue after the current maximum so
  /// a re-import appends instead of restarting at zero.
  void indexLibrary() {
    // Platform rows are never import targets: a student's file must not rewrite
    // or delete content the school publishes.
    bool personal(String portableId) =>
        !portableId.startsWith(managedPortablePrefix);
    for (final Subject item in snapshot.subjects) {
      if (personal(item.portableId)) {
        subjectIndex.add(
          item.portableId,
          subjectNatural(
            item.name,
            item.classLevel,
            item.stream,
            item.language,
          ),
          item,
        );
      }
    }
    for (final Book item in snapshot.books) {
      if (personal(item.portableId)) {
        bookIndex.add(
          item.portableId,
          bookNatural(
            subjectPortables[item.subjectId] ?? item.subjectId,
            item.title,
            item.edition,
            item.author,
            item.publisher,
            item.year,
          ),
          item,
        );
      }
    }
    for (final StudyUnit item in snapshot.units) {
      final String parent = bookPortables[item.bookId] ?? item.bookId;
      if (personal(item.portableId)) {
        unitIndex.add(item.portableId, unitNatural(parent, item.title), item);
      }
      _bumpPosition('unit', parent, item.position);
    }
    for (final Chapter item in snapshot.chapters) {
      final String parent = unitPortables[item.unitId] ?? item.unitId;
      if (personal(item.portableId)) {
        chapterIndex.add(
          item.portableId,
          chapterNatural(parent, item.isImplicit, item.title),
          item,
        );
      }
      _bumpPosition('chapter', parent, item.position);
    }
    for (final Lesson item in snapshot.lessons) {
      final String parent = chapterPortables[item.chapterId] ?? item.chapterId;
      if (personal(item.portableId)) {
        lessonIndex.add(
          item.portableId,
          lessonNatural(parent, item.title),
          item,
        );
        final String? external = item.externalId;
        if (external != null && external != item.portableId) {
          lessonIndex.addAlias(external, item);
        }
      }
      _bumpPosition('lesson', parent, item.position);
    }
    for (final Flashcard item in snapshot.cards) {
      final String parent = subjectPortables[item.subjectId] ?? item.subjectId;
      if (!personal(item.portableId)) continue;
      cardIndex.add(
        item.portableId,
        cardNatural(
          parent,
          _portableOf(item.lessonId, lessonPortables),
          item.front,
          item.back,
        ),
        item,
      );
    }
  }

  static String _portableOf(String? localId, Map<String, String> portables) =>
      localId == null ? '' : portables[localId] ?? localId;

  void _bumpPosition(String kind, String parent, int position) {
    final String key = '$kind:$parent';
    final int next = position + 1;
    if ((nextPosition[key] ?? 0) < next) nextPosition[key] = next;
  }

  int _appendPosition(String kind, String parent) {
    final String key = '$kind:$parent';
    final int value = nextPosition[key] ?? 0;
    nextPosition[key] = value + 1;
    return value;
  }

  void _fail(
    CsvIssueCode code,
    String field,
    CsvRow row, {
    String value = '',
    String note = '',
  }) {
    errors.add(
      CsvIssue(
        code: code,
        field: field,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
        value: value,
        note: note,
      ),
    );
  }

  void _warn(
    CsvIssueCode code,
    String field,
    CsvRow row, {
    String value = '',
    String note = '',
  }) {
    warnings.add(
      CsvIssue(
        code: code,
        field: field,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
        value: value,
        note: note,
      ),
    );
  }

  /// Records one field for one node. Two rows disagreeing about the same book's
  /// author is a file bug, not something to resolve by picking a winner.
  void _assign(
    _Node node,
    String key,
    Object? value,
    CsvRow row,
    String column,
  ) {
    final int? previous = node.originLine[key];
    if (previous != null) {
      if (!_sameValue(node.sets[key], value)) {
        errors.add(
          CsvIssue(
            code: CsvIssueCode.conflictingMetadata,
            field: column,
            lineStart: previous,
            lineEnd: row.lineEnd,
            value: '${node.sets[key]}',
            note: '$value',
          ),
        );
      }
      return;
    }
    node.originLine[key] = row.lineStart;
    node.originField[key] = column;
    if (value == null) {
      node.cleared.add(key);
    } else {
      node.cleared.remove(key);
    }
    node.sets[key] = value;
  }

  /// The stored value when the file said nothing, `null` when the file cleared
  /// the field, and the given value otherwise.
  Object? _valueOf(_Node node, String key, Object? fallback) =>
      node.cleared.contains(key)
      ? null
      : (node.sets.containsKey(key) ? node.sets[key] : fallback);

  bool _mentions(_Node node, String key) =>
      node.sets.containsKey(key) && !node.cleared.contains(key);

  static bool _sameValue(Object? a, Object? b) {
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (int index = 0; index < a.length; index += 1) {
        if (!_sameValue(a[index], b[index])) return false;
      }
      return true;
    }
    if (a is ImportedPageSegment && b is ImportedPageSegment) {
      return a.page == b.page && a.text == b.text;
    }
    return a == b;
  }

  String? _text(CsvRow row, String column, {int? maxLength}) =>
      readText(document, row, column, issues: errors, maxLength: maxLength);

  String _requiredText(CsvRow row, String column, {int? maxLength}) =>
      readRequiredText(
        document,
        row,
        column,
        errors,
        maxLength: maxLength ?? csvMaxTitle,
      );

  String _label(String column) => document.headerLabel(column) ?? column;

  /// The three states a cell can be in. `_omit` means the column is not in the
  /// file, so the stored value survives; `null` means the student emptied the
  /// cell, which is an instruction to clear.
  Object? _optionalText(CsvRow row, String column, {int? maxLength}) =>
      row.isPresent(column)
      ? readText(document, row, column, issues: errors, maxLength: maxLength)
      : _omit;

  Object? _optionalInteger(
    CsvRow row,
    String column, {
    int minimum = 1,
    int maximum = csvMaxPage,
  }) => row.isPresent(column)
      ? readInteger(
          document,
          row,
          column,
          issues: errors,
          minimum: minimum,
          maximum: maximum,
        )
      : _omit;

  Object? _optionalBoolean(CsvRow row, String column) => row.isPresent(column)
      ? readBoolean(document, row, column, issues: errors)
      : _omit;

  Object? _optionalList(CsvRow row, String column) {
    if (!row.isPresent(column)) return _omit;
    final List<String> value = readList(document, row, column, issues: errors);
    return value.isEmpty ? null : value;
  }

  Object? _optionalSegments(CsvRow row, String column) {
    if (!row.isPresent(column)) return _omit;
    final List<ImportedPageSegment> value = readSegments(
      document,
      row,
      column,
      issues: errors,
    );
    return value.isEmpty ? null : value;
  }

  /// Stable id first, then conservative natural identity, then create.
  ///
  /// A natural match under a different stored id is honoured but disclosed:
  /// inventing a second row because the file renamed an id would duplicate a
  /// lesson the student already has progress on.
  _Match? _resolveMatch({
    required _Index index,
    required Map<String, _Node> nodes,
    required String? externalId,
    required String natural,
    required CsvRow row,
    required String idColumn,
    required String nameColumn,
    required String Function(Object) portableOf,
  }) {
    // A row may name a node an earlier row in this same file created. Order
    // matters here: an id the file repeats has to land on that node so the
    // duplicate can be reported instead of silently creating a second half of
    // the hierarchy.
    if (externalId != null) {
      final _Node? localId = nodes[externalId];
      if (localId != null) {
        return _Match(localId.portableId, localId.existing, false);
      }
      final Object? exact = index.byId[externalId];
      if (exact != null) return _Match(portableOf(exact), exact, false);
      final _Node? localNatural = _nodeByNatural(nodes, natural);
      if (localNatural != null) {
        _warn(
          CsvIssueCode.boundId,
          idColumn,
          row,
          value: externalId,
          note: localNatural.portableId,
        );
        return _Match(localNatural.portableId, localNatural.existing, false);
      }
      final Object? byNatural = index.matchNatural(natural);
      if (byNatural != null) {
        final String stored = portableOf(byNatural);
        _warn(
          CsvIssueCode.boundId,
          idColumn,
          row,
          value: externalId,
          note: stored,
        );
        return _Match(stored, byNatural, false);
      }
      return _Match(externalId, null, true);
    }
    final _Node? local = _nodeByNatural(nodes, natural);
    if (local != null) return _Match(local.portableId, local.existing, false);
    if (index.ambiguous.contains(natural)) {
      _fail(
        CsvIssueCode.identityAmbiguous,
        nameColumn,
        row,
        note: natural.replaceAll(keySeparator, ' | '),
      );
      return null;
    }
    final Object? byNatural = index.matchNatural(natural);
    if (byNatural != null) {
      return _Match(portableOf(byNatural), byNatural, false);
    }
    return _Match(newId(), null, true);
  }

  static _Node? _nodeByNatural(Map<String, _Node> nodes, String natural) {
    for (final _Node node in nodes.values) {
      if (node.natural == natural) return node;
    }
    return null;
  }

  _Node _nodeFor(
    Map<String, _Node> nodes,
    _Match match,
    CsvRow row,
    String natural,
  ) => nodes.putIfAbsent(
    match.portableId,
    () => _Node(
      portableId: match.portableId,
      existing: match.existing,
      lineStart: row.lineStart,
      natural: natural,
    ),
  );

  String? _stringOf(_Node node, String key, String? existing) =>
      _valueOf(node, key, existing) as String?;

  int? _intOf(_Node node, String key, int? existing) =>
      _valueOf(node, key, existing) as int?;

  bool _boolOf(_Node node, String key, bool existing) =>
      (_valueOf(node, key, existing) as bool?) ?? existing;

  List<String> _stringsOf(_Node node, String key, List<String> existing) =>
      node.cleared.contains(key)
      ? const <String>[]
      : (node.sets[key] as List<String>?) ?? existing;

  /// Records a field only when the file actually carried the column, so an
  /// absent column keeps the stored value instead of clearing it.
  void _assignIfMentioned(
    _Node node,
    String key,
    Object? value,
    CsvRow row,
    String column,
  ) {
    if (identical(value, _omit)) return;
    _assign(node, key, value, row, column);
  }

  String? _cleanExternalId(CsvRow row, String column) =>
      _text(row, column, maxLength: csvMaxExternalId);

  /// Whether the file mentioned the student's own id at all, which is not the
  /// same question as whether it carried a value for it.
  Object? _optionalExternalId(CsvRow row, String column) =>
      row.isPresent(column) ? _cleanExternalId(row, column) : _omit;

  void _recordClears(_Node node, String label, Map<String, Object?> before) {
    for (final String key in node.cleared) {
      final Object? previous = before[key];
      final bool hadValue = switch (previous) {
        null => false,
        final String value => value.isNotEmpty,
        final List<Object?> value => value.isNotEmpty,
        _ => true,
      };
      if (hadValue) {
        clears.add(
          FieldClear(
            entity: label,
            field: node.originField[key] ?? key,
            lineStart: node.originLine[key] ?? node.lineStart,
          ),
        );
      }
    }
  }
}

class _Match {
  const _Match(this.portableId, this.existing, this.isNew);

  final String portableId;
  final Object? existing;
  final bool isNew;
}

/// Marks a column the file never mentioned; `null` is reserved for a cell the
/// student deliberately left blank.
const Object _omit = Object();

class _BookPlanner extends _Planner {
  _BookPlanner({
    required super.document,
    required super.snapshot,
    required super.defaults,
    required super.now,
    required super.newId,
    required super.fingerprint,
    required super.studyRevision,
  });

  /// Kept so page rules can be checked once every row has contributed, since
  /// `book_total_pages` may arrive on a later row than the lesson that uses it.
  final List<_LessonRow> _lessonRows = <_LessonRow>[];
  final Map<String, int> _explicitRows = <String, int>{};
  final Map<String, int> _lessonRowsById = <String, int>{};
  final Set<String> _defaultedColumns = <String>{};

  ImportPlan run() {
    indexLibrary();
    for (final CsvRow row in document.rows) {
      _handle(row);
    }
    if (errors.isEmpty) {
      _checkLessons();
    }
    return _build();
  }

  String _parentKeyOf(_Node node) => node.sets['_parent'] as String? ?? '';

  static bool _segmentsEqual(List<PageSegment> a, List<PageSegment> b) {
    if (a.length != b.length) return false;
    for (int index = 0; index < a.length; index += 1) {
      if (a[index].page != b[index].page || a[index].text != b[index].text) {
        return false;
      }
    }
    return true;
  }

  static bool _lessonEquals(Lesson a, Lesson b) =>
      a.title == b.title &&
      a.position == b.position &&
      a.pageStart == b.pageStart &&
      a.pageEnd == b.pageEnd &&
      a.content == b.content &&
      a.externalId == b.externalId &&
      a.revision == b.revision &&
      a.chapterId == b.chapterId &&
      _stringsEqual(a.topicKeys, b.topicKeys) &&
      _segmentsEqual(a.pageSegments, b.pageSegments);

  ImportPlan _build() {
    final _Ids ids = _Ids();
    final List<PlannedNode<Subject>> finishedSubjects = _finishSubjects(ids);
    final List<PlannedNode<Book>> finishedBooks = _finishBooks(ids);
    final List<PlannedNode<StudyUnit>> finishedUnits = _finishUnits(ids);
    final List<PlannedNode<Chapter>> finishedChapters = _finishChapters(ids);
    final List<PlannedNode<Lesson>> finishedLessons = _finishLessons(ids);
    return ImportPlan(
      fingerprint: fingerprint,
      studyRevision: studyRevision,
      subjects: finishedSubjects,
      books: finishedBooks,
      units: finishedUnits,
      chapters: finishedChapters,
      lessons: finishedLessons,
      errors: errors,
      warnings: warnings,
      clears: clears,
      affectedSubjectIds: <String>[
        for (final PlannedNode<Subject> node in finishedSubjects) node.value.id,
      ],
    );
  }

  List<PageSegment> _segmentsOf(
    _Node node,
    String key,
    List<PageSegment> existing,
  ) {
    if (node.cleared.contains(key)) return const <PageSegment>[];
    final Object? value = node.sets[key];
    if (value is List<ImportedPageSegment>) {
      return value
          .map(
            (ImportedPageSegment item) =>
                PageSegment(page: item.page, text: item.text),
          )
          .toList(growable: false);
    }
    if (value is List<PageSegment>) return value;
    return existing;
  }

  /// Explicit order wins; a stored order is kept when the file says nothing;
  /// only a brand-new node appends.
  int _positionOf(
    _Node node,
    String kind,
    String parent,
    int? existingPosition,
  ) {
    if (_mentions(node, 'position')) return node.sets['position'] as int;
    if (existingPosition != null) return existingPosition;
    return _appendPosition(kind, parent);
  }

  List<PlannedNode<Subject>> _finishSubjects(_Ids ids) {
    final List<PlannedNode<Subject>> out = <PlannedNode<Subject>>[];
    for (final _Node node in subjects.values) {
      final Subject? existing = node.existing as Subject?;
      final Subject value = Subject(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        name: _stringOf(node, 'name', existing?.name) ?? '',
        classLevel:
            _stringOf(
              node,
              'class_level',
              existing?.classLevel ?? defaults.classLevel,
            ) ??
            '1',
        language: _stringOf(
          node,
          'language',
          existing?.language ?? defaults.language,
        )!,
        stream: _stringOf(node, 'stream', existing?.stream),
        iconKey: existing?.iconKey ?? 'book',
        color:
            existing?.color ?? subjectColor(node.sets['name'] as String? ?? ''),
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      ids.subjects[node.portableId] = value.id;
      final bool changed =
          existing == null ||
          value.name != existing.name ||
          value.classLevel != existing.classLevel ||
          value.language != existing.language ||
          value.stream != existing.stream;
      out.add(
        PlannedNode<Subject>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.name,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.name, <String, Object?>{
          'stream': existing.stream,
        });
      }
    }
    return out;
  }

  List<PlannedNode<Book>> _finishBooks(_Ids ids) {
    final List<PlannedNode<Book>> out = <PlannedNode<Book>>[];
    for (final _Node node in books.values) {
      final Book? existing = node.existing as Book?;
      final Book value = Book(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        subjectId: ids.parentOf(ids.subjects, node, existing?.subjectId),
        title: _stringOf(node, 'title', existing?.title) ?? '',
        author: _stringOf(node, 'author', existing?.author),
        edition: _stringOf(node, 'edition', existing?.edition),
        publisher: _stringOf(node, 'publisher', existing?.publisher),
        year: _intOf(node, 'year', existing?.year),
        totalPages: _intOf(node, 'totalPages', existing?.totalPages),
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      ids.books[node.portableId] = value.id;
      final bool changed =
          existing == null ||
          value.title != existing.title ||
          value.author != existing.author ||
          value.edition != existing.edition ||
          value.publisher != existing.publisher ||
          value.year != existing.year ||
          value.totalPages != existing.totalPages ||
          value.subjectId != existing.subjectId;
      out.add(
        PlannedNode<Book>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.title,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.title, <String, Object?>{
          'author': existing.author,
          'edition': existing.edition,
          'publisher': existing.publisher,
          'year': existing.year,
          'totalPages': existing.totalPages,
        });
      }
    }
    return out;
  }

  /// Local row ids, resolved parent-first so a plan can create a subject and
  /// its books in the same pass.
  List<PlannedNode<StudyUnit>> _finishUnits(_Ids ids) {
    final List<PlannedNode<StudyUnit>> out = <PlannedNode<StudyUnit>>[];
    for (final _Node node in units.values) {
      final StudyUnit? existing = node.existing as StudyUnit?;
      final StudyUnit value = StudyUnit(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        bookId: ids.parentOf(ids.books, node, existing?.bookId),
        title: _stringOf(node, 'title', existing?.title) ?? '',
        position: _positionOf(
          node,
          'unit',
          _parentKeyOf(node),
          existing?.position,
        ),
        description: _stringOf(node, 'description', existing?.description),
      );
      ids.units[node.portableId] = value.id;
      final bool changed =
          existing == null ||
          value.title != existing.title ||
          value.position != existing.position ||
          value.description != existing.description ||
          value.bookId != existing.bookId;
      out.add(
        PlannedNode<StudyUnit>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.title,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.title, <String, Object?>{
          'description': existing.description,
        });
      }
    }
    return out;
  }

  List<PlannedNode<Chapter>> _finishChapters(_Ids ids) {
    final List<PlannedNode<Chapter>> out = <PlannedNode<Chapter>>[];
    for (final _Node node in chapters.values) {
      final Chapter? existing = node.existing as Chapter?;
      final Chapter value = Chapter(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        unitId: ids.parentOf(ids.units, node, existing?.unitId),
        title: _stringOf(node, 'title', existing?.title) ?? '',
        position: _positionOf(
          node,
          'chapter',
          _parentKeyOf(node),
          existing?.position,
        ),
        isImplicit: _boolOf(node, 'implicit', existing?.isImplicit ?? true),
        pageStart: _intOf(node, 'pageStart', existing?.pageStart),
        pageEnd: _intOf(node, 'pageEnd', existing?.pageEnd),
      );
      ids.chapters[node.portableId] = value.id;
      final bool changed =
          existing == null ||
          value.title != existing.title ||
          value.position != existing.position ||
          value.isImplicit != existing.isImplicit ||
          value.pageStart != existing.pageStart ||
          value.pageEnd != existing.pageEnd ||
          value.unitId != existing.unitId;
      out.add(
        PlannedNode<Chapter>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.title.isEmpty ? '—' : value.title,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.title, <String, Object?>{
          'pageStart': existing.pageStart,
          'pageEnd': existing.pageEnd,
        });
      }
    }
    return out;
  }

  /// Content, pages and topics change what the AI can honestly cite, so they
  /// bump the revision; a renamed title or a reordered lesson does not.
  List<PlannedNode<Lesson>> _finishLessons(_Ids ids) {
    final List<PlannedNode<Lesson>> out = <PlannedNode<Lesson>>[];
    for (final _Node node in lessons.values) {
      final Lesson? existing = node.existing as Lesson?;
      // A column the file never mentions must keep what is stored. Falling back
      // to empty here would wipe a transcription — and with it the only proof
      // that a citation can claim an exact page.
      final List<PageSegment> segments = _segmentsOf(
        node,
        'segments',
        existing?.pageSegments ?? const <PageSegment>[],
      );
      final List<String> topics = _stringsOf(
        node,
        'topicKeys',
        existing?.topicKeys ?? const <String>[],
      );
      final String content =
          _stringOf(node, 'content', existing?.content ?? '') ?? '';
      Lesson value = Lesson(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        chapterId: ids.parentOf(ids.chapters, node, existing?.chapterId),
        title: _stringOf(node, 'title', existing?.title) ?? '',
        position: _positionOf(
          node,
          'lesson',
          _parentKeyOf(node),
          existing?.position,
        ),
        pageStart: _intOf(node, 'pageStart', existing?.pageStart),
        pageEnd: _intOf(node, 'pageEnd', existing?.pageEnd),
        content: content,
        topicKeys: topics,
        pageSegments: segments,
        externalId: _stringOf(node, 'externalId', existing?.externalId),
        revision: existing == null ? 1 : existing.revision,
        completedAt: existing?.completedAt,
      );
      ids.lessons[node.portableId] = value.id;
      if (existing != null) {
        final bool evidenceChanged =
            value.content != existing.content ||
            !_segmentsEqual(value.pageSegments, existing.pageSegments) ||
            value.pageStart != existing.pageStart ||
            value.pageEnd != existing.pageEnd;
        if (evidenceChanged) {
          value = value.copyWithRevision(existing.revision + 1);
        }
      }
      final bool changed = existing == null || !_lessonEquals(value, existing);
      out.add(
        PlannedNode<Lesson>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.title,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.title, <String, Object?>{
          'pageStart': existing.pageStart,
          'pageEnd': existing.pageEnd,
          'content': existing.content,
          'topicKeys': existing.topicKeys,
          'segments': existing.pageSegments,
          'externalId': existing.externalId,
        });
      }
    }
    return out;
  }

  void _handle(CsvRow row) {
    final CsvRowKind kind = rowKindOf(row.text('row_kind'));
    final int before = errors.length;
    final _Node? subject = _subject(row);
    if (subject == null || errors.length > before) return;
    _noteExplicitRow('subject', subject.portableId, row, CsvRowKind.subject);
    if (kind == CsvRowKind.subject) return;
    final _Node? book = _book(row, subject);
    if (book == null || errors.length > before) return;
    if (kind == CsvRowKind.book) return;
    final _Node? unit = _unit(row, book);
    if (unit == null || errors.length > before) return;
    if (kind == CsvRowKind.unit) return;
    final _Node? chapter = _chapter(row, unit);
    if (chapter == null || errors.length > before) return;
    if (kind == CsvRowKind.chapter) return;
    _lesson(row, subject, book, unit, chapter);
  }

  /// An explicit `row_kind=book` row that appears twice for the same book is a
  /// file bug; lesson rows legitimately repeat their whole path, and a unit row
  /// describing a book it lives in is not a second book row.
  void _noteExplicitRow(
    String kindName,
    String portableId,
    CsvRow row,
    CsvRowKind expected,
  ) {
    if (rowKindOf(row.text('row_kind')) != expected) return;
    final String key = '$kindName:$portableId';
    final int? first = _explicitRows[key];
    if (first != null) {
      errors.add(
        CsvIssue(
          code: CsvIssueCode.duplicateRow,
          field: _label('row_kind'),
          lineStart: first,
          lineEnd: row.lineEnd,
          value: kindName,
        ),
      );
    }
    _explicitRows[key] = row.lineStart;
  }

  _Node? _subject(CsvRow row) {
    final String name = _requiredText(
      row,
      'subject',
      maxLength: csvMaxSubjectName,
    );
    if (name.isEmpty) return null;

    final Object? classCell = _optionalText(row, 'class_level');
    String? classLevel;
    if (classCell is String) {
      classLevel = _cleanClassLevel(classCell, row);
      if (classLevel == null) return null;
    } else if (defaults.hasClassLevel) {
      classLevel = defaults.classLevel;
      _defaulted(row, 'class_level', classLevel!);
    } else {
      _fail(
        CsvIssueCode.missingValue,
        _label('class_level'),
        row,
        note: 'no profile default',
      );
      return null;
    }

    final Object? languageCell = _optionalText(row, 'language');
    String? language;
    if (languageCell is String) {
      language = _cleanLanguage(languageCell, row);
      if (language == null) return null;
    } else {
      language = defaults.language;
      _defaulted(row, 'language', defaults.language);
    }

    String? stream;
    final bool streamMentioned =
        row.isPresent('stream') || (defaults.stream ?? '').isNotEmpty;
    if (row.isPresent('stream')) {
      stream = _text(row, 'stream', maxLength: csvMaxTitle);
    } else if ((defaults.stream ?? '').isNotEmpty) {
      stream = defaults.stream;
      _defaulted(row, 'stream', stream!);
    }

    final String natural = subjectNatural(name, classLevel, stream, language);
    final _Match? match = _resolveMatch(
      index: subjectIndex,
      nodes: subjects,
      externalId: _cleanExternalId(row, 'subject_external_id'),
      natural: natural,
      row: row,
      idColumn: _label('subject_external_id'),
      nameColumn: _label('subject'),
      portableOf: (Object item) => (item as Subject).portableId,
    );
    if (match == null) return null;
    final _Node node = _nodeFor(subjects, match, row, natural);
    _assign(node, 'name', name, row, _label('subject'));
    // An absent column must not re-apply the profile default over a value the
    // student already has; only a new row takes the default.
    if (classCell is String || match.isNew) {
      _assign(node, 'class_level', classLevel, row, _label('class_level'));
    }
    if (languageCell is String || match.isNew) {
      _assign(node, 'language', language, row, _label('language'));
    }
    if (streamMentioned) {
      _assign(node, 'stream', stream, row, _label('stream'));
    }
    return node;
  }

  String? _cleanClassLevel(String raw, CsvRow row) {
    final String value = toWesternDigits(raw).trim();
    if (value == '1' || value == '2' || value == '3') return value;
    _fail(
      CsvIssueCode.unsupportedClassLevel,
      _label('class_level'),
      row,
      value: raw,
    );
    return null;
  }

  String? _cleanLanguage(String raw, CsvRow row) {
    final String value = raw.toLowerCase();
    if (value == 'ar' || value == 'en') return value;
    _fail(
      CsvIssueCode.unsupportedLanguage,
      _label('language'),
      row,
      value: raw,
    );
    return null;
  }

  /// One disclosure per defaulted column: the preview has to say that rows
  /// which omitted `class_level` were filled from the student's profile.
  void _defaulted(CsvRow row, String column, String value) {
    if (_defaultedColumns.add(column)) {
      _warn(
        CsvIssueCode.defaultApplied,
        _label(column),
        row,
        value: value,
        note: 'profile default',
      );
    }
  }

  /// Pulls a natural-identity part out of a three-state cell. An omitted
  /// column reads as "nothing recorded", which is the same part an export of a
  /// row without that field writes, so the two keep matching.
  String? _textPart(Object? value) =>
      identical(value, _omit) ? null : value as String?;

  int? _intPart(Object? value) =>
      identical(value, _omit) ? null : value as int?;

  _Node? _book(CsvRow row, _Node subject) {
    final String title = _requiredText(
      row,
      'book_title',
      maxLength: csvMaxTitle,
    );
    if (title.isEmpty) return null;
    final Object? edition = _optionalText(
      row,
      'book_edition',
      maxLength: csvMaxTitle,
    );
    final Object? author = _optionalText(
      row,
      'book_author',
      maxLength: csvMaxTitle,
    );
    final Object? publisher = _optionalText(
      row,
      'book_publisher',
      maxLength: csvMaxTitle,
    );
    final Object? year = _optionalInteger(
      row,
      'book_year',
      minimum: 1000,
      maximum: 9999,
    );
    final Object? totalPages = _optionalInteger(row, 'book_total_pages');

    final String natural = bookNatural(
      subject.portableId,
      title,
      _textPart(edition),
      _textPart(author),
      _textPart(publisher),
      _intPart(year),
    );
    final _Match? match = _resolveMatch(
      index: bookIndex,
      nodes: books,
      externalId: _cleanExternalId(row, 'book_external_id'),
      natural: natural,
      row: row,
      idColumn: _label('book_external_id'),
      nameColumn: _label('book_title'),
      portableOf: (Object item) => (item as Book).portableId,
    );
    if (match == null) return null;
    _noteExplicitRow('book', match.portableId, row, CsvRowKind.book);

    final _Node node = _nodeFor(books, match, row, natural);
    node.sets['_parent'] = subject.portableId;
    _assign(node, 'title', title, row, _label('book_title'));
    _assignIfMentioned(node, 'edition', edition, row, _label('book_edition'));
    _assignIfMentioned(node, 'author', author, row, _label('book_author'));
    _assignIfMentioned(
      node,
      'publisher',
      publisher,
      row,
      _label('book_publisher'),
    );
    _assignIfMentioned(node, 'year', year, row, _label('book_year'));
    _assignIfMentioned(
      node,
      'totalPages',
      totalPages,
      row,
      _label('book_total_pages'),
    );
    return node;
  }

  _Node? _unit(CsvRow row, _Node book) {
    final String title = _requiredText(row, 'unit', maxLength: csvMaxTitle);
    if (title.isEmpty) return null;
    final Object? description = _optionalText(
      row,
      'unit_description',
      maxLength: csvMaxDescription,
    );
    final Object? order = _optionalInteger(row, 'unit_order', minimum: 0);

    final String natural = unitNatural(book.portableId, title);
    final _Match? match = _resolveMatch(
      index: unitIndex,
      nodes: units,
      externalId: _cleanExternalId(row, 'unit_external_id'),
      natural: natural,
      row: row,
      idColumn: _label('unit_external_id'),
      nameColumn: _label('unit'),
      portableOf: (Object item) => (item as StudyUnit).portableId,
    );
    if (match == null) return null;
    _noteExplicitRow('unit', match.portableId, row, CsvRowKind.unit);

    final _Node node = _nodeFor(units, match, row, natural);
    node.sets['_parent'] = book.portableId;
    _assign(node, 'title', title, row, _label('unit'));
    _assignIfMentioned(
      node,
      'description',
      description,
      row,
      _label('unit_description'),
    );
    _assignIfMentioned(node, 'position', order, row, _label('unit_order'));
    return node;
  }

  _Node? _chapter(CsvRow row, _Node unit) {
    final String? title = _text(row, 'chapter', maxLength: csvMaxTitle);
    final Object? explicitImplicit = _optionalBoolean(row, 'chapter_implicit');
    final bool implicit = title == null || identical(explicitImplicit, true);
    final Object? order = _optionalInteger(row, 'chapter_order', minimum: 0);
    final Object? pageStart = _optionalInteger(row, 'chapter_page_start');
    final Object? pageEnd = _optionalInteger(row, 'chapter_page_end');

    final String natural = chapterNatural(
      unit.portableId,
      implicit,
      title ?? '',
    );
    final _Match? match = _resolveMatch(
      index: chapterIndex,
      nodes: chapters,
      externalId: _cleanExternalId(row, 'chapter_external_id'),
      natural: natural,
      row: row,
      idColumn: _label('chapter_external_id'),
      nameColumn: _label('chapter'),
      portableOf: (Object item) => (item as Chapter).portableId,
    );
    if (match == null) return null;
    _noteExplicitRow('chapter', match.portableId, row, CsvRowKind.chapter);

    final _Node node = _nodeFor(chapters, match, row, natural);
    node.sets['_parent'] = unit.portableId;
    _assign(node, 'title', title ?? '', row, _label('chapter'));
    _assign(node, 'implicit', implicit, row, _label('chapter'));
    _assignIfMentioned(node, 'position', order, row, _label('chapter_order'));
    _assignIfMentioned(
      node,
      'pageStart',
      pageStart,
      row,
      _label('chapter_page_start'),
    );
    _assignIfMentioned(
      node,
      'pageEnd',
      pageEnd,
      row,
      _label('chapter_page_end'),
    );
    return node;
  }

  void _lesson(
    CsvRow row,
    _Node subject,
    _Node book,
    _Node unit,
    _Node chapter,
  ) {
    final String title = _requiredText(row, 'lesson', maxLength: csvMaxTitle);
    if (title.isEmpty) return;
    final String? externalId = _cleanExternalId(row, 'lesson_external_id');
    final String natural = lessonNatural(chapter.portableId, title);
    final _Match? match = _resolveMatch(
      index: lessonIndex,
      nodes: lessons,
      externalId: externalId,
      natural: natural,
      row: row,
      idColumn: _label('lesson_external_id'),
      nameColumn: _label('lesson'),
      portableOf: (Object item) => (item as Lesson).portableId,
    );
    if (match == null) return;

    // Two lesson rows for the same lesson is a file bug even when their text
    // agrees: silently keeping one would hide the other.
    final int? first = _lessonRowsById[match.portableId];
    if (first != null) {
      errors.add(
        CsvIssue(
          code: externalId != null
              ? CsvIssueCode.duplicateExternalId
              : CsvIssueCode.duplicateRow,
          field: _label(externalId != null ? 'lesson_external_id' : 'lesson'),
          lineStart: first,
          lineEnd: row.lineEnd,
          value: title,
        ),
      );
      return;
    }
    _lessonRowsById[match.portableId] = row.lineStart;

    final _Node node = _nodeFor(lessons, match, row, natural);
    node.sets['_parent'] = chapter.portableId;
    _assign(node, 'title', title, row, _label('lesson'));
    _assignIfMentioned(
      node,
      'position',
      _optionalInteger(row, 'lesson_order', minimum: 0),
      row,
      _label('lesson_order'),
    );
    _assignIfMentioned(
      node,
      'pageStart',
      _optionalInteger(row, 'page_start'),
      row,
      _label('page_start'),
    );
    _assignIfMentioned(
      node,
      'pageEnd',
      _optionalInteger(row, 'page_end'),
      row,
      _label('page_end'),
    );
    _assignIfMentioned(
      node,
      'content',
      _optionalText(row, 'content', maxLength: csvMaxContent),
      row,
      _label('content'),
    );
    _assignIfMentioned(
      node,
      'topicKeys',
      _optionalList(row, 'topic_keys'),
      row,
      _label('topic_keys'),
    );
    _assignIfMentioned(
      node,
      'segments',
      _optionalSegments(row, 'page_segments_json'),
      row,
      _label('page_segments_json'),
    );
    // An export writes this app's own portable id when the student never gave
    // the lesson one. Reading that back as an external id would move the app's
    // identifier into a field meant for the student's, so it is not recorded.
    final Object? external = _optionalExternalId(row, 'lesson_external_id');
    _assignIfMentioned(
      node,
      'externalId',
      external == match.portableId ? _omit : external,
      row,
      _label('lesson_external_id'),
    );
    _lessonRows.add(
      _LessonRow(
        row: row,
        node: node,
        subject: subject,
        book: book,
        unit: unit,
        chapter: chapter,
      ),
    );
  }

  /// Page rules run after every row has contributed, because the book's page
  /// count may be written on a row that comes after the lesson that breaks it.
  void _checkLessons() {
    for (final _LessonRow entry in _lessonRows) {
      final CsvRow row = entry.row;
      final _Node node = entry.node;
      final Book? existingBook = entry.book.existing as Book?;
      final Chapter? existingChapter = entry.chapter.existing as Chapter?;
      final Lesson? existingLesson = node.existing as Lesson?;
      final int? totalPages = _intOf(
        entry.book,
        'totalPages',
        existingBook?.totalPages,
      );
      final int? chapterStart = _intOf(
        entry.chapter,
        'pageStart',
        existingChapter?.pageStart,
      );
      final int? chapterEnd = _intOf(
        entry.chapter,
        'pageEnd',
        existingChapter?.pageEnd,
      );
      final int? start = _intOf(node, 'pageStart', existingLesson?.pageStart);
      final int? end = _intOf(node, 'pageEnd', existingLesson?.pageEnd);

      if (end != null && start == null) {
        _fail(
          CsvIssueCode.pageOrder,
          _label('page_end'),
          row,
          value: '$end',
          note: 'page_start is missing',
        );
      }
      if (start != null && end != null && end < start) {
        _fail(
          CsvIssueCode.pageOrder,
          _label('page_end'),
          row,
          value: '$start..$end',
        );
      }
      if (totalPages != null) {
        if (start != null && start > totalPages) {
          _fail(
            CsvIssueCode.pageBeyondBook,
            _label('page_start'),
            row,
            value: '$start',
            note: '$totalPages',
          );
        }
        if (end != null && end > totalPages) {
          _fail(
            CsvIssueCode.pageBeyondBook,
            _label('page_end'),
            row,
            value: '$end',
            note: '$totalPages',
          );
        }
      }
      if (chapterStart != null && start != null && start < chapterStart) {
        _fail(
          CsvIssueCode.pageBeyondChapter,
          _label('page_start'),
          row,
          value: '$start',
          note: '$chapterStart..$chapterEnd',
        );
      }
      if (chapterEnd != null && end != null && end > chapterEnd) {
        _fail(
          CsvIssueCode.pageBeyondChapter,
          _label('page_end'),
          row,
          value: '$end',
          note: '$chapterStart..$chapterEnd',
        );
      }

      final Object? supplied = node.cleared.contains('segments')
          ? null
          : node.sets['segments'];
      if (supplied is! List<ImportedPageSegment> || supplied.isEmpty) continue;
      final Set<int> pages = <int>{};
      for (final ImportedPageSegment segment in supplied) {
        if (!pages.add(segment.page)) {
          _fail(
            CsvIssueCode.unknownSegmentPage,
            _label('page_segments_json'),
            row,
            value: '${segment.page}',
            note: 'duplicate',
          );
        }
        if (totalPages != null && segment.page > totalPages) {
          _fail(
            CsvIssueCode.pageBeyondBook,
            _label('page_segments_json'),
            row,
            value: '${segment.page}',
            note: '$totalPages',
          );
        }
        if (start != null &&
            end != null &&
            (segment.page < start || segment.page > end)) {
          _fail(
            CsvIssueCode.pageBeyondLesson,
            _label('page_segments_json'),
            row,
            value: '${segment.page}',
            note: '$start..$end',
          );
        }
      }
      final String joined = supplied
          .map((ImportedPageSegment segment) => segment.text)
          .join('\n\n');
      if (_mentions(node, 'content')) {
        final String content =
            _stringOf(node, 'content', existingLesson?.content) ?? '';
        if (content.isNotEmpty && squashText(content) != squashText(joined)) {
          _fail(
            CsvIssueCode.segmentTextConflict,
            _label('page_segments_json'),
            row,
            note: 'content and the page transcription disagree',
          );
        }
      } else {
        // The transcription is the text; keeping an older body alongside it
        // would let the AI cite one copy and the reader show another.
        node.sets['content'] = joined;
      }
    }
  }
}

class _LessonRow {
  const _LessonRow({
    required this.row,
    required this.node,
    required this.subject,
    required this.book,
    required this.unit,
    required this.chapter,
  });

  final CsvRow row;
  final _Node node;
  final _Node subject;
  final _Node book;
  final _Node unit;
  final _Node chapter;
}

/// Portable id to local row id, per level, filled as each level is finished.
class _Ids {
  final Map<String, String> subjects = <String, String>{};
  final Map<String, String> books = <String, String>{};
  final Map<String, String> units = <String, String>{};
  final Map<String, String> chapters = <String, String>{};
  final Map<String, String> lessons = <String, String>{};

  String parentOf(
    Map<String, String> byPortable,
    _Node node,
    String? existingId,
  ) {
    final Object? portable = node.sets['_parent'];
    if (portable is String) {
      final String? resolved = byPortable[portable];
      if (resolved != null) return resolved;
    }
    return existingId ?? '';
  }
}

/// Fixed palette so the same subject name gets the same colour on every device
/// and on every reimport — Dart's `hashCode` is not stable across platforms.
const List<int> subjectPalette = <int>[
  0xFF8E3B52,
  0xFF985A3B,
  0xFF356C54,
  0xFF2F5D78,
  0xFF5C4B8A,
  0xFF8A5A20,
  0xFF7A4E78,
  0xFF26616B,
];

int stableHash(String value) {
  int hash = 5381;
  for (final int rune in value.runes) {
    hash = ((hash * 33) ^ rune) & 0x3fffffff;
  }
  return hash;
}

int subjectColor(String name) =>
    subjectPalette[stableHash(identityKey(name)) % subjectPalette.length];

bool _stringsEqual(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (int index = 0; index < a.length; index += 1) {
    if (a[index] != b[index]) return false;
  }
  return true;
}

/// Card files never build a library: they attach cards to subjects and lessons
/// that already exist, and a link that cannot be resolved is reported instead
/// of dropped.
class _CardPlanner extends _Planner {
  _CardPlanner({
    required super.document,
    required super.snapshot,
    required super.defaults,
    required super.now,
    required super.newId,
    required super.fingerprint,
    required super.studyRevision,
  });

  final Map<String, int> _cardRows = <String, int>{};

  late final Map<String, Chapter> _chapterById = <String, Chapter>{
    for (final Chapter item in snapshot.chapters) item.id: item,
  };
  late final Map<String, StudyUnit> _unitById = <String, StudyUnit>{
    for (final StudyUnit item in snapshot.units) item.id: item,
  };
  late final Map<String, Book> _bookById = <String, Book>{
    for (final Book item in snapshot.books) item.id: item,
  };
  late final Map<String, Lesson> _lessonByIdMap = <String, Lesson>{
    for (final Lesson item in snapshot.lessons) item.id: item,
  };

  Lesson? _lessonById(String id) => _lessonByIdMap[id];

  ImportPlan run() {
    indexLibrary();
    for (final CsvRow row in document.rows) {
      _handle(row);
    }
    final List<PlannedNode<Flashcard>> finished = _finishCards();
    return ImportPlan(
      fingerprint: fingerprint,
      studyRevision: studyRevision,
      cards: finished,
      errors: errors,
      warnings: warnings,
      clears: clears,
      affectedSubjectIds: <String>{
        for (final PlannedNode<Flashcard> node in finished)
          node.value.subjectId,
      }.toList(growable: false),
    );
  }

  void _handle(CsvRow row) {
    final int before = errors.length;
    final Subject? subject = _cardSubject(row);
    if (subject == null || errors.length > before) return;
    final String front = _requiredText(row, 'front', maxLength: csvMaxContent);
    final String back = _requiredText(row, 'back', maxLength: csvMaxContent);
    if (front.isEmpty || back.isEmpty || errors.length > before) return;

    final String? lessonId = _lessonLink(row, subject);
    if (errors.length > before) return;
    final Lesson? lesson = lessonId == null ? null : _lessonById(lessonId);

    final String natural = cardNatural(
      subject.portableId,
      lesson?.portableId,
      front,
      back,
    );
    final _Match? match = _resolveMatch(
      index: cardIndex,
      nodes: cards,
      externalId: _cleanExternalId(row, 'card_external_id'),
      natural: natural,
      row: row,
      idColumn: _label('card_external_id'),
      nameColumn: _label('front'),
      portableOf: (Object item) => (item as Flashcard).portableId,
    );
    if (match == null) return;
    final int? first = _cardRows[match.portableId];
    if (first != null) {
      errors.add(
        CsvIssue(
          code: CsvIssueCode.duplicateRow,
          field: _label('front'),
          lineStart: first,
          lineEnd: row.lineEnd,
          value: front,
        ),
      );
      return;
    }
    _cardRows[match.portableId] = row.lineStart;

    final _Node node = _nodeFor(cards, match, row, natural);
    node.sets['_subjectId'] = subject.id;
    node.sets['_subjectPortable'] = subject.portableId;
    node.sets['lessonId'] = lesson?.id;
    node.sets['lessonPortable'] = lesson?.portableId;
    _assign(node, 'front', front, row, _label('front'));
    _assign(node, 'back', back, row, _label('back'));
    _assignIfMentioned(
      node,
      'hint',
      _optionalText(row, 'hint', maxLength: csvMaxContent),
      row,
      _label('hint'),
    );
    _assignIfMentioned(
      node,
      'tags',
      _optionalList(row, 'tags'),
      row,
      _label('tags'),
    );
    _assignIfMentioned(
      node,
      'source',
      _optionalText(row, 'source'),
      row,
      _label('source'),
    );
  }

  Subject? _cardSubject(CsvRow row) {
    final String? externalId = _cleanExternalId(row, 'subject_external_id');
    if (externalId != null) {
      final Object? found = subjectIndex.byId[externalId];
      if (found == null) {
        _fail(
          CsvIssueCode.unknownParent,
          _label('subject_external_id'),
          row,
          value: externalId,
        );
        return null;
      }
      return found as Subject;
    }
    final String name = _requiredText(
      row,
      'subject',
      maxLength: csvMaxSubjectName,
    );
    if (name.isEmpty) return null;
    final List<Subject> candidates = snapshot.subjects
        .where((Subject item) => identityKey(item.name) == identityKey(name))
        .toList(growable: false);
    if (candidates.isEmpty) {
      _fail(
        CsvIssueCode.unknownParent,
        _label('subject'),
        row,
        value: name,
        note: 'no such subject yet',
      );
      return null;
    }
    if (candidates.length > 1) {
      _fail(
        CsvIssueCode.identityAmbiguous,
        _label('subject'),
        row,
        value: name,
        note: '${candidates.length} subjects',
      );
      return null;
    }
    return candidates.first;
  }

  /// Path columns narrow the search; they are never used to invent a lesson.
  String? _lessonLink(CsvRow row, Subject subject) {
    final String? externalId = _cleanExternalId(row, 'lesson_external_id');
    final String? title = _text(row, 'lesson', maxLength: csvMaxTitle);
    if (externalId == null && title == null) return null;

    if (externalId != null) {
      final Object? found = lessonIndex.byId[externalId];
      if (found == null) {
        _fail(
          CsvIssueCode.unknownParent,
          _label('lesson_external_id'),
          row,
          value: externalId,
        );
        return null;
      }
      final Lesson lesson = found as Lesson;
      if (!_inSubject(lesson, subject)) {
        _fail(
          CsvIssueCode.unknownParent,
          _label('lesson_external_id'),
          row,
          value: externalId,
          note: 'belongs to another subject',
        );
        return null;
      }
      return lesson.id;
    }

    final String? bookTitle = _text(row, 'book_title', maxLength: csvMaxTitle);
    final String? unitTitle = _text(row, 'unit', maxLength: csvMaxTitle);
    final String? chapterTitle = _text(row, 'chapter', maxLength: csvMaxTitle);
    final List<Lesson> candidates = snapshot.lessons
        .where(
          (Lesson item) =>
              _inSubject(item, subject) &&
              identityKey(item.title) == identityKey(title) &&
              _pathMatches(
                item,
                bookTitle: bookTitle,
                unitTitle: unitTitle,
                chapterTitle: chapterTitle,
              ),
        )
        .toList(growable: false);
    if (candidates.isEmpty) {
      _fail(
        CsvIssueCode.unknownParent,
        _label('lesson'),
        row,
        value: title ?? '',
        note: 'no such lesson',
      );
      return null;
    }
    if (candidates.length > 1) {
      _fail(
        CsvIssueCode.identityAmbiguous,
        _label('lesson'),
        row,
        value: title ?? '',
        note: '${candidates.length} lessons share this title',
      );
      return null;
    }
    return candidates.first.id;
  }

  bool _inSubject(Lesson lesson, Subject subject) {
    final Chapter? chapter = _chapterById[lesson.chapterId];
    if (chapter == null) return false;
    final StudyUnit? unit = _unitById[chapter.unitId];
    if (unit == null) return false;
    final Book? book = _bookById[unit.bookId];
    if (book == null) return false;
    return book.subjectId == subject.id;
  }

  bool _pathMatches(
    Lesson lesson, {
    String? bookTitle,
    String? unitTitle,
    String? chapterTitle,
  }) {
    final Chapter? chapter = _chapterById[lesson.chapterId];
    if (chapter == null) return false;
    if (chapterTitle != null &&
        identityKey(chapter.title) != identityKey(chapterTitle)) {
      return false;
    }
    final StudyUnit? unit = _unitById[chapter.unitId];
    if (unit == null) return false;
    if (unitTitle != null &&
        identityKey(unit.title) != identityKey(unitTitle)) {
      return false;
    }
    final Book? book = _bookById[unit.bookId];
    if (book == null) return false;
    if (bookTitle != null &&
        identityKey(book.title) != identityKey(bookTitle)) {
      return false;
    }
    return true;
  }

  /// A card this device already labels keeps its label; only a card the file
  /// introduces takes the file's word for where it came from.
  CardSource _sourceOf(_Node node) => switch (_stringOf(node, 'source', null)) {
    'ai' => CardSource.ai,
    'manual' => CardSource.manual,
    _ => CardSource.csv,
  };

  List<PlannedNode<Flashcard>> _finishCards() {
    final List<PlannedNode<Flashcard>> out = <PlannedNode<Flashcard>>[];
    for (final _Node node in cards.values) {
      final Flashcard? existing = node.existing as Flashcard?;
      final Flashcard value = Flashcard(
        id: existing?.id ?? newId(),
        portableId: node.portableId,
        subjectId: node.sets['_subjectId'] as String,
        lessonId: _stringOf(node, 'lessonId', existing?.lessonId),
        front: _stringOf(node, 'front', existing?.front) ?? '',
        back: _stringOf(node, 'back', existing?.back) ?? '',
        hint: _stringOf(node, 'hint', existing?.hint),
        tags: _stringsOf(node, 'tags', existing?.tags ?? const <String>[]),
        source: existing?.source ?? _sourceOf(node),
        sourceBatchId: existing?.sourceBatchId,
        frontBlocks: existing?.frontBlocks ?? const <StudyBlock>[],
        hintBlocks: existing?.hintBlocks ?? const <StudyBlock>[],
        backBlocks: existing?.backBlocks ?? const <StudyBlock>[],
        sourceRefs: existing?.sourceRefs ?? const <SourceRef>[],
        studyFormat: existing?.studyFormat ?? 'recall',
        knowledgeKinds: existing?.knowledgeKinds ?? const <String>[],
        assessmentAction: existing?.assessmentAction,
        contentVersion: existing?.contentVersion ?? 0,
        contentRevision: existing?.contentRevision ?? 1,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      final bool changed =
          existing == null ||
          value.subjectId != existing.subjectId ||
          value.lessonId != existing.lessonId ||
          value.front != existing.front ||
          value.back != existing.back ||
          value.hint != existing.hint ||
          !_stringsEqual(value.tags, existing.tags);
      out.add(
        PlannedNode<Flashcard>(
          action: existing == null
              ? PlanAction.create
              : (changed ? PlanAction.update : PlanAction.unchanged),
          portableId: node.portableId,
          value: changed ? value : existing,
          previous: existing,
          label: value.front,
        ),
      );
      if (changed && existing != null) {
        _recordClears(node, value.front, <String, Object?>{
          'hint': existing.hint,
          'tags': existing.tags,
        });
      }
    }
    return out;
  }
}
