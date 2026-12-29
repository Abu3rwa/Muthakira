/// Immutable study entities shared by the CSV engine, the local database and the
/// screens. Content direction is independent of the app locale, so text fields
/// keep their original script and are rendered through `ContentText`.
library;

import 'srs.dart';
import 'study_blocks.dart';

enum CardSource { manual, csv, ai }

CardSource cardSourceFromName(String value) => switch (value) {
  'csv' => CardSource.csv,
  'ai' => CardSource.ai,
  _ => CardSource.manual,
};

String cardSourceName(CardSource source) => source.name;

/// How much of a lesson the AI tools can actually use.
enum LessonEvidence { none, rangeOnly, text, paginatedText }

class Subject {
  const Subject({
    required this.id,
    required this.portableId,
    required this.name,
    required this.classLevel,
    required this.language,
    required this.iconKey,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.stream,
    this.subjectFamily = 'general',
  });

  final String id;

  /// Stable identifier written to CSV exports so a re-import binds to this row
  /// instead of matching on a title that may later change.
  final String portableId;
  final String name;

  /// '1' | '2' | '3' — the same shape the materials API expects.
  final String classLevel;
  final String language;
  final String? stream;

  /// Shared curriculum family ('biology', 'mathematics', …) from the platform.
  /// Student-created subjects keep 'general'.
  final String subjectFamily;
  final String iconKey;
  final int color;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isManaged => portableId.startsWith(managedPortablePrefix);

  /// The platform's subject id. Server calls (activities) must use this, never
  /// the local row id, which this device generated. Null for a student's own
  /// subject, which the platform does not know.
  String? get librarySubjectId =>
      isManaged ? portableId.substring(managedPortablePrefix.length) : null;

