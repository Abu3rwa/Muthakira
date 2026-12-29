import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/srs.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);

/// A bare executor user, enough to run raw SQL while the schema version is
/// being rolled back between the two openings.
class _RawUser implements QueryExecutorUser {
  const _RawUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

const String _bookCsv =
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"الأحياء","كتاب الطالب","الوحدة ١","الفصل ١","المعادلات",10,11,"محتوى"\n';

void main() {
  test('a version 1 library upgrades in place without losing rows', () async {
    final Directory dir = await Directory.systemTemp.createTemp(
      'study_migration',
    );
    addTearDown(() => dir.delete(recursive: true));
    final File file = File(p.join(dir.path, 'study.sqlite'));
    final DateTime now = DateTime.utc(2026, 5, 1, 9);

    // ---- version 1 content, written through the current repository.
    StudyDatabase database = StudyDatabase(NativeDatabase(file));
    final StudyAccess access = StudyAccess()..signIn(_owner);
    int sequence = 0;
    LocalStudyRepository repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => now,
      idFactory: () => 'id-${++sequence}',
    );

    final Subject subject = await repository.createSubject(
      name: 'الأحياء',
      classLevel: '1',
      language: 'ar',
    );
    final ImportPlan plan = await repository.planBookImport(
      document: parseCsvDocument(text: _bookCsv, kind: ImportKind.book),
      defaults: const ImportDefaults(language: 'ar', classLevel: '1'),
      fingerprint: csvFingerprint(_bookCsv),
    );
    await repository.applyImport(plan);
    final Lesson lesson = (await repository.treesFor(
      subject.id,
    )).single.units.single.chapters.single.lessons.single;
    await repository.setLessonCompleted(lesson.id, completed: true);
    final Flashcard card = await repository.createCard(
      subjectId: subject.id,
      lessonId: lesson.id,
      front: 'ما هي الخلية؟',
      back: 'وحدة بناء الكائن الحي',
    );
    final StudySession session = await repository.startSession(
      subjectId: subject.id,
    );
    final SrsState scheduled = await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-1',
      cardId: card.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );
    final int revisionBefore = await repository.revision();
    await database.close();

    // ---- Roll the file back to the version 1 shape: the rich columns did not
    // exist yet, so drop them and tell drift the file is version 1.
    final NativeDatabase raw = NativeDatabase(file);
    await raw.ensureOpen(const _RawUser(2));
    for (final String statement in <String>[
      'ALTER TABLE study_subjects DROP COLUMN subject_family',
      'ALTER TABLE study_lessons DROP COLUMN parts_json',
      'ALTER TABLE study_lessons DROP COLUMN content_version',
      'ALTER TABLE study_cards DROP COLUMN front_blocks_json',
      'ALTER TABLE study_cards DROP COLUMN hint_blocks_json',
      'ALTER TABLE study_cards DROP COLUMN back_blocks_json',
      'ALTER TABLE study_cards DROP COLUMN source_refs_json',
      'ALTER TABLE study_cards DROP COLUMN study_format',
      'ALTER TABLE study_cards DROP COLUMN knowledge_kinds_json',
      'ALTER TABLE study_cards DROP COLUMN assessment_action',
      'ALTER TABLE study_cards DROP COLUMN content_version',
      'ALTER TABLE study_cards DROP COLUMN content_revision',
      'ALTER TABLE study_sessions DROP COLUMN lesson_id',
      'ALTER TABLE study_sessions DROP COLUMN practice_only',
      'PRAGMA user_version = 1',
    ]) {
      await raw.runCustom(statement, const <Object?>[]);
    }
    await raw.close();

    // ---- Reopen: drift runs the additive upgrade and nothing is lost.
    database = StudyDatabase(NativeDatabase(file));
    addTearDown(database.close);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => now,
      idFactory: () => 'id-${++sequence}',
    );

    final List<QueryRow> version = await database
        .customSelect('PRAGMA user_version')
        .get();
    expect(version.single.read<int>('user_version'), 6);

    final Subject upgraded = (await repository.listSubjects()).single;
    expect(upgraded.id, subject.id);
    expect(upgraded.portableId, subject.portableId);
    expect(upgraded.name, 'الأحياء');
    expect(upgraded.subjectFamily, 'general');

    final Lesson upgradedLesson = (await repository.treesFor(
      upgraded.id,
    )).single.units.single.chapters.single.lessons.single;
    expect(upgradedLesson.id, lesson.id);
    expect(upgradedLesson.portableId, lesson.portableId);
    expect(upgradedLesson.content, lesson.content);
    expect(upgradedLesson.completedAt, isNotNull);
    expect(upgradedLesson.isStructured, isFalse);
    expect(upgradedLesson.contentVersion, 0);

    final Flashcard upgradedCard = (await repository.findCard(card.id))!;
    expect(upgradedCard.portableId, card.portableId);
    expect(upgradedCard.front, 'ما هي الخلية؟');
    expect(upgradedCard.back, 'وحدة بناء الكائن الحي');
    expect(upgradedCard.isRich, isFalse);
    expect(upgradedCard.displayFrontBlocks.single.plainText, card.front);
    expect(upgradedCard.studyFormat, 'recall');
    expect(upgradedCard.knowledgeKinds, isEmpty);
    expect(upgradedCard.assessmentAction, isNull);
    expect(upgradedCard.contentVersion, 0);
    expect(upgradedCard.contentRevision, 1);

    final CardWithState schedule = (await repository.cardWithState(card.id))!;
    expect(schedule.state.reps, scheduled.reps);
    expect(schedule.state.revision, scheduled.revision);
    expect(schedule.state.dueAt, scheduled.dueAt);
    expect(schedule.state.phase, scheduled.phase);

    expect(await repository.revision(), revisionBefore);
    // The exercise and download tables arrive empty; lessons keep working.
    expect(await repository.exercisesForLesson(lesson.id), isEmpty);
    expect(
      await database.select(database.studyDownloads).get(),
      isEmpty,
    );
    expect(await repository.exerciseCountsFor(upgraded.id), isEmpty);
    // The figures table arrives with the same upgrade and starts empty.
    expect(await database.select(database.studyFigures).get(), isEmpty);
    expect(await repository.figure(upgraded.id, 'cell-diagram'), isNull);
    final StudySession restored = (await repository.findSession(session.id))!;
    expect(restored.reviewedCount, 1);
    expect(restored.lessonId, isNull);
    expect(restored.practiceOnly, isFalse);

    // The upgraded row still accepts writes.
    await repository.deleteCard(card.id);
    expect(await repository.findCard(card.id), isNull);
  });
}
