/// Wire contract for the source-grounded study AI tools: capabilities, quotes,
/// operations and their result shapes. The student's books stay on the device;
/// only the selected source snapshot is sent, and every price comes from the
/// server quote before a charge happens.
library;

import '../../../core/utils/parse.dart';
import 'study_blocks.dart';
import 'study_entities.dart';

enum AiFeature { tutor, flashcards, practice }

String aiFeatureName(AiFeature feature) => feature.name;

AiFeature? aiFeatureFromName(String? value) => switch (value) {
  'tutor' => AiFeature.tutor,
  'flashcards' => AiFeature.flashcards,
  'practice' => AiFeature.practice,
  _ => null,
};

/// The local pending-operation feature names are historical and differ from the
/// wire names for flashcards.
String studyPendingFeatureName(AiFeature feature) =>
    feature == AiFeature.flashcards ? 'cards' : feature.name;

AiFeature? aiFeatureFromPendingName(String? value) => switch (value) {
  'tutor' => AiFeature.tutor,
  'cards' || 'flashcards' => AiFeature.flashcards,
  'practice' => AiFeature.practice,
  _ => null,
};

class AiFeatureOffer {
  const AiFeatureOffer({required this.enabled, this.credits, this.reason});

  final bool enabled;
  final int? credits;

  /// AI_DISABLED | AI_PRICE_NOT_CONFIGURED | AI_FEATURE_UNAVAILABLE
  final String? reason;

  factory AiFeatureOffer.fromJson(Map<String, Object?> json) => AiFeatureOffer(
    enabled: Parse.boolean(json['enabled']),
    credits: json['credits'] is num ? (json['credits'] as num).round() : null,
    reason: Parse.stringOrNull(json['reason']),
  );
}

class AiCapabilities {
  const AiCapabilities({
    required this.enabled,
    required this.offers,
    required this.quoteTtlSeconds,
    required this.supportedQuestionTypes,
    required this.limits,
    this.tools = const <String, AiFeatureOffer>{},
  });

  final bool enabled;
  final Map<AiFeature, AiFeatureOffer> offers;
  final int quoteTtlSeconds;
  final List<String> supportedQuestionTypes;

  /// Paid tools that do not run through the study-quote protocol (AI marking,
  /// material generation); they carry the same numeric price and switch state.
  final Map<String, AiFeatureOffer> tools;

  /// Raw server limits per feature; the source builder keeps the same caps so a
  /// selection is refused locally instead of failing after a paid submit.
  final Map<AiFeature, Map<String, Object?>> limits;

  bool isOffered(AiFeature feature) =>
      enabled && (offers[feature]?.enabled ?? false);

  int? priceFor(AiFeature feature) => offers[feature]?.credits;

  AiFeatureOffer? toolOffer(String name) => tools[name];

  int intLimit(AiFeature feature, String key, int fallback) {
    final Object? value = limits[feature]?[key];
    return value is num ? value.round() : fallback;
  }

  List<int> countsFor(AiFeature feature, List<int> fallback) {
    final Object? value = limits[feature]?['counts'];
    if (value is! List) return fallback;
    final List<int> out = <int>[
      for (final Object? item in value)
        if (item is num) item.round(),
    ];
    return out.isEmpty ? fallback : out;
  }

  static const AiCapabilities offline = AiCapabilities(
    enabled: false,
    offers: <AiFeature, AiFeatureOffer>{},
    quoteTtlSeconds: 300,
    supportedQuestionTypes: <String>[
      'mcq',
      'true_false',
      'fill_blank',
      'short_answer',
    ],
    limits: <AiFeature, Map<String, Object?>>{},
  );

