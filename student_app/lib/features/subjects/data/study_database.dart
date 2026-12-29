/// The durable study database: books, lessons, cards, scheduling history, tutor
/// conversations and AI operation markers, all owned by an account.
///
/// This database is deliberately separate from the disposable cache database.
/// Nothing here is wiped by logout, expiry or "clear cache"; only the student's
/// explicit delete action removes rows. Every table carries `environmentId` and
/// `userId`, and parent links are composite foreign keys over those columns, so
/// a row can never point at another account's parent even by mistake.
library;

import 'package:drift/drift.dart';

import '../../../core/storage/study_connection.dart';

part 'study_database.g.dart';

// Value checks live in the table-level `customConstraints` lists on purpose:
// drift's code generator replaces column definitions with its own and silently
// drops a column-level `.customConstraint(constVariable)` (drift_dev can only
// resolve a literal there), which would leave the CHECK absent from the DDL.

@TableIndex(
  name: 'study_subjects_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_subjects_by_owner',
  columns: <Object>{#environmentId, #userId},
)
@DataClassName('StudySubjectRow')
class StudySubjects extends Table {
  @override
  String get tableName => 'study_subjects';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get name => text()();
  TextColumn get classLevel => text()();
  TextColumn get stream => text().nullable()();
  TextColumn get language => text()();
  TextColumn get iconKey => text()();
  IntColumn get color => integer()();

  /// Shared curriculum family from the platform; 'general' for the student's
  /// own subjects and for rows written before the family existed.
  TextColumn get subjectFamily =>
      text().withDefault(const Constant('general'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    "CHECK (class_level IN ('1','2','3'))",
    "CHECK (language IN ('ar','en'))",
  ];
}

@TableIndex(
  name: 'study_books_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_books_by_subject',
  columns: <Object>{#environmentId, #userId, #subjectId},
)
@DataClassName('StudyBookRow')
class StudyBooks extends Table {
  @override
  String get tableName => 'study_books';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get subjectId => text()();
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();
  TextColumn get edition => text().nullable()();
  TextColumn get publisher => text().nullable()();
  IntColumn get year => integer().nullable()();
  IntColumn get totalPages => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, subject_id) '
        'REFERENCES study_subjects (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (year IS NULL OR year BETWEEN 1000 AND 9999)',
    'CHECK (total_pages IS NULL OR total_pages >= 1)',
  ];
}

@TableIndex(
  name: 'study_units_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_units_by_book',
  columns: <Object>{#environmentId, #userId, #bookId, #position},
)
@DataClassName('StudyUnitRow')
class StudyUnits extends Table {
  @override
  String get tableName => 'study_units';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get bookId => text()();
  TextColumn get title => text()();
  IntColumn get position => integer()();
  TextColumn get description => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, book_id) '
        'REFERENCES study_books (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (position >= 0)',
  ];
}

@TableIndex(
  name: 'study_chapters_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_chapters_by_unit',
  columns: <Object>{#environmentId, #userId, #unitId, #position},
)
@DataClassName('StudyChapterRow')
class StudyChapters extends Table {
  @override
  String get tableName => 'study_chapters';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get unitId => text()();
  TextColumn get title => text()();
  IntColumn get position => integer()();
  BoolColumn get isImplicit => boolean()();
  IntColumn get pageStart => integer().nullable()();
  IntColumn get pageEnd => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, unit_id) '
        'REFERENCES study_units (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (position >= 0)',
    'CHECK (page_start IS NULL OR page_start >= 1)',
    'CHECK (page_end IS NULL OR (page_start IS NOT NULL AND page_end >= page_start))',
  ];
}

@TableIndex(
  name: 'study_lessons_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_lessons_by_chapter',
  columns: <Object>{#environmentId, #userId, #chapterId, #position},
)
@DataClassName('StudyLessonRow')
class StudyLessons extends Table {
  @override
  String get tableName => 'study_lessons';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get chapterId => text()();
  TextColumn get title => text()();
  IntColumn get position => integer()();
  IntColumn get pageStart => integer().nullable()();
  IntColumn get pageEnd => integer().nullable()();
  TextColumn get content => text()();
  TextColumn get topicKeysJson => text()();
  TextColumn get pageSegmentsJson => text()();

  /// Ordered lesson parts from the shared contract; '[]' on a plain lesson.
  TextColumn get partsJson => text().withDefault(const Constant('[]'))();
  IntColumn get contentVersion => integer().withDefault(const Constant(0))();

  /// The student's own identifier for this lesson, when their file carried one.
  TextColumn get externalId => text().nullable()();
  IntColumn get revision => integer()();
  IntColumn get completedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, chapter_id) '
        'REFERENCES study_chapters (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (position >= 0)',
    'CHECK (revision >= 1)',
    'CHECK (page_start IS NULL OR page_start >= 1)',
    'CHECK (page_end IS NULL OR (page_start IS NOT NULL AND page_end >= page_start))',
  ];
}

