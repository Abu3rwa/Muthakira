import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:student_app/core/storage/app_database.dart';
import 'package:student_app/core/storage/connection.dart';
import 'package:student_app/core/storage/study_connection.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/srs.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_repository.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';

const StudyOwner ownerA = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);
const StudyOwner ownerB = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-b',
);

final DateTime t0 = DateTime.utc(2026, 5, 1, 9);

const ImportDefaults profile = ImportDefaults(language: 'ar', classLevel: '3');

String bookCsv({String subject = 'الأحياء', String lesson = 'المعادلات'}) =>
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"$subject","كتاب الطالب","الوحدة ١","الفصل ١","$lesson",10,11,"أ\n\nب"\n';

Future<ImportPlan> planBookCsv(LocalStudyRepository repository, String csv) =>
    repository.planBookImport(
      document: parseCsvDocument(text: csv, kind: ImportKind.book),
      defaults: profile,
      fingerprint: csvFingerprint(csv),
    );

Future<String> importBook(LocalStudyRepository repository, String csv) async {
  final ImportPlan plan = await planBookCsv(repository, csv);
  expect(plan.canApply, isTrue);
  await repository.applyImport(plan);
  return plan.subjects.single.value.id;
}

Future<Lesson> onlyLesson(
  LocalStudyRepository repository,
  String subjectId,
) async {
  final List<BookTree> trees = await repository.treesFor(subjectId);
  return trees.single.units.single.chapters.single.lessons.single;
}

