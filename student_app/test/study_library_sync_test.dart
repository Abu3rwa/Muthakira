import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/srs.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_library_sync.dart';
import 'package:student_app/features/subjects/domain/study_repository.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);

class _FakeSource implements StudyLibrarySource {
  _FakeSource(this.subjects);

  List<RemoteSubject> subjects;
  int calls = 0;

  @override
  Future<List<RemoteSubject>> fetchLibrary() async {
    calls += 1;
    return subjects;
  }
}

class _FlakySource implements StudyLibrarySource {
  _FlakySource(this.subjects, {this.failure});

  List<RemoteSubject> subjects;
  final AppFailure? failure;
  int calls = 0;

  @override
  Future<List<RemoteSubject>> fetchLibrary() async {
    calls += 1;
    if (calls == 1) throw failure ?? const AppFailure.timeout();
    return subjects;
  }
}

RemoteLesson _lesson(
  String id, {
  String name = 'الدرس الأول',
  int position = 0,
  String content = 'محتوى الدرس',
  int revision = 1,
  List<RemoteExercise> exercises = const <RemoteExercise>[],
}) => RemoteLesson(
  id: id,
  name: name,
  position: position,
  content: content,
  topicKeys: const <String>['الخلية'],
  revision: revision,
  exercises: exercises,
);

RemoteExercise _exercise(
  String id, {
  String lessonId = 'lesson-1',
  int position = 0,
  String type = 'short_answer',
  String text = 'اشرح وظيفة النواة.',
  double marks = 2,
  String? stimulusText,
  List<String> options = const <String>[],
}) => RemoteExercise(
  id: id,
  lessonId: lessonId,
  position: position,
  type: type,
  text: text,
  marks: marks,
  stimulusText: stimulusText,
  options: options,
);

RemoteSubject _subject({
  String id = 'subject-1',
  String name = 'الأحياء',
  String classLevel = '1',
  String language = 'ar',
  String subjectFamily = 'general',
  List<RemoteUnit> units = const <RemoteUnit>[],
  List<RemoteCard> cards = const <RemoteCard>[],
}) => RemoteSubject(
  id: id,
  classLevel: classLevel,
  academicYear: '2026',
  name: name,
  language: language,
  subjectFamily: subjectFamily,
  units: units,
  cards: cards,
);

RemoteCard _card(
  String id, {
  String? lessonId,
  String front = 'ما هي الخلية؟',
  String back = 'أصغر وحدة في الكائن الحي',
}) => RemoteCard(
  id: id,
  lessonId: lessonId,
  front: front,
  back: back,
  hint: 'تلميح',
  tags: const <String>['الخلية'],
  position: 0,
);

RemoteUnit _unit(String id, List<RemoteLesson> lessons) =>
    RemoteUnit(id: id, name: 'الوحدة ١', position: 0, lessons: lessons);

RemoteLesson _richLesson() => const RemoteLesson(
  id: 'lesson-1',
  name: 'الدرس الأول',
  position: 0,
  content: 'محتوى الدرس',
  topicKeys: <String>['الخلية'],
  revision: 5,
  contentVersion: 2,
  parts: <LessonPart>[
    LessonPart(
      id: 'part-1',
      role: 'concept',
      heading: 'مقدمة الدرس',
      kinds: <String>['definition'],
      pageStart: 10,
      pageEnd: 12,
      blocks: <StudyBlock>[
        StudyBlock(
          id: 'lp-text',
          type: 'text',
          data: <String, Object?>{'text': 'نص الجزء الأول'},
        ),
        StudyBlock(
          id: 'lp-math',
          type: 'math',
          data: <String, Object?>{
            'tex': r'x^2 + y^2',
            'plain_text': 'إكس تربيع',
          },
        ),
      ],
    ),
  ],
);