  factory AiCapabilities.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> rawFeatures = Parse.map(json['features']);
    final Map<String, Object?> rawTools = Parse.map(json['tools']);
    final Map<String, Object?> rawLimits = Parse.map(json['limits']);
    final Map<AiFeature, Map<String, Object?>> limits =
        <AiFeature, Map<String, Object?>>{
          for (final AiFeature feature in AiFeature.values)
            if (rawLimits[feature.name] is Map)
              feature: Parse.map(rawLimits[feature.name]),
        };
    return AiCapabilities(
      enabled: Parse.boolean(json['enabled']),
      offers: <AiFeature, AiFeatureOffer>{
        for (final AiFeature feature in AiFeature.values)
          if (rawFeatures[feature.name] is Map)
            feature: AiFeatureOffer.fromJson(
              Parse.map(rawFeatures[feature.name]),
            ),
      },
      tools: <String, AiFeatureOffer>{
        for (final MapEntry<String, Object?> entry in rawTools.entries)
          if (entry.value is Map)
            entry.key: AiFeatureOffer.fromJson(Parse.map(entry.value)),
      },
      quoteTtlSeconds: Parse.integer(json['quote_ttl_seconds'], fallback: 300),
      supportedQuestionTypes: Parse.stringList(
        json['supported_question_types'],
      ),
      limits: limits,
    );
  }
}

class AiQuote {
  const AiQuote({
    required this.id,
    required this.feature,
    required this.credits,
    required this.expiresAt,
    required this.limits,
  });

  final String id;
  final AiFeature feature;
  final int credits;
  final DateTime? expiresAt;
  final Map<String, Object?> limits;

  factory AiQuote.fromJson(Map<String, Object?> json) => AiQuote(
    id: Parse.string(json['quote_id']),
    feature:
        aiFeatureFromName(Parse.stringOrNull(json['feature'])) ??
        AiFeature.tutor,
    credits: Parse.integer(json['credits']),
    expiresAt: Parse.date(json['expires_at']),
    limits: Parse.map(json['limits']),
  );
}

enum AiOperationStatus {
  pending,
  running,
  succeeded,
  failed;

  static AiOperationStatus parse(Object? value) => switch (value) {
    'succeeded' => AiOperationStatus.succeeded,
    'failed' => AiOperationStatus.failed,
    'running' => AiOperationStatus.running,
    _ => AiOperationStatus.pending,
  };

  bool get isTerminal =>
      this == AiOperationStatus.succeeded || this == AiOperationStatus.failed;
}

class AiOperation {
  const AiOperation({
    required this.id,
    required this.operationKey,
    required this.feature,
    required this.status,
    required this.stage,
    required this.creditsReserved,
    required this.creditsCharged,
    required this.createdAt,
    required this.updatedAt,
    this.resultId,
    this.errorCode,
    this.result,
  });

  final String id;
  final String operationKey;
  final AiFeature feature;
  final AiOperationStatus status;

  /// accepted | checking_source | generating | checking_answers |
  /// preparing_practice | staged | done | failed
  final String stage;
  final int creditsReserved;
  final int creditsCharged;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? resultId;
  final String? errorCode;
  final Map<String, Object?>? result;

  bool get isPending =>
      status == AiOperationStatus.pending ||
      status == AiOperationStatus.running;

  factory AiOperation.fromJson(Map<String, Object?> json) {
    final Object? rawResult = json['result'];
    return AiOperation(
      id: Parse.string(json['operation_id']),
      operationKey: Parse.string(json['operation_key']),
      feature:
          aiFeatureFromName(Parse.stringOrNull(json['feature'])) ??
          AiFeature.tutor,
      status: AiOperationStatus.parse(json['status']),
      stage: Parse.string(json['stage'], fallback: 'accepted'),
      creditsReserved: Parse.integer(json['credits_reserved']),
      creditsCharged: Parse.integer(json['credits_charged']),
      createdAt: Parse.date(json['created_at']),
      updatedAt: Parse.date(json['updated_at']),
      resultId: Parse.stringOrNull(json['result_id']),
      errorCode: Parse.stringOrNull(json['error_code']),
      result: rawResult is Map ? Parse.map(rawResult) : null,
    );
  }
}

abstract interface class StudyAiRepository {
  Future<AiCapabilities> capabilities();

  Future<AiQuote> quote(AiFeature feature, Map<String, Object?> payload);

  Future<AiOperation> submit(
    AiFeature feature, {
    required String quoteId,
    required String operationKey,
    required Map<String, Object?> payload,
  });

  Future<AiOperation> operation(String id);

  Future<AiOperation> operationByKey(String operationKey, AiFeature feature);
}

