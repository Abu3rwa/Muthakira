/// The sqlite-backed study library.
///
/// Everything here is owner-scoped: the owner is read from [StudyAccess] when a
/// call starts and is never taken from the caller, so a stale screen cannot
/// write into the next account's library. Multi-row work runs in one
/// transaction, and the database constraints remain the correctness boundary.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/errors/failure.dart';
import '../../../core/utils/ids.dart';
import '../domain/import_model.dart';
import '../domain/import_plan.dart' as planner;
import '../domain/srs.dart';
import '../domain/study_ai.dart';
import '../domain/study_ai_store.dart';
import '../domain/study_blocks.dart';
import '../domain/study_csv.dart';
import '../domain/study_entities.dart';
import '../domain/study_export.dart';
import '../domain/study_figure.dart';
import '../domain/study_library_sync.dart';
import '../domain/study_repository.dart';
import '../domain/study_session.dart';
import 'study_database.dart';

/// Sessions are capped here rather than in the UI so every caller gets the same
/// bounded queue.
const int maxStudySessionCards = 100;

const int _defaultSubjectColor = 0xFF8E3B52;

DateTime _utcNow() => DateTime.now().toUtc();

T? _firstWhereOrNull<T>(Iterable<T> items, bool Function(T item) test) {
  for (final T item in items) {
    if (test(item)) return item;
  }
  return null;
}

class _SyncCounts {
  const _SyncCounts({
    required this.lessons,
    required this.changed,
    this.cards = 0,
    this.exercises = 0,
  });

  final int lessons;
  final int cards;
  final int exercises;
  final bool changed;
}