RemoteCard _richCard({
  String back = 'الإجابة النموذجية',
  int contentRevision = 2,
}) => RemoteCard(
  id: 'card-1',
  lessonId: 'lesson-1',
  front: 'فسّر الآية في ضوء الدرس.',
  back: back,
  hint: 'تلميح الدرس',
  tags: const <String>['الخلية'],
  position: 0,
  frontBlocks: const <StudyBlock>[
    StudyBlock(
      id: 'front-quote',
      type: 'quote',
      role: 'stimulus',
      data: <String, Object?>{
        'text': 'إن الله لا يغير ما بقوم حتى يغيروا ما بأنفسهم',
        'attribution': 'الرعد ١١',
      },
      raw: <String, Object?>{
        'id': 'front-quote',
        'type': 'quote',
        'role': 'stimulus',
        'data': <String, Object?>{
          'text': 'إن الله لا يغير ما بقوم حتى يغيروا ما بأنفسهم',
          'attribution': 'الرعد ١١',
        },
        'future_field': 'kept',
      },
    ),
    StudyBlock(
      id: 'front-prompt',
      type: 'text',
      role: 'prompt',
      data: <String, Object?>{'text': 'فسّر الآية في ضوء الدرس.'},
    ),
  ],
  hintBlocks: const <StudyBlock>[
    StudyBlock(
      id: 'hint-text',
      type: 'text',
      role: 'hint',
      data: <String, Object?>{'text': 'تلميح الدرس'},
    ),
  ],
  backBlocks: <StudyBlock>[
    StudyBlock(
      id: 'back-text',
      type: 'text',
      role: 'answer',
      data: <String, Object?>{'text': back},
    ),
    const StudyBlock(
      id: 'back-math',
      type: 'math',
      role: 'explanation',
      data: <String, Object?>{'tex': r'x^2 + y^2', 'plain_text': 'إكس تربيع'},
    ),
    const StudyBlock(
      id: 'back-list',
      type: 'list',
      role: 'evidence',
      data: <String, Object?>{
        'items': <Object?>['أولا', 'ثانيا'],
        'ordered': true,
      },
    ),
    const StudyBlock(
      id: 'back-table',
      type: 'table',
      data: <String, Object?>{
        'headers': <Object?>['العنصر', 'الرمز'],
        'rows': <Object?>[
          <Object?>['الخلية', 'C'],
        ],
      },
    ),
  ],
  sourceRefs: const <SourceRef>[
    SourceRef(<String, Object?>{
      'id': 'ref-1',
      'origin': 'admin_library',
      'lesson_id': 'lesson-1',
      'part_id': 'part-1',
      'block_ids': <String>['front-quote'],
      'relation': 'quotation',
      'quote': 'إن الله لا يغير',
      'page_start': 10,
      'page_end': 10,
      'lesson_revision': 5,
    }),
    SourceRef(<String, Object?>{
      'id': 'ref-2',
      'origin': 'manual_attribution',
      'relation': 'explanation',
      'quote': 'ملاحظة المعلم',
      'lesson_revision': 5,
    }),
  ],
  studyFormat: 'sequence',
  knowledgeKinds: const <String>['concept', 'procedure'],
  assessmentAction: 'explain',
  contentVersion: 3,
  contentRevision: contentRevision,
);

RemoteSubject _richSubject({RemoteCard? card}) => _subject(
  subjectFamily: 'science',
  units: <RemoteUnit>[
    _unit('unit-1', <RemoteLesson>[_richLesson()]),
  ],
  cards: <RemoteCard>[card ?? _richCard()],
);