/// Roles the server excludes from automatic card extraction unless the student
/// explicitly asks for exercise material.
const Set<String> defaultExcludedStudyRoles = <String>{
  'assessment',
  'answer_feedback',
};

/// The educational filters a student chose. OR within roles/kinds, AND across
/// dimensions, and exclusions win; this mirrors the server's selection policy.
class StudySelection {
  const StudySelection({
    this.roles = const <String>[],
    this.kinds = const <String>[],
    this.excludeRoles = const <String>[],
    this.excludeKinds = const <String>[],
    this.formats = const <String>[],
    this.actions = const <String>[],
  });

  final List<String> roles;
  final List<String> kinds;
  final List<String> excludeRoles;
  final List<String> excludeKinds;
  final List<String> formats;
  final List<String> actions;

  static const StudySelection empty = StudySelection();

  bool get isEmpty =>
      roles.isEmpty &&
      kinds.isEmpty &&
      excludeRoles.isEmpty &&
      excludeKinds.isEmpty &&
      formats.isEmpty &&
      actions.isEmpty;

  bool get hasRoleOrKindFilter => roles.isNotEmpty || kinds.isNotEmpty;

  StudySelection copyWith({
    List<String>? roles,
    List<String>? kinds,
    List<String>? excludeRoles,
    List<String>? excludeKinds,
    List<String>? formats,
    List<String>? actions,
  }) => StudySelection(
    roles: roles ?? this.roles,
    kinds: kinds ?? this.kinds,
    excludeRoles: excludeRoles ?? this.excludeRoles,
    excludeKinds: excludeKinds ?? this.excludeKinds,
    formats: formats ?? this.formats,
    actions: actions ?? this.actions,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'roles': roles,
    'kinds': kinds,
    'excludeRoles': excludeRoles,
    'excludeKinds': excludeKinds,
    if (formats.isNotEmpty) 'formats': formats,
    if (actions.isNotEmpty) 'actions': actions,
  };
}

/// Which classified parts are tested and which are only supplied as context.
class StudyScope {
  const StudyScope({
    this.selection = StudySelection.empty,
    this.targetParts = const <String, Set<String>>{},
    this.supportParts = const <String, Set<String>>{},
    this.defaultExcludeAssessments = false,
  });

  final StudySelection selection;
  final Map<String, Set<String>> targetParts;
  final Map<String, Set<String>> supportParts;
  final bool defaultExcludeAssessments;

  static const StudyScope empty = StudyScope();

  bool get isEmpty =>
      selection.isEmpty && targetParts.isEmpty && supportParts.isEmpty;

  bool get hasPartChoice => targetParts.isNotEmpty || supportParts.isNotEmpty;

  StudyScope copyWith({
    StudySelection? selection,
    Map<String, Set<String>>? targetParts,
    Map<String, Set<String>>? supportParts,
    bool? defaultExcludeAssessments,
  }) => StudyScope(
    selection: selection ?? this.selection,
    targetParts: targetParts ?? this.targetParts,
    supportParts: supportParts ?? this.supportParts,
    defaultExcludeAssessments:
        defaultExcludeAssessments ?? this.defaultExcludeAssessments,
  );
}

/// A classified part as the server re-checks it: identity, role and kinds must
/// match the published lesson or the quote is refused.
class StudyPart {
  const StudyPart({
    required this.partId,
    required this.role,
    this.kinds = const <String>[],
    this.heading,
    this.pageStart,
    this.pageEnd,
  });

  final String partId;
  final String role;
  final List<String> kinds;
  final String? heading;
  final int? pageStart;
  final int? pageEnd;

  Map<String, Object?> toJson() => <String, Object?>{
    'partId': partId,
    'role': role,
    'kinds': kinds,
    if (heading != null && heading!.trim().isNotEmpty) 'heading': heading,
    if (pageStart != null) 'pageStart': pageStart,
    if (pageEnd != null) 'pageEnd': pageEnd,
  };
}

class StudyChunk {
  const StudyChunk({
    required this.id,
    required this.text,
    this.pageStart,
    this.pageEnd,
    this.partId,
    this.context = 'target',
  });

  final String id;
  final String text;
  final int? pageStart;
  final int? pageEnd;
  final String? partId;

