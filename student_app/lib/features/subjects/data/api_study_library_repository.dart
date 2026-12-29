/// Published library fetch. Read-only by contract: the app has no upload path
/// for subjects, and the API exposes none.
library;

import 'dart:typed_data';

import '../../../core/config/constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/parse.dart';
import '../domain/study_blocks.dart';
import '../domain/study_downloads.dart';
import '../domain/study_figure.dart';
import '../domain/study_library_sync.dart';

class ApiStudyLibraryRepository
    implements StudyLibrarySource, StudyDownloadSource {
  ApiStudyLibraryRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<RemoteSubject>> fetchLibrary() async {
    // The hosted API can cold-start; the default 30 s window used to make the
    // whole sync fail silently, leaving withdrawn subjects on the device.
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.studyLibrary,
      receiveTimeout: const Duration(seconds: 90),
    );
    return Parse.mapList(
      json['subjects'],
    ).map(_subject).toList(growable: false);
  }

  @override
  Future<LibraryDownloadManifest> fetchManifest(String subjectId) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.libraryDownloads(subjectId),
    );
    return LibraryDownloadManifest(
      subjectId: Parse.string(json['subject_id'], fallback: subjectId),
      releaseId: Parse.string(json['release_id']),
      releaseNumber: Parse.integer(json['release_number']),
      lessonCount: Parse.integer(json['lesson_count']),
      assets: Parse.mapList(json['assets'])
          .map(
            (Map<String, dynamic> asset) => RemoteLibraryAsset(
              id: Parse.string(asset['id']),
              kind: Parse.string(asset['kind']),
              mime: Parse.string(asset['mime']),
              bytes: Parse.integer(asset['bytes']),
              sha256: Parse.string(asset['sha256']),
              filename: Parse.stringOrNull(asset['filename']),
            ),
          )
          .toList(growable: false),
      totalBytes: Parse.integer(json['total_bytes']),
    );
  }

  @override
  Future<Uint8List> readAsset(String assetId, {int start = 0, int? end}) =>
      _api.getBytes(ApiPaths.libraryAsset(assetId), start: start, end: end);

  RemoteSubject _subject(Map<String, dynamic> json) => RemoteSubject(
    id: Parse.string(json['id']),
    classLevel: Parse.string(json['class_level']),
    academicYear: Parse.string(json['academic_year']),
    stream: Parse.stringOrNull(json['stream']),
    name: Parse.string(json['name']),
    language: Parse.string(json['language']),
    subjectFamily: Parse.string(json['subject_family'], fallback: 'general'),
    units: Parse.mapList(json['units']).map(_unit).toList(growable: false),
    cards: Parse.mapList(json['cards']).map(_card).toList(growable: false),
    figures: StudyFigure.listFromJson(json['figures']),
  );

  RemoteCard _card(Map<String, dynamic> json) => RemoteCard(
    id: Parse.string(json['id']),
    lessonId: Parse.stringOrNull(json['lesson_id']),
    front: Parse.string(json['front']),
    back: Parse.string(json['back']),
    hint: Parse.stringOrNull(json['hint']),
    tags: Parse.stringList(json['tags']),
    position: Parse.integer(json['position']),
    frontBlocks: StudyBlock.listFromJson(json['front_blocks']),
    hintBlocks: StudyBlock.listFromJson(json['hint_blocks']),
    backBlocks: StudyBlock.listFromJson(json['back_blocks']),
    sourceRefs: SourceRef.listFromJson(json['source_refs']),
    studyFormat: Parse.string(json['study_format'], fallback: 'recall'),
    knowledgeKinds: Parse.stringList(json['knowledge_kinds']),
    assessmentAction: Parse.stringOrNull(json['assessment_action']),
    contentVersion: Parse.integer(json['content_version']),
    contentRevision: Parse.integer(json['content_revision'], fallback: 1),
  );

  RemoteUnit _unit(Map<String, dynamic> json) => RemoteUnit(
    id: Parse.string(json['id']),
    name: Parse.string(json['name']),
    position: Parse.integer(json['position']),
    lessons: Parse.mapList(
      json['lessons'],
    ).map(_lesson).toList(growable: false),
  );

  RemoteLesson _lesson(Map<String, dynamic> json) => RemoteLesson(
    id: Parse.string(json['id']),
    name: Parse.string(json['name']),
    position: Parse.integer(json['position']),
    content: Parse.string(json['content']),
    topicKeys: Parse.stringList(json['topic_keys']),
    revision: Parse.integer(json['revision']),
    parts: LessonPart.listFromJson(json['parts']),
    exercises: Parse.mapList(json['exercises'])
        .map((Map<String, dynamic> exercise) {
          final String lessonId = Parse.string(json['id']);
          return RemoteExercise(
            id: Parse.string(exercise['id']),
            lessonId: Parse.string(exercise['lesson_id'], fallback: lessonId),
            partId: Parse.stringOrNull(exercise['part_id']),
            position: Parse.integer(exercise['position']),
            type: Parse.string(exercise['type']),
            text: Parse.string(exercise['text']),
            stimulusText: Parse.stringOrNull(exercise['stimulus_text']),
            options: Parse.stringList(exercise['options']),
            marks: Parse.decimal(exercise['marks']),
            markingMethod: Parse.string(
              exercise['marking_method'],
              fallback: 'auto_exact',
            ),
            contentRevision: Parse.integer(
              exercise['content_revision'],
              fallback: 1,
            ),
          );
        })
        .toList(growable: false),
    contentVersion: Parse.integer(json['content_version']),
  );
}
