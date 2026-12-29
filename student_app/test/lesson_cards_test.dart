import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/srs.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_library_sync.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';
import 'package:student_app/features/subjects/presentation/lesson_cards_screen.dart';
import 'package:student_app/features/subjects/presentation/lesson_reader_screen.dart';
import 'package:student_app/features/subjects/presentation/rating_grid.dart';
import 'package:student_app/shared/widgets/primary_button.dart';

class _MockServices extends Mock implements AppServices {}

class _MockLocale extends Mock implements LocaleController {}

class _MockAuth extends Mock implements AuthController {}

class _MockPrefs extends Mock implements PrefsStore {}

const String _frontMito = 'ما وظيفة الميتوكوندريا؟';
const String _frontWall = 'ما وظيفة الغشاء البلازمي؟';
const String _frontNucleus = 'ما وظيفة النواة؟';
const String _frontCyto = 'ما وظيفة السيتوبلازم؟';
const String _frontAllele = 'ما هو الجين؟';

/// Three lessons under one subject: a structured lesson with four cards (two
/// of them citing parts), a second lesson with one card, and a lesson without
/// any cards at all.
class _LessonLibrary implements StudyLibrarySource {
  const _LessonLibrary();

  @override
  Future<List<RemoteSubject>> fetchLibrary() async => const <RemoteSubject>[
    RemoteSubject(
      id: 'subject-biology',
      classLevel: '3',
      academicYear: '2026',
      name: 'الأحياء',
      language: 'ar',
      subjectFamily: 'biology',
      units: <RemoteUnit>[
        RemoteUnit(
          id: 'unit-cells',
          name: 'الوحدة الأولى',
          position: 1,
          lessons: <RemoteLesson>[
            RemoteLesson(
              id: 'lesson-cells',
              name: 'الخلية',
              position: 1,
              content: '',
              topicKeys: <String>['cell'],
              revision: 3,
              contentVersion: 1,
              parts: <LessonPart>[
                LessonPart(
                  id: 'part-intro',
                  role: 'introduction',
                  heading: 'مقدمة',
                  pageStart: 10,
                  pageEnd: 10,
                  blocks: <StudyBlock>[
                    StudyBlock(
                      id: 'block-intro',
                      type: 'text',
                      role: 'explanation',
                      data: <String, Object?>{
                        'text': 'الخلية هي وحدة بناء الكائن الحي.',
                      },
                    ),
                  ],
                ),
                LessonPart(
                  id: 'part-parts',
                  role: 'explanation',
                  heading: 'مكونات الخلية',
                  pageStart: 11,
                  pageEnd: 11,
                  blocks: <StudyBlock>[
                    StudyBlock(
                      id: 'block-parts',
                      type: 'quote',
                      role: 'evidence',
                      data: <String, Object?>{
                        'text': 'الخلية تحتوي على السيتوبلازم والنواة.',
                        'attribution': 'كتاب الأحياء ص 11',
                      },
                    ),
                  ],
                ),
                LessonPart(
                  id: 'part-apply',
                  role: 'assessment',
                  heading: 'تدريب',
                  pageStart: 12,
                  pageEnd: 12,
                  blocks: <StudyBlock>[
                    StudyBlock(
                      id: 'block-apply',
                      type: 'text',
                      role: 'instruction',
                      data: <String, Object?>{'text': 'ارسم خلية وسم أجزاءها.'},
                    ),
                  ],
                ),
              ],
            ),
            RemoteLesson(
              id: 'lesson-genetics',
              name: 'الوراثة',
              position: 2,
              content: 'يدرس علم الوراثة انتقال الصفات.',
              topicKeys: <String>['genes'],
              revision: 1,
            ),
            RemoteLesson(
              id: 'lesson-ecology',
              name: 'البيئة',
              position: 3,
              content: 'يدرس علم البيئة العلاقات بين الكائنات.',
              topicKeys: <String>['ecology'],
              revision: 1,
            ),
          ],
        ),
      ],
      cards: <RemoteCard>[
        RemoteCard(
          id: 'card-mito',
          lessonId: 'lesson-cells',
          front: _frontMito,
          back: 'إنتاج الطاقة',
          tags: <String>['الخلية'],
          position: 1,
          sourceRefs: <SourceRef>[
            SourceRef(<String, Object?>{
              'id': 'ref-mito',
              'origin': 'admin_library',
              'subject_id': 'subject-biology',
              'lesson_id': 'lesson-cells',
              'lesson_revision': 3,
              'part_id': 'part-parts',
              'quote': 'تقوم الميتوكوندريا بإنتاج الطاقة.',
              'page_start': 11,
              'page_end': 11,
              'relation': 'quotation',
            }),
          ],
        ),
        RemoteCard(
          id: 'card-wall',
          lessonId: 'lesson-cells',
          front: _frontWall,
          back: 'ينظّم دخول المواد',
          tags: <String>['الخلية'],
          position: 2,
          sourceRefs: <SourceRef>[
            SourceRef(<String, Object?>{
              'id': 'ref-wall',
              'origin': 'admin_library',
              'subject_id': 'subject-biology',
              'lesson_id': 'lesson-cells',
              'lesson_revision': 3,
              'part_id': 'part-intro',
              'quote': 'الغشاء يحيط بالخلية.',
              'page_start': 10,
              'page_end': 10,
              'relation': 'quotation',
            }),
          ],
        ),
        RemoteCard(
          id: 'card-nucleus',
          lessonId: 'lesson-cells',
          front: _frontNucleus,
          back: 'تحفظ المادة الوراثية',
          tags: <String>['الخلية'],
          position: 3,
        ),
        RemoteCard(
          id: 'card-cyto',
          lessonId: 'lesson-cells',
          front: _frontCyto,
          back: 'يحتوي العضيات',
          tags: <String>['الخلية'],
          position: 4,
          sourceRefs: <SourceRef>[
            SourceRef(<String, Object?>{
              'id': 'ref-cyto',
              'origin': 'admin_library',
              'subject_id': 'subject-biology',
              'lesson_id': 'lesson-cells',
              'lesson_revision': 3,
              'part_id': 'part-parts',
              'quote': 'السيتوبلازم يحيط بالنواة.',
              'page_start': 11,
              'page_end': 11,
              'relation': 'quotation',
            }),
          ],
        ),
        RemoteCard(
          id: 'card-allele',
          lessonId: 'lesson-genetics',
          front: _frontAllele,
          back: 'وحدة الوراثة',
          tags: <String>['الوراثة'],
          position: 1,
        ),
      ],
    ),
  ];
}

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);