  /// 'target' content is what the cards test; 'support' is disclosed context
  /// that may be copied as a stimulus.
  final String context;

  int get chars => text.runes.length;

  Map<String, Object?> toJson() => <String, Object?>{
    'chunkId': id,
    'text': text,
    if (pageStart != null) 'pageStart': pageStart,
    if (pageEnd != null) 'pageEnd': pageEnd,
    if (partId != null) 'partId': partId,
    if (partId != null) 'context': context,
  };
}

class StudySource {
  const StudySource({
    required this.lessonId,
    required this.title,
    required this.bookTitle,
    required this.revision,
    required this.chunks,
    this.pageStart,
    this.pageEnd,
    this.origin = 'private_material',
    this.libraryLessonId,
    this.parts = const <StudyPart>[],
  });

  final String lessonId;
  final String title;
  final String bookTitle;
  final int revision;
  final List<StudyChunk> chunks;
  final int? pageStart;
  final int? pageEnd;

  /// 'private_material' for the student's own book, 'admin_library' for a
  /// downloaded platform lesson that the server re-verifies.
  final String origin;
  final String? libraryLessonId;
  final List<StudyPart> parts;

  bool get isManaged => origin == 'admin_library';

  int get chars =>
      chunks.fold(0, (int sum, StudyChunk chunk) => sum + chunk.chars);

  int get targetChunks =>
      chunks.where((StudyChunk chunk) => chunk.context == 'target').length;

  int get supportChunks => chunks.length - targetChunks;

  Map<String, Object?> toJson() => <String, Object?>{
    'lessonId': lessonId,
    'title': title,
    'bookTitle': bookTitle,
    'revision': revision,
    'origin': origin,
    if (libraryLessonId != null) 'libraryLessonId': libraryLessonId,
    if (pageStart != null) 'pageStart': pageStart,
    if (pageEnd != null) 'pageEnd': pageEnd,
    'parts': <Object?>[for (final StudyPart part in parts) part.toJson()],
    'chunks': <Object?>[for (final StudyChunk chunk in chunks) chunk.toJson()],
  };
}

/// A source snapshot that fits the server's per-feature caps.
class StudySourcePack {
  const StudySourcePack({
    required this.sources,
    required this.chunks,
    required this.chars,
    this.scope = StudyScope.empty,
  });

  final List<StudySource> sources;
  final int chunks;
  final int chars;
  final StudyScope scope;

  static const StudySourcePack empty = StudySourcePack(
    sources: <StudySource>[],
    chunks: 0,
    chars: 0,
  );

  bool get isEmpty => chunks == 0;

  int get sourceCount => sources.length;

  int get targetChunks =>
      sources.fold(0, (int sum, StudySource source) => sum + source.targetChunks);

  int get supportChunks =>
      sources.fold(0, (int sum, StudySource source) => sum + source.supportChunks);

  bool get hasStructuredSources =>
      sources.any((StudySource source) => source.parts.isNotEmpty);

  bool get hasUnclassifiedSources =>
      sources.any((StudySource source) => source.parts.isEmpty);

  List<String> get lessonIds => <String>[
    for (final StudySource source in sources)
      if (source.chunks.isNotEmpty) source.lessonId,
  ];

  /// chunk id -> lesson id, used to bind generated cards to the lesson they
  /// actually came from.
  Map<String, String> get lessonByChunk => <String, String>{
    for (final StudySource source in sources)
      for (final StudyChunk chunk in source.chunks) chunk.id: source.lessonId,
  };

  List<Object?> sourcesJson() => <Object?>[
    for (final StudySource source in sources) source.toJson(),
  ];

  Map<String, Object?> subjectJson(Subject subject) => <String, Object?>{
    'name': subject.name,
    'classLevel': subject.classLevel,
    'language': subject.language,
    if (subject.stream != null && subject.stream!.trim().isNotEmpty)
      'stream': subject.stream,
  };
}

/// Server caps, mirrored locally so the picker can refuse an oversized
/// selection before spending a quote.
class StudySourceLimits {
  const StudySourceLimits({
    required this.maxChunks,
    required this.maxChars,
    required this.maxSources,
  });