void main() {
  late StudyDatabase database;
  late StudyAccess access;
  late LocalStudyRepository repository;
  late DateTime now;
  late int sequence;

  setUp(() {
    database = StudyDatabase(NativeDatabase.memory());
    access = StudyAccess()..signIn(ownerA);
    now = t0;
    sequence = 0;
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => now,
      idFactory: () => 'id-${++sequence}',
    );
  });

  tearDown(() => database.close());

  test('the study database is separate from the disposable cache', () {
    expect(studyDatabaseFileName, isNot(cacheDatabaseFileName));
    expect(studyDatabaseFileName, endsWith('.sqlite'));
  });

  test('clearing the ordinary cache leaves the study library intact', () async {
    final AppDatabase cache = AppDatabase(NativeDatabase.memory());
    addTearDown(cache.close);
    await cache
        .into(cache.cacheEntries)
        .insert(
          CacheEntriesCompanion.insert(
            userId: ownerA.userId,
            key: 'catalogue',
            payload: '{}',
            updatedAt: 1,
          ),
        );
    final String subjectId = await importBook(repository, bookCsv());
    await repository.createCard(
      subjectId: subjectId,
      front: 'ما هي الخلية؟',
      back: 'وحدة بناء الكائن الحي',
    );

    await cache.wipeUser(ownerA.userId);

    expect(await cache.select(cache.cacheEntries).get(), isEmpty);
    expect(await repository.findSubject(subjectId), isNotNull);
    expect(await repository.listCards(subjectId), hasLength(1));
  });

  test(
    'signing out hides the library; the same account finds it again',
    () async {
      final String subjectId = await importBook(repository, bookCsv());

      access.signOut();
      await expectLater(
        repository.listSubjects(),
        throwsA(isA<StudyAccessException>()),
      );

      access.signIn(ownerA);
      expect((await repository.listSubjects()).single.id, subjectId);
    },
  );

  test(
    'another owner and another environment cannot reach the library',
    () async {
      final String subjectId = await importBook(repository, bookCsv());
      final Lesson lesson = await onlyLesson(repository, subjectId);
      await repository.createCard(
        subjectId: subjectId,
        lessonId: lesson.id,
        front: 'س',
        back: 'ج',
      );

      access.signOut();
      access.signIn(ownerB);
      expect(await repository.listSubjects(), isEmpty);
      expect(await repository.findSubject(subjectId), isNull);
      expect(await repository.findLesson(lesson.id), isNull);
      expect(await repository.listCards(subjectId), isEmpty);
      expect((await repository.statsFor(subjectId)).lessons, 0);
      expect((await repository.cardCounts(subjectId)).total, 0);
      await expectLater(
        repository.deleteSubject(subjectId),
        throwsA(isA<StudyNotFoundException>()),
      );

      access.signOut();
      access.signIn(
        const StudyOwner(environmentId: 'other-env', userId: 'user-a'),
      );
      await expectLater(
        repository.listSubjects(),
        throwsA(isA<StudyAccessException>()),
      );

      access.signOut();
      access.signIn(ownerA);
      expect(await repository.findSubject(subjectId), isNotNull);
    },
  );

  test(
    'deleting a subject cascades without touching another subject',
    () async {
      final String subjectA = await importBook(repository, bookCsv());
      final Lesson lessonA = await onlyLesson(repository, subjectA);
      final Flashcard cardA = await repository.createCard(
        subjectId: subjectA,
        lessonId: lessonA.id,
        front: 'س أ',
        back: 'ج أ',
      );
      final StudySession session = await repository.startSession(
        subjectId: subjectA,
      );
      final String subjectB = await importBook(
        repository,
        bookCsv(subject: 'الكيمياء'),
      );
      final Flashcard cardB = await repository.createCard(
        subjectId: subjectB,
        front: 'س ب',
        back: 'ج ب',
      );

      await repository.deleteSubject(subjectA);

      expect(await repository.findSubject(subjectA), isNull);
      expect(await repository.findLesson(lessonA.id), isNull);
      expect(await repository.findCard(cardA.id), isNull);
      expect(await repository.findSession(session.id), isNull);
      expect(await repository.treesFor(subjectA), isEmpty);

      expect(await repository.findSubject(subjectB), isNotNull);
      expect(await repository.findCard(cardB.id), isNotNull);
      final List<SrsStateRow> schedules = await database
          .select(database.srsStates)
          .get();
      expect(schedules.map((SrsStateRow row) => row.cardId), <String>[
        cardB.id,
      ]);
      expect(
        (await database.select(database.studyBooks).get()).every(
          (StudyBookRow row) => row.subjectId == subjectB,
        ),
        isTrue,
      );
    },
  );

  test('a stale callback cannot revive content after deletion', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final Subject staleSubject = (await repository.findSubject(subjectId))!;
    final Lesson lesson = await onlyLesson(repository, subjectId);
    final ImportPlan oldPlan = await planBookCsv(repository, bookCsv());

    await repository.deleteSubject(subjectId);

    await expectLater(
      repository.updateSubject(staleSubject),
      throwsA(isA<StudyNotFoundException>()),
    );
    await expectLater(
      repository.setLessonCompleted(lesson.id, completed: true),
      throwsA(isA<StudyNotFoundException>()),
    );
    await expectLater(
      repository.createCard(subjectId: subjectId, front: 'س', back: 'ج'),
      throwsA(isA<StudyNotFoundException>()),
    );
    await expectLater(
      repository.applyImport(oldPlan),
      throwsA(isA<StaleImportPlanException>()),
    );
    expect(await repository.listSubjects(), isEmpty);
  });

  test('foreign keys are enforced on every connection', () async {
    final List<dynamic> pragma = await database
        .customSelect('PRAGMA foreign_keys')
        .get();
    expect(pragma.single.read<int>('foreign_keys'), 1);

    await expectLater(
      database
          .into(database.studyBooks)
          .insert(
            StudyBooksCompanion.insert(
              environmentId: ownerA.environmentId,
              userId: ownerA.userId,
              id: 'orphan-book',
              portableId: 'orphan-portable',
              subjectId: 'missing-subject',
              title: 'كتاب بلا مادة',
              createdAt: 0,
              updatedAt: 0,
            ),
          ),
      throwsA(
        predicate(
          (Object? error) =>
              error.toString().toUpperCase().contains('FOREIGN KEY'),
        ),
      ),
    );

    await expectLater(
      database
          .into(database.studySubjects)
          .insert(
            StudySubjectsCompanion.insert(
              environmentId: ownerA.environmentId,
              userId: ownerA.userId,
              id: 'bad-class',
              portableId: 'bad-class-portable',
              name: 'مادة',
              classLevel: '9',
              language: 'ar',
              iconKey: 'book',
              color: 0,
              createdAt: 0,
              updatedAt: 0,
            ),
          ),
      throwsA(
        predicate(
          (Object? error) => error.toString().toUpperCase().contains('CHECK'),
        ),
      ),
    );
  });

  test(
    'a plan built before the library moved is refused before writing',
    () async {
      final ImportPlan preview = await planBookCsv(repository, bookCsv());
      await repository.createSubject(
        name: 'مادة أخرى',
        classLevel: '2',
        language: 'ar',
      );

      await expectLater(
        repository.applyImport(preview),
        throwsA(isA<StaleImportPlanException>()),
      );

      final List<Subject> subjects = await repository.listSubjects();
      expect(subjects, hasLength(1));
      expect(await repository.treesFor(subjects.single.id), isEmpty);
    },
  );

  test('a failure halfway through an apply rolls back every row', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final Flashcard existing = await repository.createCard(
      subjectId: subjectId,
      front: 'س',
      back: 'ج',
    );
    final int revision = await repository.revision();

    final ImportPlan plan = ImportPlan(
      fingerprint: 'rollback',
      studyRevision: revision,
      subjects: <PlannedNode<Subject>>[
        PlannedNode<Subject>(
          action: PlanAction.create,
          portableId: 'rollback-portable',
          value: Subject(
            id: 'rollback-subject',
            portableId: 'rollback-portable',
            name: 'مادة مؤقتة',
            classLevel: '1',
            language: 'ar',
            iconKey: 'book',
            color: 0xFF173F48,
            createdAt: now,
            updatedAt: now,
          ),
        ),
      ],
      cards: <PlannedNode<Flashcard>>[
        PlannedNode<Flashcard>(
          action: PlanAction.create,
          portableId: existing.portableId,
          value: Flashcard(
            id: 'rollback-card',
            portableId: existing.portableId,
            subjectId: subjectId,
            front: 'مكرر',
            back: 'ج',
            tags: const <String>[],
            source: CardSource.manual,
            createdAt: now,
            updatedAt: now,
          ),
        ),
      ],
    );

    await expectLater(repository.applyImport(plan), throwsA(anything));

    expect(await repository.findSubject('rollback-subject'), isNull);
    expect(await repository.findCard('rollback-card'), isNull);
    expect(await repository.revision(), revision);
    expect(await repository.listSubjects(), hasLength(1));
  });

  test(
    'completion survives a reimport and only content writes move the revision',
    () async {
      final String subjectId = await importBook(repository, bookCsv());
      final Lesson lesson = await onlyLesson(repository, subjectId);
      await repository.setLessonCompleted(lesson.id, completed: true);
      final int revision = await repository.revision();

      final ImportPlan again = await planBookCsv(repository, bookCsv());
      expect(again.insertCount, 0);
      expect(again.updateCount, 0);
      expect(again.unchangedCount, greaterThan(0));
      await repository.applyImport(again);

      expect(await repository.revision(), revision);
      expect((await repository.findLesson(lesson.id))!.completedAt, isNotNull);

      await repository.createCard(subjectId: subjectId, front: 'س', back: 'ج');
      expect(await repository.revision(), revision + 1);
    },
  );

  test('export writes the contract the importer reads', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final Lesson lesson = await onlyLesson(repository, subjectId);
    await repository.createCard(
      subjectId: subjectId,
      lessonId: lesson.id,
      front: 'ما هي الخلية؟',
      back: 'وحدة بناء الكائن الحي',
    );

    final String book = await repository.exportBook(subjectId);
    final ImportPlan replan = await repository.planBookImport(
      document: parseCsvDocument(text: book, kind: ImportKind.book),
      defaults: profile,
      fingerprint: csvFingerprint(book),
    );
    expect(replan.canApply, isTrue);
    expect(replan.insertCount, 0);
    expect(replan.updateCount, 0);

    final String cards = await repository.exportCards(subjectId);
    expect(cards, contains('ما هي الخلية؟'));
  });

  test('tree, location and stats read back the imported hierarchy', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final List<BookTree> trees = await repository.treesFor(subjectId);
    final BookTree tree = trees.single;
    expect(tree.book.title, 'كتاب الطالب');
    expect(tree.units, hasLength(1));
    expect(tree.units.single.unit.title, 'الوحدة ١');
    final ChapterNode chapterNode = tree.units.single.chapters.single;
    final Chapter chapter = chapterNode.chapter;
    expect(chapter.isImplicit, isFalse);
    expect(chapter.title, 'الفصل ١');
    final Lesson lesson = chapterNode.lessons.single;
    expect(lesson.title, 'المعادلات');
    expect(lesson.pageStart, 10);
    expect(lesson.pageEnd, 11);
    expect(lesson.content, contains('أ'));

    final LessonLocation location = (await repository.locateLesson(lesson.id))!;
    expect(location.subjectId, subjectId);
    expect(location.bookTitle, 'كتاب الطالب');
    expect(location.unitTitle, 'الوحدة ١');
    expect(location.chapterTitle, 'الفصل ١');
    expect(location.previousLessonId, isNull);
    expect(location.nextLessonId, isNull);

    final SubjectStats before = await repository.statsFor(subjectId);
    expect(before.books, 1);
    expect(before.units, 1);
    expect(before.lessons, 1);
    expect(before.completedLessons, 0);
    expect(before.progress, 0);

    await repository.setLessonCompleted(lesson.id, completed: true);
    final SubjectStats after = await repository.statsFor(subjectId);
    expect(after.completedLessons, 1);
    expect(after.progress, 1);

    final LibrarySnapshot snapshot = await repository.snapshot();
    expect(snapshot.subjects, hasLength(1));
    expect(snapshot.books, hasLength(1));
    expect(snapshot.units, hasLength(1));
    expect(snapshot.chapters, hasLength(1));
    expect(snapshot.lessons, hasLength(1));
  });

  test('the queue puts due cards before new ones', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final Flashcard first = await repository.createCard(
      subjectId: subjectId,
      front: 'أ',
      back: '١',
    );
    final Flashcard second = await repository.createCard(
      subjectId: subjectId,
      front: 'ب',
      back: '٢',
    );
    final StudySession session = await repository.startSession(
      subjectId: subjectId,
    );
    final List<CardWithState> initial = await repository.queue(
      subjectId: subjectId,
    );
    expect(initial.map((CardWithState item) => item.card.id), <String>[
      first.id,
      second.id,
    ]);

    await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-1',
      cardId: first.id,
      grade: SrsGrade.good,
      expectedRevision: initial.first.state.revision,
    );
    now = now.add(const Duration(days: 2));
    final Flashcard third = await repository.createCard(
      subjectId: subjectId,
      front: 'ج',
      back: '٣',
    );

    final List<CardWithState> later = await repository.queue(
      subjectId: subjectId,
    );
    expect(later.map((CardWithState item) => item.card.id), <String>[
      first.id,
      second.id,
      third.id,
    ]);
    final List<CardWithState> reviewOnly = await repository.queue(
      subjectId: subjectId,
      includeNew: false,
    );
    expect(reviewOnly.map((CardWithState item) => item.card.id), <String>[
      first.id,
    ]);

    final CardCounts counts = await repository.cardCounts(subjectId);
    expect(counts.total, 3);
    expect(counts.fresh, 2);
    expect(counts.due, 1);
  });

  test('rating is idempotent and a stale revision changes nothing', () async {
    final String subjectId = await importBook(repository, bookCsv());
    final Flashcard first = await repository.createCard(
      subjectId: subjectId,
      front: 'أ',
      back: '١',
    );
    final Flashcard second = await repository.createCard(
      subjectId: subjectId,
      front: 'ب',
      back: '٢',
    );
    final StudySession session = await repository.startSession(
      subjectId: subjectId,
    );

    final SrsState once = await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-1',
      cardId: first.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );
    final SrsState retried = await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-1',
      cardId: first.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );
    expect(retried.revision, once.revision);
    expect(retried.dueAt, once.dueAt);

    final StudySession midway = (await repository.findSession(session.id))!;
    expect(midway.cursor, 1);
    expect(midway.reviewedCount, 1);

    await expectLater(
      repository.rateCard(
        sessionId: session.id,
        eventId: 'event-2',
        cardId: second.id,
        grade: SrsGrade.good,
        expectedRevision: 7,
      ),
      throwsA(isA<SrsConflictException>()),
    );
    expect((await repository.findSession(session.id))!.cursor, 1);

    final SrsState done = await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-2',
      cardId: second.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );
    expect(done.revision, 1);

    final StudySession finished = (await repository.findSession(session.id))!;
    expect(finished.isFinished, isTrue);
    expect(finished.reviewedCount, 2);
    expect(finished.againCount, 0);
    expect(await repository.activeSession(subjectId: subjectId), isNull);
  });

  test(
    'a deleted queued card is skipped instead of blocking the session',
    () async {
      final String subjectId = await importBook(repository, bookCsv());
      final Flashcard first = await repository.createCard(
        subjectId: subjectId,
        front: 'أ',
        back: '١',
      );
      final Flashcard second = await repository.createCard(
        subjectId: subjectId,
        front: 'ب',
        back: '٢',
      );
      final StudySession session = await repository.startSession(
        subjectId: subjectId,
      );
      await repository.deleteCard(first.id);

      final SrsState rated = await repository.rateCard(
        sessionId: session.id,
        eventId: 'skip-1',
        cardId: second.id,
        grade: SrsGrade.good,
        expectedRevision: 0,
      );
      expect(rated.revision, 1);

      final StudySession finished = (await repository.findSession(session.id))!;
      expect(finished.cursor, 2);
      expect(finished.isFinished, isTrue);
      expect(finished.reviewedCount, 1);
    },
  );

  test(
    'a review run in another subject leaves the first session open',
    () async {
      final String subjectA = await importBook(repository, bookCsv());
      await repository.createCard(subjectId: subjectA, front: 'أ', back: '١');
      final StudySession sessionA = await repository.startSession(
        subjectId: subjectA,
      );
      final String subjectB = await importBook(
        repository,
        bookCsv(subject: 'الكيمياء'),
      );
      await repository.createCard(subjectId: subjectB, front: 'ب', back: '٢');

      expect(
        (await repository.activeSession(subjectId: subjectA))?.id,
        sessionA.id,
      );
      expect(await repository.activeSession(subjectId: subjectB), isNull);

      final StudySession sessionB = await repository.startSession(
        subjectId: subjectB,
      );

      expect(sessionB.id, isNot(sessionA.id));
      expect((await repository.findSession(sessionA.id))!.isFinished, isFalse);
      expect(
        (await repository.activeSession(subjectId: subjectA))?.id,
        sessionA.id,
      );
      expect(
        (await repository.activeSession(subjectId: subjectB))?.id,
        sessionB.id,
      );
    },
  );

  test(
    'the same account keeps its library after logout and a reopen',
    () async {
      final Directory directory = await Directory.systemTemp.createTemp(
        'mothakira_study',
      );
      final File file = File(p.join(directory.path, 'study.sqlite'));
      final StudyAccess firstAccess = StudyAccess()..signIn(ownerA);
      final StudyDatabase first = StudyDatabase(NativeDatabase(file));
      int counter = 0;
      final LocalStudyRepository firstRepository = LocalStudyRepository(
        database: first,
        access: firstAccess,
        environmentId: 'test-env',
        clock: () => t0,
        idFactory: () => 'file-${++counter}',
      );
      final String subjectId = await importBook(firstRepository, bookCsv());
      await firstRepository.createCard(
        subjectId: subjectId,
        front: 'س',
        back: 'ج',
      );
      firstAccess.signOut();
      await first.close();

      final StudyDatabase second = StudyDatabase(NativeDatabase(file));
      try {
        final StudyAccess secondAccess = StudyAccess()..signIn(ownerA);
        final LocalStudyRepository secondRepository = LocalStudyRepository(
          database: second,
          access: secondAccess,
          environmentId: 'test-env',
          clock: () => t0,
          idFactory: () => 'file-${++counter}',
        );
        expect((await secondRepository.listSubjects()).single.id, subjectId);
        expect(await secondRepository.listCards(subjectId), hasLength(1));

        secondAccess.signOut();
        await expectLater(
          secondRepository.listSubjects(),
          throwsA(isA<StudyAccessException>()),
        );
      } finally {
        await second.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
