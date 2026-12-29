import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/study_ai.dart';
import 'package:student_app/features/subjects/domain/study_ai_store.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';

const StudyOwner ownerA = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);
const StudyOwner ownerB = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-b',
);

final DateTime t0 = DateTime.utc(2026, 6, 1, 9);

const ImportDefaults profile = ImportDefaults(language: 'ar', classLevel: '2');

String bookCsv({String subject = 'الفيزياء', String lesson = 'الحركة'}) =>
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"$subject","كتاب الطالب","الوحدة ١","الفصل ١","$lesson",10,12,"الحركة هي تغير الموضع بمرور الزمن"\n';

BookTree singleLessonTree({
  required String bookTitle,
  required Lesson lesson,
}) => BookTree(
  book: Book(
    id: 'book-${bookTitle.hashCode}',
    portableId: 'portable-${bookTitle.hashCode}',
    subjectId: 'subject',
    title: bookTitle,
    createdAt: t0,
    updatedAt: t0,
  ),
  units: <UnitNode>[
    UnitNode(
      unit: const StudyUnit(
        id: 'unit',
        portableId: 'unit-portable',
        bookId: 'book',
        title: 'الوحدة',
        position: 1,
      ),
      chapters: <ChapterNode>[
        ChapterNode(
          chapter: const Chapter(
            id: 'chapter',
            portableId: 'chapter-portable',
            unitId: 'unit',
            title: 'الفصل',
            position: 1,
            isImplicit: false,
          ),
          lessons: <Lesson>[lesson],
        ),
      ],
    ),
  ],
);

Lesson buildLesson({
  required String id,
  String content = '',
  List<PageSegment> segments = const <PageSegment>[],
  List<LessonPart> parts = const <LessonPart>[],
  String? portableId,
  int contentVersion = 0,
  int? pageStart,
  int? pageEnd,
}) => Lesson(
  id: id,
  portableId: portableId ?? 'portable-$id',
  chapterId: 'chapter',
  title: 'درس $id',
  position: 1,
  pageStart: pageStart,
  pageEnd: pageEnd,
  content: content,
  topicKeys: const <String>[],
  pageSegments: segments,
  parts: parts,
  contentVersion: contentVersion,
  revision: 2,
);

LessonPart studyPart(
  String id,
  String role,
  String text, {
  List<String> kinds = const <String>[],
  String? heading,
}) => LessonPart(
  id: id,
  role: role,
  kinds: kinds,
  heading: heading,
  blocks: <StudyBlock>[
    StudyBlock(id: '$id-b1', type: 'text', data: <String, Object?>{'text': text}),
  ],
);