  final int maxChunks;
  final int maxChars;
  final int maxSources;

  static const Map<AiFeature, StudySourceLimits> defaults =
      <AiFeature, StudySourceLimits>{
        AiFeature.tutor: StudySourceLimits(
          maxChunks: 6,
          maxChars: 12000,
          maxSources: 20,
        ),
        AiFeature.flashcards: StudySourceLimits(
          maxChunks: 60,
          maxChars: 30000,
          maxSources: 20,
        ),
        AiFeature.practice: StudySourceLimits(
          maxChunks: 60,
          maxChars: 30000,
          maxSources: 20,
        ),
      };

  static StudySourceLimits forFeature(
    AiFeature feature,
    AiCapabilities? capabilities,
  ) {
    final StudySourceLimits fallback = defaults[feature]!;
    if (capabilities == null) return fallback;
    return StudySourceLimits(
      maxChunks: capabilities.intLimit(
        feature,
        'max_chunks',
        fallback.maxChunks,
      ),
      maxChars: feature == AiFeature.tutor
          ? capabilities.intLimit(feature, 'max_chunk_chars', fallback.maxChars)
          : capabilities.intLimit(
              feature,
              'max_source_chars',
              fallback.maxChars,
            ),
      maxSources: capabilities.intLimit(
        feature,
        'max_sources',
        fallback.maxSources,
      ),
    );
  }
}

const int studyChunkChars = 6000;

/// Whether this part is permitted by the active filters. Exclusions win, kinds
/// can only match parts that declare them, and assessment material is excluded
/// from automatic card extraction unless the student selected those roles.
bool studyPartEligible(
  LessonPart part,
  StudySelection selection, {
  required bool defaultExcludeAssessments,
}) {
  final Set<String> roles = selection.roles.toSet();
  final Set<String> kinds = selection.kinds.toSet();
  final Set<String> excludeRoles = selection.excludeRoles.toSet();
  final Set<String> excludeKinds = selection.excludeKinds.toSet();
  if (roles.isEmpty && defaultExcludeAssessments) {
    excludeRoles.addAll(defaultExcludedStudyRoles);
  }
  if (excludeRoles.contains(part.role)) return false;
  if (roles.isNotEmpty && !roles.contains(part.role)) return false;
  if (excludeKinds.isNotEmpty &&
      part.kinds.isNotEmpty &&
      part.kinds.every(excludeKinds.contains)) {
    return false;
  }
  if (kinds.isNotEmpty &&
      !part.kinds.any(
        (String kind) => kinds.contains(kind) && !excludeKinds.contains(kind),
      )) {
    return false;
  }
  return true;
}

/// Why the part is not permitted, or null when it is; the picker shows this
/// instead of silently dropping the part.
String? studyPartIssue(
  LessonPart part,
  StudySelection selection, {
  required bool defaultExcludeAssessments,
}) {
  if (studyPartEligible(
    part,
    selection,
    defaultExcludeAssessments: defaultExcludeAssessments,
  )) {
    return null;
  }
  final Set<String> excludeRoles = selection.excludeRoles.toSet();
  if (selection.roles.isEmpty && defaultExcludeAssessments) {
    excludeRoles.addAll(defaultExcludedStudyRoles);
  }
  if (excludeRoles.contains(part.role)) return 'role_excluded';
  if (selection.roles.isNotEmpty && !selection.roles.contains(part.role)) {
    return 'role_not_selected';
  }
  if (selection.kinds.isNotEmpty) return 'kind_not_selected';
  return 'excluded';
}