  Subject copyWith({
    String? name,
    String? classLevel,
    String? language,
    String? stream,
    String? subjectFamily,
    String? iconKey,
    int? color,
    DateTime? updatedAt,
  }) => Subject(
    id: id,
    portableId: portableId,
    name: name ?? this.name,
    classLevel: classLevel ?? this.classLevel,
    language: language ?? this.language,
    stream: stream ?? this.stream,
    subjectFamily: subjectFamily ?? this.subjectFamily,
    iconKey: iconKey ?? this.iconKey,
    color: color ?? this.color,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class Book {
  const Book({
    required this.id,
    required this.portableId,
    required this.subjectId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.author,
    this.edition,
    this.publisher,
    this.year,
    this.totalPages,
  });

  final String id;
  final String portableId;
  final String subjectId;
  final String title;
  final String? author;
  final String? edition;
  final String? publisher;
  final int? year;
  final int? totalPages;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class StudyUnit {
  const StudyUnit({
    required this.id,
    required this.portableId,
    required this.bookId,
    required this.title,
    required this.position,
    this.description,
  });

  final String id;
  final String portableId;
  final String bookId;
  final String title;
  final int position;
  final String? description;
}

class Chapter {
  const Chapter({
    required this.id,
    required this.portableId,
    required this.unitId,
    required this.title,
    required this.position,
    required this.isImplicit,
    this.pageStart,
    this.pageEnd,
  });

  final String id;
  final String portableId;
  final String unitId;
  final String title;
  final int position;

  /// True when the book has no chapter layer and this row was created to hang
  /// lessons off a unit. The UI collapses the layer by this flag, never by
  /// comparing titles.
  final bool isImplicit;
  final int? pageStart;
  final int? pageEnd;
}

class PageSegment {
  const PageSegment({required this.page, required this.text});

  final int page;
  final String text;

  Map<String, Object?> toJson() => <String, Object?>{
    'page': page,
    'text': text,
  };

  static PageSegment? fromJson(Object? value) {
    if (value is! Map) return null;
    final Object? page = value['page'];
    final Object? text = value['text'];
    if (page is! num || text is! String) return null;
    return PageSegment(page: page.round(), text: text);
  }
}

class Lesson {
  const Lesson({
    required this.id,
    required this.portableId,
    required this.chapterId,
    required this.title,
    required this.position,
    required this.content,
    required this.topicKeys,
    required this.pageSegments,
    required this.revision,
    this.parts = const <LessonPart>[],
    this.contentVersion = 0,
    this.pageStart,
    this.pageEnd,
    this.completedAt,
    this.externalId,
  });

  final String id;
  final String portableId;
  final String chapterId;
  final String title;
  final int position;
  final int? pageStart;
  final int? pageEnd;
  final String content;
  final List<String> topicKeys;

  /// Ordered, optional lesson parts supplied by the platform. Empty for a
  /// student's own imported lesson, which stays a single block of text.
  final List<LessonPart> parts;

  /// 0 for the legacy plain lesson; 1 once the platform published parts.
  final int contentVersion;

  /// Real page-by-page transcription, when the source supplied it. This is the
  /// only thing that justifies an exact-page citation.
  final List<PageSegment> pageSegments;
  final String? externalId;

  /// Bumped whenever the lesson text changes, so an old citation can be shown
  /// as "source changed" instead of silently pointing at new wording.
  final int revision;
  final DateTime? completedAt;

  bool get hasContent => content.trim().isNotEmpty;

  /// Whether this lesson was synced from the platform library (`srv:<id>`).
  bool get isManaged => portableId.startsWith(managedPortablePrefix);

  /// The platform's lesson id. Server calls (lesson exercises) must use this,
  /// never the local row id, which this device generated.
  String? get libraryLessonId =>
      isManaged ? portableId.substring(managedPortablePrefix.length) : null;

  bool get isStructured => parts.isNotEmpty;

  bool get hasPaginatedContent =>
      pageSegments.any((PageSegment segment) => segment.text.trim().isNotEmpty);

  LessonEvidence get evidence =>
      switch ((hasPaginatedContent, hasContent, pageStart != null)) {
        (true, _, _) => LessonEvidence.paginatedText,
        (false, true, _) => LessonEvidence.text,
        (false, false, true) => LessonEvidence.rangeOnly,
        (false, false, false) => LessonEvidence.none,
      };

  /// A page range is a hint about where the lesson sits, not proof that a
  /// specific sentence is on a specific page.
  bool get canCiteExactPage => evidence == LessonEvidence.paginatedText;

  String get displayRange {
    if (pageStart == null) return '';
    if (pageEnd == null || pageEnd == pageStart) return '$pageStart';
    return '$pageStart–$pageEnd';
  }

  /// Only ever used when the text itself changed, so an old citation can be
  /// labelled "source changed" instead of pretending to still quote this page.
  Lesson copyWithRevision(int revision) => Lesson(
    id: id,
    portableId: portableId,
    chapterId: chapterId,
    title: title,
    position: position,
    pageStart: pageStart,
    pageEnd: pageEnd,
    content: content,
    topicKeys: topicKeys,
    pageSegments: pageSegments,
    externalId: externalId,
    revision: revision,
    completedAt: completedAt,
    parts: parts,
    contentVersion: contentVersion,
  );
}

/// One exercise of a synced lesson, exactly as students may read it: no key,
/// no model answer, no rubric. Marking is always a server decision.
class LessonExercise {
  const LessonExercise({
    required this.id,
    required this.portableId,
    required this.lessonId,
    required this.position,
    required this.type,
    required this.text,
    required this.marks,
    required this.updatedAt,
    this.partId,
    this.stimulusText,
    this.options = const <String>[],
    this.markingMethod = 'auto_exact',
    this.contentRevision = 1,
  });

  final String id;
  final String portableId;
  final String lessonId;
  final String? partId;
  final int position;

  /// 'mcq' | 'true_false' | 'fill_blank' | 'short_answer' | 'essay'
  final String type;
  final String text;
  final String? stimulusText;
  final List<String> options;
  final double marks;
  final String markingMethod;

  /// Bumped by the platform whenever the exercise changes.
  final int contentRevision;
  final DateTime updatedAt;

  bool get isObjective =>
      const <String>{'mcq', 'true_false', 'fill_blank'}.contains(type);
}

class Flashcard {
  const Flashcard({
    required this.id,
    required this.portableId,
    required this.subjectId,
    required this.front,
    required this.back,
    required this.tags,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
    this.lessonId,
    this.hint,
    this.sourceBatchId,
    this.frontBlocks = const <StudyBlock>[],
    this.hintBlocks = const <StudyBlock>[],
    this.backBlocks = const <StudyBlock>[],
    this.sourceRefs = const <SourceRef>[],
    this.studyFormat = 'recall',
    this.knowledgeKinds = const <String>[],
    this.assessmentAction,
    this.contentVersion = 0,
    this.contentRevision = 1,
  });

  final String id;
  final String portableId;
  final String subjectId;
  final String? lessonId;
  final String front;
  final String back;
  final String? hint;
  final List<String> tags;
  final CardSource source;

  /// Rich content from the shared contract. Empty on a legacy card; callers
  /// render [displayFrontBlocks] and friends to get the adapted plain block.
  final List<StudyBlock> frontBlocks;
  final List<StudyBlock> hintBlocks;
  final List<StudyBlock> backBlocks;
  final List<SourceRef> sourceRefs;
  final String studyFormat;
  final List<String> knowledgeKinds;
  final String? assessmentAction;
  final int contentVersion;
  final int contentRevision;

  /// Server batch id for AI cards: the thing that makes re-applying a replayed
  /// batch a no-op. Card wording is never used for that decision.
  final String? sourceBatchId;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isManaged => portableId.startsWith(managedPortablePrefix);

  bool get isRich =>
      frontBlocks.isNotEmpty || hintBlocks.isNotEmpty || backBlocks.isNotEmpty;

  List<StudyBlock> get displayFrontBlocks =>
      displayBlocks(frontBlocks, front, face: 'front', cardId: id);

  List<StudyBlock> get displayHintBlocks =>
      displayBlocks(hintBlocks, hint, face: 'hint', cardId: id);

  List<StudyBlock> get displayBackBlocks =>
      displayBlocks(backBlocks, back, face: 'back', cardId: id);

  /// The canonical projections used by lists, search and older readers.
  String get plainFront => frontBlocks.isEmpty
      ? front
      : frontBlocks.map((StudyBlock block) => block.plainText).join('\n\n');

  String get plainBack => backBlocks.isEmpty
      ? back
      : backBlocks.map((StudyBlock block) => block.plainText).join('\n\n');

  String get plainHint {
    if (hintBlocks.isNotEmpty) {
      return hintBlocks.map((StudyBlock block) => block.plainText).join('\n\n');
    }
    return hint ?? '';
  }
}

class CardWithState {
  const CardWithState({
    required this.card,
    required this.state,
    this.lessonTitle,
  });

  final Flashcard card;
  final SrsState state;
  final String? lessonTitle;

  bool get isNew => state.isNew;
}

/// A study run. The queue is frozen when the run starts, so a card added while
/// the student is studying cannot arrive unrated halfway through, and resuming
/// after a restart continues at exactly the same place.
class StudySession {
  const StudySession({
    required this.id,
    required this.queueCardIds,
    required this.cursor,
    required this.reviewedCount,
    required this.againCount,
    required this.createdAt,
    required this.updatedAt,
    this.subjectId,
    this.lessonId,
    this.practiceOnly = false,
    this.finishedAt,
  });

  final String id;
  final String? subjectId;

  /// Set for a round that practises one lesson's cards. Such a session is a
  /// separate run from the subject-level one, so starting it never replaces a
  /// subject session that is still in progress.
  final String? lessonId;

  /// A practice pass (the repeat-the-missed round) records the ratings for the
  /// summary but leaves the review schedule untouched.
  final bool practiceOnly;
  final List<String> queueCardIds;
  final int cursor;
  final int reviewedCount;
  final int againCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? finishedAt;

  bool get isFinished => finishedAt != null || cursor >= queueCardIds.length;

  int get total => queueCardIds.length;

  /// The card the student should see now, or null when the run is over.
  String? get currentCardId => isFinished ? null : queueCardIds[cursor];
}

/// One rating recorded during a session, in the order it was applied. The
/// finish screen reads these instead of re-deriving counts from schedules that
/// a practice pass deliberately leaves untouched.
class SessionRating {
  const SessionRating({
    required this.cardId,
    required this.grade,
    required this.appliedAt,
  });

  final String cardId;
  final SrsGrade grade;
  final DateTime appliedAt;
}

class TutorCitation {
  const TutorCitation({
    required this.chunkId,
    required this.lessonId,
    required this.title,
    required this.exactPage,
    this.pageStart,
    this.pageEnd,
    this.quote,
  });

  final String chunkId;
  final String? lessonId;
  final String title;
  final int? pageStart;
  final int? pageEnd;

  /// True only when the cited source was genuinely page-segmented, which is what
  /// lets the UI claim an exact page rather than a range.
  final bool exactPage;
  final String? quote;

  Map<String, Object?> toJson() => <String, Object?>{
    'chunk_id': chunkId,
    'lesson_id': lessonId,
    'title': title,
    'exact_page': exactPage,
    'page_start': pageStart,
    'page_end': pageEnd,
    'quote': quote,
  };

  static TutorCitation? fromJson(Object? value) {
    if (value is! Map) return null;
    final Object? chunkId = value['chunk_id'];
    final Object? title = value['title'];
    if (chunkId is! String) return null;
    final Object? start = value['page_start'];
    final Object? end = value['page_end'];
    return TutorCitation(
      chunkId: chunkId,
      lessonId: value['lesson_id'] is String
          ? value['lesson_id'] as String
          : null,
      title: title is String ? title : '',
      exactPage: value['exact_page'] == true,
      pageStart: start is num ? start.round() : null,
      pageEnd: end is num ? end.round() : null,
      quote: value['quote'] is String ? value['quote'] as String : null,
    );
  }
}

enum TutorDelivery { pending, sent, failed, abandoned }

class TutorMessage {
  const TutorMessage({
    required this.id,
    required this.subjectId,
    required this.role,
    required this.text,
    required this.citations,
    required this.delivery,
    required this.createdAt,
    this.operationKey,
    this.pinnedLessonId,
  });

  final String id;
  final String subjectId;

  /// 'user' | 'assistant'
  final String role;
  final String text;
  final List<TutorCitation> citations;
  final TutorDelivery delivery;
  final DateTime createdAt;
  final String? operationKey;
  final String? pinnedLessonId;

  bool get isUser => role == 'user';
}

class GeneratedCard {
  const GeneratedCard({
    required this.front,
    required this.back,
    required this.tags,
    required this.chunkId,
    this.hint,
    this.lessonId,
    this.frontBlocks = const <StudyBlock>[],
    this.hintBlocks = const <StudyBlock>[],
    this.backBlocks = const <StudyBlock>[],
    this.sourceRefs = const <SourceRef>[],
    this.studyFormat = 'recall',
    this.knowledgeKinds = const <String>[],
    this.assessmentAction,
    this.contentVersion = 0,
  });

  final String front;
  final String back;
  final String? hint;
  final List<String> tags;
  final String chunkId;
  final String? lessonId;
  final List<StudyBlock> frontBlocks;
  final List<StudyBlock> hintBlocks;
  final List<StudyBlock> backBlocks;
  final List<SourceRef> sourceRefs;
  final String studyFormat;
  final List<String> knowledgeKinds;
  final String? assessmentAction;

  /// 0 for a plain legacy card; the contract version when blocks are present.
  final int contentVersion;

  bool get isRich =>
      frontBlocks.isNotEmpty || hintBlocks.isNotEmpty || backBlocks.isNotEmpty;
}

class CardCounts {
  const CardCounts({
    required this.total,
    required this.fresh,
    required this.due,
  });

  final int total;
  final int fresh;
  final int due;

  static const CardCounts empty = CardCounts(total: 0, fresh: 0, due: 0);
}

class SubjectStats {
  const SubjectStats({
    required this.books,
    required this.units,
    required this.lessons,
    required this.completedLessons,
    required this.cards,
    required this.newCards,
    required this.dueCards,
  });

  final int books;
  final int units;
  final int lessons;
  final int completedLessons;
  final int cards;
  final int newCards;
  final int dueCards;

  static const SubjectStats empty = SubjectStats(
    books: 0,
    units: 0,
    lessons: 0,
    completedLessons: 0,
    cards: 0,
    newCards: 0,
    dueCards: 0,
  );

  double get progress => lessons == 0 ? 0 : completedLessons / lessons;
}

class LessonLocation {
  const LessonLocation({
    required this.subjectId,
    required this.bookTitle,
    required this.unitTitle,
    required this.chapterTitle,
    this.previousLessonId,
    this.nextLessonId,
  });

  final String subjectId;
  final String bookTitle;
  final String unitTitle;
  final String chapterTitle;
  final String? previousLessonId;
  final String? nextLessonId;
}

class ChapterNode {
  const ChapterNode({required this.chapter, required this.lessons});

  final Chapter chapter;
  final List<Lesson> lessons;

  int get completedCount =>
      lessons.where((Lesson lesson) => lesson.completedAt != null).length;
}

class UnitNode {
  const UnitNode({required this.unit, required this.chapters});

  final StudyUnit unit;
  final List<ChapterNode> chapters;

  List<Lesson> get lessons => chapters
      .expand((ChapterNode node) => node.lessons)
      .toList(growable: false);

  int get lessonCount => lessons.length;

  int get completedCount =>
      lessons.where((Lesson lesson) => lesson.completedAt != null).length;

  /// Only the synthetic chapter that a chapter-less import creates.
  ChapterNode? get singleImplicitChapter {
    if (chapters.length != 1) return null;
    final ChapterNode node = chapters.first;
    return node.chapter.isImplicit ? node : null;
  }
}

class BookTree {
  const BookTree({required this.book, required this.units});

  final Book book;
  final List<UnitNode> units;

  int get lessonCount =>
      units.fold(0, (int sum, UnitNode node) => sum + node.lessonCount);

  int get completedCount =>
      units.fold(0, (int sum, UnitNode node) => sum + node.completedCount);
}
