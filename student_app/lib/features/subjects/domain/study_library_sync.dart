/// The published school library as the server returns it. The student app may
/// only read this content; it never writes it back.
library;

import 'study_blocks.dart';
import 'study_figure.dart';

/// One exercise as a student may see it before answering. The payload carries
/// no key, model answer or rubric: marking always happens on the server.
class RemoteExercise {
  const RemoteExercise({
    required this.id,
    required this.lessonId,
    required this.position,
    required this.type,
    required this.text,
    required this.marks,
    this.partId,
    this.stimulusText,
    this.options = const <String>[],
    this.markingMethod = 'auto_exact',
    this.contentRevision = 1,
  });

  final String id;
  final String lessonId;
  final String? partId;
  final int position;
  final String type;
  final String text;
  final String? stimulusText;
  final List<String> options;
  final double marks;
  final String markingMethod;
  final int contentRevision;

  bool get isObjective => const <String>{
    'mcq',
    'true_false',
    'fill_blank',
  }.contains(type);
}

class RemoteLesson {
  const RemoteLesson({
    required this.id,
    required this.name,
    required this.position,
    required this.content,
    required this.topicKeys,
    required this.revision,
    this.parts = const <LessonPart>[],
    this.exercises = const <RemoteExercise>[],
    this.contentVersion = 0,
  });

  final String id;
  final String name;
  final int position;
  final String content;
  final List<String> topicKeys;
  final int revision;
  final List<LessonPart> parts;

  /// The textbook's own exercises, visible fields only.
  final List<RemoteExercise> exercises;
  final int contentVersion;
}

class RemoteUnit {
  const RemoteUnit({
    required this.id,
    required this.name,
    required this.position,
    required this.lessons,
  });

  final String id;
  final String name;
  final int position;
  final List<RemoteLesson> lessons;
}

class RemoteCard {
  const RemoteCard({
    required this.id,
    required this.front,
    required this.back,
    required this.tags,
    required this.position,
    this.lessonId,
    this.hint,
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
  final String? lessonId;
  final String front;
  final String back;
  final String? hint;
  final List<String> tags;
  final int position;
  final List<StudyBlock> frontBlocks;
  final List<StudyBlock> hintBlocks;
  final List<StudyBlock> backBlocks;
  final List<SourceRef> sourceRefs;
  final String studyFormat;
  final List<String> knowledgeKinds;
  final String? assessmentAction;
  final int contentVersion;
  final int contentRevision;

  bool get isRich =>
      frontBlocks.isNotEmpty || hintBlocks.isNotEmpty || backBlocks.isNotEmpty;
}

class RemoteSubject {
  const RemoteSubject({
    required this.id,
    required this.classLevel,
    required this.academicYear,
    required this.name,
    required this.language,
    required this.units,
    this.stream,
    this.subjectFamily = 'general',
    this.cards = const <RemoteCard>[],
    this.figures = const <StudyFigure>[],
  });

  final String id;
  final String classLevel;
  final String academicYear;
  final String? stream;
  final String name;
  final String language;
  final String subjectFamily;
  final List<RemoteUnit> units;

  /// Admin-published flashcards. Read-only here: students never import cards.
  final List<RemoteCard> cards;

  /// Sanitised rich figures referenced by `[[fig:key]]` in this subject.
  final List<StudyFigure> figures;
}

abstract interface class StudyLibrarySource {
  /// Published subjects for the signed-in student's school.
  Future<List<RemoteSubject>> fetchLibrary();
}

class LibrarySyncResult {
  const LibrarySyncResult({
    required this.subjects,
    required this.lessons,
    required this.changed,
    this.cards = 0,
    this.exercises = 0,
  });

  final int subjects;
  final int lessons;
  final int cards;
  final int exercises;

  /// True when the local copy differed from the server, so callers can reload.
  final bool changed;
}