/// Builds a deterministic source snapshot from the selected lessons.
///
/// Only real text is sent: a page range alone is a location hint, never a
/// source. Structured lessons contribute only the permitted parts they name —
/// never the whole lesson as a fallback. Paginated transcriptions become page
/// chunks so a citation can name a page; plain lesson text becomes ordered
/// chunks with the lesson's range.
StudySourcePack buildStudySourcePack({
  required List<BookTree> trees,
  required Set<String> lessonIds,
  required StudySourceLimits limits,
  StudyScope scope = StudyScope.empty,
}) {
  final List<StudySource> sources = <StudySource>[];
  int chunkCount = 0;
  int charCount = 0;

  for (final BookTree tree in trees) {
    for (final UnitNode unit in tree.units) {
      for (final ChapterNode chapter in unit.chapters) {
        for (final Lesson lesson in chapter.lessons) {
          if (!lessonIds.contains(lesson.id)) continue;
          if (sources.length >= limits.maxSources) break;
          if (chunkCount >= limits.maxChunks || charCount >= limits.maxChars) {
            break;
          }

          final _Candidates candidates = _sourceCandidates(lesson, scope);
          final List<StudyChunk> chunks = <StudyChunk>[];
          for (final StudyChunk candidate in candidates.chunks) {
            if (chunkCount + chunks.length >= limits.maxChunks) break;
            if (charCount + _packChars(chunks) + candidate.chars >
                limits.maxChars) {
              break;
            }
            chunks.add(candidate);
          }
          if (chunks.isEmpty) continue;
          final bool managed = lesson.portableId.startsWith('srv:');
          final StudySource source = StudySource(
            lessonId: lesson.id,
            title: lesson.title,
            bookTitle: tree.book.title,
            revision: lesson.revision,
            pageStart: lesson.pageStart,
            pageEnd: lesson.pageEnd,
            origin: managed ? 'admin_library' : 'private_material',
            libraryLessonId: managed
                ? lesson.portableId.substring('srv:'.length)
                : null,
            parts: candidates.parts,
            chunks: chunks,
          );
          sources.add(source);
          chunkCount += chunks.length;
          charCount += source.chars;
        }
      }
    }
  }
  return StudySourcePack(
    sources: sources,
    chunks: chunkCount,
    chars: charCount,
    scope: scope,
  );
}

class _Candidates {
  const _Candidates({required this.parts, required this.chunks});

  final List<StudyPart> parts;
  final List<StudyChunk> chunks;
}

_Candidates _sourceCandidates(Lesson lesson, StudyScope scope) {
  if (lesson.parts.isEmpty) {
    return _Candidates(
      parts: const <StudyPart>[],
      chunks: _lessonChunks(lesson),
    );
  }
  final Set<String>? targets = scope.targetParts[lesson.id];
  final Set<String>? supports = scope.supportParts[lesson.id];
  final bool choseParts = targets != null || supports != null;
  final List<StudyPart> parts = <StudyPart>[];
  final List<StudyChunk> chunks = <StudyChunk>[];
  for (final LessonPart part in lesson.parts) {
    final bool target = targets?.contains(part.id) ??
        (!choseParts &&
            studyPartEligible(
              part,
              scope.selection,
              defaultExcludeAssessments: scope.defaultExcludeAssessments,
            ));
    final bool support = supports?.contains(part.id) ?? false;
    if (!target && !support) continue;
    if (!studyPartEligible(
      part,
      scope.selection,
      defaultExcludeAssessments: scope.defaultExcludeAssessments,
    )) {
      continue;
    }
    parts.add(
      StudyPart(
        partId: part.id,
        role: part.role,
        kinds: part.kinds,
        heading: part.heading,
        pageStart: part.pageStart,
        pageEnd: part.pageEnd,
      ),
    );
    chunks.addAll(
      _partChunks(
        lesson,
        part,
        context: support && !target ? 'support' : 'target',
      ),
    );
  }
  // A structured lesson with nothing permitted contributes nothing: the
  // caller never silently falls back to the whole lesson.
  return _Candidates(parts: parts, chunks: chunks);
}

List<StudyChunk> _partChunks(
  Lesson lesson,
  LessonPart part, {
  required String context,
}) {
  final String text = <String>[
    part.heading ?? '',
    for (final StudyBlock block in part.blocks) block.plainText,
  ].where((String line) => line.trim().isNotEmpty).join('\n\n');
  if (text.trim().isEmpty) return const <StudyChunk>[];
  final List<String> pieces = _split(text);
  return <StudyChunk>[
    for (int index = 0; index < pieces.length; index += 1)
      StudyChunk(
        id: '${lesson.id}@${part.id}#${index + 1}',
        text: pieces[index],
        partId: part.id,
        context: context,
        pageStart: part.pageStart ?? lesson.pageStart,
        pageEnd: part.pageEnd ?? lesson.pageEnd,
      ),
  ];
}