@TableIndex(
  name: 'study_cards_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_cards_by_subject',
  columns: <Object>{#environmentId, #userId, #subjectId},
)
@TableIndex(
  name: 'study_cards_by_lesson',
  columns: <Object>{#environmentId, #userId, #lessonId},
)
@DataClassName('StudyCardRow')
class StudyCards extends Table {
  @override
  String get tableName => 'study_cards';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get subjectId => text()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get front => text()();
  TextColumn get back => text()();
  TextColumn get hint => text().nullable()();
  TextColumn get tagsJson => text()();
  TextColumn get source => text()();
  TextColumn get sourceBatchId => text().nullable()();

  /// Rich card content from the shared contract. The legacy columns above stay
  /// authoritative when these are empty, so old cards keep working untouched.
  TextColumn get frontBlocksJson => text().withDefault(const Constant('[]'))();
  TextColumn get hintBlocksJson => text().withDefault(const Constant('[]'))();
  TextColumn get backBlocksJson => text().withDefault(const Constant('[]'))();
  TextColumn get sourceRefsJson => text().withDefault(const Constant('[]'))();
  TextColumn get studyFormat => text().withDefault(const Constant('recall'))();
  TextColumn get knowledgeKindsJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get assessmentAction => text().nullable()();
  IntColumn get contentVersion => integer().withDefault(const Constant(0))();
  IntColumn get contentRevision => integer().withDefault(const Constant(1))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, subject_id) '
        'REFERENCES study_subjects (environment_id, user_id, id) ON DELETE CASCADE',
    'FOREIGN KEY (environment_id, user_id, lesson_id) '
        'REFERENCES study_lessons (environment_id, user_id, id) ON DELETE SET NULL',
    "CHECK (source IN ('manual','csv','ai'))",
  ];
}