class LocalStudyRepository
    implements StudyLibraryRepository, StudyCardRepository, StudyAiStore {
  LocalStudyRepository({
    required this.database,
    required this.access,
    required String environmentId,
    this.remote,
    DateTime Function()? clock,
    String Function()? idFactory,
  }) : _environmentId = environmentId,
       _clock = clock ?? _utcNow,
       _newId = idFactory ?? newOpaqueId;

  final StudyDatabase database;
  final StudyAccess access;

  /// Published school library. Null in environments without a server, where
  /// every subject in the database is a leftover student-owned row.
  final StudyLibrarySource? remote;

  final String _environmentId;
  final DateTime Function() _clock;
  final String Function() _newId;

  StudyOwner _owner() {
    final StudyOwner? owner = access.owner;
    if (owner == null || !owner.isValid) {
      throw const StudyAccessException('No student is signed in');
    }
    if (owner.environmentId != _environmentId) {
      throw StudyAccessException(
        'The signed-in student belongs to ${owner.environmentId}, not $_environmentId',
      );
    }
    return owner;
  }

  DateTime _now() => _clock().toUtc();

  int _ms(DateTime value) => value.toUtc().millisecondsSinceEpoch;

  DateTime _instant(int value) =>
      DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);

  // ---------------------------------------------------------------- entities

  Subject _subject(StudySubjectRow row) => Subject(
    id: row.id,
    portableId: row.portableId,
    name: row.name,
    classLevel: row.classLevel,
    language: row.language,
    stream: row.stream,
    subjectFamily: row.subjectFamily,
    iconKey: row.iconKey,
    color: row.color,
    createdAt: _instant(row.createdAt),
    updatedAt: _instant(row.updatedAt),
  );

  Book _book(StudyBookRow row) => Book(
    id: row.id,
    portableId: row.portableId,
    subjectId: row.subjectId,
    title: row.title,
    author: row.author,
    edition: row.edition,
    publisher: row.publisher,
    year: row.year,
    totalPages: row.totalPages,
    createdAt: _instant(row.createdAt),
    updatedAt: _instant(row.updatedAt),
  );

  StudyUnit _unit(StudyUnitRow row) => StudyUnit(
    id: row.id,
    portableId: row.portableId,
    bookId: row.bookId,
    title: row.title,
    position: row.position,
    description: row.description,
  );

  Chapter _chapter(StudyChapterRow row) => Chapter(
    id: row.id,
    portableId: row.portableId,
    unitId: row.unitId,
    title: row.title,
    position: row.position,
    isImplicit: row.isImplicit,
    pageStart: row.pageStart,
    pageEnd: row.pageEnd,
  );

  Lesson _lesson(StudyLessonRow row) => Lesson(
    id: row.id,
    portableId: row.portableId,
    chapterId: row.chapterId,
    title: row.title,
    position: row.position,
    pageStart: row.pageStart,
    pageEnd: row.pageEnd,
    content: row.content,
    topicKeys: _stringList(
      row.topicKeysJson,
      'lesson',
      row.id,
      'topic_keys_json',
    ),
    pageSegments: _segmentList(row.pageSegmentsJson, row.id),
    externalId: row.externalId,
    revision: row.revision,
    parts: _parts(row.partsJson, row.id),
    contentVersion: row.contentVersion,
    completedAt: row.completedAt == null ? null : _instant(row.completedAt!),
  );

  LessonExercise _exercise(StudyExerciseRow row) => LessonExercise(
    id: row.id,
    portableId: row.portableId,
    lessonId: row.lessonId,
    partId: row.partId,
    position: row.position,
    type: row.type,
    text: row.promptText,
    stimulusText: row.stimulusText,
    options: _stringList(row.optionsJson, 'exercise', row.id, 'options_json'),
    marks: row.marks,
    markingMethod: row.markingMethod,
    contentRevision: row.contentRevision,
    updatedAt: _instant(row.updatedAt),
  );

  Flashcard _card(StudyCardRow row) => Flashcard(
    id: row.id,
    portableId: row.portableId,
    subjectId: row.subjectId,
    lessonId: row.lessonId,
    front: row.front,
    back: row.back,
    hint: row.hint,
    tags: _stringList(row.tagsJson, 'card', row.id, 'tags_json'),
    source: cardSourceFromName(row.source),
    sourceBatchId: row.sourceBatchId,
    frontBlocks: _blocks(row.frontBlocksJson, row.id, 'front_blocks_json'),
    hintBlocks: _blocks(row.hintBlocksJson, row.id, 'hint_blocks_json'),
    backBlocks: _blocks(row.backBlocksJson, row.id, 'back_blocks_json'),
    sourceRefs: _refs(row.sourceRefsJson, row.id),
    studyFormat: row.studyFormat,
    knowledgeKinds: _stringList(
      row.knowledgeKindsJson,
      'card',
      row.id,
      'knowledge_kinds_json',
    ),
    assessmentAction: row.assessmentAction,
    contentVersion: row.contentVersion,
    contentRevision: row.contentRevision,
    createdAt: _instant(row.createdAt),
    updatedAt: _instant(row.updatedAt),
  );

  SrsState _srs(SrsStateRow row) {
    final int? reviewed = row.lastReviewedAt;
    return SrsState(
      ease: row.ease,
      intervalDays: row.intervalDays,
      reps: row.reps,
      lapses: row.lapses,
      phase: srsPhaseFromName(row.phase),
      dueAt: _instant(row.dueAt),
      lastReviewedAt: reviewed == null ? null : _instant(reviewed),
      revision: row.revision,
    );
  }

  StudySession _session(StudySessionRow row) => StudySession(
    id: row.id,
    subjectId: row.subjectId,
    lessonId: row.lessonId,
    practiceOnly: row.practiceOnly,
    queueCardIds: _stringList(row.queueJson, 'session', row.id, 'queue_json'),
    cursor: row.cursor,
    reviewedCount: row.reviewedCount,
    againCount: row.againCount,
    createdAt: _instant(row.createdAt),
    updatedAt: _instant(row.updatedAt),
    finishedAt: row.phase == 'finished' ? _instant(row.updatedAt) : null,
  );

  TutorMessage _tutorMessage(TutorMessageRow row) => TutorMessage(
    id: row.id,
    subjectId: row.subjectId,
    role: row.role,
    text: row.body,
    citations: _citations(row.citationsJson, row.id),
    delivery: _deliveryFromName(row.delivery),
    createdAt: _instant(row.createdAt),
    operationKey: row.operationKey,
    pinnedLessonId: row.pinnedLessonId,
  );

  PendingAiOperation _pendingOperation(PendingAiOperationRow row) =>
      PendingAiOperation(
        operationKey: row.operationKey,
        feature:
            aiFeatureFromPendingName(row.feature) ??
            (throw StudyCorruptRowException(
              'ai operation',
              row.operationKey,
              'unknown feature ${row.feature}',
            )),
        request: _requestMap(row.requestJson, row.operationKey),
        status: PendingAiStatus.parse(row.status),
        createdAt: _instant(row.createdAt),
        updatedAt: _instant(row.updatedAt),
        quoteReference: row.quoteReference,
        serverOperationId: row.serverOperationId,
        serverResultId: row.serverResultId,
      );

  // ------------------------------------------------------------------ codecs

  List<String> _stringList(String raw, String entity, String id, String field) {
    if (raw.isEmpty) return const <String>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List && decoded.every((Object? item) => item is String)) {
        return decoded.cast<String>().toList(growable: false);
      }
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException(entity, id, 'invalid $field');
  }

  List<PageSegment> _segmentList(String raw, String id) {
    if (raw.isEmpty) return const <PageSegment>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        final List<PageSegment> out = <PageSegment>[];
        for (final Object? item in decoded) {
          final PageSegment? segment = PageSegment.fromJson(item);
          if (segment == null) {
            throw StudyCorruptRowException(
              'lesson',
              id,
              'invalid page segment',
            );
          }
          out.add(segment);
        }
        return List<PageSegment>.unmodifiable(out);
      }
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException('lesson', id, 'invalid page_segments_json');
  }

  String _listJson(List<String> values) => jsonEncode(values);

  String _segmentsJson(List<PageSegment> segments) => jsonEncode(
    segments.map((PageSegment item) => item.toJson()).toList(growable: false),
  );

  List<StudyBlock> _blocks(String raw, String cardId, String field) {
    if (raw.isEmpty) return const <StudyBlock>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return StudyBlock.listFromJson(decoded);
      }
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException('card', cardId, 'invalid $field');
  }

  String _blocksJson(List<StudyBlock> blocks) => jsonEncode(
    blocks.map((StudyBlock item) => item.toJson()).toList(growable: false),
  );

  List<LessonPart> _parts(String raw, String lessonId) {
    if (raw.isEmpty) return const <LessonPart>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) return LessonPart.listFromJson(decoded);
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException('lesson', lessonId, 'invalid parts_json');
  }

  String _partsJson(List<LessonPart> parts) => jsonEncode(
    parts.map((LessonPart item) => item.toJson()).toList(growable: false),
  );

  List<SourceRef> _refs(String raw, String cardId) {
    if (raw.isEmpty) return const <SourceRef>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) return SourceRef.listFromJson(decoded);
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException('card', cardId, 'invalid source_refs_json');
  }

  String _refsJson(List<SourceRef> refs) => jsonEncode(
    refs.map((SourceRef item) => item.toJson()).toList(growable: false),
  );

  List<TutorCitation> _citations(String raw, String id) {
    if (raw.isEmpty) return const <TutorCitation>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        final List<TutorCitation> out = <TutorCitation>[];
        for (final Object? item in decoded) {
          final TutorCitation? citation = TutorCitation.fromJson(item);
          if (citation == null) {
            throw StudyCorruptRowException(
              'tutor message',
              id,
              'invalid citation',
            );
          }
          out.add(citation);
        }
        return List<TutorCitation>.unmodifiable(out);
      }
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException(
      'tutor message',
      id,
      'invalid citations_json',
    );
  }

  String _citationsJson(List<TutorCitation> citations) => jsonEncode(
    citations
        .map((TutorCitation item) => item.toJson())
        .toList(growable: false),
  );

  TutorDelivery _deliveryFromName(String value) => switch (value) {
    'sent' => TutorDelivery.sent,
    'failed' => TutorDelivery.failed,
    'abandoned' => TutorDelivery.abandoned,
    _ => TutorDelivery.pending,
  };

  Map<String, Object?> _requestMap(String raw, String operationKey) {
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) return decoded.cast<String, Object?>();
    } on FormatException {
      // Reported below as a corrupt row.
    }
    throw StudyCorruptRowException(
      'ai operation',
      operationKey,
      'invalid request_json',
    );
  }

  // ------------------------------------------------------------------- reads

  Future<List<StudySubjectRow>> _subjectRows(StudyOwner owner) {
    final SimpleSelectStatement<$StudySubjectsTable, StudySubjectRow> query =
        database.select(database.studySubjects);
    query.where(
      (StudySubjects row) =>
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId),
    );
    query.orderBy(<OrderingTerm Function($StudySubjectsTable)>[
      (row) => OrderingTerm.asc(row.createdAt),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudySubjectRow?> _subjectRow(StudyOwner owner, String id) =>
      (database.select(database.studySubjects)..where(
            (StudySubjects row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<StudyBookRow>> _bookRows(StudyOwner owner, {String? subjectId}) {
    final SimpleSelectStatement<$StudyBooksTable, StudyBookRow> query = database
        .select(database.studyBooks);
    query.where((StudyBooks row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (subjectId != null) {
        predicate = predicate & row.subjectId.equals(subjectId);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyBooksTable)>[
      (row) => OrderingTerm.asc(row.createdAt),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudyBookRow?> _bookRow(StudyOwner owner, String id) =>
      (database.select(database.studyBooks)..where(
            (StudyBooks row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<StudyUnitRow>> _unitRows(
    StudyOwner owner, {
    List<String>? bookIds,
  }) {
    final SimpleSelectStatement<$StudyUnitsTable, StudyUnitRow> query = database
        .select(database.studyUnits);
    query.where((StudyUnits row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (bookIds != null) {
        predicate = predicate & row.bookId.isIn(bookIds);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyUnitsTable)>[
      (row) => OrderingTerm.asc(row.position),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudyUnitRow?> _unitRow(StudyOwner owner, String id) =>
      (database.select(database.studyUnits)..where(
            (StudyUnits row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<StudyChapterRow>> _chapterRows(
    StudyOwner owner, {
    List<String>? unitIds,
  }) {
    final SimpleSelectStatement<$StudyChaptersTable, StudyChapterRow> query =
        database.select(database.studyChapters);
    query.where((StudyChapters row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (unitIds != null) {
        predicate = predicate & row.unitId.isIn(unitIds);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyChaptersTable)>[
      (row) => OrderingTerm.asc(row.position),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudyChapterRow?> _chapterRow(StudyOwner owner, String id) =>
      (database.select(database.studyChapters)..where(
            (StudyChapters row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<StudyLessonRow>> _lessonRows(
    StudyOwner owner, {
    List<String>? chapterIds,
    List<String>? ids,
  }) {
    final SimpleSelectStatement<$StudyLessonsTable, StudyLessonRow> query =
        database.select(database.studyLessons);
    query.where((StudyLessons row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (chapterIds != null) {
        predicate = predicate & row.chapterId.isIn(chapterIds);
      }
      if (ids != null) {
        predicate = predicate & row.id.isIn(ids);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyLessonsTable)>[
      (row) => OrderingTerm.asc(row.position),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudyLessonRow?> _lessonRow(StudyOwner owner, String id) =>
      (database.select(database.studyLessons)..where(
            (StudyLessons row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<StudyExerciseRow>> _exerciseRows(
    StudyOwner owner, {
    List<String>? lessonIds,
  }) {
    final SimpleSelectStatement<$StudyExercisesTable, StudyExerciseRow> query =
        database.select(database.studyExercises);
    query.where((StudyExercises row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (lessonIds != null) {
        predicate = predicate & row.lessonId.isIn(lessonIds);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyExercisesTable)>[
      (row) => OrderingTerm.asc(row.position),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<List<StudyCardRow>> _cardRows(
    StudyOwner owner, {
    String? subjectId,
    String? lessonId,
    List<String>? ids,
  }) {
    final SimpleSelectStatement<$StudyCardsTable, StudyCardRow> query = database
        .select(database.studyCards);
    query.where((StudyCards row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (subjectId != null) {
        predicate = predicate & row.subjectId.equals(subjectId);
      }
      if (lessonId != null) {
        predicate = predicate & row.lessonId.equals(lessonId);
      }
      if (ids != null) {
        predicate = predicate & row.id.isIn(ids);
      }
      return predicate;
    });
    query.orderBy(<OrderingTerm Function($StudyCardsTable)>[
      (row) => OrderingTerm.asc(row.createdAt),
      (row) => OrderingTerm.asc(row.id),
    ]);
    return query.get();
  }

  Future<StudyCardRow?> _cardRow(StudyOwner owner, String id) =>
      (database.select(database.studyCards)..where(
            (StudyCards row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<List<SrsStateRow>> _srsRows(
    StudyOwner owner, {
    List<String>? cardIds,
  }) {
    final SimpleSelectStatement<$SrsStatesTable, SrsStateRow> query = database
        .select(database.srsStates);
    query.where((SrsStates row) {
      Expression<bool> predicate =
          row.environmentId.equals(owner.environmentId) &
          row.userId.equals(owner.userId);
      if (cardIds != null) {
        predicate = predicate & row.cardId.isIn(cardIds);
      }
      return predicate;
    });
    return query.get();
  }

  Future<SrsStateRow?> _srsRow(StudyOwner owner, String cardId) =>
      (database.select(database.srsStates)..where(
            (SrsStates row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.cardId.equals(cardId),
          ))
          .getSingleOrNull();

  Future<StudySessionRow?> _sessionRow(StudyOwner owner, String id) =>
      (database.select(database.studySessions)..where(
            (StudySessions row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(id),
          ))
          .getSingleOrNull();

  Future<RatingEventRow?> _ratingEventRow(StudyOwner owner, String eventId) =>
      (database.select(database.ratingEvents)..where(
            (RatingEvents row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.eventId.equals(eventId),
          ))
          .getSingleOrNull();

  Future<int> _revisionValue(StudyOwner owner) async {
    final StudyLibraryMetaRow? row =
        await (database.select(database.studyLibraryMeta)..where(
              (StudyLibraryMeta meta) =>
                  meta.environmentId.equals(owner.environmentId) &
                  meta.userId.equals(owner.userId),
            ))
            .getSingleOrNull();
    return row?.revision ?? 0;
  }

  // ------------------------------------------------------------------ writes

  Future<void> _insertSubject(StudyOwner owner, Subject subject) => database
      .into(database.studySubjects)
      .insert(
        StudySubjectsCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: subject.id,
          portableId: subject.portableId,
          name: subject.name,
          classLevel: subject.classLevel,
          language: subject.language,
          stream: Value(subject.stream),
          subjectFamily: Value(subject.subjectFamily),
          iconKey: subject.iconKey,
          color: subject.color,
          createdAt: _ms(subject.createdAt),
          updatedAt: _ms(subject.updatedAt),
        ),
      );

  Future<int> _writeSubject(StudyOwner owner, Subject subject) =>
      (database.update(database.studySubjects)..where(
            (StudySubjects row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(subject.id),
          ))
          .write(
            StudySubjectsCompanion(
              portableId: Value(subject.portableId),
              name: Value(subject.name),
              classLevel: Value(subject.classLevel),
              language: Value(subject.language),
              stream: Value(subject.stream),
              subjectFamily: Value(subject.subjectFamily),
              iconKey: Value(subject.iconKey),
              color: Value(subject.color),
              updatedAt: Value(_ms(subject.updatedAt)),
            ),
          );

  Future<void> _insertBook(StudyOwner owner, Book book) => database
      .into(database.studyBooks)
      .insert(
        StudyBooksCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: book.id,
          portableId: book.portableId,
          subjectId: book.subjectId,
          title: book.title,
          author: Value(book.author),
          edition: Value(book.edition),
          publisher: Value(book.publisher),
          year: Value(book.year),
          totalPages: Value(book.totalPages),
          createdAt: _ms(book.createdAt),
          updatedAt: _ms(book.updatedAt),
        ),
      );

  Future<int> _writeBook(StudyOwner owner, Book book) =>
      (database.update(database.studyBooks)..where(
            (StudyBooks row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(book.id),
          ))
          .write(
            StudyBooksCompanion(
              portableId: Value(book.portableId),
              subjectId: Value(book.subjectId),
              title: Value(book.title),
              author: Value(book.author),
              edition: Value(book.edition),
              publisher: Value(book.publisher),
              year: Value(book.year),
              totalPages: Value(book.totalPages),
              updatedAt: Value(_ms(book.updatedAt)),
            ),
          );

  Future<void> _insertUnit(StudyOwner owner, StudyUnit unit) => database
      .into(database.studyUnits)
      .insert(
        StudyUnitsCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: unit.id,
          portableId: unit.portableId,
          bookId: unit.bookId,
          title: unit.title,
          position: unit.position,
          description: Value(unit.description),
        ),
      );

  Future<int> _writeUnit(StudyOwner owner, StudyUnit unit) =>
      (database.update(database.studyUnits)..where(
            (StudyUnits row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(unit.id),
          ))
          .write(
            StudyUnitsCompanion(
              portableId: Value(unit.portableId),
              bookId: Value(unit.bookId),
              title: Value(unit.title),
              position: Value(unit.position),
              description: Value(unit.description),
            ),
          );

  Future<void> _insertChapter(StudyOwner owner, Chapter chapter) => database
      .into(database.studyChapters)
      .insert(
        StudyChaptersCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: chapter.id,
          portableId: chapter.portableId,
          unitId: chapter.unitId,
          title: chapter.title,
          position: chapter.position,
          isImplicit: chapter.isImplicit,
          pageStart: Value(chapter.pageStart),
          pageEnd: Value(chapter.pageEnd),
        ),
      );

  Future<int> _writeChapter(StudyOwner owner, Chapter chapter) =>
      (database.update(database.studyChapters)..where(
            (StudyChapters row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(chapter.id),
          ))
          .write(
            StudyChaptersCompanion(
              portableId: Value(chapter.portableId),
              unitId: Value(chapter.unitId),
              title: Value(chapter.title),
              position: Value(chapter.position),
              isImplicit: Value(chapter.isImplicit),
              pageStart: Value(chapter.pageStart),
              pageEnd: Value(chapter.pageEnd),
            ),
          );

  Future<void> _insertLesson(StudyOwner owner, Lesson lesson) => database
      .into(database.studyLessons)
      .insert(
        StudyLessonsCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: lesson.id,
          portableId: lesson.portableId,
          chapterId: lesson.chapterId,
          title: lesson.title,
          position: lesson.position,
          pageStart: Value(lesson.pageStart),
          pageEnd: Value(lesson.pageEnd),
          content: lesson.content,
          topicKeysJson: _listJson(lesson.topicKeys),
          pageSegmentsJson: _segmentsJson(lesson.pageSegments),
          partsJson: Value(_partsJson(lesson.parts)),
          contentVersion: Value(lesson.contentVersion),
          externalId: Value(lesson.externalId),
          revision: lesson.revision,
          completedAt: Value(
            lesson.completedAt == null ? null : _ms(lesson.completedAt!),
          ),
        ),
      );

  Future<int> _writeLesson(StudyOwner owner, Lesson lesson) =>
      (database.update(database.studyLessons)..where(
            (StudyLessons row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(lesson.id),
          ))
          .write(
            StudyLessonsCompanion(
              portableId: Value(lesson.portableId),
              chapterId: Value(lesson.chapterId),
              title: Value(lesson.title),
              position: Value(lesson.position),
              pageStart: Value(lesson.pageStart),
              pageEnd: Value(lesson.pageEnd),
              content: Value(lesson.content),
              topicKeysJson: Value(_listJson(lesson.topicKeys)),
              pageSegmentsJson: Value(_segmentsJson(lesson.pageSegments)),
              partsJson: Value(_partsJson(lesson.parts)),
              contentVersion: Value(lesson.contentVersion),
              externalId: Value(lesson.externalId),
              revision: Value(lesson.revision),
              completedAt: Value(
                lesson.completedAt == null ? null : _ms(lesson.completedAt!),
              ),
            ),
          );

  Future<void> _insertExercise(
    StudyOwner owner,
    String lessonId,
    String portableId,
    RemoteExercise exercise,
    DateTime now,
  ) => database
      .into(database.studyExercises)
      .insert(
        StudyExercisesCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: _newId(),
          portableId: portableId,
          lessonId: lessonId,
          partId: Value(exercise.partId),
          position: exercise.position,
          type: exercise.type,
          promptText: exercise.text,
          stimulusText: Value(exercise.stimulusText),
          optionsJson: _listJson(exercise.options),
          marks: exercise.marks,
          markingMethod: exercise.markingMethod,
          contentRevision: exercise.contentRevision,
          updatedAt: _ms(now),
        ),
      );

  Future<int> _writeExercise(
    StudyOwner owner,
    String lessonId,
    StudyExerciseRow existing,
    RemoteExercise exercise,
    DateTime now,
  ) =>
      (database.update(database.studyExercises)..where(
            (StudyExercises row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(existing.id),
          ))
          .write(
            StudyExercisesCompanion(
              lessonId: Value(lessonId),
              partId: Value(exercise.partId),
              position: Value(exercise.position),
              type: Value(exercise.type),
              promptText: Value(exercise.text),
              stimulusText: Value(exercise.stimulusText),
              optionsJson: Value(_listJson(exercise.options)),
              marks: Value(exercise.marks),
              markingMethod: Value(exercise.markingMethod),
              contentRevision: Value(exercise.contentRevision),
              updatedAt: Value(_ms(now)),
            ),
          );

  Future<void> _insertCard(StudyOwner owner, Flashcard card) => database
      .into(database.studyCards)
      .insert(
        StudyCardsCompanion.insert(
          environmentId: owner.environmentId,
          userId: owner.userId,
          id: card.id,
          portableId: card.portableId,
          subjectId: card.subjectId,
          lessonId: Value(card.lessonId),
          front: card.front,
          back: card.back,
          hint: Value(card.hint),
          tagsJson: _listJson(card.tags),
          source: cardSourceName(card.source),
          sourceBatchId: Value(card.sourceBatchId),
          frontBlocksJson: Value(_blocksJson(card.frontBlocks)),
          hintBlocksJson: Value(_blocksJson(card.hintBlocks)),
          backBlocksJson: Value(_blocksJson(card.backBlocks)),
          sourceRefsJson: Value(_refsJson(card.sourceRefs)),
          studyFormat: Value(card.studyFormat),
          knowledgeKindsJson: Value(_listJson(card.knowledgeKinds)),
          assessmentAction: Value(card.assessmentAction),
          contentVersion: Value(card.contentVersion),
          contentRevision: Value(card.contentRevision),
          createdAt: _ms(card.createdAt),
          updatedAt: _ms(card.updatedAt),
        ),
      );

  Future<int> _writeCard(StudyOwner owner, Flashcard card) =>
      (database.update(database.studyCards)..where(
            (StudyCards row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(card.id),
          ))
          .write(
            StudyCardsCompanion(
              portableId: Value(card.portableId),
              lessonId: Value(card.lessonId),
              front: Value(card.front),
              back: Value(card.back),
              hint: Value(card.hint),
              tagsJson: Value(_listJson(card.tags)),
              source: Value(cardSourceName(card.source)),
              sourceBatchId: Value(card.sourceBatchId),
              frontBlocksJson: Value(_blocksJson(card.frontBlocks)),
              hintBlocksJson: Value(_blocksJson(card.hintBlocks)),
              backBlocksJson: Value(_blocksJson(card.backBlocks)),
              sourceRefsJson: Value(_refsJson(card.sourceRefs)),
              studyFormat: Value(card.studyFormat),
              knowledgeKindsJson: Value(_listJson(card.knowledgeKinds)),
              assessmentAction: Value(card.assessmentAction),
              contentVersion: Value(card.contentVersion),
              contentRevision: Value(card.contentRevision),
              updatedAt: Value(_ms(card.updatedAt)),
            ),
          );

  Future<void> _insertFreshSrs(
    StudyOwner owner,
    String cardId,
    DateTime createdAt, {
    InsertMode mode = InsertMode.insert,
  }) {
    final SrsState fresh = SrsState.fresh(createdAt);
    return database
        .into(database.srsStates)
        .insert(
          SrsStatesCompanion.insert(
            environmentId: owner.environmentId,
            userId: owner.userId,
            cardId: cardId,
            ease: fresh.ease,
            intervalDays: fresh.intervalDays,
            reps: fresh.reps,
            lapses: fresh.lapses,
            phase: srsPhaseName(fresh.phase),
            dueAt: _ms(fresh.dueAt),
            revision: fresh.revision,
          ),
          mode: mode,
        );
  }

  Future<void> _writeSrs(StudyOwner owner, String cardId, SrsState state) {
    final DateTime? reviewed = state.lastReviewedAt;
    return database
        .into(database.srsStates)
        .insertOnConflictUpdate(
          SrsStatesCompanion.insert(
            environmentId: owner.environmentId,
            userId: owner.userId,
            cardId: cardId,
            ease: state.ease,
            intervalDays: state.intervalDays,
            reps: state.reps,
            lapses: state.lapses,
            phase: srsPhaseName(state.phase),
            dueAt: _ms(state.dueAt),
            lastReviewedAt: Value(reviewed == null ? null : _ms(reviewed)),
            revision: state.revision,
          ),
        );
  }

  Future<void> _bumpRevision(StudyOwner owner, DateTime now) async {
    final int current = await _revisionValue(owner);
    await database
        .into(database.studyLibraryMeta)
        .insertOnConflictUpdate(
          StudyLibraryMetaCompanion.insert(
            environmentId: owner.environmentId,
            userId: owner.userId,
            revision: current + 1,
            updatedAt: _ms(now),
          ),
        );
  }

  Future<void> _requireLessonInSubject(
    StudyOwner owner,
    String lessonId,
    String subjectId,
  ) async {
    final StudyLessonRow? lesson = await _lessonRow(owner, lessonId);
    if (lesson == null) throw StudyNotFoundException('lesson', lessonId);
    final StudyChapterRow? chapter = await _chapterRow(owner, lesson.chapterId);
    final StudyUnitRow? unit = chapter == null
        ? null
        : await _unitRow(owner, chapter.unitId);
    final StudyBookRow? book = unit == null
        ? null
        : await _bookRow(owner, unit.bookId);
    if (book == null || book.subjectId != subjectId) {
      throw StudyCorruptRowException(
        'lesson',
        lessonId,
        'does not belong to subject $subjectId',
      );
    }
  }

  Map<String, List<T>> _group<T>(List<T> items, String Function(T) key) {
    final Map<String, List<T>> out = <String, List<T>>{};
    for (final T item in items) {
      out.putIfAbsent(key(item), () => <T>[]).add(item);
    }
    return out;
  }

  Future<Map<String, SrsState>> _statesFor(
    StudyOwner owner,
    List<StudyCardRow> cards,
  ) async {
    if (cards.isEmpty) return <String, SrsState>{};
    final List<SrsStateRow> rows = await _srsRows(
      owner,
      cardIds: cards.map((StudyCardRow row) => row.id).toList(growable: false),
    );
    final Map<String, SrsState> states = <String, SrsState>{
      for (final SrsStateRow row in rows) row.cardId: _srs(row),
    };
    for (final StudyCardRow card in cards) {
      states.putIfAbsent(
        card.id,
        () => SrsState.fresh(_instant(card.createdAt)),
      );
    }
    return states;
  }

  Future<void> _repairMissingSchedules(
    StudyOwner owner,
    List<StudyCardRow> cards,
  ) async {
    final List<SrsStateRow> existing = await _srsRows(
      owner,
      cardIds: cards.map((StudyCardRow row) => row.id).toList(growable: false),
    );
    final Set<String> known = existing
        .map((SrsStateRow row) => row.cardId)
        .toSet();
    final List<StudyCardRow> missing = cards
        .where((StudyCardRow card) => !known.contains(card.id))
        .toList(growable: false);
    if (missing.isEmpty) return;
    await database.transaction(() async {
      for (final StudyCardRow card in missing) {
        await _insertFreshSrs(
          owner,
          card.id,
          _instant(card.createdAt),
          mode: InsertMode.insertOrIgnore,
        );
      }
    });
  }

  Future<Map<String, String>> _lessonTitles(
    StudyOwner owner,
    List<StudyCardRow> cards,
  ) async {
    final List<String> ids = <String>{
      for (final StudyCardRow card in cards)
        if (card.lessonId != null) card.lessonId!,
    }.toList(growable: false);
    if (ids.isEmpty) return <String, String>{};
    final List<StudyLessonRow> rows = await _lessonRows(owner, ids: ids);
    return <String, String>{
      for (final StudyLessonRow row in rows) row.id: row.title,
    };
  }

  // --------------------------------------------------------- library: reads

  @override
  Future<List<Subject>> listSubjects() async {
    final StudyOwner owner = _owner();
    final List<StudySubjectRow> rows = await _subjectRows(owner);
    return rows.map(_subject).toList(growable: false);
  }

  @override
  Future<Subject?> findSubject(String id) async {
    final StudyOwner owner = _owner();
    final StudySubjectRow? row = await _subjectRow(owner, id);
    return row == null ? null : _subject(row);
  }

  @override
  Future<StudyFigure?> figure(String subjectId, String figureKey) async {
    final StudyOwner owner = _owner();
    final StudyFigureRow? row =
        await (database.select(database.studyFigures)..where(
              (StudyFigures table) =>
                  table.environmentId.equals(owner.environmentId) &
                  table.userId.equals(owner.userId) &
                  table.subjectId.equals(subjectId) &
                  table.figureKey.equals(figureKey),
            ))
            .getSingleOrNull();
    return row == null ? null : _figure(row);
  }

  StudyFigure _figure(StudyFigureRow row) => StudyFigure(
    key: row.figureKey,
    subject: row.subjectId,
    format: row.format,
    content: row.content,
    title: row.title,
    altText: row.altText,
    caption: row.caption,
    display: row.display,
    contentVersion: row.contentVersion,
    targets: _targetsJson(row.targetsJson),
  );

  Map<String, Object?> _targetsJson(String raw) {
    if (raw.trim().isEmpty) return const <String, Object?>{};
    final Object? decoded = jsonDecode(raw);
    return decoded is Map
        ? decoded.map(
            (Object? key, Object? value) => MapEntry(key.toString(), value),
          )
        : const <String, Object?>{};
  }

  @override
  Future<SubjectStats> statsFor(String subjectId) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final List<StudyBookRow> books = await _bookRows(
      owner,
      subjectId: subjectId,
    );
    final List<StudyUnitRow> units = books.isEmpty
        ? const <StudyUnitRow>[]
        : await _unitRows(
            owner,
            bookIds: books
                .map((StudyBookRow row) => row.id)
                .toList(growable: false),
          );
    final List<StudyChapterRow> chapters = units.isEmpty
        ? const <StudyChapterRow>[]
        : await _chapterRows(
            owner,
            unitIds: units
                .map((StudyUnitRow row) => row.id)
                .toList(growable: false),
          );
    final List<StudyLessonRow> lessons = chapters.isEmpty
        ? const <StudyLessonRow>[]
        : await _lessonRows(
            owner,
            chapterIds: chapters
                .map((StudyChapterRow row) => row.id)
                .toList(growable: false),
          );
    final List<StudyCardRow> cards = await _cardRows(
      owner,
      subjectId: subjectId,
    );
    final Map<String, SrsState> states = await _statesFor(owner, cards);
    int fresh = 0;
    int due = 0;
    for (final StudyCardRow card in cards) {
      final SrsState state = states[card.id]!;
      if (state.phase == SrsPhase.fresh) {
        fresh += 1;
      } else if (!state.dueAt.isAfter(now)) {
        due += 1;
      }
    }
    return SubjectStats(
      books: books.length,
      units: units.length,
      lessons: lessons.length,
      completedLessons: lessons
          .where((StudyLessonRow row) => row.completedAt != null)
          .length,
      cards: cards.length,
      newCards: fresh,
      dueCards: due,
    );
  }

  @override
  Future<List<Book>> listBooks(String subjectId) async {
    final StudyOwner owner = _owner();
    final List<StudyBookRow> rows = await _bookRows(
      owner,
      subjectId: subjectId,
    );
    return rows.map(_book).toList(growable: false);
  }

  @override
  Future<List<BookTree>> treesFor(String subjectId) async {
    final StudyOwner owner = _owner();
    final List<StudyBookRow> books = await _bookRows(
      owner,
      subjectId: subjectId,
    );
    if (books.isEmpty) return const <BookTree>[];
    final List<StudyUnitRow> units = await _unitRows(
      owner,
      bookIds: books.map((StudyBookRow row) => row.id).toList(growable: false),
    );
    final List<StudyChapterRow> chapters = units.isEmpty
        ? const <StudyChapterRow>[]
        : await _chapterRows(
            owner,
            unitIds: units
                .map((StudyUnitRow row) => row.id)
                .toList(growable: false),
          );
    final List<StudyLessonRow> lessons = chapters.isEmpty
        ? const <StudyLessonRow>[]
        : await _lessonRows(
            owner,
            chapterIds: chapters
                .map((StudyChapterRow row) => row.id)
                .toList(growable: false),
          );
    final Map<String, List<StudyLessonRow>> lessonsByChapter = _group(
      lessons,
      (StudyLessonRow row) => row.chapterId,
    );
    final Map<String, List<StudyChapterRow>> chaptersByUnit = _group(
      chapters,
      (StudyChapterRow row) => row.unitId,
    );
    final Map<String, List<StudyUnitRow>> unitsByBook = _group(
      units,
      (StudyUnitRow row) => row.bookId,
    );
    return books
        .map((StudyBookRow book) {
          final List<StudyUnitRow> bookUnits =
              unitsByBook[book.id] ?? const <StudyUnitRow>[];
          return BookTree(
            book: _book(book),
            units: bookUnits
                .map((StudyUnitRow unit) {
                  final List<StudyChapterRow> unitChapters =
                      chaptersByUnit[unit.id] ?? const <StudyChapterRow>[];
                  return UnitNode(
                    unit: _unit(unit),
                    chapters: unitChapters
                        .map((StudyChapterRow chapter) {
                          final List<StudyLessonRow> chapterLessons =
                              lessonsByChapter[chapter.id] ??
                              const <StudyLessonRow>[];
                          return ChapterNode(
                            chapter: _chapter(chapter),
                            lessons: chapterLessons
                                .map(_lesson)
                                .toList(growable: false),
                          );
                        })
                        .toList(growable: false),
                  );
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);
  }

  @override
  Future<Lesson?> findLesson(String lessonId) async {
    final StudyOwner owner = _owner();
    final StudyLessonRow? row = await _lessonRow(owner, lessonId);
    return row == null ? null : _lesson(row);
  }

  @override
  Future<Lesson?> findLessonByPortableId(String portableId) async {
    final StudyOwner owner = _owner();
    final StudyLessonRow? row =
        await (database.select(database.studyLessons)..where(
              (StudyLessons lesson) =>
                  lesson.environmentId.equals(owner.environmentId) &
                  lesson.userId.equals(owner.userId) &
                  lesson.portableId.equals(portableId),
            ))
            .getSingleOrNull();
    return row == null ? null : _lesson(row);
  }

  @override
  Future<LessonLocation?> locateLesson(String lessonId) async {
    final StudyOwner owner = _owner();
    final StudyLessonRow? lesson = await _lessonRow(owner, lessonId);
    if (lesson == null) return null;
    final StudyChapterRow? chapter = await _chapterRow(owner, lesson.chapterId);
    if (chapter == null) {
      throw StudyCorruptRowException(
        'lesson',
        lessonId,
        'missing chapter ${lesson.chapterId}',
      );
    }
    final StudyUnitRow? unit = await _unitRow(owner, chapter.unitId);
    if (unit == null) {
      throw StudyCorruptRowException(
        'chapter',
        chapter.id,
        'missing unit ${chapter.unitId}',
      );
    }
    final StudyBookRow? book = await _bookRow(owner, unit.bookId);
    if (book == null) {
      throw StudyCorruptRowException(
        'unit',
        unit.id,
        'missing book ${unit.bookId}',
      );
    }
    final StudySubjectRow? subject = await _subjectRow(owner, book.subjectId);
    if (subject == null) {
      throw StudyCorruptRowException(
        'book',
        book.id,
        'missing subject ${book.subjectId}',
      );
    }
    final List<StudyLessonRow> siblings = await _lessonRows(
      owner,
      chapterIds: <String>[chapter.id],
    );
    final int index = siblings.indexWhere(
      (StudyLessonRow row) => row.id == lessonId,
    );
    return LessonLocation(
      subjectId: subject.id,
      bookTitle: book.title,
      unitTitle: unit.title,
      chapterTitle: chapter.title,
      previousLessonId: index > 0 ? siblings[index - 1].id : null,
      nextLessonId: index >= 0 && index + 1 < siblings.length
          ? siblings[index + 1].id
          : null,
    );
  }

  @override
  Future<List<LessonExercise>> exercisesForLesson(String lessonId) async {
    final StudyOwner owner = _owner();
    final List<StudyExerciseRow> rows = await _exerciseRows(
      owner,
      lessonIds: <String>[lessonId],
    );
    return rows.map(_exercise).toList(growable: false);
  }

  @override
  Future<Map<String, int>> exerciseCountsFor(String subjectId) async {
    final StudyOwner owner = _owner();
    final List<QueryRow> rows = await database
        .customSelect(
          'SELECT e.lesson_id AS lesson_id, COUNT(*) AS exercise_count '
          'FROM study_exercises e '
          'JOIN study_lessons l ON l.environment_id = e.environment_id '
          'AND l.user_id = e.user_id AND l.id = e.lesson_id '
          'JOIN study_chapters c ON c.environment_id = l.environment_id '
          'AND c.user_id = l.user_id AND c.id = l.chapter_id '
          'JOIN study_units u ON u.environment_id = c.environment_id '
          'AND u.user_id = c.user_id AND u.id = c.unit_id '
          'JOIN study_books b ON b.environment_id = u.environment_id '
          'AND b.user_id = u.user_id AND b.id = u.book_id '
          'WHERE e.environment_id = ? AND e.user_id = ? AND b.subject_id = ? '
          'GROUP BY e.lesson_id',
          variables: <Variable<Object>>[
            Variable<String>(owner.environmentId),
            Variable<String>(owner.userId),
            Variable<String>(subjectId),
          ],
        )
        .get();
    return <String, int>{
      for (final QueryRow row in rows)
        row.read<String>('lesson_id'): row.read<int>('exercise_count'),
    };
  }

  Future<LibrarySnapshot> _snapshot(StudyOwner owner) async {
    final List<StudySubjectRow> subjects = await _subjectRows(owner);
    final List<StudyBookRow> books = await _bookRows(owner);
    final List<StudyUnitRow> units = await _unitRows(owner);
    final List<StudyChapterRow> chapters = await _chapterRows(owner);
    final List<StudyLessonRow> lessons = await _lessonRows(owner);
    final List<StudyCardRow> cards = await _cardRows(owner);
    return LibrarySnapshot(
      subjects: subjects.map(_subject).toList(growable: false),
      books: books.map(_book).toList(growable: false),
      units: units.map(_unit).toList(growable: false),
      chapters: chapters.map(_chapter).toList(growable: false),
      lessons: lessons.map(_lesson).toList(growable: false),
      cards: cards.map(_card).toList(growable: false),
    );
  }

  @override
  Future<LibrarySnapshot> snapshot() async => _snapshot(_owner());

  @override
  Future<int> revision() async => _revisionValue(_owner());

  // -------------------------------------------------------- school library

  /// Managed rows carry this prefix so a sync can tell school-published content
  /// from anything a student already had on the device.
  static const String managedPrefix = managedPortablePrefix;

  void _requirePersonal(String portableId, String entity, String id) {
    if (portableId.startsWith(managedPrefix)) {
      throw ManagedContentException(entity, id);
    }
  }

  static const Set<String> _classLevels = <String>{'1', '2', '3'};
  static const Set<String> _languages = <String>{'ar', 'en'};

  /// The hosted API sleeps when idle; a cold start can outlast one connection
  /// attempt. An offline failure is retried once before the shelf is marked
  /// stale, so a sleeping server alone never freezes the device on old content.
  /// A timeout already waited its full window, so the retry is immediate.
  Future<List<RemoteSubject>> _fetchPublished(StudyLibrarySource source) async {
    try {
      return await source.fetchLibrary();
    } on AppFailure catch (failure) {
      if (!failure.isOffline) rethrow;
      return source.fetchLibrary();
    }
  }

  @override
  Future<LibrarySyncResult> syncLibrary() async {
    final StudyLibrarySource? source = remote;
    if (source == null) {
      return const LibrarySyncResult(subjects: 0, lessons: 0, changed: false);
    }
    final StudyOwner owner = _owner();
    final List<RemoteSubject> published = await _fetchPublished(source);
    final DateTime now = _now();
    bool changed = false;
    int subjectCount = 0;
    int lessonCount = 0;
    int cardCount = 0;
    int exerciseCount = 0;

    await database.transaction(() async {
      final List<StudySubjectRow> existingSubjects =
          await (database.select(database.studySubjects)..where(
                (StudySubjects row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId),
              ))
              .get();
      final Set<String> seenSubjects = <String>{};

      for (final RemoteSubject remoteSubject in published) {
        if (!_classLevels.contains(remoteSubject.classLevel) ||
            !_languages.contains(remoteSubject.language)) {
          continue;
        }
        subjectCount += 1;
        final String subjectPortable = '$managedPrefix${remoteSubject.id}';
        seenSubjects.add(subjectPortable);
        final StudySubjectRow? existing = _firstWhereOrNull(
          existingSubjects,
          (StudySubjectRow row) => row.portableId == subjectPortable,
        );

        final String subjectId;
        if (existing == null) {
          final Subject subject = Subject(
            id: _newId(),
            portableId: subjectPortable,
            name: remoteSubject.name,
            classLevel: remoteSubject.classLevel,
            language: remoteSubject.language,
            stream: remoteSubject.stream,
            subjectFamily: remoteSubject.subjectFamily,
            iconKey: 'book',
            color: planner.subjectColor(remoteSubject.name),
            createdAt: now,
            updatedAt: now,
          );
          await _insertSubject(owner, subject);
          subjectId = subject.id;
          changed = true;
        } else {
          subjectId = existing.id;
          if (existing.name != remoteSubject.name ||
              existing.classLevel != remoteSubject.classLevel ||
              existing.language != remoteSubject.language ||
              existing.stream != remoteSubject.stream ||
              existing.subjectFamily != remoteSubject.subjectFamily) {
            await _writeSubject(
              owner,
              Subject(
                id: existing.id,
                portableId: subjectPortable,
                name: remoteSubject.name,
                classLevel: remoteSubject.classLevel,
                language: remoteSubject.language,
                stream: remoteSubject.stream,
                subjectFamily: remoteSubject.subjectFamily,
                iconKey: existing.iconKey,
                color: existing.color,
                createdAt: _instant(existing.createdAt),
                updatedAt: now,
              ),
            );
            changed = true;
          }
        }

        final _SyncCounts counts = await _syncSubjectTree(
          owner,
          remoteSubject,
          subjectId,
          now,
        );
        lessonCount += counts.lessons;
        cardCount += counts.cards;
        exerciseCount += counts.exercises;
        changed = changed || counts.changed;
      }

      for (final StudySubjectRow row in existingSubjects) {
        if (!row.portableId.startsWith(managedPrefix) ||
            seenSubjects.contains(row.portableId)) {
          continue;
        }
        await _deleteManagedCards(owner, subjectId: row.id);
        await _detachCardsFromSubject(owner, row.id);
        // The school stopped publishing this subject. Drop the published
        // books, but a student who already made cards keeps the subject so a
        // sync can never destroy their own work.
        final List<CardWithState> cards = await cardsWithState(row.id);
        if (cards.isEmpty) {
          await (database.delete(database.studySubjects)..where(
                (StudySubjects subject) =>
                    subject.environmentId.equals(owner.environmentId) &
                    subject.userId.equals(owner.userId) &
                    subject.id.equals(row.id),
              ))
              .go();
        } else {
          await (database.delete(database.studyBooks)..where(
                (StudyBooks book) =>
                    book.environmentId.equals(owner.environmentId) &
                    book.userId.equals(owner.userId) &
                    book.subjectId.equals(row.id),
              ))
              .go();
        }
        changed = true;
      }

      if (changed) await _bumpRevision(owner, now);
    });

    return LibrarySyncResult(
      subjects: subjectCount,
      lessons: lessonCount,
      cards: cardCount,
      exercises: exerciseCount,
      changed: changed,
    );
  }

  /// The card→lesson foreign key is composite, so SQLite's ON DELETE SET NULL
  /// would also null the NOT NULL owner columns. Detach the cards explicitly
  /// before any cascade reaches their lessons.
  Future<void> _detachCardsFromLesson(StudyOwner owner, String lessonId) async {
    await database.customUpdate(
      'UPDATE study_cards SET lesson_id = NULL '
      'WHERE environment_id = ? AND user_id = ? AND lesson_id = ?',
      variables: <Variable<Object>>[
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(lessonId),
      ],
    );
  }

  Future<void> _detachCardsFromUnit(StudyOwner owner, String unitId) async {
    await database.customUpdate(
      'UPDATE study_cards SET lesson_id = NULL '
      'WHERE environment_id = ? AND user_id = ? AND lesson_id IN ('
      'SELECT l.id FROM study_lessons l '
      'JOIN study_chapters c ON c.environment_id = l.environment_id '
      'AND c.user_id = l.user_id AND c.id = l.chapter_id '
      'WHERE c.environment_id = ? AND c.user_id = ? AND c.unit_id = ?)',
      variables: <Variable<Object>>[
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(unitId),
      ],
    );
  }

  Future<void> _detachCardsFromSubject(
    StudyOwner owner,
    String subjectId,
  ) async {
    await database.customUpdate(
      'UPDATE study_cards SET lesson_id = NULL '
      'WHERE environment_id = ? AND user_id = ? AND lesson_id IN ('
      'SELECT l.id FROM study_lessons l '
      'JOIN study_chapters c ON c.environment_id = l.environment_id '
      'AND c.user_id = l.user_id AND c.id = l.chapter_id '
      'JOIN study_units u ON u.environment_id = c.environment_id '
      'AND u.user_id = c.user_id AND u.id = c.unit_id '
      'JOIN study_books b ON b.environment_id = u.environment_id '
      'AND b.user_id = u.user_id AND b.id = u.book_id '
      'WHERE b.environment_id = ? AND b.user_id = ? AND b.subject_id = ?)',
      variables: <Variable<Object>>[
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(subjectId),
      ],
    );
  }

  /// School-published cards belong to the admin, so an unpublished subject
  /// loses them even when the student keeps their own cards on the subject.
  Future<void> _deleteManagedCards(
    StudyOwner owner, {
    required String subjectId,
  }) async {
    await database.customUpdate(
      'DELETE FROM study_cards WHERE environment_id = ? AND user_id = ? '
      'AND subject_id = ? AND portable_id LIKE ?',
      variables: <Variable<Object>>[
        Variable<String>(owner.environmentId),
        Variable<String>(owner.userId),
        Variable<String>(subjectId),
        const Variable<String>('$managedPrefix%'),
      ],
    );
  }

  Future<_SyncCounts> _syncSubjectTree(
    StudyOwner owner,
    RemoteSubject remoteSubject,
    String subjectId,
    DateTime now,
  ) async {
    bool changed = false;
    int lessons = 0;

    final String bookPortable = '$managedPrefix${remoteSubject.id}:book';
    final String bookTitle = remoteSubject.academicYear.trim().isEmpty
        ? remoteSubject.name
        : remoteSubject.academicYear;
    final List<StudyBookRow> books =
        await (database.select(database.studyBooks)..where(
              (StudyBooks row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.subjectId.equals(subjectId),
            ))
            .get();
    final StudyBookRow? book = _firstWhereOrNull(
      books,
      (StudyBookRow row) => row.portableId == bookPortable,
    );
    final String bookId;
    if (book == null) {
      final Book created = Book(
        id: _newId(),
        portableId: bookPortable,
        subjectId: subjectId,
        title: bookTitle,
        createdAt: now,
        updatedAt: now,
      );
      await _insertBook(owner, created);
      bookId = created.id;
      changed = true;
    } else {
      bookId = book.id;
      if (book.title != bookTitle) {
        await _writeBook(
          owner,
          Book(
            id: book.id,
            portableId: bookPortable,
            subjectId: subjectId,
            title: bookTitle,
            createdAt: _instant(book.createdAt),
            updatedAt: now,
          ),
        );
        changed = true;
      }
    }

    final List<StudyUnitRow> unitRows =
        await (database.select(database.studyUnits)..where(
              (StudyUnits row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.bookId.equals(bookId),
            ))
            .get();
    final Set<String> seenUnits = <String>{};
    final List<String> unitIds = <String>[
      for (final StudyUnitRow unit in unitRows) unit.id,
    ];
    final List<StudyChapterRow> bookChapters = unitIds.isEmpty
        ? const <StudyChapterRow>[]
        : await (database.select(database.studyChapters)..where(
                (StudyChapters row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.unitId.isIn(unitIds),
              ))
              .get();
    // Lessons are matched by their remote id across the whole book, so a
    // lesson the admin moves to another chapter keeps its completion state and
    // its cards instead of being recreated and losing both.
    final List<String> knownChapterIds = <String>[
      for (final StudyChapterRow row in bookChapters) row.id,
    ];
    final List<StudyLessonRow> bookLessons = knownChapterIds.isEmpty
        ? const <StudyLessonRow>[]
        : await (database.select(database.studyLessons)..where(
                (StudyLessons row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.chapterId.isIn(knownChapterIds),
              ))
              .get();
    final Set<String> seenLessons = <String>{};
    final Map<String, String> lessonIds = <String, String>{};

    for (final RemoteUnit remoteUnit in remoteSubject.units) {
      final String unitPortable = '$managedPrefix${remoteUnit.id}';
      seenUnits.add(unitPortable);
      final StudyUnitRow? existingUnit = _firstWhereOrNull(
        unitRows,
        (StudyUnitRow row) => row.portableId == unitPortable,
      );
      final String unitId;
      if (existingUnit == null) {
        final StudyUnit unit = StudyUnit(
          id: _newId(),
          portableId: unitPortable,
          bookId: bookId,
          title: remoteUnit.name,
          position: remoteUnit.position,
        );
        await _insertUnit(owner, unit);
        unitId = unit.id;
        changed = true;
      } else {
        unitId = existingUnit.id;
        if (existingUnit.title != remoteUnit.name ||
            existingUnit.position != remoteUnit.position) {
          await _writeUnit(
            owner,
            StudyUnit(
              id: existingUnit.id,
              portableId: unitPortable,
              bookId: bookId,
              title: remoteUnit.name,
              position: remoteUnit.position,
            ),
          );
          changed = true;
        }
      }

      final String chapterPortable = '$managedPrefix${remoteUnit.id}:chapter';
      final StudyChapterRow? existingChapter = await _firstChapterByPortable(
        owner,
        unitId,
        chapterPortable,
      );
      final String chapterId;
      if (existingChapter == null) {
        final Chapter chapter = Chapter(
          id: _newId(),
          portableId: chapterPortable,
          unitId: unitId,
          title: remoteUnit.name,
          position: 0,
          isImplicit: true,
        );
        await _insertChapter(owner, chapter);
        chapterId = chapter.id;
        changed = true;
      } else {
        chapterId = existingChapter.id;
        if (existingChapter.title != remoteUnit.name) {
          await _writeChapter(
            owner,
            Chapter(
              id: existingChapter.id,
              portableId: chapterPortable,
              unitId: unitId,
              title: remoteUnit.name,
              position: 0,
              isImplicit: true,
              pageStart: existingChapter.pageStart,
              pageEnd: existingChapter.pageEnd,
            ),
          );
          changed = true;
        }
      }

      for (final RemoteLesson remoteLesson in remoteUnit.lessons) {
        lessons += 1;
        final String lessonPortable = '$managedPrefix${remoteLesson.id}';
        seenLessons.add(lessonPortable);
        final StudyLessonRow? existing = _firstWhereOrNull(
          bookLessons,
          (StudyLessonRow row) => row.portableId == lessonPortable,
        );
        final String lessonId = existing?.id ?? _newId();
        lessonIds[lessonPortable] = lessonId;
        if (existing == null) {
          await _insertLesson(
            owner,
            Lesson(
              id: lessonId,
              portableId: lessonPortable,
              chapterId: chapterId,
              title: remoteLesson.name,
              position: remoteLesson.position,
              content: remoteLesson.content,
              topicKeys: remoteLesson.topicKeys,
              pageSegments: const <PageSegment>[],
              parts: remoteLesson.parts,
              contentVersion: remoteLesson.contentVersion,
              revision: remoteLesson.revision,
            ),
          );
          changed = true;
        } else if (existing.chapterId != chapterId ||
            existing.title != remoteLesson.name ||
            existing.content != remoteLesson.content ||
            existing.position != remoteLesson.position ||
            existing.topicKeysJson != _listJson(remoteLesson.topicKeys) ||
            existing.partsJson != _partsJson(remoteLesson.parts) ||
            existing.contentVersion != remoteLesson.contentVersion ||
            existing.revision != remoteLesson.revision) {
          await _writeLesson(
            owner,
            Lesson(
              id: existing.id,
              portableId: lessonPortable,
              chapterId: chapterId,
              title: remoteLesson.name,
              position: remoteLesson.position,
              content: remoteLesson.content,
              topicKeys: remoteLesson.topicKeys,
              pageSegments: _segmentList(
                existing.pageSegmentsJson,
                existing.id,
              ),
              parts: remoteLesson.parts,
              contentVersion: remoteLesson.contentVersion,
              revision: remoteLesson.revision,
              pageStart: existing.pageStart,
              pageEnd: existing.pageEnd,
              completedAt: existing.completedAt == null
                  ? null
                  : _instant(existing.completedAt!),
              externalId: existing.externalId,
            ),
          );
          changed = true;
        }
      }
    }

    for (final StudyUnitRow row in unitRows) {
      if (row.portableId.startsWith(managedPrefix) &&
          !seenUnits.contains(row.portableId)) {
        await _detachCardsFromUnit(owner, row.id);
        await (database.delete(database.studyUnits)..where(
              (StudyUnits unit) =>
                  unit.environmentId.equals(owner.environmentId) &
                  unit.userId.equals(owner.userId) &
                  unit.id.equals(row.id),
            ))
            .go();
        changed = true;
      }
    }

    for (final StudyLessonRow row in bookLessons) {
      if (row.portableId.startsWith(managedPrefix) &&
          !seenLessons.contains(row.portableId)) {
        await _detachCardsFromLesson(owner, row.id);
        await (database.delete(database.studyLessons)..where(
              (StudyLessons lesson) =>
                  lesson.environmentId.equals(owner.environmentId) &
                  lesson.userId.equals(owner.userId) &
                  lesson.id.equals(row.id),
            ))
            .go();
        changed = true;
      }
    }

    final _SyncCounts exerciseCounts = await _syncExercises(
      owner,
      remoteSubject,
      lessonIds,
      now,
    );
    final _SyncCounts cardCounts = await _syncCards(
      owner,
      remoteSubject,
      subjectId,
      lessonIds,
      now,
    );
    final bool figuresChanged = await _syncFigures(
      owner,
      remoteSubject,
      subjectId,
      now,
    );

    return _SyncCounts(
      lessons: lessons,
      cards: cardCounts.cards,
      exercises: exerciseCounts.exercises,
      changed:
          changed ||
          cardCounts.changed ||
          exerciseCounts.changed ||
          figuresChanged,
    );
  }

  /// Published figures for one subject. Content is addressed by figure key and
  /// only rewritten when the payload actually differs, so an unchanged library
  /// never re-writes a megabyte of interactive documents.
  Future<bool> _syncFigures(
    StudyOwner owner,
    RemoteSubject remoteSubject,
    String subjectId,
    DateTime now,
  ) async {
    bool changed = false;
    final List<StudyFigureRow> rows =
        await (database.select(database.studyFigures)..where(
              (StudyFigures row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.subjectId.equals(subjectId),
            ))
            .get();
    final Set<String> seen = <String>{};
    for (final StudyFigure figure in remoteSubject.figures) {
      seen.add(figure.key);
      final StudyFigureRow? existing = _firstWhereOrNull(
        rows,
        (StudyFigureRow row) => row.figureKey == figure.key,
      );
      final String targetsJson = jsonEncode(figure.targets);
      if (existing == null) {
        await database
            .into(database.studyFigures)
            .insert(
              StudyFiguresCompanion.insert(
                environmentId: owner.environmentId,
                userId: owner.userId,
                subjectId: subjectId,
                figureKey: figure.key,
                format: figure.format,
                content: figure.content,
                title: Value(figure.title),
                altText: Value(figure.altText),
                caption: Value(figure.caption),
                display: figure.display,
                contentVersion: figure.contentVersion,
                checksum: const Value(null),
                targetsJson: targetsJson,
                updatedAt: _ms(now),
              ),
            );
        changed = true;
      } else if (existing.format != figure.format ||
          existing.content != figure.content ||
          existing.title != figure.title ||
          existing.altText != figure.altText ||
          existing.caption != figure.caption ||
          existing.display != figure.display ||
          existing.contentVersion != figure.contentVersion ||
          existing.targetsJson != targetsJson) {
        await (database.update(database.studyFigures)..where(
              (StudyFigures row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.subjectId.equals(subjectId) &
                  row.figureKey.equals(figure.key),
            ))
            .write(
              StudyFiguresCompanion(
                format: Value(figure.format),
                content: Value(figure.content),
                title: Value(figure.title),
                altText: Value(figure.altText),
                caption: Value(figure.caption),
                display: Value(figure.display),
                contentVersion: Value(figure.contentVersion),
                targetsJson: Value(targetsJson),
                updatedAt: Value(_ms(now)),
              ),
            );
        changed = true;
      }
    }

    for (final StudyFigureRow row in rows) {
      if (seen.contains(row.figureKey)) continue;
      await (database.delete(database.studyFigures)..where(
            (StudyFigures figure) =>
                figure.environmentId.equals(owner.environmentId) &
                figure.userId.equals(owner.userId) &
                figure.subjectId.equals(subjectId) &
                figure.figureKey.equals(row.figureKey),
          ))
          .go();
      changed = true;
    }
    return changed;
  }

  /// Published textbook exercises. They are read-only on the device: a sync
  /// upserts only the visible fields, keeps rows whose lesson is still
  /// published, and drops exercises the admin removed. Marking, keys and model
  /// answers stay on the server.
  Future<_SyncCounts> _syncExercises(
    StudyOwner owner,
    RemoteSubject remoteSubject,
    Map<String, String> lessonIds,
    DateTime now,
  ) async {
    bool changed = false;
    int count = 0;
    final Map<String, RemoteExercise> remote = <String, RemoteExercise>{};
    for (final RemoteUnit unit in remoteSubject.units) {
      for (final RemoteLesson lesson in unit.lessons) {
        for (final RemoteExercise exercise in lesson.exercises) {
          remote['$managedPrefix${exercise.id}'] = exercise;
        }
      }
    }
    final List<String> localLessonIds = lessonIds.values.toList(
      growable: false,
    );
    final List<StudyExerciseRow> rows = localLessonIds.isEmpty
        ? const <StudyExerciseRow>[]
        : await _exerciseRows(owner, lessonIds: localLessonIds);
    final Set<String> seen = <String>{};

    for (final MapEntry<String, RemoteExercise> entry in remote.entries) {
      final RemoteExercise exercise = entry.value;
      final String? lessonId = lessonIds['$managedPrefix${exercise.lessonId}'];
      // An exercise follows its lesson: when the lesson is not on the device
      // the exercise waits rather than hanging under an invisible parent.
      if (lessonId == null) continue;
      count += 1;
      seen.add(entry.key);
      final StudyExerciseRow? existing = _firstWhereOrNull(
        rows,
        (StudyExerciseRow row) => row.portableId == entry.key,
      );
      if (existing == null) {
        await _insertExercise(owner, lessonId, entry.key, exercise, now);
        changed = true;
      } else if (existing.lessonId != lessonId ||
          existing.partId != exercise.partId ||
          existing.position != exercise.position ||
          existing.type != exercise.type ||
          existing.promptText != exercise.text ||
          existing.stimulusText != exercise.stimulusText ||
          existing.optionsJson != _listJson(exercise.options) ||
          existing.marks != exercise.marks ||
          existing.markingMethod != exercise.markingMethod ||
          existing.contentRevision != exercise.contentRevision) {
        await _writeExercise(owner, lessonId, existing, exercise, now);
        changed = true;
      }
    }

    for (final StudyExerciseRow row in rows) {
      if (seen.contains(row.portableId)) continue;
      await (database.delete(database.studyExercises)..where(
            (StudyExercises exercise) =>
                exercise.environmentId.equals(owner.environmentId) &
                exercise.userId.equals(owner.userId) &
                exercise.id.equals(row.id),
          ))
          .go();
      changed = true;
    }

    return _SyncCounts(lessons: 0, exercises: count, changed: changed);
  }

  /// Admin-published flashcards. They upsert by server id and keep any SRS
  /// progress the student already made; cards the admin removed disappear,
  /// while the student's own cards are never touched.
  Future<_SyncCounts> _syncCards(
    StudyOwner owner,
    RemoteSubject remoteSubject,
    String subjectId,
    Map<String, String> lessonIds,
    DateTime now,
  ) async {
    bool changed = false;
    int count = 0;
    final List<StudyCardRow> rows =
        await (database.select(database.studyCards)..where(
              (StudyCards row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.subjectId.equals(subjectId),
            ))
            .get();
    final List<StudyCardRow> managed = <StudyCardRow>[
      for (final StudyCardRow row in rows)
        if (row.portableId.startsWith(managedPrefix)) row,
    ];
    final Set<String> seen = <String>{};

    for (final RemoteCard remoteCard in remoteSubject.cards) {
      final String cardPortable = '$managedPrefix${remoteCard.id}';
      seen.add(cardPortable);
      final String? lessonId = remoteCard.lessonId == null
          ? null
          : lessonIds['$managedPrefix${remoteCard.lessonId}'];
      // A card whose lesson is not on the device must not silently become a
      // subject-wide card; it stays off until its lesson is published.
      if (remoteCard.lessonId != null && lessonId == null) continue;
      count += 1;
      final StudyCardRow? existing = _firstWhereOrNull(
        managed,
        (StudyCardRow row) => row.portableId == cardPortable,
      );
      if (existing == null) {
        final Flashcard card = Flashcard(
          id: _newId(),
          portableId: cardPortable,
          subjectId: subjectId,
          lessonId: lessonId,
          front: remoteCard.front,
          back: remoteCard.back,
          hint: remoteCard.hint,
          tags: remoteCard.tags,
          source: CardSource.csv,
          frontBlocks: remoteCard.frontBlocks,
          hintBlocks: remoteCard.hintBlocks,
          backBlocks: remoteCard.backBlocks,
          sourceRefs: remoteCard.sourceRefs,
          studyFormat: remoteCard.studyFormat,
          knowledgeKinds: remoteCard.knowledgeKinds,
          assessmentAction: remoteCard.assessmentAction,
          contentVersion: remoteCard.contentVersion,
          contentRevision: remoteCard.contentRevision,
          createdAt: now,
          updatedAt: now,
        );
        await _insertCard(owner, card);
        await _insertFreshSrs(owner, card.id, now);
        changed = true;
      } else if (existing.lessonId != lessonId ||
          existing.front != remoteCard.front ||
          existing.back != remoteCard.back ||
          existing.hint != remoteCard.hint ||
          existing.tagsJson != _listJson(remoteCard.tags) ||
          existing.frontBlocksJson != _blocksJson(remoteCard.frontBlocks) ||
          existing.hintBlocksJson != _blocksJson(remoteCard.hintBlocks) ||
          existing.backBlocksJson != _blocksJson(remoteCard.backBlocks) ||
          existing.sourceRefsJson != _refsJson(remoteCard.sourceRefs) ||
          existing.studyFormat != remoteCard.studyFormat ||
          existing.knowledgeKindsJson != _listJson(remoteCard.knowledgeKinds) ||
          existing.assessmentAction != remoteCard.assessmentAction ||
          existing.contentVersion != remoteCard.contentVersion ||
          existing.contentRevision != remoteCard.contentRevision) {
        await _writeCard(
          owner,
          Flashcard(
            id: existing.id,
            portableId: cardPortable,
            subjectId: subjectId,
            lessonId: lessonId,
            front: remoteCard.front,
            back: remoteCard.back,
            hint: remoteCard.hint,
            tags: remoteCard.tags,
            source: CardSource.csv,
            frontBlocks: remoteCard.frontBlocks,
            hintBlocks: remoteCard.hintBlocks,
            backBlocks: remoteCard.backBlocks,
            sourceRefs: remoteCard.sourceRefs,
            studyFormat: remoteCard.studyFormat,
            knowledgeKinds: remoteCard.knowledgeKinds,
            assessmentAction: remoteCard.assessmentAction,
            contentVersion: remoteCard.contentVersion,
            contentRevision: remoteCard.contentRevision,
            createdAt: _instant(existing.createdAt),
            updatedAt: now,
          ),
        );
        changed = true;
      }
    }

    for (final StudyCardRow row in managed) {
      if (seen.contains(row.portableId)) continue;
      await (database.delete(database.studyCards)..where(
            (StudyCards card) =>
                card.environmentId.equals(owner.environmentId) &
                card.userId.equals(owner.userId) &
                card.id.equals(row.id),
          ))
          .go();
      changed = true;
    }

    return _SyncCounts(lessons: 0, cards: count, changed: changed);
  }

  Future<StudyChapterRow?> _firstChapterByPortable(
    StudyOwner owner,
    String unitId,
    String portableId,
  ) async {
    final List<StudyChapterRow> rows =
        await (database.select(database.studyChapters)..where(
              (StudyChapters row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.unitId.equals(unitId),
            ))
            .get();
    return _firstWhereOrNull(
      rows,
      (StudyChapterRow row) => row.portableId == portableId,
    );
  }

  // -------------------------------------------------------- library: writes

  @override
  Future<Subject> createSubject({
    required String name,
    required String classLevel,
    required String language,
    String? stream,
    String iconKey = 'book',
    int? color,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final Subject subject = Subject(
      id: _newId(),
      portableId: _newId(),
      name: name,
      classLevel: classLevel,
      language: language,
      stream: stream,
      iconKey: iconKey,
      color: color ?? _defaultSubjectColor,
      createdAt: now,
      updatedAt: now,
    );
    await database.transaction(() async {
      await _insertSubject(owner, subject);
      await _bumpRevision(owner, now);
    });
    return subject;
  }

  @override
  Future<Subject> updateSubject(Subject subject) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final StudySubjectRow? stored = await _subjectRow(owner, subject.id);
    if (stored == null) throw StudyNotFoundException('subject', subject.id);
    _requirePersonal(stored.portableId, 'subject', subject.id);
    // Identity and the platform taxonomy stay as stored; a renamed portable id
    // or family would detach the row from its own cards and sync behaviour.
    final Subject updated = Subject(
      id: subject.id,
      portableId: stored.portableId,
      name: subject.name,
      classLevel: subject.classLevel,
      language: subject.language,
      stream: subject.stream,
      subjectFamily: stored.subjectFamily,
      iconKey: subject.iconKey,
      color: subject.color,
      createdAt: _instant(stored.createdAt),
      updatedAt: now,
    );
    await database.transaction(() async {
      final int count = await _writeSubject(owner, updated);
      if (count != 1) throw StudyNotFoundException('subject', subject.id);
      await _bumpRevision(owner, now);
    });
    return updated;
  }

  @override
  Future<void> setLessonCompleted(
    String lessonId, {
    required bool completed,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final int count =
        await (database.update(database.studyLessons)..where(
              (StudyLessons row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.id.equals(lessonId),
            ))
            .write(
              StudyLessonsCompanion(
                completedAt: Value(completed ? _ms(now) : null),
              ),
            );
    if (count != 1) throw StudyNotFoundException('lesson', lessonId);
  }

  @override
  Future<void> deleteSubject(String subjectId) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final StudySubjectRow? stored = await _subjectRow(owner, subjectId);
    if (stored == null) throw StudyNotFoundException('subject', subjectId);
    _requirePersonal(stored.portableId, 'subject', subjectId);
    await database.transaction(() async {
      // Sessions reference the subject with SET NULL, so they have to go while
      // the link still identifies them.
      await (database.delete(database.studySessions)..where(
            (StudySessions row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.subjectId.equals(subjectId),
          ))
          .go();
      await _detachCardsFromSubject(owner, subjectId);
      final int count =
          await (database.delete(database.studySubjects)..where(
                (StudySubjects row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.id.equals(subjectId),
              ))
              .go();
      if (count != 1) {
        throw StudyNotFoundException('subject', subjectId);
      }
      await _bumpRevision(owner, now);
    });
  }

  @override
  Future<void> deleteOwnerLibrary() async {
    final StudyOwner owner = _owner();
    await database.deleteOwner(
      environmentId: owner.environmentId,
      userId: owner.userId,
    );
  }

  // ---------------------------------------------------------------- imports

  @override
  Future<ImportPlan> planBookImport({
    required CsvDocument document,
    required ImportDefaults defaults,
    required String fingerprint,
  }) async {
    final StudyOwner owner = _owner();
    final LibrarySnapshot snapshot = await _snapshot(owner);
    final int revision = await _revisionValue(owner);
    return planner.planBookImport(
      document: document,
      snapshot: snapshot,
      defaults: defaults,
      now: _now(),
      newId: _newId,
      fingerprint: fingerprint,
      studyRevision: revision,
    );
  }

  @override
  Future<ImportPlan> planCardImport({
    required CsvDocument document,
    required ImportDefaults defaults,
    required String fingerprint,
  }) async {
    final StudyOwner owner = _owner();
    final LibrarySnapshot snapshot = await _snapshot(owner);
    final int revision = await _revisionValue(owner);
    return planner.planCardImport(
      document: document,
      snapshot: snapshot,
      defaults: defaults,
      now: _now(),
      newId: _newId,
      fingerprint: fingerprint,
      studyRevision: revision,
    );
  }

  @override
  Future<void> applyImport(ImportPlan plan) async {
    if (!plan.canApply) {
      throw StateError('The import plan has errors and cannot be applied');
    }
    final StudyOwner owner = _owner();
    await database.transaction(() async {
      final int current = await _revisionValue(owner);
      if (current != plan.studyRevision) {
        throw StaleImportPlanException(
          planRevision: plan.studyRevision,
          currentRevision: current,
        );
      }
      int writes = 0;
      for (final PlannedNode<Subject> node in plan.subjects) {
        if (node.action == PlanAction.create) {
          await _insertSubject(owner, node.value);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeSubject(owner, node.value);
          if (count != 1) {
            throw StudyNotFoundException('subject', node.value.id);
          }
          writes += 1;
        }
      }
      for (final PlannedNode<Book> node in plan.books) {
        if (node.action == PlanAction.create) {
          await _insertBook(owner, node.value);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeBook(owner, node.value);
          if (count != 1) throw StudyNotFoundException('book', node.value.id);
          writes += 1;
        }
      }
      for (final PlannedNode<StudyUnit> node in plan.units) {
        if (node.action == PlanAction.create) {
          await _insertUnit(owner, node.value);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeUnit(owner, node.value);
          if (count != 1) throw StudyNotFoundException('unit', node.value.id);
          writes += 1;
        }
      }
      for (final PlannedNode<Chapter> node in plan.chapters) {
        if (node.action == PlanAction.create) {
          await _insertChapter(owner, node.value);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeChapter(owner, node.value);
          if (count != 1) {
            throw StudyNotFoundException('chapter', node.value.id);
          }
          writes += 1;
        }
      }
      for (final PlannedNode<Lesson> node in plan.lessons) {
        if (node.action == PlanAction.create) {
          await _insertLesson(owner, node.value);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeLesson(owner, node.value);
          if (count != 1) throw StudyNotFoundException('lesson', node.value.id);
          writes += 1;
        }
      }
      for (final PlannedNode<Flashcard> node in plan.cards) {
        if (node.action == PlanAction.create) {
          await _insertCard(owner, node.value);
          await _insertFreshSrs(owner, node.value.id, node.value.createdAt);
          writes += 1;
        } else if (node.action == PlanAction.update) {
          final int count = await _writeCard(owner, node.value);
          if (count != 1) throw StudyNotFoundException('card', node.value.id);
          writes += 1;
        }
      }
      if (writes > 0) await _bumpRevision(owner, _now());
    });
  }

  @override
  Future<String> exportBook(String subjectId) async {
    final StudyOwner owner = _owner();
    final StudySubjectRow? subject = await _subjectRow(owner, subjectId);
    if (subject == null) throw StudyNotFoundException('subject', subjectId);
    return exportStudyLibrary(
      snapshot: await _snapshot(owner),
      subject: _subject(subject),
    );
  }

  @override
  Future<String> exportCards(String subjectId) async {
    final StudyOwner owner = _owner();
    final StudySubjectRow? subject = await _subjectRow(owner, subjectId);
    if (subject == null) throw StudyNotFoundException('subject', subjectId);
    return exportStudyCards(
      snapshot: await _snapshot(owner),
      subject: _subject(subject),
    );
  }

  // ------------------------------------------------------------------ cards

  @override
  Future<List<Flashcard>> listCards(
    String subjectId, {
    String? lessonId,
  }) async {
    final StudyOwner owner = _owner();
    final List<StudyCardRow> rows = await _cardRows(
      owner,
      subjectId: subjectId,
      lessonId: lessonId,
    );
    return rows.map(_card).toList(growable: false);
  }

  @override
  Future<Flashcard?> findCard(String cardId) async {
    final StudyOwner owner = _owner();
    final StudyCardRow? row = await _cardRow(owner, cardId);
    return row == null ? null : _card(row);
  }

  @override
  Future<CardCounts> cardCounts(String subjectId, {String? lessonId}) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final List<StudyCardRow> cards = await _cardRows(
      owner,
      subjectId: subjectId,
      lessonId: lessonId,
    );
    final Map<String, SrsState> states = await _statesFor(owner, cards);
    int fresh = 0;
    int due = 0;
    for (final StudyCardRow card in cards) {
      final SrsState state = states[card.id]!;
      if (state.phase == SrsPhase.fresh) {
        fresh += 1;
      } else if (!state.dueAt.isAfter(now)) {
        due += 1;
      }
    }
    return CardCounts(total: cards.length, fresh: fresh, due: due);
  }

  @override
  Future<Flashcard> createCard({
    required String subjectId,
    required String front,
    required String back,
    String? lessonId,
    String? hint,
    List<String> tags = const <String>[],
    CardSource source = CardSource.manual,
    String? sourceBatchId,
    List<StudyBlock> frontBlocks = const <StudyBlock>[],
    List<StudyBlock> hintBlocks = const <StudyBlock>[],
    List<StudyBlock> backBlocks = const <StudyBlock>[],
    List<SourceRef> sourceRefs = const <SourceRef>[],
    String studyFormat = 'recall',
    List<String> knowledgeKinds = const <String>[],
    String? assessmentAction,
    int contentVersion = 0,
    int contentRevision = 1,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final Flashcard card = Flashcard(
      id: _newId(),
      portableId: _newId(),
      subjectId: subjectId,
      lessonId: lessonId,
      front: front,
      back: back,
      hint: hint,
      tags: tags,
      source: source,
      sourceBatchId: sourceBatchId,
      frontBlocks: frontBlocks,
      hintBlocks: hintBlocks,
      backBlocks: backBlocks,
      sourceRefs: sourceRefs,
      studyFormat: studyFormat,
      knowledgeKinds: knowledgeKinds,
      assessmentAction: assessmentAction,
      contentVersion: contentVersion,
      contentRevision: contentRevision,
      createdAt: now,
      updatedAt: now,
    );
    await database.transaction(() async {
      if (await _subjectRow(owner, subjectId) == null) {
        throw StudyNotFoundException('subject', subjectId);
      }
      if (lessonId != null) {
        await _requireLessonInSubject(owner, lessonId, subjectId);
      }
      await _insertCard(owner, card);
      await _insertFreshSrs(owner, card.id, now);
      await _bumpRevision(owner, now);
    });
    return card;
  }

  @override
  Future<Flashcard> updateCard(Flashcard card) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final StudyCardRow? stored = await _cardRow(owner, card.id);
    if (stored == null) throw StudyNotFoundException('card', card.id);
    // The persisted row decides ownership: a caller cannot pass a managed
    // portable id through a hand-built Flashcard and take over platform content.
    _requirePersonal(stored.portableId, 'card', card.id);
    // A caller that only knows the legacy fields must not wipe the richer
    // representation of a personal card, and the stored portable id is the
    // row's identity: it comes from the database, never from the caller.
    final Flashcard previous = _card(stored);
    final bool rich = card.isRich;
    final Flashcard updated = Flashcard(
      id: card.id,
      portableId: stored.portableId,
      subjectId: card.subjectId,
      lessonId: card.lessonId,
      front: card.front,
      back: card.back,
      hint: card.hint,
      tags: card.tags,
      source: card.source,
      sourceBatchId: card.sourceBatchId,
      frontBlocks: rich ? card.frontBlocks : previous.frontBlocks,
      hintBlocks: rich ? card.hintBlocks : previous.hintBlocks,
      backBlocks: rich ? card.backBlocks : previous.backBlocks,
      sourceRefs: rich ? card.sourceRefs : previous.sourceRefs,
      studyFormat: rich ? card.studyFormat : previous.studyFormat,
      knowledgeKinds: rich ? card.knowledgeKinds : previous.knowledgeKinds,
      assessmentAction: rich
          ? card.assessmentAction
          : previous.assessmentAction,
      contentVersion: rich ? card.contentVersion : previous.contentVersion,
      contentRevision: rich ? card.contentRevision : previous.contentRevision,
      createdAt: card.createdAt,
      updatedAt: now,
    );
    await database.transaction(() async {
      if (await _cardRow(owner, card.id) == null) {
        throw StudyNotFoundException('card', card.id);
      }
      if (updated.lessonId != null) {
        await _requireLessonInSubject(
          owner,
          updated.lessonId!,
          updated.subjectId,
        );
      }
      final int count = await _writeCard(owner, updated);
      if (count != 1) throw StudyNotFoundException('card', card.id);
      await _bumpRevision(owner, now);
    });
    return updated;
  }

  @override
  Future<void> deleteCard(String cardId) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final StudyCardRow? stored = await _cardRow(owner, cardId);
    if (stored == null) throw StudyNotFoundException('card', cardId);
    _requirePersonal(stored.portableId, 'card', cardId);
    await database.transaction(() async {
      final int count =
          await (database.delete(database.studyCards)..where(
                (StudyCards row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.id.equals(cardId),
              ))
              .go();
      if (count != 1) throw StudyNotFoundException('card', cardId);
      await _bumpRevision(owner, now);
    });
  }

  @override
  Future<List<CardWithState>> queue({
    String? subjectId,
    int limit = 20,
    bool includeNew = true,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final List<StudyCardRow> cards = await _cardRows(
      owner,
      subjectId: subjectId,
    );
    if (cards.isEmpty) return const <CardWithState>[];
    await _repairMissingSchedules(owner, cards);
    final Map<String, SrsState> states = await _statesFor(owner, cards);
    final List<StudyCardRow> due = <StudyCardRow>[];
    final List<StudyCardRow> fresh = <StudyCardRow>[];
    for (final StudyCardRow card in cards) {
      final SrsState state = states[card.id]!;
      if (state.phase == SrsPhase.fresh) {
        if (includeNew) fresh.add(card);
      } else if (!state.dueAt.isAfter(now)) {
        due.add(card);
      }
    }
    due.sort((StudyCardRow a, StudyCardRow b) {
      final int byDue = states[a.id]!.dueAt.compareTo(states[b.id]!.dueAt);
      return byDue != 0 ? byDue : a.id.compareTo(b.id);
    });
    fresh.sort((StudyCardRow a, StudyCardRow b) {
      final int byCreated = a.createdAt.compareTo(b.createdAt);
      return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
    });
    final int cap = limit < 1
        ? 1
        : (limit > maxStudySessionCards ? maxStudySessionCards : limit);
    final List<StudyCardRow> selected = <StudyCardRow>[
      ...due,
      ...fresh,
    ].take(cap).toList(growable: false);
    final Map<String, String> titles = await _lessonTitles(owner, selected);
    return selected
        .map((StudyCardRow card) {
          return CardWithState(
            card: _card(card),
            state: states[card.id]!,
            lessonTitle: card.lessonId == null ? null : titles[card.lessonId],
          );
        })
        .toList(growable: false);
  }

  @override
  Future<List<CardWithState>> lessonCards({
    required String subjectId,
    required String lessonId,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final List<StudyCardRow> cards = await _cardRows(
      owner,
      subjectId: subjectId,
      lessonId: lessonId,
    );
    if (cards.isEmpty) return const <CardWithState>[];
    await _repairMissingSchedules(owner, cards);
    final Map<String, SrsState> states = await _statesFor(owner, cards);
    final List<StudyCardRow> due = <StudyCardRow>[];
    final List<StudyCardRow> fresh = <StudyCardRow>[];
    final List<StudyCardRow> later = <StudyCardRow>[];
    for (final StudyCardRow card in cards) {
      final SrsState state = states[card.id]!;
      if (state.phase == SrsPhase.fresh) {
        fresh.add(card);
      } else if (!state.dueAt.isAfter(now)) {
        due.add(card);
      } else {
        later.add(card);
      }
    }
    due.sort((StudyCardRow a, StudyCardRow b) {
      final int byDue = states[a.id]!.dueAt.compareTo(states[b.id]!.dueAt);
      return byDue != 0 ? byDue : a.id.compareTo(b.id);
    });
    fresh.sort((StudyCardRow a, StudyCardRow b) {
      final int byCreated = a.createdAt.compareTo(b.createdAt);
      return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
    });
    later.sort((StudyCardRow a, StudyCardRow b) {
      final int byDue = states[a.id]!.dueAt.compareTo(states[b.id]!.dueAt);
      return byDue != 0 ? byDue : a.id.compareTo(b.id);
    });
    // Every card of the lesson, with no session cap: a lesson round is meant to
    // practise the whole set, and the set is small by design.
    final List<StudyCardRow> selected = <StudyCardRow>[
      ...due,
      ...fresh,
      ...later,
    ];
    final Map<String, String> titles = await _lessonTitles(owner, selected);
    return selected
        .map((StudyCardRow card) {
          return CardWithState(
            card: _card(card),
            state: states[card.id]!,
            lessonTitle: card.lessonId == null ? null : titles[card.lessonId],
          );
        })
        .toList(growable: false);
  }

  @override
  Future<CardWithState?> cardWithState(String cardId) async {
    final StudyOwner owner = _owner();
    final StudyCardRow? card = await _cardRow(owner, cardId);
    if (card == null) return null;
    await _repairMissingSchedules(owner, <StudyCardRow>[card]);
    final SrsStateRow? stored = await _srsRow(owner, cardId);
    final String? lessonTitle = card.lessonId == null
        ? null
        : (await _lessonRow(owner, card.lessonId!))?.title;
    return CardWithState(
      card: _card(card),
      state: stored == null
          ? SrsState.fresh(_instant(card.createdAt))
          : _srs(stored),
      lessonTitle: lessonTitle,
    );
  }

  @override
  Future<StudySession?> activeSession({
    String? subjectId,
    String? lessonId,
  }) async {
    final StudyOwner owner = _owner();
    final StudySessionRow? row =
        await (database.select(database.studySessions)
              ..where(
                (StudySessions session) =>
                    session.environmentId.equals(owner.environmentId) &
                    session.userId.equals(owner.userId) &
                    session.phase.equals('active') &
                    session.subjectId.equalsNullable(subjectId) &
                    session.lessonId.equalsNullable(lessonId),
              )
              ..orderBy(<OrderingTerm Function($StudySessionsTable)>[
                (row) => OrderingTerm.desc(row.updatedAt),
                (row) => OrderingTerm.desc(row.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _session(row);
  }

  @override
  Future<StudySession?> findSession(String id) async {
    final StudyOwner owner = _owner();
    final StudySessionRow? row = await _sessionRow(owner, id);
    return row == null ? null : _session(row);
  }

  @override
  Future<StudySession> startSession({
    String? subjectId,
    String? lessonId,
    List<String>? cardIds,
    bool practiceOnly = false,
    int limit = 20,
  }) async {
    if (lessonId != null && subjectId == null) {
      throw ArgumentError.value(lessonId, 'lessonId', 'needs a subjectId');
    }
    if (cardIds != null && lessonId == null) {
      throw ArgumentError.value(cardIds, 'cardIds', 'needs a lessonId');
    }
    if (practiceOnly && lessonId == null) {
      throw ArgumentError.value(
        practiceOnly,
        'practiceOnly',
        'needs a lessonId',
      );
    }
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    if (subjectId != null && await _subjectRow(owner, subjectId) == null) {
      throw StudyNotFoundException('subject', subjectId);
    }
    final List<CardWithState> cards;
    if (lessonId != null) {
      await _requireLessonInSubject(owner, lessonId, subjectId!);
      final List<CardWithState> all = await lessonCards(
        subjectId: subjectId,
        lessonId: lessonId,
      );
      if (cardIds == null) {
        cards = all;
      } else {
        // A missing id is a card deleted before the repeat started; the run
        // simply practises the ones that still exist, like the frozen queue.
        final Map<String, CardWithState> byId = <String, CardWithState>{
          for (final CardWithState item in all) item.card.id: item,
        };
        cards = <CardWithState>[
          for (final String id in cardIds)
            if (byId[id] != null) byId[id]!,
        ];
      }
    } else {
      cards = await queue(subjectId: subjectId, limit: limit);
    }
    final StudySession session = StudySession(
      id: _newId(),
      subjectId: subjectId,
      lessonId: lessonId,
      practiceOnly: practiceOnly,
      queueCardIds: cards
          .map((CardWithState item) => item.card.id)
          .toList(growable: false),
      cursor: 0,
      reviewedCount: 0,
      againCount: 0,
      createdAt: now,
      updatedAt: now,
    );
    await database.transaction(() async {
      // Only the same scope is replaced: starting a lesson round leaves the
      // subject session (and every other lesson's round) exactly where it was.
      await (database.update(database.studySessions)..where(
            (StudySessions row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.phase.equals('active') &
                (subjectId == null
                    ? row.subjectId.isNull()
                    : row.subjectId.equals(subjectId)) &
                (lessonId == null
                    ? row.lessonId.isNull()
                    : row.lessonId.equals(lessonId)),
          ))
          .write(
            StudySessionsCompanion(
              phase: const Value('finished'),
              updatedAt: Value(_ms(now)),
            ),
          );
      await database
          .into(database.studySessions)
          .insert(
            StudySessionsCompanion.insert(
              environmentId: owner.environmentId,
              userId: owner.userId,
              id: session.id,
              subjectId: Value(subjectId),
              lessonId: Value(lessonId),
              practiceOnly: Value(practiceOnly),
              queueJson: jsonEncode(session.queueCardIds),
              cursor: 0,
              reviewedCount: 0,
              againCount: 0,
              phase: session.isFinished ? 'finished' : 'active',
              createdAt: _ms(now),
              updatedAt: _ms(now),
            ),
          );
    });
    return session;
  }

  @override
  Future<List<SessionRating>> ratingsForSession(String sessionId) async {
    final StudyOwner owner = _owner();
    final List<RatingEventRow> rows =
        await (database.select(database.ratingEvents)
              ..where(
                (RatingEvents row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.sessionId.equals(sessionId),
              )
              ..orderBy(<OrderingTerm Function($RatingEventsTable)>[
                (row) => OrderingTerm.asc(row.appliedAt),
                (row) => OrderingTerm.asc(row.eventId),
              ]))
            .get();
    return <SessionRating>[
      for (final RatingEventRow row in rows)
        SessionRating(
          cardId: row.cardId,
          grade:
              srsGradeFromName(row.grade) ??
              (throw StudyCorruptRowException(
                'rating',
                row.eventId,
                'unknown grade ${row.grade}',
              )),
          appliedAt: _instant(row.appliedAt),
        ),
    ];
  }

  @override
  Future<SrsState> rateCard({
    required String sessionId,
    required String eventId,
    required String cardId,
    required SrsGrade grade,
    required int expectedRevision,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    return database.transaction(() async {
      final StudySessionRow? session = await _sessionRow(owner, sessionId);
      if (session == null) throw StudyNotFoundException('session', sessionId);
      final RatingEventRow? recorded = await _ratingEventRow(owner, eventId);
      if (recorded != null) {
        if (recorded.cardId != cardId || recorded.sessionId != sessionId) {
          throw ArgumentError.value(
            eventId,
            'eventId',
            'is already used for another rating',
          );
        }
        final SrsStateRow? current = await _srsRow(owner, cardId);
        if (current == null) throw StudyNotFoundException('card', cardId);
        return _srs(current);
      }
      if (session.phase == 'finished') {
        throw StateError('Study session $sessionId is already finished');
      }
      final StudyCardRow? card = await _cardRow(owner, cardId);
      if (card == null) throw StudyNotFoundException('card', cardId);
      final SrsStateRow? stored = await _srsRow(owner, cardId);
      final SrsState current = stored == null
          ? SrsState.fresh(_instant(card.createdAt))
          : _srs(stored);
      if (current.revision != expectedRevision) {
        throw SrsConflictException(
          cardId: cardId,
          expected: expectedRevision,
          actual: current.revision,
        );
      }
      final List<String> queueIds = _stringList(
        session.queueJson,
        'session',
        session.id,
        'queue_json',
      );
      int cursor = session.cursor;
      final Set<String> remaining = await _existingCardIds(
        owner,
        queueIds.skip(cursor).toList(growable: false),
      );
      while (cursor < queueIds.length &&
          !remaining.contains(queueIds[cursor])) {
        cursor += 1;
      }
      if (cursor >= queueIds.length) {
        throw StateError(
          'Study session $sessionId has no remaining card $cardId',
        );
      }
      if (queueIds[cursor] != cardId) {
        throw StateError(
          'Card $cardId is not the current card of session $sessionId',
        );
      }
      final SrsState next;
      if (session.practiceOnly) {
        // A repeat pass shows the missed cards again for the summary; the
        // schedule set by the first rating is what stays.
        next = current;
      } else {
        next = SrsScheduler.rate(
          current,
          grade,
          now,
        ).copyWith(revision: expectedRevision + 1);
        await _writeSrs(owner, cardId, next);
      }
      await database
          .into(database.ratingEvents)
          .insert(
            RatingEventsCompanion.insert(
              environmentId: owner.environmentId,
              userId: owner.userId,
              eventId: eventId,
              sessionId: sessionId,
              cardId: cardId,
              expectedRevision: expectedRevision,
              grade: srsGradeName(grade),
              appliedAt: _ms(now),
              resultEase: next.ease,
              resultIntervalDays: next.intervalDays,
              resultReps: next.reps,
              resultLapses: next.lapses,
              resultPhase: srsPhaseName(next.phase),
              resultDueAt: _ms(next.dueAt),
            ),
          );
      final int nextCursor = cursor + 1;
      await (database.update(database.studySessions)..where(
            (StudySessions row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.id.equals(sessionId),
          ))
          .write(
            StudySessionsCompanion(
              cursor: Value(nextCursor),
              reviewedCount: Value(session.reviewedCount + 1),
              againCount: Value(
                session.againCount + (grade == SrsGrade.again ? 1 : 0),
              ),
              phase: Value(
                nextCursor >= queueIds.length ? 'finished' : 'active',
              ),
              updatedAt: Value(_ms(now)),
            ),
          );
      return next;
    });
  }

  @override
  Future<void> endSession(String sessionId) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final int count =
        await (database.update(database.studySessions)..where(
              (StudySessions row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.id.equals(sessionId),
            ))
            .write(
              StudySessionsCompanion(
                phase: const Value('finished'),
                updatedAt: Value(_ms(now)),
              ),
            );
    if (count != 1) throw StudyNotFoundException('session', sessionId);
  }

  // --------------------------------------------------------------- ai study

  @override
  Future<List<CardWithState>> cardsWithState(String subjectId) async {
    final StudyOwner owner = _owner();
    final List<StudyCardRow> rows = await _cardRows(
      owner,
      subjectId: subjectId,
    );
    if (rows.isEmpty) return const <CardWithState>[];
    await _repairMissingSchedules(owner, rows);
    final Map<String, SrsState> states = await _statesFor(owner, rows);
    final Map<String, String> titles = await _lessonTitles(owner, rows);
    final List<StudyCardRow> sorted = List<StudyCardRow>.of(rows)
      ..sort((StudyCardRow a, StudyCardRow b) {
        final int byUpdated = b.updatedAt.compareTo(a.updatedAt);
        return byUpdated != 0 ? byUpdated : a.id.compareTo(b.id);
      });
    return sorted
        .map(
          (StudyCardRow row) => CardWithState(
            card: _card(row),
            state: states[row.id]!,
            lessonTitle: row.lessonId == null ? null : titles[row.lessonId],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<TutorMessage>> tutorMessages(String subjectId) async {
    final StudyOwner owner = _owner();
    final List<TutorMessageRow> rows =
        await (database.select(database.tutorMessages)
              ..where(
                (TutorMessages row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.subjectId.equals(subjectId),
              )
              ..orderBy(<OrderingTerm Function($TutorMessagesTable)>[
                (row) => OrderingTerm.asc(row.createdAt),
                (row) => OrderingTerm.asc(row.id),
              ]))
            .get();
    return rows.map(_tutorMessage).toList(growable: false);
  }

  @override
  Future<TutorMessage> appendTutorMessage({
    required String subjectId,
    required String role,
    required String text,
    required TutorDelivery delivery,
    List<TutorCitation> citations = const <TutorCitation>[],
    String? operationKey,
    String? pinnedLessonId,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final TutorMessage message = TutorMessage(
      id: _newId(),
      subjectId: subjectId,
      role: role,
      text: text,
      citations: citations,
      delivery: delivery,
      createdAt: now,
      operationKey: operationKey,
      pinnedLessonId: pinnedLessonId,
    );
    await database.transaction(() async {
      if (await _subjectRow(owner, subjectId) == null) {
        throw StudyNotFoundException('subject', subjectId);
      }
      if (pinnedLessonId != null) {
        await _requireLessonInSubject(owner, pinnedLessonId, subjectId);
      }
      await database
          .into(database.tutorMessages)
          .insert(
            TutorMessagesCompanion.insert(
              environmentId: owner.environmentId,
              userId: owner.userId,
              id: message.id,
              subjectId: subjectId,
              pinnedLessonId: Value(pinnedLessonId),
              role: role,
              body: text,
              citationsJson: _citationsJson(citations),
              delivery: delivery.name,
              operationKey: Value(operationKey),
              createdAt: _ms(now),
            ),
          );
    });
    return message;
  }

  @override
  Future<void> updateTutorMessage(TutorMessage message) async {
    final StudyOwner owner = _owner();
    final int count =
        await (database.update(database.tutorMessages)..where(
              (TutorMessages row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.id.equals(message.id),
            ))
            .write(
              TutorMessagesCompanion(
                body: Value(message.text),
                citationsJson: Value(_citationsJson(message.citations)),
                delivery: Value(message.delivery.name),
              ),
            );
    if (count != 1) {
      throw StudyNotFoundException('tutor message', message.id);
    }
  }

  @override
  Future<void> savePendingAiOperation({
    required String operationKey,
    required AiFeature feature,
    required Map<String, Object?> request,
    required PendingAiStatus status,
    String? quoteReference,
    String? serverOperationId,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final PendingAiOperationRow? existing = await _pendingRow(
      owner,
      operationKey,
    );
    await database
        .into(database.pendingAiOperations)
        .insertOnConflictUpdate(
          PendingAiOperationsCompanion.insert(
            environmentId: owner.environmentId,
            userId: owner.userId,
            operationKey: operationKey,
            feature: studyPendingFeatureName(feature),
            requestJson: jsonEncode(request),
            quoteReference: Value(quoteReference),
            status: status.name,
            serverOperationId: Value(serverOperationId),
            createdAt: existing == null ? _ms(now) : existing.createdAt,
            updatedAt: _ms(now),
          ),
        );
  }

  @override
  Future<void> updatePendingAiOperation(
    String operationKey, {
    PendingAiStatus? status,
    String? serverOperationId,
    String? serverResultId,
  }) async {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    final int count =
        await (database.update(database.pendingAiOperations)..where(
              (PendingAiOperations row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.operationKey.equals(operationKey),
            ))
            .write(
              PendingAiOperationsCompanion(
                status: status == null
                    ? const Value<String>.absent()
                    : Value(status.name),
                serverOperationId: serverOperationId == null
                    ? const Value<String?>.absent()
                    : Value(serverOperationId),
                serverResultId: serverResultId == null
                    ? const Value<String?>.absent()
                    : Value(serverResultId),
                updatedAt: Value(_ms(now)),
              ),
            );
    if (count != 1) {
      throw StudyNotFoundException('ai operation', operationKey);
    }
  }

  @override
  Future<List<PendingAiOperation>> pendingAiOperations() async {
    final StudyOwner owner = _owner();
    final List<PendingAiOperationRow> rows =
        await (database.select(database.pendingAiOperations)
              ..where(
                (PendingAiOperations row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId),
              )
              ..orderBy(<OrderingTerm Function($PendingAiOperationsTable)>[
                (row) => OrderingTerm.asc(row.createdAt),
                (row) => OrderingTerm.asc(row.operationKey),
              ]))
            .get();
    return rows.map(_pendingOperation).toList(growable: false);
  }

  @override
  Future<PendingAiOperation?> pendingAiOperation(String operationKey) async {
    final StudyOwner owner = _owner();
    final PendingAiOperationRow? row = await _pendingRow(owner, operationKey);
    return row == null ? null : _pendingOperation(row);
  }

  @override
  Future<bool> aiResultApplied(AiFeature feature, String resultId) async {
    final StudyOwner owner = _owner();
    final AppliedAiResultRow? row =
        await (database.select(database.appliedAiResults)..where(
              (AppliedAiResults row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.feature.equals(studyPendingFeatureName(feature)) &
                  row.serverResultId.equals(resultId),
            ))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<List<Flashcard>> applyGeneratedCards({
    required String subjectId,
    required String batchId,
    required List<GeneratedCard> cards,
    required Map<String, String> lessonByChunk,
  }) {
    final StudyOwner owner = _owner();
    final DateTime now = _now();
    return database.transaction<List<Flashcard>>(() async {
      if (await _subjectRow(owner, subjectId) == null) {
        throw StudyNotFoundException('subject', subjectId);
      }
      final AppliedAiResultRow? applied =
          await (database.select(database.appliedAiResults)..where(
                (AppliedAiResults row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.feature.equals(
                      studyPendingFeatureName(AiFeature.flashcards),
                    ) &
                    row.serverResultId.equals(batchId),
              ))
              .getSingleOrNull();
      if (applied != null) return const <Flashcard>[];
      final List<Flashcard> inserted = <Flashcard>[];
      for (final GeneratedCard card in cards) {
        String? lessonId = card.lessonId ?? lessonByChunk[card.chunkId];
        if (lessonId != null &&
            !await _lessonBelongsTo(owner, lessonId, subjectId)) {
          lessonId = null;
        }
        final Flashcard row = Flashcard(
          id: _newId(),
          portableId: _newId(),
          subjectId: subjectId,
          lessonId: lessonId,
          front: card.front,
          back: card.back,
          hint: card.hint,
          tags: card.tags,
          source: CardSource.ai,
          sourceBatchId: batchId,
          frontBlocks: card.frontBlocks,
          hintBlocks: card.hintBlocks,
          backBlocks: card.backBlocks,
          sourceRefs: card.sourceRefs,
          studyFormat: card.studyFormat,
          knowledgeKinds: card.knowledgeKinds,
          assessmentAction: card.assessmentAction,
          contentVersion: card.contentVersion,
          createdAt: now,
          updatedAt: now,
        );
        await _insertCard(owner, row);
        await _insertFreshSrs(owner, row.id, now);
        inserted.add(row);
      }
      await database
          .into(database.appliedAiResults)
          .insert(
            AppliedAiResultsCompanion.insert(
              environmentId: owner.environmentId,
              userId: owner.userId,
              feature: studyPendingFeatureName(AiFeature.flashcards),
              serverResultId: batchId,
              state: 'applied',
              appliedAt: _ms(now),
            ),
          );
      await _bumpRevision(owner, now);
      return inserted;
    });
  }

  Future<PendingAiOperationRow?> _pendingRow(
    StudyOwner owner,
    String operationKey,
  ) =>
      (database.select(database.pendingAiOperations)..where(
            (PendingAiOperations row) =>
                row.environmentId.equals(owner.environmentId) &
                row.userId.equals(owner.userId) &
                row.operationKey.equals(operationKey),
          ))
          .getSingleOrNull();

  Future<bool> _lessonBelongsTo(
    StudyOwner owner,
    String lessonId,
    String subjectId,
  ) async {
    final StudyLessonRow? lesson = await _lessonRow(owner, lessonId);
    if (lesson == null) return false;
    final StudyChapterRow? chapter = await _chapterRow(owner, lesson.chapterId);
    if (chapter == null) return false;
    final StudyUnitRow? unit = await _unitRow(owner, chapter.unitId);
    if (unit == null) return false;
    final StudyBookRow? book = await _bookRow(owner, unit.bookId);
    return book != null && book.subjectId == subjectId;
  }

  Future<Set<String>> _existingCardIds(
    StudyOwner owner,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const <String>{};
    final List<StudyCardRow> rows = await _cardRows(owner, ids: ids);
    return rows.map((StudyCardRow row) => row.id).toSet();
  }
}