int _packChars(List<StudyChunk> chunks) =>
    chunks.fold(0, (int sum, StudyChunk chunk) => sum + chunk.chars);

List<StudyChunk> _lessonChunks(Lesson lesson) {
  final List<StudyChunk> out = <StudyChunk>[];
  final List<PageSegment> pages = <PageSegment>[
    for (final PageSegment segment in lesson.pageSegments)
      if (segment.text.trim().isNotEmpty) segment,
  ];
  if (pages.isNotEmpty) {
    for (int pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final PageSegment segment = pages[pageIndex];
      final List<String> parts = _split(segment.text);
      for (int partIndex = 0; partIndex < parts.length; partIndex++) {
        out.add(
          StudyChunk(
            id: '${lesson.id}#${pageIndex + 1}.${partIndex + 1}',
            text: parts[partIndex],
            pageStart: segment.page,
            pageEnd: segment.page,
          ),
        );
      }
    }
    return out;
  }
  final String content = lesson.content.trim();
  if (content.isEmpty) return out;
  final List<String> parts = _split(content);
  for (int index = 0; index < parts.length; index++) {
    out.add(
      StudyChunk(
        id: '${lesson.id}#${index + 1}',
        text: parts[index],
        pageStart: lesson.pageStart,
        pageEnd: lesson.pageEnd,
      ),
    );
  }
  return out;
}

List<String> _split(String text) {
  final List<int> runes = text.runes.toList(growable: false);
  if (runes.length <= studyChunkChars) return <String>[text.trim()];
  final List<String> parts = <String>[];
  for (int start = 0; start < runes.length; start += studyChunkChars) {
    final int end = start + studyChunkChars > runes.length
        ? runes.length
        : start + studyChunkChars;
    final String part = String.fromCharCodes(runes.sublist(start, end)).trim();
    if (part.isNotEmpty) parts.add(part);
  }
  return parts;
}

Map<String, Object?> tutorPayload({
  required Subject subject,
  required StudySourcePack pack,
  required String message,
  String? pinnedLessonId,
  List<TutorMessage> history = const <TutorMessage>[],
}) {
  return <String, Object?>{
    'subject': pack.subjectJson(subject),
    'sources': pack.sourcesJson(),
    'message': message.trim(),
    if (!pack.scope.selection.isEmpty)
      'selection': pack.scope.selection.toJson(),
    if (pinnedLessonId != null) 'pinnedLessonId': pinnedLessonId,
    'history': _historyJson(history),
  };
}

List<Map<String, Object?>> _historyJson(List<TutorMessage> messages) {
  final List<TutorMessage> sent = <TutorMessage>[
    for (final TutorMessage message in messages)
      if (message.delivery == TutorDelivery.sent &&
          message.text.trim().isNotEmpty)
        message,
  ];
  final List<Map<String, Object?>> out = <Map<String, Object?>>[];
  int chars = 0;
  for (final TutorMessage message in sent.reversed) {
    if (out.length >= 12) break;
    final int next = chars + message.text.runes.length;
    if (next > 6000) break;
    out.insert(0, <String, Object?>{
      'role': message.role,
      'text': message.text,
    });
    chars = next;
  }
  while (out.isNotEmpty && out.first['role'] != 'user') {
    out.removeAt(0);
  }
  return out;
}

/// Rich cards are the current contract; the server still accepts a plain
/// request (content_version 1) for older pending operations replayed as-is.
Map<String, Object?> flashcardsPayload({
  required Subject subject,
  required StudySourcePack pack,
  required int count,
}) => <String, Object?>{
  'subject': pack.subjectJson(subject),
  'sources': pack.sourcesJson(),
  'count': count,
  'content_version': 2,
  'selection': pack.scope.selection.toJson(),
};

Map<String, Object?> practicePayload({
  required Subject subject,
  required StudySourcePack pack,
  required int count,
}) => <String, Object?>{
  'subject': pack.subjectJson(subject),
  'sources': pack.sourcesJson(),
  'lessonIds': pack.lessonIds,
  'count': count,
  if (!pack.scope.selection.isEmpty)
    'selection': pack.scope.selection.toJson(),
};