void main() {
  group('source pack', () {
    test('plain lesson text becomes ordered chunks with the lesson range', () {
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[
          singleLessonTree(
            bookTitle: 'الفيزياء',
            lesson: buildLesson(
              id: 'l1',
              content: 'نص الدرس',
              pageStart: 10,
              pageEnd: 12,
            ),
          ),
        ],
        lessonIds: <String>{'l1'},
        limits: StudySourceLimits.defaults[AiFeature.tutor]!,
      );

      expect(pack.chunks, 1);
      final StudyChunk chunk = pack.sources.single.chunks.single;
      expect(chunk.id, 'l1#1');
      expect(chunk.text, 'نص الدرس');
      expect(chunk.pageStart, 10);
      expect(chunk.pageEnd, 12);
      expect(pack.lessonByChunk, <String, String>{'l1#1': 'l1'});
      expect(pack.lessonIds, <String>['l1']);
    });

    test(
      'page-segmented lessons keep one chunk per page so a citation can name it',
      () {
        final StudySourcePack pack = buildStudySourcePack(
          trees: <BookTree>[
            singleLessonTree(
              bookTitle: 'الفيزياء',
              lesson: buildLesson(
                id: 'l1',
                segments: const <PageSegment>[
                  PageSegment(page: 5, text: 'صفحة خمسة'),
                  PageSegment(page: 6, text: 'صفحة ستة'),
                ],
              ),
            ),
          ],
          lessonIds: <String>{'l1'},
          limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        );

        expect(pack.chunks, 2);
        expect(
          pack.sources.single.chunks.map((StudyChunk chunk) => chunk.id),
          <String>['l1#1.1', 'l1#2.1'],
        );
        expect(pack.sources.single.chunks[1].pageStart, 6);
        expect(pack.sources.single.chunks[1].pageEnd, 6);
      },
    );

    test('a page range without text is never sent as a source', () {
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[
          singleLessonTree(
            bookTitle: 'الفيزياء',
            lesson: buildLesson(id: 'l1', pageStart: 4, pageEnd: 6),
          ),
        ],
        lessonIds: <String>{'l1'},
        limits: StudySourceLimits.defaults[AiFeature.tutor]!,
      );

      expect(pack.isEmpty, isTrue);
      expect(pack.sources, isEmpty);
    });

    test('lesson selection is respected and the source cap stops the walk', () {
      final BookTree tree = singleLessonTree(
        bookTitle: 'الفيزياء',
        lesson: buildLesson(id: 'l1', content: 'أ'),
      );
      final BookTree second = singleLessonTree(
        bookTitle: 'الفيزياء',
        lesson: buildLesson(id: 'l2', content: 'ب'),
      );
      final StudySourcePack selected = buildStudySourcePack(
        trees: <BookTree>[tree, second],
        lessonIds: <String>{'l2'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
      );
      expect(selected.sources.single.lessonId, 'l2');

      final StudySourcePack capped = buildStudySourcePack(
        trees: <BookTree>[tree, second],
        lessonIds: <String>{'l1', 'l2'},
        limits: const StudySourceLimits(
          maxChunks: 1,
          maxChars: 30000,
          maxSources: 20,
        ),
      );
      expect(capped.sources.single.lessonId, 'l1');
      expect(capped.chunks, 1);
    });

    test('a candidate that would exceed the character cap is skipped', () {
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[
          singleLessonTree(
            bookTitle: 'الفيزياء',
            lesson: buildLesson(id: 'l1', content: 'نص طويل'),
          ),
        ],
        lessonIds: <String>{'l1'},
        limits: const StudySourceLimits(
          maxChunks: 60,
          maxChars: 2,
          maxSources: 20,
        ),
      );
      expect(pack.isEmpty, isTrue);
    });

    test('structured lessons send permitted parts and never the whole lesson', () {
      final Lesson lesson = buildLesson(
        id: 'l9',
        content: 'نص كامل',
        contentVersion: 1,
        portableId: 'srv:0123456789abcdef01234567',
        parts: <LessonPart>[
          studyPart('def', 'explanation', 'تعريف الحركة', kinds: <String>['definition']),
          studyPart('verse', 'source_material', 'نص الآية', kinds: <String>['quran_verse']),
          studyPart('exercise', 'assessment', 'تمرين', kinds: <String>['application']),
        ],
      );
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[singleLessonTree(bookTitle: 'الأحياء', lesson: lesson)],
        lessonIds: <String>{'l9'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        scope: const StudyScope(defaultExcludeAssessments: true),
      );

      expect(pack.sources.single.parts.map((StudyPart part) => part.partId), <String>['def', 'verse']);
      expect(pack.sources.single.chunks.map((StudyChunk chunk) => chunk.partId), <String>['def', 'verse']);
      expect(pack.sources.single.chunks.every((StudyChunk chunk) => chunk.context == 'target'), isTrue);
      expect(pack.targetChunks, 2);
      expect(pack.supportChunks, 0);
      expect(pack.sources.single.origin, 'admin_library');
      expect(pack.sources.single.libraryLessonId, '0123456789abcdef01234567');
    });

    test('a supporting part stays context and an assessment-only lesson sends nothing', () {
      final Lesson lesson = buildLesson(
        id: 'l9',
        contentVersion: 1,
        parts: <LessonPart>[
          studyPart('def', 'explanation', 'تعريف الحركة', kinds: <String>['definition']),
          studyPart('verse', 'source_material', 'نص الآية', kinds: <String>['quran_verse']),
        ],
      );
      final BookTree tree = singleLessonTree(bookTitle: 'الأحياء', lesson: lesson);
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[tree],
        lessonIds: <String>{'l9'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        scope: const StudyScope(
          defaultExcludeAssessments: true,
          targetParts: <String, Set<String>>{
            'l9': <String>{'def'},
          },
          supportParts: <String, Set<String>>{
            'l9': <String>{'verse'},
          },
        ),
      );
      expect(pack.targetChunks, 1);
      expect(pack.supportChunks, 1);
      expect(
        pack.sources.single.chunks
            .firstWhere((StudyChunk chunk) => chunk.partId == 'verse')
            .context,
        'support',
      );

      final Lesson exercisesOnly = buildLesson(
        id: 'l10',
        contentVersion: 1,
        parts: <LessonPart>[studyPart('exercise', 'assessment', 'تمرين')],
      );
      final StudySourcePack empty = buildStudySourcePack(
        trees: <BookTree>[
          singleLessonTree(bookTitle: 'الأحياء', lesson: exercisesOnly),
        ],
        lessonIds: <String>{'l10'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        scope: const StudyScope(defaultExcludeAssessments: true),
      );
      expect(empty.isEmpty, isTrue, reason: 'no fallback to the whole lesson');
    });

    test('role and kind filters narrow the structured parts honestly', () {
      final Lesson lesson = buildLesson(
        id: 'l9',
        contentVersion: 1,
        parts: <LessonPart>[
          studyPart('def', 'explanation', 'تعريف', kinds: <String>['definition']),
          studyPart('ex', 'example', 'مثال', kinds: <String>['application']),
          studyPart('plain', 'example', 'مثال بلا تصنيف'),
        ],
      );
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[singleLessonTree(bookTitle: 'الأحياء', lesson: lesson)],
        lessonIds: <String>{'l9'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        scope: const StudyScope(
          defaultExcludeAssessments: true,
          selection: StudySelection(
            roles: <String>['example'],
            kinds: <String>['application'],
          ),
        ),
      );
      expect(pack.sources.single.parts.map((StudyPart part) => part.partId), <String>['ex']);
      expect(
        studyPartIssue(
          studyPart('plain', 'example', 'مثال بلا تصنيف'),
          const StudySelection(kinds: <String>['application']),
          defaultExcludeAssessments: true,
        ),
        'kind_not_selected',
      );
    });
  });

  group('wire parsing', () {
    test('capabilities expose offers, prices and limits per feature', () {
      final AiCapabilities capabilities = AiCapabilities.fromJson(
        <String, Object?>{
          'enabled': true,
          'features': <String, Object?>{
            'tutor': <String, Object?>{
              'enabled': true,
              'credits': 3,
              'reason': null,
            },
            'flashcards': <String, Object?>{
              'enabled': false,
              'credits': null,
              'reason': 'AI_DISABLED',
            },
          },
          'quote_ttl_seconds': 120,
          'supported_question_types': <Object?>['mcq', 'short_answer'],
          'limits': <String, Object?>{
            'tutor': <String, Object?>{'max_chunks': 4, 'max_sources': 3},
          },
        },
      );

      expect(capabilities.isOffered(AiFeature.tutor), isTrue);
      expect(capabilities.isOffered(AiFeature.flashcards), isFalse);
      expect(capabilities.priceFor(AiFeature.tutor), 3);
      expect(capabilities.quoteTtlSeconds, 120);
      expect(capabilities.supportedQuestionTypes, <String>[
        'mcq',
        'short_answer',
      ]);
      expect(capabilities.intLimit(AiFeature.tutor, 'max_chunks', 6), 4);
      expect(capabilities.intLimit(AiFeature.flashcards, 'max_chunks', 60), 60);
    });

    test('a quote keeps its exact price and expiry', () {
      final AiQuote quote = AiQuote.fromJson(<String, Object?>{
        'quote_id': 'q1',
        'feature': 'flashcards',
        'credits': 2,
        'expires_at': '2026-06-01T09:05:00.000Z',
        'limits': <String, Object?>{
          'counts': <Object?>[5, 10],
        },
      });

      expect(quote.id, 'q1');
      expect(quote.feature, AiFeature.flashcards);
      expect(quote.credits, 2);
      expect(quote.expiresAt, DateTime.utc(2026, 6, 1, 9, 5));
      expect(quote.limits['counts'], <int>[5, 10]);
    });

    test('operation status maps a live stage and a terminal result', () {
      final AiOperation running = AiOperation.fromJson(<String, Object?>{
        'operation_id': 'op1',
        'operation_key': 'key-0123456789abcdef',
        'feature': 'tutor',
        'status': 'running',
        'stage': 'checking_source',
        'credits_reserved': 3,
        'credits_charged': 0,
      });
      expect(running.status, AiOperationStatus.running);
      expect(running.isPending, isTrue);
      expect(running.result, isNull);

      final AiOperation done = AiOperation.fromJson(<String, Object?>{
        'operation_id': 'op1',
        'operation_key': 'key-0123456789abcdef',
        'feature': 'tutor',
        'status': 'succeeded',
        'stage': 'done',
        'credits_reserved': 3,
        'credits_charged': 3,
        'result_id': 'r1',
        'result': <String, Object?>{'answer': 'نص', 'citations': <Object?>[]},
      });
      expect(done.isPending, isFalse);
      expect(done.creditsCharged, 3);
      expect(done.result, isNotNull);
    });

    test('an exact-page citation needs a genuinely paginated lesson', () {
      final Lesson plain = buildLesson(id: 'l1', content: 'نص', pageStart: 3);
      final Lesson paginated = buildLesson(
        id: 'l2',
        segments: const <PageSegment>[PageSegment(page: 7, text: 'نص')],
      );
      final Map<String, Object?> result = <String, Object?>{
        'answer': 'جواب',
        'citations': <Object?>[
          <String, Object?>{
            'chunk_id': 'l1#1',
            'lesson_id': 'l1',
            'lesson_title': 'درس l1',
            'book_title': 'الكتاب',
            'page_start': 3,
            'page_end': 3,
            'quote': 'نص',
          },
          <String, Object?>{
            'chunk_id': 'l2#1.1',
            'lesson_id': 'l2',
            'lesson_title': 'درس l2',
            'book_title': 'الكتاب',
            'page_start': 7,
            'page_end': 7,
            'quote': 'نص',
          },
        ],
      };

      final TutorAnswer answer = TutorAnswer.fromResult(
        result,
        lessons: <String, Lesson>{'l1': plain, 'l2': paginated},
      );
      expect(answer.answer, 'جواب');
      expect(answer.citations.first.exactPage, isFalse);
      expect(answer.citations.last.exactPage, isTrue);
    });

    test('generated cards bind to the lesson of their source chunk', () {
      final GeneratedCardsBatch batch = GeneratedCardsBatch.fromResult(
        <String, Object?>{
          'batch_id': 'batch-1',
          'cards': <Object?>[
            <String, Object?>{
              'front': 'سؤال',
              'back': 'جواب',
              'tags': <Object?>['حركة'],
              'source_refs': <Object?>[
                <String, Object?>{'chunk_id': 'l1#1'},
              ],
            },
          ],
        },
        <String, String>{'l1#1': 'l1'},
      );

      expect(batch.batchId, 'batch-1');
      expect(batch.cards.single.front, 'سؤال');
      expect(batch.cards.single.lessonId, 'l1');
      expect(batch.cards.single.tags, <String>['حركة']);
      expect(batch.cards.single.isRich, isFalse);
    });

    test('rich cards keep every block, reference and format', () {
      final GeneratedCardsBatch batch = GeneratedCardsBatch.fromResult(
        <String, Object?>{
          'batch_id': 'batch-rich',
          'content_version': 2,
          'cards': <Object?>[
            <String, Object?>{
              'content_version': 1,
              'front': 'سؤال',
              'back': 'جواب',
              'hint': '',
              'front_blocks': <Object?>[
                <String, Object?>{
                  'id': 'f1',
                  'type': 'text',
                  'role': 'prompt',
                  'data': <String, Object?>{'text': 'ما تعريف الحركة؟'},
                },
                <String, Object?>{
                  'id': 'f2',
                  'type': 'quote',
                  'role': 'stimulus',
                  'data': <String, Object?>{'text': 'الحركة هي تغير الموضع.'},
                },
              ],
              'hint_blocks': <Object?>[
                <String, Object?>{
                  'id': 'h1',
                  'type': 'text',
                  'role': 'hint',
                  'data': <String, Object?>{'text': 'تغير الموضع'},
                },
              ],
              'back_blocks': <Object?>[
                <String, Object?>{
                  'id': 'b1',
                  'type': 'text',
                  'role': 'answer',
                  'data': <String, Object?>{'text': 'تغير الموضع بمرور الزمن.'},
                },
              ],
              'source_refs': <Object?>[
                <String, Object?>{
                  'id': 'ref-1',
                  'origin': 'admin_library',
                  'lesson_id': 'srv-lesson',
                  'part_id': 'def',
                  'chunk_id': 'unmapped#1',
                  'quote': 'الحركة هي تغير الموضع.',
                  'relation': 'quotation',
                },
                <String, Object?>{
                  'id': 'ref-2',
                  'origin': 'admin_library',
                  'lesson_id': 'srv-lesson',
                  'part_id': 'def',
                  'chunk_id': 'l1@def#1',
                  'quote': 'تغير الموضع',
                  'relation': 'evidence',
                },
              ],
              'study_format': 'cloze',
              'knowledge_kinds': <Object?>['definition'],
              'assessment_action': 'define',
            },
          ],
        },
        <String, String>{'l1@def#1': 'l1'},
      );

      final GeneratedCard card = batch.cards.single;
      expect(card.isRich, isTrue);
      expect(card.contentVersion, 1);
      expect(card.frontBlocks.map((StudyBlock block) => block.role), <String>['prompt', 'stimulus']);
      expect(card.frontBlocks.last.plainText, 'الحركة هي تغير الموضع.');
      expect(card.hintBlocks.single.type, 'text');
      expect(card.backBlocks.single.plainText, 'تغير الموضع بمرور الزمن.');
      expect(card.sourceRefs, hasLength(2), reason: 'no reference is flattened away');
      expect(card.sourceRefs.last.chunkId, 'l1@def#1');
      expect(card.sourceRefs.last.partId, 'def');
      expect(card.lessonId, 'l1');
      expect(card.studyFormat, 'cloze');
      expect(card.knowledgeKinds, <String>['definition']);
      expect(card.assessmentAction, 'define');
      expect(card.hint, isNull);
    });

    test('the flashcard payload asks for the rich contract with its selection', () {
      final Subject subject = Subject(
        id: 's1',
        portableId: 'subject-portable',
        name: 'الأحياء',
        classLevel: '2',
        language: 'ar',
        iconKey: 'book',
        color: 0xFF123456,
        createdAt: t0,
        updatedAt: t0,
      );
      final StudySourcePack pack = buildStudySourcePack(
        trees: <BookTree>[
          singleLessonTree(
            bookTitle: 'الأحياء',
            lesson: buildLesson(
              id: 'l9',
              contentVersion: 1,
              parts: <LessonPart>[
                studyPart('def', 'explanation', 'تعريف', kinds: <String>['definition']),
              ],
            ),
          ),
        ],
        lessonIds: <String>{'l9'},
        limits: StudySourceLimits.defaults[AiFeature.flashcards]!,
        scope: const StudyScope(
          defaultExcludeAssessments: true,
          selection: StudySelection(
            roles: <String>['explanation'],
            formats: <String>['recall'],
          ),
        ),
      );
      final Map<String, Object?> payload = flashcardsPayload(
        subject: subject,
        pack: pack,
        count: 5,
      );
      expect(payload['content_version'], 2);
      final Map<String, Object?> selection = payload['selection']! as Map<String, Object?>;
      expect(selection['roles'], <String>['explanation']);
      expect(selection['formats'], <String>['recall']);
      expect(selection['excludeRoles'], isEmpty);
      final List<Object?> sources = payload['sources']! as List<Object?>;
      final Map<String, Object?> source = sources.single! as Map<String, Object?>;
      expect(source['origin'], 'private_material');
      expect((source['parts']! as List<Object?>), hasLength(1));
      final List<Object?> chunks = source['chunks']! as List<Object?>;
      final Map<String, Object?> chunk = chunks.single! as Map<String, Object?>;
      expect(chunk['partId'], 'def');
      expect(chunk['context'], 'target');
    });

    test('practice results carry the created exam and question count', () {
      final PracticeGeneration practice = PracticeGeneration.fromResult(
        <String, Object?>{'exam_id': 'exam-1', 'question_count': 7},
      );
      expect(practice.examId, 'exam-1');
      expect(practice.questionCount, 7);
    });
  });

  group('local AI store', () {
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

    Future<String> importSubject() async {
      final String csv = bookCsv();
      final ImportPlan plan = await repository.planBookImport(
        document: parseCsvDocument(text: csv, kind: ImportKind.book),
        defaults: profile,
        fingerprint: csvFingerprint(csv),
      );
      expect(plan.canApply, isTrue);
      await repository.applyImport(plan);
      return plan.subjects.single.value.id;
    }

    Future<Lesson> firstLesson(String subjectId) async {
      final List<BookTree> trees = await repository.treesFor(subjectId);
      return trees.single.units.single.chapters.single.lessons.single;
    }

    test(
      'tutor messages round-trip with citations and delivery state',
      () async {
        final String subjectId = await importSubject();
        final TutorMessage user = await repository.appendTutorMessage(
          subjectId: subjectId,
          role: 'user',
          text: 'اشرح الحركة',
          delivery: TutorDelivery.sent,
        );
        final TutorMessage assistant = await repository.appendTutorMessage(
          subjectId: subjectId,
          role: 'assistant',
          text: 'الحركة هي تغير الموضع',
          delivery: TutorDelivery.sent,
          operationKey: 'key-0123456789abcdef',
          citations: const <TutorCitation>[
            TutorCitation(
              chunkId: 'l1#1',
              lessonId: 'l1',
              title: 'الحركة',
              exactPage: true,
              pageStart: 10,
              pageEnd: 10,
              quote: 'تغير الموضع',
            ),
          ],
        );

        expect(user.isUser, isTrue);
        final List<TutorMessage> stored = await repository.tutorMessages(
          subjectId,
        );
        expect(stored, hasLength(2));
        expect(stored.first.text, 'اشرح الحركة');
        expect(stored.last.citations.single.pageStart, 10);
        expect(stored.last.citations.single.exactPage, isTrue);
        expect(stored.last.operationKey, 'key-0123456789abcdef');

        await repository.updateTutorMessage(
          TutorMessage(
            id: assistant.id,
            subjectId: assistant.subjectId,
            role: assistant.role,
            text: 'الحركة هي تغير الموضع بمرور الزمن',
            citations: assistant.citations,
            delivery: TutorDelivery.failed,
            createdAt: assistant.createdAt,
            operationKey: assistant.operationKey,
          ),
        );
        final List<TutorMessage> updated = await repository.tutorMessages(
          subjectId,
        );
        expect(updated.last.text, 'الحركة هي تغير الموضع بمرور الزمن');
        expect(updated.last.delivery, TutorDelivery.failed);
      },
    );

    test(
      'pending operations keep the exact request and the flashcards name',
      () async {
        final Map<String, Object?> request = <String, Object?>{
          'subject': <String, Object?>{'name': 'الفيزياء'},
          'sources': <Object?>[],
          'count': 10,
        };
        await repository.savePendingAiOperation(
          operationKey: 'key-0123456789abcdef',
          feature: AiFeature.flashcards,
          request: request,
          status: PendingAiStatus.submitted,
          quoteReference: 'q1',
          serverOperationId: 'op1',
        );
        final PendingAiOperation? pending = await repository.pendingAiOperation(
          'key-0123456789abcdef',
        );
        expect(pending, isNotNull);
        expect(pending!.feature, AiFeature.flashcards);
        expect(pending.status, PendingAiStatus.submitted);
        expect(pending.request['count'], 10);
        expect(pending.quoteReference, 'q1');
        expect(pending.serverOperationId, 'op1');

        await repository.updatePendingAiOperation(
          'key-0123456789abcdef',
          status: PendingAiStatus.applied,
          serverResultId: 'batch-1',
        );
        final PendingAiOperation applied = (await repository.pendingAiOperation(
          'key-0123456789abcdef',
        ))!;
        expect(applied.status, PendingAiStatus.applied);
        expect(applied.serverOperationId, 'op1');
        expect(applied.serverResultId, 'batch-1');
        expect(await repository.pendingAiOperations(), hasLength(1));
      },
    );

    test(
      'a generated batch applies once, binds lessons and cannot be resurrected',
      () async {
        final String subjectId = await importSubject();
        final Lesson lesson = await firstLesson(subjectId);
        final List<GeneratedCard> cards = <GeneratedCard>[
          GeneratedCard(
            front: 'ما الحركة؟',
            back: 'تغير الموضع',
            hint: 'الفصل الأول',
            tags: const <String>['حركة'],
            chunkId: '${lesson.id}#1',
            lessonId: lesson.id,
          ),
          const GeneratedCard(
            front: 'سؤال بلا مصدر',
            back: 'جواب',
            tags: <String>[],
            chunkId: 'unknown#1',
          ),
        ];

        final List<Flashcard> applied = await repository.applyGeneratedCards(
          subjectId: subjectId,
          batchId: 'batch-1',
          cards: cards,
          lessonByChunk: <String, String>{'${lesson.id}#1': lesson.id},
        );
        expect(applied, hasLength(2));
        expect(
          applied.every((Flashcard card) => card.source == CardSource.ai),
          isTrue,
        );
        expect(
          applied.every((Flashcard card) => card.sourceBatchId == 'batch-1'),
          isTrue,
        );
        expect(applied.first.lessonId, lesson.id);
        expect(
          applied.last.lessonId,
          isNull,
          reason: 'an unknown chunk must not guess a lesson',
        );
        expect(
          await repository.aiResultApplied(AiFeature.flashcards, 'batch-1'),
          isTrue,
        );

        final List<Flashcard> again = await repository.applyGeneratedCards(
          subjectId: subjectId,
          batchId: 'batch-1',
          cards: cards,
          lessonByChunk: const <String, String>{},
        );
        expect(again, isEmpty);
        expect(await repository.cardsWithState(subjectId), hasLength(2));

        for (final Flashcard card in applied) {
          await repository.deleteCard(card.id);
        }
        final List<Flashcard> afterDelete = await repository
            .applyGeneratedCards(
              subjectId: subjectId,
              batchId: 'batch-1',
              cards: cards,
              lessonByChunk: const <String, String>{},
            );
        expect(afterDelete, isEmpty, reason: 'a deleted batch stays deleted');
        expect(await repository.cardsWithState(subjectId), isEmpty);
      },
    );

    test('a rich generated card keeps its blocks, refs and format in storage', () async {
      final String subjectId = await importSubject();
      final Lesson lesson = await firstLesson(subjectId);
      final String chunkId = '${lesson.id}@def#1';
      await repository.applyGeneratedCards(
        subjectId: subjectId,
        batchId: 'batch-rich',
        cards: <GeneratedCard>[
          GeneratedCard(
            front: 'ما تعريف الحركة؟',
            back: 'تغير الموضع بمرور الزمن.',
            tags: const <String>[],
            chunkId: chunkId,
            lessonId: lesson.id,
            frontBlocks: const <StudyBlock>[
              StudyBlock(
                id: 'f1',
                type: 'text',
                role: 'prompt',
                data: <String, Object?>{'text': 'ما تعريف الحركة؟'},
              ),
            ],
            backBlocks: const <StudyBlock>[
              StudyBlock(
                id: 'b1',
                type: 'text',
                role: 'answer',
                data: <String, Object?>{'text': 'تغير الموضع بمرور الزمن.'},
              ),
            ],
            sourceRefs: <SourceRef>[
              SourceRef(<String, Object?>{
                'id': 'ref-1',
                'origin': 'private_material',
                'part_id': 'def',
                'chunk_id': chunkId,
                'quote': 'الحركة هي تغير الموضع بمرور الزمن.',
              }),
            ],
            studyFormat: 'cloze',
            knowledgeKinds: const <String>['definition'],
            assessmentAction: 'define',
            contentVersion: 1,
          ),
        ],
        lessonByChunk: <String, String>{chunkId: lesson.id},
      );

      final Flashcard card = (await repository.cardsWithState(subjectId)).single.card;
      expect(card.contentVersion, 1);
      expect(card.frontBlocks.single.role, 'prompt');
      expect(card.backBlocks.single.role, 'answer');
      expect(card.plainFront, 'ما تعريف الحركة؟');
      expect(card.plainBack, 'تغير الموضع بمرور الزمن.');
      expect(card.sourceRefs.single.partId, 'def');
      expect(card.sourceRefs.single.chunkId, chunkId);
      expect(card.studyFormat, 'cloze');
      expect(card.knowledgeKinds, <String>['definition']);
      expect(card.assessmentAction, 'define');
      expect(card.lessonId, lesson.id);
    });

    test(
      'a lesson from another subject is never bound to an AI card',
      () async {
        final String subjectId = await importSubject();
        await repository.applyGeneratedCards(
          subjectId: subjectId,
          batchId: 'batch-1',
          cards: <GeneratedCard>[
            const GeneratedCard(
              front: 'س',
              back: 'ج',
              tags: <String>[],
              chunkId: 'x#1',
              lessonId: 'missing-lesson',
            ),
          ],
          lessonByChunk: const <String, String>{},
        );
        final List<CardWithState> cards = await repository.cardsWithState(
          subjectId,
        );
        expect(cards.single.card.lessonId, isNull);
      },
    );

    test('another account sees none of the first account\'s AI data', () async {
      final String subjectId = await importSubject();
      final Lesson lesson = await firstLesson(subjectId);
      await repository.appendTutorMessage(
        subjectId: subjectId,
        role: 'user',
        text: 'سؤال',
        delivery: TutorDelivery.sent,
      );
      await repository.savePendingAiOperation(
        operationKey: 'key-0123456789abcdef',
        feature: AiFeature.flashcards,
        request: <String, Object?>{},
        status: PendingAiStatus.submitted,
      );
      await repository.applyGeneratedCards(
        subjectId: subjectId,
        batchId: 'batch-1',
        cards: <GeneratedCard>[
          GeneratedCard(
            front: 'س',
            back: 'ج',
            tags: const <String>[],
            chunkId: '${lesson.id}#1',
          ),
        ],
        lessonByChunk: <String, String>{'${lesson.id}#1': lesson.id},
      );

      access.signIn(ownerB);
      expect(await repository.tutorMessages(subjectId), isEmpty);
      expect(await repository.pendingAiOperations(), isEmpty);
      expect(
        await repository.aiResultApplied(AiFeature.flashcards, 'batch-1'),
        isFalse,
      );
      expect(await repository.cardsWithState(subjectId), isEmpty);
    });
  });
}