void main() {
  late StudyDatabase database;
  late StudyAccess access;
  late LocalStudyRepository repository;

  setUp(() {
    database = StudyDatabase(NativeDatabase.memory());
    access = StudyAccess()..signIn(_owner);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      idFactory: (() {
        int sequence = 0;
        return () => 'id-${++sequence}';
      })(),
    );
  });

  tearDown(() => database.close());

  test('sync is a no-op without a remote source', () async {
    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.changed, isFalse);
    expect(await repository.listSubjects(), isEmpty);
  });

  test('an offline failure is retried once and then succeeds', () async {
    final _FlakySource source = _FlakySource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );

    final LibrarySyncResult result = await repository.syncLibrary();
    expect(source.calls, 2);
    expect(result.changed, isTrue);
    expect((await repository.listSubjects()).single.name, 'الأحياء');
  });

  test('a rejected request is not retried', () async {
    final _FlakySource source = _FlakySource(
      <RemoteSubject>[],
      failure: AppFailure.api(code: 'FORBIDDEN', status: 403),
    );
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );

    await expectLater(repository.syncLibrary(), throwsA(isA<ApiFailure>()));
    expect(source.calls, 1);
  });

  test('the first sync copies published subjects and lessons', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );

    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.changed, isTrue);
    expect(result.subjects, 1);
    expect(result.lessons, 1);

    final List<Subject> subjects = await repository.listSubjects();
    expect(subjects.single.name, 'الأحياء');
    expect(subjects.single.portableId, 'srv:subject-1');

    final List<BookTree> trees = await repository.treesFor(subjects.single.id);
    final Lesson lesson =
        trees.single.units.single.chapters.single.lessons.single;
    expect(lesson.title, 'الدرس الأول');
    expect(lesson.content, 'محتوى الدرس');
    expect(lesson.portableId, 'srv:lesson-1');
  });

  test('a repeated sync reports no change and keeps row ids', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );
    await repository.syncLibrary();
    final String subjectId = (await repository.listSubjects()).single.id;
    final Lesson first = (await repository.treesFor(
      subjectId,
    )).single.units.single.chapters.single.lessons.single;

    final LibrarySyncResult again = await repository.syncLibrary();
    expect(again.changed, isFalse);

    final Lesson second = (await repository.treesFor(
      subjectId,
    )).single.units.single.chapters.single.lessons.single;
    expect(second.id, first.id);
  });

  test('a new lesson revision updates content in place', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );
    await repository.syncLibrary();
    final String subjectId = (await repository.listSubjects()).single.id;

    source.subjects = <RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[
            _lesson('lesson-1', content: 'نص محدّث', revision: 2),
          ]),
        ],
      ),
    ];
    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.changed, isTrue);

    final Lesson lesson = (await repository.treesFor(
      subjectId,
    )).single.units.single.chapters.single.lessons.single;
    expect(lesson.content, 'نص محدّث');
    expect(lesson.revision, 2);
  });

  test('a lesson moved to another unit keeps its progress and cards', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );
    await repository.syncLibrary();
    final String subjectId = (await repository.listSubjects()).single.id;
    final Lesson first = (await repository.treesFor(
      subjectId,
    )).single.units.single.chapters.single.lessons.single;
    await repository.setLessonCompleted(first.id, completed: true);
    final Flashcard card = await repository.createCard(
      subjectId: subjectId,
      lessonId: first.id,
      front: 'سؤالي',
      back: 'جوابي',
    );

    source.subjects = <RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', const <RemoteLesson>[]),
          RemoteUnit(
            id: 'unit-2',
            name: 'الوحدة ٢',
            position: 1,
            lessons: <RemoteLesson>[_lesson('lesson-1', position: 2)],
          ),
        ],
      ),
    ];
    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.changed, isTrue);

    final BookTree tree = (await repository.treesFor(subjectId)).single;
    expect(tree.units, hasLength(2));
    expect(tree.units[0].chapters.single.lessons, isEmpty);
    final Lesson moved = tree.units[1].chapters.single.lessons.single;
    expect(moved.id, first.id);
    expect(moved.completedAt, isNotNull);

    final List<CardWithState> cards = await repository.cardsWithState(
      subjectId,
    );
    expect(cards.single.card.id, card.id);
    expect(cards.single.card.lessonId, first.id);
  });

  test(
    'unpublished content disappears but the student keeps their cards',
    () async {
      final _FakeSource source = _FakeSource(<RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
          ],
        ),
      ]);
      repository = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: source,
      );
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      final Lesson lesson = (await repository.treesFor(
        subjectId,
      )).single.units.single.chapters.single.lessons.single;
      await repository.createCard(
        subjectId: subjectId,
        lessonId: lesson.id,
        front: 'سؤالي',
        back: 'جوابي',
      );

      source.subjects = <RemoteSubject>[];
      await repository.syncLibrary();

      expect((await repository.listSubjects()).single.id, subjectId);
      expect(await repository.treesFor(subjectId), isEmpty);
      final List<CardWithState> cards = await repository.cardsWithState(
        subjectId,
      );
      expect(cards, hasLength(1));
      expect(cards.single.card.lessonId, isNull);
    },
  );

  test('an unused unpublished subject is removed entirely', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );
    await repository.syncLibrary();
    expect(await repository.listSubjects(), hasLength(1));

    source.subjects = <RemoteSubject>[];
    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.changed, isTrue);
    expect(await repository.listSubjects(), isEmpty);
  });

  test('student-created subjects are not removed by a sync', () async {
    final Subject mine = await repository.createSubject(
      name: 'مادة الطالب',
      classLevel: '2',
      language: 'ar',
      color: 0xFF173F48,
    );
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(
        units: <RemoteUnit>[
          _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
        ],
      ),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );

    await repository.syncLibrary();
    await repository.syncLibrary();
    source.subjects = <RemoteSubject>[];
    await repository.syncLibrary();

    final List<Subject> subjects = await repository.listSubjects();
    expect(subjects.single.id, mine.id);
  });

  test('subjects outside the app class levels are skipped', () async {
    final _FakeSource source = _FakeSource(<RemoteSubject>[
      _subject(classLevel: '4'),
    ]);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      remote: source,
    );

    final LibrarySyncResult result = await repository.syncLibrary();
    expect(result.subjects, 0);
    expect(result.changed, isFalse);
    expect(await repository.listSubjects(), isEmpty);
  });

  group('textbook exercises', () {
    late _FakeSource source;

    LocalStudyRepository connect(List<RemoteExercise> exercises) {
      source = _FakeSource(<RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1', exercises: exercises)]),
          ],
        ),
      ]);
      repository = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: source,
      );
      return repository;
    }

    test('a sync copies the visible exercise fields only', () async {
      await connect(<RemoteExercise>[
        _exercise('ex-1'),
        _exercise(
          'ex-2',
          position: 1,
          type: 'mcq',
          text: 'ما وحدة بناء الكائن الحي؟',
          marks: 1,
          options: const <String>['الخلية', 'النسيج'],
        ),
      ]).syncLibrary();

      final Subject item = (await repository.listSubjects()).single;
      final Lesson lesson = (await repository.treesFor(
        item.id,
      )).single.units.single.chapters.single.lessons.single;
      final List<LessonExercise> exercises = await repository.exercisesForLesson(
        lesson.id,
      );
      expect(exercises, hasLength(2));
      expect(exercises.first.text, 'اشرح وظيفة النواة.');
      expect(exercises.first.isObjective, isFalse);
      expect(exercises.last.isObjective, isTrue);
      expect(exercises.last.options, <String>['الخلية', 'النسيج']);
      expect(await repository.exerciseCountsFor(item.id), <String, int>{
        lesson.id: 2,
      });

      final LibrarySyncResult again = await repository.syncLibrary();
      expect(again.changed, isFalse);
      expect(again.exercises, 2);
      expect(
        (await repository.exercisesForLesson(lesson.id)).first.id,
        exercises.first.id,
      );
    });

    test('an edit updates in place and a removal drops the exercise', () async {
      await connect(<RemoteExercise>[
        _exercise('ex-1'),
        _exercise('ex-2', position: 1),
      ]).syncLibrary();
      final Subject item = (await repository.listSubjects()).single;
      final Lesson lesson = (await repository.treesFor(
        item.id,
      )).single.units.single.chapters.single.lessons.single;
      final String keptId = (await repository.exercisesForLesson(
        lesson.id,
      )).first.id;

      source.subjects = <RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[
              _lesson(
                'lesson-1',
                exercises: <RemoteExercise>[
                  _exercise('ex-1', text: 'اذكر وظيفتين للنواة.', marks: 3),
                ],
              ),
            ]),
          ],
        ),
      ];
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.changed, isTrue);

      final List<LessonExercise> exercises = await repository.exercisesForLesson(
        lesson.id,
      );
      expect(exercises, hasLength(1));
      expect(exercises.single.id, keptId);
      expect(exercises.single.text, 'اذكر وظيفتين للنواة.');
      expect(exercises.single.marks, 3);
    });

    test('an exercise whose lesson is missing stays off the device', () async {
      await connect(<RemoteExercise>[
        _exercise('ex-1', lessonId: 'lesson-unknown'),
      ]).syncLibrary();
      final Subject item = (await repository.listSubjects()).single;
      final Lesson lesson = (await repository.treesFor(
        item.id,
      )).single.units.single.chapters.single.lessons.single;
      expect(await repository.exercisesForLesson(lesson.id), isEmpty);
      expect(await repository.exerciseCountsFor(item.id), isEmpty);
    });
  });

  group('admin flashcards', () {
    late _FakeSource source;

    setUp(() {
      source = _FakeSource(<RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
          ],
          cards: <RemoteCard>[
            _card('card-1', lessonId: 'lesson-1'),
            _card('card-2', front: 'بطاقة عامة'),
          ],
        ),
      ]);
      repository = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: source,
      );
    });

    test('the first sync imports cards and binds them to lessons', () async {
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.cards, 2);
      expect(result.changed, isTrue);

      final String subjectId = (await repository.listSubjects()).single.id;
      final String lessonId = (await repository.treesFor(
        subjectId,
      )).single.units.single.chapters.single.lessons.single.id;
      final List<CardWithState> cards = await repository.cardsWithState(
        subjectId,
      );
      expect(cards, hasLength(2));
      final CardWithState bound = cards.singleWhere(
        (CardWithState card) => card.card.front == 'ما هي الخلية؟',
      );
      expect(bound.card.lessonId, lessonId);
      expect(bound.card.portableId, 'srv:card-1');
      expect(bound.card.hint, 'تلميح');
      expect(bound.card.tags, <String>['الخلية']);
      expect(bound.isNew, isTrue);
      final CardWithState wide = cards.singleWhere(
        (CardWithState card) => card.card.front == 'بطاقة عامة',
      );
      expect(wide.card.lessonId, isNull);
    });

    test('a repeated sync is a no-op and keeps card ids', () async {
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      final List<CardWithState> first = await repository.cardsWithState(
        subjectId,
      );

      final LibrarySyncResult again = await repository.syncLibrary();
      expect(again.changed, isFalse);
      expect(again.cards, 2);

      final List<CardWithState> second = await repository.cardsWithState(
        subjectId,
      );
      expect(
        second.map((CardWithState card) => card.card.id),
        first.map((CardWithState card) => card.card.id),
      );
    });

    test('an edited admin card keeps its SRS progress', () async {
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      final StudySession session = await repository.startSession(
        subjectId: subjectId,
      );
      final String ratedId = session.currentCardId!;
      final CardWithState before = (await repository.cardWithState(ratedId))!;
      await repository.rateCard(
        sessionId: session.id,
        eventId: 'event-1',
        cardId: ratedId,
        grade: SrsGrade.good,
        expectedRevision: before.state.revision,
      );

      source.subjects = <RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
          ],
          cards: <RemoteCard>[
            _card('card-1', lessonId: 'lesson-1', front: 'نص محدّث'),
            _card('card-2', front: 'عامة محدّثة'),
          ],
        ),
      ];
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.changed, isTrue);

      final CardWithState after = (await repository.cardWithState(ratedId))!;
      expect(after.card.front, isNot(before.card.front));
      expect(after.state.reps, greaterThan(0));
      expect(after.isNew, isFalse);
    });

    test('removed admin cards disappear but student cards survive', () async {
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      final Flashcard mine = await repository.createCard(
        subjectId: subjectId,
        front: 'سؤالي',
        back: 'جوابي',
      );

      source.subjects = <RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
          ],
          cards: <RemoteCard>[_card('card-1', lessonId: 'lesson-1')],
        ),
      ];
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.changed, isTrue);
      expect(result.cards, 1);

      final List<CardWithState> cards = await repository.cardsWithState(
        subjectId,
      );
      expect(cards, hasLength(2));
      expect(
        cards.map((CardWithState card) => card.card.portableId),
        containsAll(<String>['srv:card-1', mine.portableId]),
      );
    });

    test('a card for an unpublished lesson is not imported', () async {
      source.subjects = <RemoteSubject>[
        _subject(
          units: <RemoteUnit>[
            _unit('unit-1', <RemoteLesson>[_lesson('lesson-1')]),
          ],
          cards: <RemoteCard>[_card('card-9', lessonId: 'lesson-hidden')],
        ),
      ];

      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.cards, 0);
      final String subjectId = (await repository.listSubjects()).single.id;
      expect(await repository.cardsWithState(subjectId), isEmpty);
    });

    test('unpublishing the subject removes only the admin cards', () async {
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      await repository.createCard(
        subjectId: subjectId,
        front: 'سؤالي',
        back: 'جوابي',
      );

      source.subjects = <RemoteSubject>[];
      await repository.syncLibrary();

      final List<CardWithState> cards = await repository.cardsWithState(
        subjectId,
      );
      expect(cards.single.card.front, 'سؤالي');
      expect(cards.single.card.lessonId, isNull);
    });
  });

  group('rich managed content', () {
    late _FakeSource source;

    setUp(() {
      source = _FakeSource(<RemoteSubject>[_richSubject()]);
      repository = LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: source,
      );
    });

    test('sync stores the card blocks, refs and provenance', () async {
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.changed, isTrue);
      expect(result.cards, 1);

      final Subject subject = (await repository.listSubjects()).single;
      expect(subject.isManaged, isTrue);
      expect(subject.subjectFamily, 'science');

      final Lesson lesson = (await repository.treesFor(
        subject.id,
      )).single.units.single.chapters.single.lessons.single;
      expect(lesson.isStructured, isTrue);
      expect(lesson.contentVersion, 2);
      expect(lesson.revision, 5);
      final LessonPart part = lesson.parts.single;
      expect(part.role, 'concept');
      expect(part.heading, 'مقدمة الدرس');
      expect(part.kinds, <String>['definition']);
      expect(part.pageStart, 10);
      expect(part.pageEnd, 12);
      expect(part.blocks.map((StudyBlock block) => block.type), <String>[
        'text',
        'math',
      ]);
      expect(part.blocks.last.plainText, 'إكس تربيع');

      final Flashcard card = (await repository.cardsWithState(
        subject.id,
      )).single.card;
      expect(card.isManaged, isTrue);
      expect(card.isRich, isTrue);
      expect(card.frontBlocks.map((StudyBlock block) => block.type), <String>[
        'quote',
        'text',
      ]);
      expect(card.frontBlocks.first.role, 'stimulus');
      expect(card.frontBlocks.first.plainText, contains('إن الله لا يغير'));
      // Unknown server fields survive a round trip through sqlite.
      expect(card.frontBlocks.first.raw['future_field'], 'kept');
      expect(card.plainFront, contains('فسّر الآية'));
      expect(card.hintBlocks.single.role, 'hint');
      expect(card.backBlocks.map((StudyBlock block) => block.type), <String>[
        'text',
        'math',
        'list',
        'table',
      ]);
      expect(card.plainBack, contains('الإجابة النموذجية'));
      expect(card.plainBack, contains('إكس تربيع'));
      expect(card.plainBack, contains('العنصر | الرمز'));

      expect(card.sourceRefs, hasLength(2));
      final SourceRef lessonRef = card.sourceRefs.first;
      expect(lessonRef.origin, 'admin_library');
      expect(lessonRef.lessonId, 'lesson-1');
      expect(lessonRef.partId, 'part-1');
      expect(lessonRef.blockIds, <String>['front-quote']);
      expect(lessonRef.relation, 'quotation');
      expect(lessonRef.pageStart, 10);
      expect(lessonRef.lessonRevision, 5);
      expect(card.sourceRefs.last.origin, 'manual_attribution');
      expect(card.sourceRefs.last.lessonId, isNull);

      expect(card.studyFormat, 'sequence');
      expect(card.knowledgeKinds, <String>['concept', 'procedure']);
      expect(card.assessmentAction, 'explain');
      expect(card.contentVersion, 3);
      expect(card.contentRevision, 2);

      final LibrarySyncResult again = await repository.syncLibrary();
      expect(again.changed, isFalse);
    });

    test('a rich revision keeps every existing schedule', () async {
      await repository.syncLibrary();
      final String subjectId = (await repository.listSubjects()).single.id;
      final Flashcard personal = await repository.createCard(
        subjectId: subjectId,
        front: 'سؤالي',
        back: 'جوابي',
      );
      final StudySession session = await repository.startSession(
        subjectId: subjectId,
      );
      final List<CardWithState> queue = await repository.queue(
        subjectId: subjectId,
      );
      for (final CardWithState item in queue) {
        await repository.rateCard(
          sessionId: session.id,
          eventId: 'rate-${item.card.id}',
          cardId: item.card.id,
          grade: SrsGrade.good,
          expectedRevision: item.state.revision,
        );
      }
      final String managedId = queue
          .map((CardWithState item) => item.card)
          .singleWhere((Flashcard card) => card.isManaged)
          .id;
      final CardWithState managedBefore = (await repository.cardWithState(
        managedId,
      ))!;
      final CardWithState personalBefore = (await repository.cardWithState(
        personal.id,
      ))!;
      expect(managedBefore.state.reps, 1);
      expect(personalBefore.state.reps, 1);

      source.subjects = <RemoteSubject>[
        _richSubject(card: _richCard(back: 'إجابة منقّحة', contentRevision: 3)),
      ];
      final LibrarySyncResult result = await repository.syncLibrary();
      expect(result.changed, isTrue);

      final CardWithState managedAfter = (await repository.cardWithState(
        managedId,
      ))!;
      expect(managedAfter.card.plainBack, contains('إجابة منقّحة'));
      expect(managedAfter.card.contentRevision, 3);
      expect(managedAfter.state.reps, managedBefore.state.reps);
      expect(managedAfter.state.revision, managedBefore.state.revision);
      expect(managedAfter.state.dueAt, managedBefore.state.dueAt);

      final CardWithState personalAfter = (await repository.cardWithState(
        personal.id,
      ))!;
      expect(personalAfter.card.front, personal.front);
      expect(personalAfter.card.isManaged, isFalse);
      expect(personalAfter.state.reps, personalBefore.state.reps);
      expect(personalAfter.state.revision, personalBefore.state.revision);
      expect(personalAfter.state.dueAt, personalBefore.state.dueAt);
    });

    test('students cannot edit or delete managed content directly', () async {
      await repository.syncLibrary();
      final Subject subject = (await repository.listSubjects()).single;
      final Flashcard card = (await repository.cardsWithState(
        subject.id,
      )).single.card;

      // A hand-built card that forges a personal portable id must not take over
      // the persisted managed row.
      final Flashcard smuggled = Flashcard(
        id: card.id,
        portableId: 'personal-smuggle',
        subjectId: card.subjectId,
        lessonId: card.lessonId,
        front: 'محتوى مزيّف',
        back: 'مزيّف',
        tags: const <String>[],
        source: CardSource.manual,
        createdAt: card.createdAt,
        updatedAt: card.updatedAt,
      );
      await expectLater(
        repository.updateCard(smuggled),
        throwsA(isA<ManagedContentException>()),
      );
      await expectLater(
        repository.deleteCard(card.id),
        throwsA(isA<ManagedContentException>()),
      );
      await expectLater(
        repository.updateSubject(subject.copyWith(name: 'مادة معدّلة')),
        throwsA(isA<ManagedContentException>()),
      );
      await expectLater(
        repository.deleteSubject(subject.id),
        throwsA(isA<ManagedContentException>()),
      );

      expect((await repository.findSubject(subject.id))!.name, subject.name);
      final Flashcard after = (await repository.findCard(card.id))!;
      expect(after.front, card.front);
      expect(after.frontBlocks, hasLength(2));

      // The student's own card on the same managed lesson stays theirs.
      final Flashcard mine = await repository.createCard(
        subjectId: subject.id,
        lessonId: card.lessonId,
        front: 'سؤالي',
        back: 'جوابي',
      );
      await repository.deleteCard(mine.id);
      expect(await repository.findCard(mine.id), isNull);
    });

    test('a legacy card adapts to one block per face on read', () async {
      final Subject mine = await repository.createSubject(
        name: 'مادة الطالب',
        classLevel: '1',
        language: 'ar',
      );
      final Flashcard created = await repository.createCard(
        subjectId: mine.id,
        front: 'ما هي الخلية؟',
        back: 'وحدة بناء الكائن الحي',
        hint: 'أصغر وحدة',
      );

      final Flashcard stored = (await repository.findCard(created.id))!;
      expect(stored.isRich, isFalse);
      final StudyBlock front = stored.displayFrontBlocks.single;
      expect(front.type, 'text');
      expect(front.role, 'prompt');
      expect(front.id, '${created.id}-front-legacy');
      expect(front.plainText, 'ما هي الخلية؟');
      expect(stored.displayHintBlocks.single.role, 'hint');
      expect(stored.displayBackBlocks.single.role, 'answer');
      expect(stored.plainFront, 'ما هي الخلية؟');
      expect(stored.plainBack, 'وحدة بناء الكائن الحي');
      expect(stored.plainHint, 'أصغر وحدة');
    });

    test('an import never rewrites managed content', () async {
      await repository.syncLibrary();
      final Subject managed = (await repository.listSubjects()).single;
      final CardWithState before = (await repository.cardsWithState(
        managed.id,
      )).single;

      const String csv =
          'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
          '"الأحياء","2026","الوحدة ١","الفصل ١","الدرس الأول",10,12,"نص بديل"\n';
      final ImportPlan plan = await repository.planBookImport(
        document: parseCsvDocument(text: csv, kind: ImportKind.book),
        defaults: const ImportDefaults(language: 'ar', classLevel: '1'),
        fingerprint: csvFingerprint(csv),
      );
      expect(plan.updateCount, 0);
      expect(plan.insertCount, greaterThan(0));
      await repository.applyImport(plan);

      final Subject stillManaged = (await repository.findSubject(managed.id))!;
      expect(stillManaged.isManaged, isTrue);
      final Lesson lesson = (await repository.treesFor(
        managed.id,
      )).single.units.single.chapters.single.lessons.single;
      expect(lesson.isStructured, isTrue);
      expect(lesson.content, 'محتوى الدرس');
      final Flashcard after = (await repository.findCard(before.card.id))!;
      expect(after.contentRevision, before.card.contentRevision);
      expect(after.plainBack, before.card.plainBack);
      expect(after.frontBlocks, hasLength(2));
    });
  });
}
