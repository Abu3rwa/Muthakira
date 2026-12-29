/// Repository contracts for the durable study library.
///
/// Every method works on the signed-in account behind [StudyAccess]; there is no
/// anonymous fallback and no method takes an owner from the caller. Screens and
/// controllers depend on these interfaces, never on the sqlite implementation.
library;

import 'import_model.dart';
import 'srs.dart';
import 'study_blocks.dart';
import 'study_csv.dart';
import 'study_entities.dart';
import 'study_figure.dart';
import 'study_library_sync.dart';
import 'study_session.dart';

class StudyNotFoundException implements Exception {
  const StudyNotFoundException(this.entity, this.id);

  final String entity;
  final String id;

  @override
  String toString() => 'StudyNotFoundException: $entity "$id"';
}

/// A rating arrived against a schedule that has already moved on. The caller has
/// to re-read the card instead of applying a stale transition.
class SrsConflictException implements Exception {
  const SrsConflictException({
    required this.cardId,
    required this.expected,
    required this.actual,
  });

  final String cardId;
  final int expected;
  final int actual;

  @override
  String toString() =>
      'SrsConflictException: card $cardId expected revision $expected, found $actual';
}

/// The library changed between preview and apply, so the plan is refused before
/// writing anything.
class StaleImportPlanException implements Exception {
  const StaleImportPlanException({
    required this.planRevision,
    required this.currentRevision,
  });

  final int planRevision;
  final int currentRevision;

  @override
  String toString() =>
      'StaleImportPlanException: plan built at revision $planRevision, library is at $currentRevision';
}

/// A stored row failed its own integrity expectations (bad JSON, unknown enum).
class StudyCorruptRowException implements Exception {
  const StudyCorruptRowException(this.entity, this.id, this.detail);

  final String entity;
  final String id;
  final String detail;

  @override
  String toString() => 'StudyCorruptRowException: $entity "$id": $detail';
}

/// Platform-provided content is read-only on the device. Sync may replace it;
/// the student's editing and deleting paths may not.
class ManagedContentException implements Exception {
  const ManagedContentException(this.entity, this.id);

  final String entity;
  final String id;

  @override
  String toString() =>
      'ManagedContentException: $entity "$id" is provided by the platform';
}

abstract class StudyLibraryRepository {
  /// Pulls the school's published subjects into the local database. Students
  /// can only read subjects; creation and import belong to the admin dashboard.
  Future<LibrarySyncResult> syncLibrary();

  Future<List<Subject>> listSubjects();

  Future<Subject?> findSubject(String id);

  Future<SubjectStats> statsFor(String subjectId);

  Future<List<Book>> listBooks(String subjectId);

  /// Every book of the subject with its units, chapters and lessons. Book
  /// headings stay separate because a subject may hold several books.
  Future<List<BookTree>> treesFor(String subjectId);

  Future<Lesson?> findLesson(String lessonId);

  /// Resolves a synced lesson by the id the platform uses in citations,
  /// stored locally as `srv:<id>`.
  Future<Lesson?> findLessonByPortableId(String portableId);

  Future<LessonLocation?> locateLesson(String lessonId);

  /// The published textbook exercises for one lesson, in the order the admin
  /// arranged them. The device copy never holds keys, model answers or
  /// criteria: marking always belongs to the server.
  Future<List<LessonExercise>> exercisesForLesson(String lessonId);

  /// One sanitised figure of a subject, resolved offline. Null when the subject
  /// does not publish that key, which is how a removed figure disappears.
  Future<StudyFigure?> figure(String subjectId, String figureKey);

  /// Exercise counts keyed by lesson id for the whole subject, so a lesson row
  /// shows how much practice it carries without loading every exercise.
  Future<Map<String, int>> exerciseCountsFor(String subjectId);

  /// The whole owner's library in the shape the planner and exporter expect.
  Future<LibrarySnapshot> snapshot();

  /// Changes whenever the library's structure or content changes. A preview
  /// carries the value it was built against.
  Future<int> revision();

  Future<Subject> createSubject({
    required String name,
    required String classLevel,
    required String language,
    String? stream,
    String iconKey = 'book',
    int? color,
  });

  Future<Subject> updateSubject(Subject subject);

  /// Completion is a study signal, not a structural change: it does not bump the
  /// library revision, because a plan built before it still applies correctly.
  Future<void> setLessonCompleted(String lessonId, {required bool completed});

  /// Removes the subject, its books, units, chapters, lessons, cards, schedules,
  /// rating history, tutor history and sessions in one transaction.
  Future<void> deleteSubject(String subjectId);

  Future<void> deleteOwnerLibrary();

  Future<ImportPlan> planBookImport({
    required CsvDocument document,
    required ImportDefaults defaults,
    required String fingerprint,
  });

  Future<ImportPlan> planCardImport({
    required CsvDocument document,
    required ImportDefaults defaults,
    required String fingerprint,
  });

  /// Applies a plan atomically. Throws [StaleImportPlanException] when the
  /// library moved since the plan was built, and rolls back on any failure.
  Future<void> applyImport(ImportPlan plan);

  Future<String> exportBook(String subjectId);

  Future<String> exportCards(String subjectId);
}

abstract class StudyCardRepository {
  Future<List<Flashcard>> listCards(String subjectId, {String? lessonId});

  Future<Flashcard?> findCard(String cardId);

  Future<CardCounts> cardCounts(String subjectId, {String? lessonId});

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
  });

  Future<Flashcard> updateCard(Flashcard card);

  Future<void> deleteCard(String cardId);

  /// Due cards first, then new ones, each in a deterministic order.
  Future<List<CardWithState>> queue({
    String? subjectId,
    int limit = 20,
    bool includeNew = true,
  });

  /// Every card of one lesson, due first, then new, then the ones scheduled
  /// later. A lesson round never drops a card just because it is not due yet.
  Future<List<CardWithState>> lessonCards({
    required String subjectId,
    required String lessonId,
  });

  Future<CardWithState?> cardWithState(String cardId);

  /// The newest unfinished session in the same scope: no lesson means the
  /// subject (or all-subject) run, a lesson id means that lesson's round only.
  Future<StudySession?> activeSession({String? subjectId, String? lessonId});

  Future<StudySession?> findSession(String id);

  /// Starts a frozen run.
  ///
  /// With [lessonId] the queue is every card of that lesson, or exactly
  /// [cardIds] when given (the repeat pass). [practiceOnly] records ratings
  /// for the summary without changing the review schedule. Sessions in other
  /// scopes keep running: a lesson round never replaces a subject session.
  Future<StudySession> startSession({
    String? subjectId,
    String? lessonId,
    List<String>? cardIds,
    bool practiceOnly = false,
    int limit = 20,
  });

  /// The ratings applied in one session, in application order.
  Future<List<SessionRating>> ratingsForSession(String sessionId);

  /// Applies one rating and advances the session in the same transaction.
  ///
  /// The same [eventId] is a no-op, so a retry after a crash cannot rate twice;
  /// a different event with a stale [expectedRevision] throws
  /// [SrsConflictException] instead of applying a transition to the wrong state.
  /// A practice-only session records the rating for the summary but leaves the
  /// schedule alone.
  Future<SrsState> rateCard({
    required String sessionId,
    required String eventId,
    required String cardId,
    required SrsGrade grade,
    required int expectedRevision,
  });

  Future<void> endSession(String sessionId);
}