void main() {
  late StudyDatabase database;
  late StudyAccess access;
  late LocalStudyRepository repository;
  late _MockServices services;
  late _MockLocale locale;
  late _MockAuth auth;
  late DateTime now;

  setUpAll(() {
    registerFallbackValue(const ReadingAnchor(partId: 'fallback'));
  });

  setUp(() {
    now = DateTime.utc(2026, 5, 1, 9);
    database = StudyDatabase(NativeDatabase.memory());
    access = StudyAccess()..signIn(_owner);
    repository = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => now,
      idFactory: (() {
        int sequence = 0;
        return () => 'id-${++sequence}';
      })(),
    );
    services = _MockServices();
    locale = _MockLocale();
    auth = _MockAuth();
    when(() => services.studyRepository).thenReturn(repository);
    when(() => services.studyAccess).thenReturn(access);
    when(() => services.locale).thenReturn(locale);
    when(() => services.auth).thenReturn(auth);
    when(() => auth.profile).thenReturn(null);
    when(() => auth.user).thenReturn(null);
    final _MockPrefs prefs = _MockPrefs();
    when(() => prefs.lastAttempts).thenReturn(const <String, String>{});
    when(() => prefs.stateFor(any())).thenReturn(null);
    when(
      () => prefs.saveReadingLocation(any(), any()),
    ).thenAnswer((_) async {});
    when(() => prefs.addBookmark(any(), any())).thenAnswer((_) async {});
    when(
      () => prefs.removeBookmark(
        any(),
        partId: any(named: 'partId'),
        blockId: any(named: 'blockId'),
      ),
    ).thenAnswer((_) async {});
    when(() => services.prefs).thenReturn(prefs);
    when(() => locale.languageCode).thenReturn('ar');
  });

  tearDown(() => database.close());

  Future<(Subject, Lesson, Lesson, Lesson)> seed() async {
    final LocalStudyRepository seed = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => now,
      idFactory: (() {
        int sequence = 0;
        return () => 'seed-${++sequence}';
      })(),
      remote: const _LessonLibrary(),
    );
    final LibrarySyncResult synced = await seed.syncLibrary();
    expect(synced.changed, isTrue);
    final Subject subject = (await repository.listSubjects()).single;
    final Lesson cells = (await repository.findLessonByPortableId(
      '${managedPortablePrefix}lesson-cells',
    ))!;
    final Lesson genetics = (await repository.findLessonByPortableId(
      '${managedPortablePrefix}lesson-genetics',
    ))!;
    final Lesson ecology = (await repository.findLessonByPortableId(
      '${managedPortablePrefix}lesson-ecology',
    ))!;
    return (subject, cells, genetics, ecology);
  }

  GoRouter buildRouter() {
    final GoRouter router = GoRouter(
      initialLocation: '/start',
      routes: <RouteBase>[
        GoRoute(
          path: '/start',
          builder: (_, _) => const Scaffold(body: Text('START')),
        ),
        GoRoute(
          path: Routes.subjects,
          builder: (_, _) => const Scaffold(body: Text('HUB')),
          routes: <RouteBase>[
            GoRoute(
              path: ':id',
              builder: (_, _) => const Scaffold(body: Text('DETAIL')),
              routes: <RouteBase>[
                GoRoute(
                  path: 'lessons/:lessonId',
                  builder: (_, GoRouterState state) => LessonReaderScreen(
                    subjectId: state.pathParameters['id']!,
                    lessonId: state.pathParameters['lessonId']!,
                    initialPartId: state.uri.queryParameters['part'],
                  ),
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'cards',
                      builder: (_, GoRouterState state) => LessonCardsScreen(
                        subjectId: state.pathParameters['id']!,
                        lessonId: state.pathParameters['lessonId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    return router;
  }

  Future<void> pump(
    WidgetTester tester,
    String location, {
    String language = 'ar',
    double width = 390,
    double height = 900,
    double scale = 1,
    bool dark = false,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final GoRouter router = buildRouter();
    router.go(location);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(
            value: language == 'ar'
                ? const Formatters()
                : const Formatters(
                    locale: 'en',
                    digitStyle: DigitStyle.western,
                  ),
          ),
        ],
        child: MaterialApp.router(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (BuildContext context, Widget? child) {
            final MediaQueryData data = MediaQuery.of(context);
            return MediaQuery(
              data: data.copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: reduceMotion || data.disableAnimations,
              ),
              child: child!,
            );
          },
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Formatters fmtOf(WidgetTester tester) => Provider.of<Formatters>(
    tester.element(find.byType(Scaffold).first),
    listen: false,
  );

  String progress(WidgetTester tester, int done, int total) => l10nOf(
    tester,
  ).studyProgress(fmtOf(tester).integer(done), fmtOf(tester).integer(total));

  Finder deck() => find.byKey(const ValueKey<String>('lesson-card-deck'));

  Finder hint(SrsGrade grade) =>
      find.byKey(ValueKey<String>('lesson-card-hint-${grade.name}'));

  Future<void> reveal(WidgetTester tester) async {
    await tester.tap(deck());
    await tester.pumpAndSettle();
  }

  Future<void> rateWithButtons(WidgetTester tester, SrsGrade grade) async {
    final AppLocalizations l10n = l10nOf(tester);
    await reveal(tester);
    await tester.tap(find.text(l10n.lessonCardsUseButtons));
    await tester.pumpAndSettle();
    final StudyRatingButton button = tester
        .widgetList<StudyRatingButton>(find.byType(StudyRatingButton))
        .firstWhere((StudyRatingButton button) => button.grade == grade);
    await tester.tap(find.byWidget(button));
    await tester.pumpAndSettle();
  }

  Future<List<CardWithState>> lessonCards(Subject subject, Lesson lesson) =>
      repository.lessonCards(subjectId: subject.id, lessonId: lesson.id);

  Future<StudySession> lessonRun(Subject subject, Lesson lesson) async {
    final StudySession? run = await repository.activeSession(
      subjectId: subject.id,
      lessonId: lesson.id,
    );
    expect(run, isNotNull);
    return run!;
  }

  Future<void> scrollReaderToTile(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> scrollFinishTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(LessonCardsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  SrsGrade gradeFor(CardWithState item) => switch (item.card.front) {
    _frontMito => SrsGrade.again,
    _frontWall => SrsGrade.hard,
    _ => SrsGrade.good,
  };

  testWidgets("the reader lists this lesson's cards and opens the round", (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await lessonCards(subject, cells);
    await pump(tester, Routes.lessonOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);

    await scrollReaderToTile(tester, l10n.lessonCardsPractice(4));

    expect(find.text(l10n.lessonCardsPractice(4)), findsOneWidget);
    expect(find.text(l10n.lessonCardsAllNote), findsOneWidget);

    await tester.tap(find.text(l10n.lessonCardsPractice(4)));
    await tester.pumpAndSettle();

    expect(find.byType(LessonCardsScreen), findsOneWidget);
    expect(find.text(expected.first.card.front), findsOneWidget);
    expect(find.text(progress(tester, 1, 4)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a lesson with no cards shows no practice tile', (tester) async {
    final (Subject subject, _, _, Lesson ecology) = await seed();
    await pump(tester, Routes.lessonOf(subject.id, ecology.id));
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.lessonCardsPractice(0)), findsNothing);
    expect(find.byIcon(Icons.style_outlined), findsNothing);
    expect(find.text(l10n.lessonPracticeOpen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reader names the cards that are due now', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final StudySession run = await repository.startSession(
      subjectId: subject.id,
    );
    final CardWithState current = (await repository.cardWithState(
      run.queueCardIds.first,
    ))!;
    await repository.rateCard(
      sessionId: run.id,
      eventId: 'due-1',
      cardId: current.card.id,
      grade: SrsGrade.good,
      expectedRevision: current.state.revision,
    );
    now = now.add(const Duration(days: 10));

    await pump(tester, Routes.lessonOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);
    await scrollReaderToTile(tester, l10n.lessonCardsPractice(4));

    expect(find.text(l10n.lessonCardsDue(1)), findsOneWidget);
    expect(find.text(l10n.lessonCardsAllNote), findsNothing);
  });

  testWidgets('the round queues every card of the lesson and nothing else', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await repository.lessonCards(
      subjectId: subject.id,
      lessonId: cells.id,
    );
    expect(expected, hasLength(4));
    for (final CardWithState item in expected) {
      expect(item.card.lessonId, cells.id);
    }

    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
    final StudySession run = await lessonRun(subject, cells);

    expect(run.lessonId, cells.id);
    expect(run.practiceOnly, isFalse);
    expect(
      run.queueCardIds,
      expected.map((CardWithState item) => item.card.id).toList(),
    );
    expect(find.text(progress(tester, 1, 4)), findsOneWidget);
  });

  testWidgets('a lesson round does not replace an active subject session', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final StudySession subjectRun = await repository.startSession(
      subjectId: subject.id,
    );

    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));

    final StudySession after = (await repository.activeSession(
      subjectId: subject.id,
    ))!;
    expect(after.id, subjectRun.id);
    expect(after.cursor, 0);

    final StudySession run = await lessonRun(subject, cells);
    expect(run.id, isNot(subjectRun.id));
    expect(run.queueCardIds, hasLength(4));
  });

  testWidgets('nothing can be rated before the answer is visible', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));

    await tester.drag(deck(), const Offset(160, 0));
    await tester.pumpAndSettle();
    expect(find.byType(StudyRatingButton), findsNothing);

    final StudySession run = await lessonRun(subject, cells);
    expect(run.reviewedCount, 0);
    expect(await repository.ratingsForSession(run.id), isEmpty);
    expect(find.text(progress(tester, 1, 4)), findsOneWidget);
  });

  testWidgets('the card border names the question and then the answer', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.lessonCardsQuestion), findsOneWidget);
    expect(find.text(l10n.lessonCardsAnswer), findsNothing);

    await reveal(tester);

    expect(find.text(l10n.lessonCardsQuestion), findsNothing);
    expect(find.text(l10n.lessonCardsAnswer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (Offset drag, SrsGrade grade, String name)
      in <(Offset, SrsGrade, String)>[
        (const Offset(150, 0), SrsGrade.good, 'right rates Good once'),
        (const Offset(-150, 0), SrsGrade.again, 'left rates Again once'),
        (const Offset(0, -150), SrsGrade.easy, 'up rates Easy once'),
        (const Offset(0, 150), SrsGrade.hard, 'down rates Hard once'),
      ]) {
    testWidgets('swiping $name', (tester) async {
      final (Subject subject, Lesson cells, _, _) = await seed();
      await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));

      await reveal(tester);
      await tester.drag(deck(), drag);
      await tester.pumpAndSettle();

      final StudySession run = await lessonRun(subject, cells);
      final List<SessionRating> ratings = await repository.ratingsForSession(
        run.id,
      );
      expect(ratings, hasLength(1));
      expect(ratings.single.grade, grade);
      expect(ratings.single.cardId, run.queueCardIds.first);
      expect(run.reviewedCount, 1);
      expect(find.text(progress(tester, 2, 4)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a short drag springs back and rates nothing', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await lessonCards(subject, cells);
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));

    await reveal(tester);
    await tester.drag(deck(), const Offset(40, 0));
    await tester.pumpAndSettle();

    final StudySession run = await lessonRun(subject, cells);
    expect(run.reviewedCount, 0);
    expect(await repository.ratingsForSession(run.id), isEmpty);
    expect(find.text(progress(tester, 1, 4)), findsOneWidget);
    expect(find.text(expected.first.card.back), findsOneWidget);
  });

  testWidgets('the edge hint shows the same interval as the button', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);
    await reveal(tester);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(deck()),
    );
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    final String hintText = tester
        .widget<Text>(
          find.descendant(of: hint(SrsGrade.good), matching: find.byType(Text)),
        )
        .data!;
    await gesture.up();
    await tester.pumpAndSettle();

    final StudySession run = await lessonRun(subject, cells);
    expect(await repository.ratingsForSession(run.id), isEmpty);

    await tester.tap(find.text(l10n.lessonCardsUseButtons));
    await tester.pumpAndSettle();
    final StudyRatingButton good = tester
        .widgetList<StudyRatingButton>(find.byType(StudyRatingButton))
        .firstWhere(
          (StudyRatingButton button) => button.grade == SrsGrade.good,
        );
    expect(hintText, '${good.label} · ${good.interval}');
    expect(hintText, contains(l10n.studyRatingGood));
  });

  testWidgets('the fallback buttons rate exactly like a swipe', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));

    await rateWithButtons(tester, SrsGrade.easy);

    final StudySession run = await lessonRun(subject, cells);
    final List<SessionRating> ratings = await repository.ratingsForSession(
      run.id,
    );
    expect(ratings, hasLength(1));
    expect(ratings.single.grade, SrsGrade.easy);
    expect(find.text(progress(tester, 2, 4)), findsOneWidget);
  });

  testWidgets('hints sit on the physical edges in Arabic', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
    await reveal(tester);
    final Rect area = tester.getRect(deck());

    Future<void> check(Offset drag, SrsGrade grade) async {
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(deck()),
      );
      await gesture.moveBy(drag);
      await tester.pump();
      final Rect pill = tester.getRect(hint(grade));
      if (grade == SrsGrade.good) {
        expect(pill.right, greaterThan(area.right - 40));
      } else if (grade == SrsGrade.again) {
        expect(pill.left, lessThan(area.left + 40));
      } else if (grade == SrsGrade.easy) {
        expect(pill.top, lessThan(area.top + 60));
      } else {
        expect(pill.bottom, greaterThan(area.bottom - 60));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await check(const Offset(40, 0), SrsGrade.good);
    await check(const Offset(-40, 0), SrsGrade.again);
    await check(const Offset(0, -40), SrsGrade.easy);
    await check(const Offset(0, 40), SrsGrade.hard);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the finish screen counts ratings, shows the next review and missed parts',
    (tester) async {
      final (Subject subject, Lesson cells, _, _) = await seed();
      final List<CardWithState> expected = await lessonCards(subject, cells);
      await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
      final AppLocalizations l10n = l10nOf(tester);

      for (final CardWithState item in expected) {
        await rateWithButtons(tester, gradeFor(item));
      }

      expect(find.text(l10n.lessonCardsFinishTitle), findsOneWidget);
      expect(find.text(l10n.lessonCardsGoodLine(2)), findsOneWidget);
      expect(find.text(l10n.lessonCardsMissedLine(2)), findsOneWidget);

      final List<String> pieces = l10n.lessonCardsNextReview('|').split('|');
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Text &&
              (widget.data ?? '').startsWith(pieces.first) &&
              (widget.data ?? '').endsWith(pieces.last),
        ),
        findsOneWidget,
      );

      await scrollFinishTo(tester, find.text('مقدمة'));
      expect(find.text(l10n.lessonCardsMissedSources), findsOneWidget);
      expect(find.text('مكونات الخلية'), findsOneWidget);
      expect(find.text('مقدمة'), findsOneWidget);

      await tester.tap(find.text('مكونات الخلية'));
      await tester.pumpAndSettle();
      expect(find.byType(LessonReaderScreen), findsOneWidget);
    },
  );

  testWidgets('repeat practises only the missed cards and keeps the schedule', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await lessonCards(subject, cells);
    await pump(tester, Routes.lessonCardsOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);
    // The session leaves the active slot once its last card is rated, so keep
    // its id now and look it up by id after the round.
    final StudySession first = await lessonRun(subject, cells);

    for (final CardWithState item in expected) {
      await rateWithButtons(tester, gradeFor(item));
    }

    final List<SessionRating> firstRatings = await repository.ratingsForSession(
      first.id,
    );
    final List<String> missed = <String>[
      for (final SessionRating rating in firstRatings)
        if (rating.grade == SrsGrade.again || rating.grade == SrsGrade.hard)
          rating.cardId,
    ];
    expect(missed, hasLength(2));
    final SrsState before = (await repository.cardWithState(
      missed.first,
    ))!.state;

    final Finder repeatButton = find.widgetWithText(
      PrimaryButton,
      l10n.lessonCardsRepeat,
    );
    await scrollFinishTo(tester, repeatButton);
    await tester.tap(repeatButton);
    await tester.pumpAndSettle();

    final StudySession repeat = await lessonRun(subject, cells);
    expect(repeat.id, isNot(first.id));
    expect(repeat.practiceOnly, isTrue);
    expect(repeat.queueCardIds, missed);
    expect(find.text(progress(tester, 1, 2)), findsOneWidget);

    await rateWithButtons(tester, SrsGrade.good);

    final SrsState after = (await repository.cardWithState(
      missed.first,
    ))!.state;
    expect(after.revision, before.revision);
    expect(after.dueAt, before.dueAt);
    final List<SessionRating> practiceRatings = await repository
        .ratingsForSession(repeat.id);
    expect(practiceRatings, hasLength(1));
    expect(practiceRatings.single.grade, SrsGrade.good);

    await rateWithButtons(tester, SrsGrade.easy);
    expect(find.text(l10n.lessonCardsFinishTitle), findsOneWidget);
    expect(find.text(l10n.lessonCardsPracticeOnlyNote), findsOneWidget);
    final Finder doneButton = find.widgetWithText(SecondaryButton, l10n.done);
    await scrollFinishTo(tester, doneButton);
    expect(doneButton, findsOneWidget);
  });

  testWidgets('a round survives leaving and returning', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(tester, Routes.lessonOf(subject.id, cells.id));
    final AppLocalizations l10n = l10nOf(tester);
    await scrollReaderToTile(tester, l10n.lessonCardsPractice(4));
    await tester.tap(find.text(l10n.lessonCardsPractice(4)));
    await tester.pumpAndSettle();

    await rateWithButtons(tester, SrsGrade.good);
    expect(find.text(progress(tester, 2, 4)), findsOneWidget);
    final StudySession run = await lessonRun(subject, cells);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(LessonReaderScreen), findsOneWidget);

    await scrollReaderToTile(tester, l10n.lessonCardsPractice(4));
    await tester.tap(find.text(l10n.lessonCardsPractice(4)));
    await tester.pumpAndSettle();

    final StudySession resumed = await lessonRun(subject, cells);
    expect(resumed.id, run.id);
    expect(find.text(progress(tester, 2, 4)), findsOneWidget);
  });

  testWidgets('the round and finish stay readable at 320dp and 1.6x', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await lessonCards(subject, cells);
    await pump(
      tester,
      Routes.lessonCardsOf(subject.id, cells.id),
      width: 320,
      scale: 1.6,
    );
    expect(tester.takeException(), isNull);

    await reveal(tester);
    expect(find.text(expected.first.card.back), findsOneWidget);
    expect(tester.takeException(), isNull);

    await rateWithButtons(tester, SrsGrade.good);
    await rateWithButtons(tester, SrsGrade.again);
    await rateWithButtons(tester, SrsGrade.easy);
    await rateWithButtons(tester, SrsGrade.hard);

    expect(find.text(l10nOf(tester).lessonCardsFinishTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English gets the same round and finish', (tester) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    await pump(
      tester,
      Routes.lessonCardsOf(subject.id, cells.id),
      language: 'en',
      dark: true,
    );
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.studyShowAnswer), findsOneWidget);
    await rateWithButtons(tester, SrsGrade.good);
    await rateWithButtons(tester, SrsGrade.good);
    await rateWithButtons(tester, SrsGrade.good);
    await rateWithButtons(tester, SrsGrade.good);

    expect(find.text(l10n.lessonCardsFinishTitle), findsOneWidget);
    expect(find.text(l10n.lessonCardsGoodLine(4)), findsOneWidget);
    expect(find.text(l10n.lessonCardsMissedLine(0)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduce motion flips without the animation and still rates', (
    tester,
  ) async {
    final (Subject subject, Lesson cells, _, _) = await seed();
    final List<CardWithState> expected = await lessonCards(subject, cells);
    await pump(
      tester,
      Routes.lessonCardsOf(subject.id, cells.id),
      reduceMotion: true,
    );

    await reveal(tester);
    expect(find.text(expected.first.card.back), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(l10nOf(tester).lessonCardsUseButtons));
    await tester.pumpAndSettle();
    final StudyRatingButton hard = tester
        .widgetList<StudyRatingButton>(find.byType(StudyRatingButton))
        .firstWhere(
          (StudyRatingButton button) => button.grade == SrsGrade.hard,
        );
    await tester.tap(find.byWidget(hard));
    await tester.pumpAndSettle();

    expect(find.text(progress(tester, 2, 4)), findsOneWidget);
  });

  testWidgets('a lesson without cards opens an empty round, not a broken one', (
    tester,
  ) async {
    final (Subject subject, _, _, Lesson ecology) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, ecology.id));
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.lessonCardsEmpty), findsOneWidget);
    expect(find.text(l10n.lessonCardsEmptyHint), findsOneWidget);
    expect(find.text(l10n.errorTitle), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unknown lesson shows the error state, not an empty deck', (
    tester,
  ) async {
    final (Subject subject, _, _, _) = await seed();
    await pump(tester, Routes.lessonCardsOf(subject.id, 'missing-lesson'));
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.errorTitle), findsOneWidget);
    expect(find.text(l10n.errorStudyNotFound), findsOneWidget);
    expect(find.text(l10n.lessonCardsEmpty), findsNothing);
    expect(find.widgetWithText(PrimaryButton, l10n.retry), findsOneWidget);
  });
}