class TutorAnswer {
  const TutorAnswer({required this.answer, required this.citations});

  final String answer;
  final List<TutorCitation> citations;

  factory TutorAnswer.fromResult(
    Map<String, Object?> result, {
    Map<String, Lesson> lessons = const <String, Lesson>{},
  }) {
    final Object? raw = result['citations'];
    final List<TutorCitation> citations = <TutorCitation>[];
    if (raw is List) {
      for (final Object? item in raw) {
        if (item is! Map) continue;
        final Map<String, Object?> json = Parse.map(item);
        final String? lessonId = Parse.stringOrNull(json['lesson_id']);
        final Lesson? lesson = lessonId == null ? null : lessons[lessonId];
        final int? start = json['page_start'] is num
            ? (json['page_start'] as num).round()
            : null;
        final int? end = json['page_end'] is num
            ? (json['page_end'] as num).round()
            : null;
        final String title = Parse.string(
          json['lesson_title'],
          fallback: Parse.string(json['book_title']),
        );
        citations.add(
          TutorCitation(
            chunkId: Parse.string(json['chunk_id']),
            lessonId: lessonId,
            title: title,
            exactPage:
                (lesson?.canCiteExactPage ?? false) &&
                start != null &&
                (end == null || end == start),
            pageStart: start,
            pageEnd: end,
            quote: Parse.stringOrNull(json['quote']),
          ),
        );
      }
    }
    return TutorAnswer(
      answer: Parse.string(result['answer']),
      citations: citations,
    );
  }
}

class GeneratedCardsBatch {
  const GeneratedCardsBatch({required this.batchId, required this.cards});

  final String batchId;
  final List<GeneratedCard> cards;

  factory GeneratedCardsBatch.fromResult(
    Map<String, Object?> result,
    Map<String, String> lessonByChunk,
  ) {
    final List<GeneratedCard> cards = <GeneratedCard>[];
    final Object? raw = result['cards'];
    if (raw is List) {
      for (final Object? item in raw) {
        if (item is! Map) continue;
        final Map<String, Object?> json = Parse.map(item);
        final List<SourceRef> refs = SourceRef.listFromJson(
          json['source_refs'],
        );
        // Every reference is kept: the first chunk is only a legacy fallback,
        // never the whole provenance of a rich card.
        String? lessonId;
        for (final SourceRef ref in refs) {
          final String? chunkId = ref.chunkId;
          final String? resolved = chunkId == null
              ? null
              : lessonByChunk[chunkId];
          if (resolved != null) {
            lessonId = resolved;
            break;
          }
        }
        final String hint = Parse.string(json['hint']).trim();
        cards.add(
          GeneratedCard(
            front: Parse.string(json['front']),
            back: Parse.string(json['back']),
            hint: hint.isEmpty ? null : hint,
            tags: Parse.stringList(json['tags']),
            chunkId: refs.isEmpty ? '' : (refs.first.chunkId ?? ''),
            lessonId: lessonId,
            frontBlocks: StudyBlock.listFromJson(json['front_blocks']),
            hintBlocks: StudyBlock.listFromJson(json['hint_blocks']),
            backBlocks: StudyBlock.listFromJson(json['back_blocks']),
            sourceRefs: refs,
            studyFormat: Parse.string(json['study_format'], fallback: 'recall'),
            knowledgeKinds: Parse.stringList(json['knowledge_kinds']),
            assessmentAction: Parse.stringOrNull(json['assessment_action']),
            contentVersion: Parse.integer(json['content_version']),
          ),
        );
      }
    }
    return GeneratedCardsBatch(
      batchId: Parse.string(result['batch_id']),
      cards: cards,
    );
  }
}

class PracticeGeneration {
  const PracticeGeneration({required this.examId, required this.questionCount});

  final String examId;
  final int questionCount;

  factory PracticeGeneration.fromResult(Map<String, Object?> result) =>
      PracticeGeneration(
        examId: Parse.string(result['exam_id']),
        questionCount: result['question_count'] is num
            ? (result['question_count'] as num).round()
            : (result['count'] is num ? (result['count'] as num).round() : 0),
      );
}