/// The textbook's own exercises for a synced lesson. Visible fields only: a key,
/// model answer or rubric never reaches the device, so no offline copy can leak
/// one and marking always belongs to the server.
@TableIndex(
  name: 'study_exercises_owner_id',
  columns: <Object>{#environmentId, #userId, #id},
  unique: true,
)
@TableIndex(
  name: 'study_exercises_by_lesson',
  columns: <Object>{#environmentId, #userId, #lessonId, #position},
)
@DataClassName('StudyExerciseRow')
class StudyExercises extends Table {
  @override
  String get tableName => 'study_exercises';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get portableId => text()();
  TextColumn get lessonId => text()();
  TextColumn get partId => text().nullable()();
  IntColumn get position => integer()();
  TextColumn get type => text()();
  // `text` is drift's own column builder on Table, so the prompt column is
  // stored as `prompt_text` and mapped to the exercise's text in the entity.
  TextColumn get promptText => text().named('text')();
  TextColumn get stimulusText => text().nullable()();
  TextColumn get optionsJson => text()();
  RealColumn get marks => real()();
  TextColumn get markingMethod => text()();
  IntColumn get contentRevision => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'UNIQUE (environment_id, user_id, portable_id)',
    'FOREIGN KEY (environment_id, user_id, lesson_id) '
        'REFERENCES study_lessons (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (position >= 0)',
    'CHECK (marks > 0)',
    'CHECK (content_revision >= 1)',
    "CHECK (type IN ('mcq','true_false','fill_blank','short_answer','essay'))",
  ];
}

@TableIndex(
  name: 'srs_due',
  columns: <Object>{#environmentId, #userId, #phase, #dueAt},
)
@DataClassName('SrsStateRow')
class SrsStates extends Table {
  @override
  String get tableName => 'srs_states';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get cardId => text()();
  RealColumn get ease => real()();
  IntColumn get intervalDays => integer()();
  IntColumn get reps => integer()();
  IntColumn get lapses => integer()();
  TextColumn get phase => text()();
  IntColumn get dueAt => integer()();
  IntColumn get lastReviewedAt => integer().nullable()();

  /// Bumped on every applied rating so a retried or duplicated request can be
  /// recognised instead of rating the same card twice.
  IntColumn get revision => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    cardId,
  };

  @override
  List<String> get customConstraints => <String>[
    'FOREIGN KEY (environment_id, user_id, card_id) '
        'REFERENCES study_cards (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (ease BETWEEN 1.3 AND 3.0)',
    'CHECK (interval_days >= 0)',
    'CHECK (reps >= 0)',
    'CHECK (lapses >= 0)',
    'CHECK (revision >= 0)',
    "CHECK (phase IN ('new','learning','review'))",
  ];
}

@TableIndex(
  name: 'study_sessions_by_owner',
  columns: <Object>{#environmentId, #userId, #updatedAt},
)
@DataClassName('StudySessionRow')
class StudySessions extends Table {
  @override
  String get tableName => 'study_sessions';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get subjectId => text().nullable()();

  /// Set when the run practises one lesson's cards; null for the subject and
  /// all-subject runs. No foreign key: SQLite cannot add one to an existing
  /// table, and a deleted lesson only ends the run, it does not corrupt it.
  TextColumn get lessonId => text().nullable()();

  /// The repeat-the-missed pass: ratings are recorded for the summary but do
  /// not touch the review schedule.
  BoolColumn get practiceOnly => boolean().withDefault(const Constant(false))();

  /// The queue is frozen when the session starts so a card added mid-session
  /// cannot be rated twice or skipped by accident.
  TextColumn get queueJson => text()();
  IntColumn get cursor => integer()();
  IntColumn get reviewedCount => integer()();
  IntColumn get againCount => integer()();
  TextColumn get phase => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'FOREIGN KEY (environment_id, user_id, subject_id) '
        'REFERENCES study_subjects (environment_id, user_id, id) ON DELETE SET NULL',
    'CHECK (cursor >= 0)',
    'CHECK (reviewed_count >= 0)',
    'CHECK (again_count >= 0)',
    "CHECK (phase IN ('active','finished'))",
  ];
}

@TableIndex(
  name: 'rating_events_by_card',
  columns: <Object>{#environmentId, #userId, #cardId},
)
@DataClassName('RatingEventRow')
class RatingEvents extends Table {
  @override
  String get tableName => 'rating_events';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();

  /// Supplied by the caller, so replaying the same rating event is a no-op even
  /// after a crash between the state write and the session advance.
  TextColumn get eventId => text()();
  TextColumn get sessionId => text()();
  TextColumn get cardId => text()();

  /// The schedule revision the rating was computed against.
  IntColumn get expectedRevision => integer()();
  TextColumn get grade => text()();
  IntColumn get appliedAt => integer()();

  RealColumn get resultEase => real()();
  IntColumn get resultIntervalDays => integer()();
  IntColumn get resultReps => integer()();
  IntColumn get resultLapses => integer()();
  TextColumn get resultPhase => text()();
  IntColumn get resultDueAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    eventId,
  };

  @override
  List<String> get customConstraints => <String>[
    'FOREIGN KEY (environment_id, user_id, card_id) '
        'REFERENCES study_cards (environment_id, user_id, id) ON DELETE CASCADE',
    'CHECK (expected_revision >= 0)',
    'CHECK (result_interval_days >= 0)',
    'CHECK (result_reps >= 0)',
    'CHECK (result_lapses >= 0)',
    'CHECK (result_ease BETWEEN 1.3 AND 3.0)',
    "CHECK (grade IN ('again','hard','good','easy'))",
    "CHECK (result_phase IN ('new','learning','review'))",
  ];
}

@TableIndex(
  name: 'tutor_messages_by_subject',
  columns: <Object>{#environmentId, #userId, #subjectId, #createdAt},
)
@DataClassName('TutorMessageRow')
class TutorMessages extends Table {
  @override
  String get tableName => 'tutor_messages';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get id => text()();
  TextColumn get subjectId => text()();
  TextColumn get pinnedLessonId => text().nullable()();

  /// 'user' | 'assistant'
  TextColumn get role => text()();
  TextColumn get body => text()();
  TextColumn get citationsJson => text()();
  TextColumn get delivery => text()();
  TextColumn get operationKey => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    id,
  };

  @override
  List<String> get customConstraints => <String>[
    'FOREIGN KEY (environment_id, user_id, subject_id) '
        'REFERENCES study_subjects (environment_id, user_id, id) ON DELETE CASCADE',
    'FOREIGN KEY (environment_id, user_id, pinned_lesson_id) '
        'REFERENCES study_lessons (environment_id, user_id, id) ON DELETE SET NULL',
    "CHECK (role IN ('user','assistant'))",
    "CHECK (delivery IN ('pending','sent','failed','abandoned'))",
  ];
}

/// Submitted AI work that has not been applied locally yet. The request is
/// stored as the exact snapshot that was submitted, so recovery replays the same
/// operation key rather than rebuilding a different request.
@TableIndex(
  name: 'pending_ai_by_status',
  columns: <Object>{#environmentId, #userId, #status},
)
@DataClassName('PendingAiOperationRow')
class PendingAiOperations extends Table {
  @override
  String get tableName => 'pending_ai_operations';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get operationKey => text()();

  /// 'practice' | 'tutor' | 'cards'
  TextColumn get feature => text()();
  TextColumn get requestJson => text()();
  TextColumn get quoteReference => text().nullable()();
  TextColumn get status => text()();
  TextColumn get serverOperationId => text().nullable()();
  TextColumn get serverResultId => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    operationKey,
  };

  @override
  List<String> get customConstraints => <String>[
    "CHECK (status IN ('submitted','ready','applied','failed','abandoned'))",
    "CHECK (feature IN ('practice','tutor','cards'))",
  ];
}

/// Owner-unique marker that a server result was already applied, so a replayed
/// result cannot create the content a second time — and cannot resurrect it
/// after the student deliberately deleted it.
@TableIndex(
  name: 'applied_ai_by_owner',
  columns: <Object>{#environmentId, #userId, #feature, #serverResultId},
  unique: true,
)
@DataClassName('AppliedAiResultRow')
class AppliedAiResults extends Table {
  @override
  String get tableName => 'applied_ai_results';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get feature => text()();
  TextColumn get serverResultId => text()();

  /// 'applied' | 'deleted'
  TextColumn get state => text()();
  IntColumn get appliedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    feature,
    serverResultId,
  };
}

/// Per-owner revision counter. Every applied write bumps it, so an import plan
/// built against revision N is refused once the library has moved past N.
@DataClassName('StudyLibraryMetaRow')
class StudyLibraryMeta extends Table {
  @override
  String get tableName => 'study_library_meta';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  IntColumn get revision => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{environmentId, userId};

  @override
  List<String> get customConstraints => <String>['CHECK (revision >= 0)'];
}

/// One verified offline binary. The path is absolute because the app support
/// directory is stable per install; a row whose file disappeared is treated as
/// missing and re-downloaded instead of being rendered as a broken figure.
@TableIndex(
  name: 'study_downloads_by_owner_subject',
  columns: <Object>{#environmentId, #userId, #subjectId},
)
@DataClassName('StudyDownloadRow')
class StudyDownloads extends Table {
  @override
  String get tableName => 'study_downloads';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get subjectId => text()();
  TextColumn get releaseId => text()();
  TextColumn get assetId => text()();
  TextColumn get kind => text()();
  TextColumn get mime => text()();
  TextColumn get sha256 => text()();
  IntColumn get bytes => integer()();
  TextColumn get path => text()();
  IntColumn get downloadedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    subjectId,
    releaseId,
    assetId,
  };

  @override
  List<String> get customConstraints => <String>['CHECK (bytes >= 0)'];
}

/// Sanitised rich figures (inline SVG, HTML or interactive documents) that a
/// subject's lessons, cards and exercises refer to with `[[fig:key]]`. Rows are
/// written by library sync and read offline; the server remains the source of
/// truth, so a figure the admin removed disappears on the next sync.
@TableIndex(
  name: 'study_figures_owner_key',
  columns: <Object>{#environmentId, #userId, #subjectId, #figureKey},
  unique: true,
)
@TableIndex(
  name: 'study_figures_by_subject',
  columns: <Object>{#environmentId, #userId, #subjectId},
)
@DataClassName('StudyFigureRow')
class StudyFigures extends Table {
  @override
  String get tableName => 'study_figures';

  TextColumn get environmentId => text()();
  TextColumn get userId => text()();
  TextColumn get subjectId => text()();
  TextColumn get figureKey => text()();
  TextColumn get format => text()();
  TextColumn get content => text()();
  TextColumn get title => text().nullable()();
  TextColumn get altText => text().nullable()();
  TextColumn get caption => text().nullable()();
  TextColumn get display => text()();
  IntColumn get contentVersion => integer()();
  TextColumn get checksum => text().nullable()();
  TextColumn get targetsJson => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    environmentId,
    userId,
    subjectId,
    figureKey,
  };

  @override
  List<String> get customConstraints => <String>[
    'FOREIGN KEY (environment_id, user_id, subject_id) '
        'REFERENCES study_subjects (environment_id, user_id, id) ON DELETE CASCADE',
    "CHECK (format IN ('svg','html','interactive'))",
    "CHECK (display IN ('full','inline','zoomable'))",
  ];
}

@DriftDatabase(
  tables: <Type>[
    StudySubjects,
    StudyBooks,
    StudyUnits,
    StudyChapters,
    StudyLessons,
    StudyExercises,
    StudyCards,
    SrsStates,
    StudySessions,
    RatingEvents,
    TutorMessages,
    PendingAiOperations,
    AppliedAiResults,
    StudyLibraryMeta,
    StudyDownloads,
    StudyFigures,
  ],
)
class StudyDatabase extends _$StudyDatabase {
  StudyDatabase(super.executor);

  StudyDatabase.open() : super(openStudyConnection());

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // A study library cannot be rebuilt from the server, so there is no
      // destructive fallback: every version step has to be written out here.
      // Rich content arrived in 2 as additive columns with defaults, so rows
      // written by version 1 keep every id, schedule and completion mark.
      if (from < 2) {
        await m.addColumn(studySubjects, studySubjects.subjectFamily);
        await m.addColumn(studyLessons, studyLessons.partsJson);
        await m.addColumn(studyLessons, studyLessons.contentVersion);
        await m.addColumn(studyCards, studyCards.frontBlocksJson);
        await m.addColumn(studyCards, studyCards.hintBlocksJson);
        await m.addColumn(studyCards, studyCards.backBlocksJson);
        await m.addColumn(studyCards, studyCards.sourceRefsJson);
        await m.addColumn(studyCards, studyCards.studyFormat);
        await m.addColumn(studyCards, studyCards.knowledgeKindsJson);
        await m.addColumn(studyCards, studyCards.assessmentAction);
        await m.addColumn(studyCards, studyCards.contentVersion);
        await m.addColumn(studyCards, studyCards.contentRevision);
      }
      // 3 adds the textbook exercises as a new table, so a version 2 library
      // keeps every row it already had and simply gains an empty table.
      if (from < 3) {
        await m.createTable(studyExercises);
      }
      // 4 adds staged downloads. Files stay on disk; only their bookkeeping
      // arrives, so an upgrade never touches a student's lessons or cards.
      if (from < 4) {
        await m.createTable(studyDownloads);
      }
      // 5 scopes a session to one lesson and marks practice passes. Both are
      // additive with defaults, so an active session simply keeps running as a
      // subject-level run.
      if (from < 5) {
        await m.addColumn(studySessions, studySessions.lessonId);
        await m.addColumn(studySessions, studySessions.practiceOnly);
      }
      // 6 adds the figures library. Nothing existing is touched: a version 5
      // library keeps every row and gains an empty figures table that the next
      // sync fills.
      if (from < 6) {
        await m.createTable(studyFigures);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Deletes one account's study library in a single transaction. Rows cascade
  /// from the subject rows; the meta row and any owner-scoped markers go too.
  Future<void> deleteOwner({
    required String environmentId,
    required String userId,
  }) async {
    await transaction(() async {
      await (delete(studySubjects)..where(
            (StudySubjects row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(studySessions)..where(
            (StudySessions row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(ratingEvents)..where(
            (RatingEvents row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(pendingAiOperations)..where(
            (PendingAiOperations row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(appliedAiResults)..where(
            (AppliedAiResults row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(studyLibraryMeta)..where(
            (StudyLibraryMeta row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
      await (delete(studyDownloads)..where(
            (StudyDownloads row) =>
                row.environmentId.equals(environmentId) &
                row.userId.equals(userId),
          ))
          .go();
    });
  }
}
