import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/l10n/locale_controller.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/core/theme/manuscript.dart';
import 'package:student_app/core/theme/theme_controller.dart';
import 'package:student_app/core/utils/screen_state.dart';
import 'package:student_app/features/auth/domain/entities.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/home/presentation/home_screen.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';
import 'package:student_app/features/practice/presentation/practice_hub_screen.dart';
import 'package:student_app/features/subjects/data/local_study_repository.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/import_model.dart';
import 'package:student_app/features/subjects/domain/srs.dart';
import 'package:student_app/features/subjects/domain/study_ai.dart';
import 'package:student_app/features/subjects/domain/study_blocks.dart';
import 'package:student_app/features/subjects/domain/study_csv.dart';
import 'package:student_app/features/subjects/domain/study_entities.dart';
import 'package:student_app/features/subjects/domain/study_library_sync.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';
import 'package:student_app/features/subjects/presentation/card_editor_sheet.dart';
import 'package:student_app/features/subjects/presentation/card_manager_screen.dart';
import 'package:student_app/features/subjects/presentation/card_preview_sheet.dart';
import 'package:student_app/features/subjects/presentation/lesson_reader_screen.dart';
import 'package:student_app/features/subjects/presentation/study_scope_sheet.dart';
import 'package:student_app/features/subjects/presentation/study_session_screen.dart';
import 'package:student_app/features/subjects/presentation/subject_detail_screen.dart';
import 'package:student_app/features/subjects/presentation/subjects_hub_screen.dart';
import 'package:student_app/features/subjects/presentation/tutor_screen.dart';
import 'package:student_app/features/wallet/domain/entities.dart';
import 'package:student_app/features/wallet/presentation/wallet_controller.dart';
import 'package:student_app/shared/manuscript/book_cover.dart';
import 'package:student_app/shared/manuscript/gold_progress.dart';
import 'package:student_app/shared/widgets/primary_button.dart';

class _MockServices extends Mock implements AppServices {}

class _MockLocale extends Mock implements LocaleController {}

class _MockAuth extends Mock implements AuthController {}

class _MockExams extends Mock implements ExamRepository {}

class _MockWallet extends Mock implements WalletController {}

class _MockPrefs extends Mock implements PrefsStore {}

class _MockPractice extends Mock implements PracticeRepository {}

class _MockTheme extends Mock implements ThemeController {}

class _MockAi extends Mock implements StudyAiRepository {}

class _FailLibrary implements StudyLibrarySource {
  @override
  Future<List<RemoteSubject>> fetchLibrary() async =>
      throw const AppFailure.network();
}

class _EmptyLibrary implements StudyLibrarySource {
  const _EmptyLibrary();

  @override
  Future<List<RemoteSubject>> fetchLibrary() async => const <RemoteSubject>[];
}

/// A source whose next check can be failed or recovered on demand.
class _FlipLibrary implements StudyLibrarySource {
  bool fail = true;

  @override
  Future<List<RemoteSubject>> fetchLibrary() async {
    if (fail) throw const AppFailure.network();
    return const <RemoteSubject>[];
  }
}

/// One published structured lesson with three ordered parts and a rich card
/// that cites its second part.
class _RichLibrary implements StudyLibrarySource {
  const _RichLibrary();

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
                    StudyBlock(
                      id: 'block-intro-list',
                      type: 'list',
                      role: 'explanation',
                      data: <String, Object?>{
                        'ordered': false,
                        'items': <String>[
                          'الغشاء البلازمي',
                          'السيتوبلازم',
                          'النواة',
                          'الميتوكوندريا',
                          'الرايبوسومات',
                          'الشبكة الإندوبلازمية',
                          'جهاز جولجي',
                          'الأجسام الحالة',
                          'البلاستيدات',
                          'الفجوات',
                        ],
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
                      type: 'math',
                      role: 'instruction',
                      data: <String, Object?>{
                        'tex': r'\frac{1}{2}',
                        'plain_text': 'نصف',
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
      cards: <RemoteCard>[
        RemoteCard(
          id: 'card-mitochondria',
          lessonId: 'lesson-cells',
          front: 'ما وظيفة الميتوكوندريا؟',
          back: 'إنتاج الطاقة',
          hint: 'عضو ينتج الطاقة.',
          tags: <String>['الخلية'],
          position: 1,
          knowledgeKinds: <String>['function'],
          assessmentAction: 'explain',
          contentVersion: 1,
          contentRevision: 2,
          frontBlocks: <StudyBlock>[
            StudyBlock(
              id: 'block-front',
              type: 'text',
              role: 'prompt',
              data: <String, Object?>{'text': 'ما وظيفة الميتوكوندريا؟'},
            ),
            StudyBlock(
              id: 'block-front-quote',
              type: 'quote',
              role: 'stimulus',
              data: <String, Object?>{
                'text': 'كل خلية تحتاج إلى طاقة لكي تعمل.',
              },
            ),
          ],
          hintBlocks: <StudyBlock>[
            StudyBlock(
              id: 'block-hint',
              type: 'text',
              role: 'hint',
              data: <String, Object?>{'text': 'عضو ينتج الطاقة.'},
            ),
          ],
          backBlocks: <StudyBlock>[
            StudyBlock(
              id: 'block-back',
              type: 'text',
              role: 'answer',
              data: <String, Object?>{'text': 'إنتاج الطاقة'},
            ),
            StudyBlock(
              id: 'block-back-quote',
              type: 'quote',
              role: 'evidence',
              data: <String, Object?>{
                'text': 'تُنتج الميتوكوندريا جزيئات ATP.',
                'attribution': 'كتاب الأحياء ص 11',
              },
            ),
          ],
          sourceRefs: <SourceRef>[
            SourceRef(<String, Object?>{
              'id': 'ref-1',
              'origin': 'admin_library',
              'subject_id': 'subject-biology',
              'lesson_id': 'lesson-cells',
              'lesson_revision': 3,
              'part_id': 'part-parts',
              'block_ids': <String>['block-front-quote'],
              'quote': 'تقوم الميتوكوندريا بإنتاج الطاقة في صورة ATP.',
              'page_start': 11,
              'page_end': 11,
              'relation': 'quotation',
            }),
          ],
        ),
      ],
    ),
  ];
}

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);
const ImportDefaults _defaults = ImportDefaults(
  language: 'ar',
  classLevel: '3',
);

const String _twoLessons =
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"الأحياء","كتاب الطالب","الوحدة ١","الفصل ١","الدرس الأول",10,11,"محتوى الدرس الأول"\n'
    '"الأحياء","كتاب الطالب","الوحدة ١","الفصل ١","الدرس الثاني",12,13,"محتوى الدرس الثاني"\n';

const String _noContent =
    'subject,book_title,unit,chapter,lesson,page_start,page_end\n'
    '"الأحياء","كتاب بلا نص","الوحدة ١","الفصل ١","درس بلا نص",4,5\n';

const String _twoUnits =
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"الأحياء","كتاب الطالب","الوحدة ١","الفصل ١","الدرس الأول",10,11,"محتوى الدرس الأول"\n'
    '"الأحياء","كتاب الطالب","الوحدة ٢","الفصل ٢","الدرس الثاني",12,13,"محتوى الدرس الثاني"\n';

const String _longToc =
    'subject,book_title,unit,chapter,lesson,page_start,page_end,content\n'
    '"الأحياء","كتاب الطالب في علم الأحياء للصف الثالث الثانوي",'
    '"الوحدة الأولى في علم الأحياء الجزيئي والخلوي",'
    '"الفصل الأول عن تركيب الخلية ووظائف أعضائها المختلفة",'
    '"الدرس الأول عن الغشاء البلازمي والسيتوبلازم والنواة وعضيات الخلية",'
    '10,12,"محتوى الدرس"\n';

void main() {
  late StudyDatabase database;
  late StudyAccess access;
  late LocalStudyRepository repository;
  late _MockServices services;
  late _MockLocale locale;
  late _MockAuth auth;
  late _MockExams exams;
  late _MockWallet wallet;

  setUpAll(() {
    registerFallbackValue(const ExamFilter());
    registerFallbackValue(const ReadingAnchor(partId: 'fallback'));
  });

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
    services = _MockServices();
    locale = _MockLocale();
    auth = _MockAuth();
    exams = _MockExams();
    wallet = _MockWallet();
    when(() => services.studyRepository).thenReturn(repository);
    when(() => services.studyAiStore).thenReturn(repository);
    when(() => services.studyAccess).thenReturn(access);
    when(() => services.locale).thenReturn(locale);
    when(() => services.auth).thenReturn(auth);
    when(() => services.examRepository).thenReturn(exams);
    when(() => services.wallet).thenReturn(wallet);
    final _MockTheme theme = _MockTheme();
    when(() => theme.themeMode).thenReturn(ThemeMode.system);
    when(() => services.theme).thenReturn(theme);
    when(() => services.usesFakeApi).thenReturn(false);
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
    when(() => prefs.activitiesSeen).thenReturn(true);
    when(() => services.scope).thenReturn(UserScope());
    when(() => services.practiceRepository).thenReturn(_MockPractice());
    when(() => locale.languageCode).thenReturn('ar');
    when(() => auth.profile).thenReturn(null);
    when(() => auth.user).thenReturn(null);
    when(() => wallet.state).thenReturn(
      const ScreenData<WalletSnapshot>(
        WalletSnapshot(balance: 120, reserved: 0, available: 120),
      ),
    );
    when(() => wallet.available).thenReturn(120);
    when(() => wallet.isRefreshing).thenReturn(false);
    when(() => wallet.refresh()).thenAnswer((_) async {});
  });

  tearDown(() => database.close());

  Future<ImportPlan> buildPlan(String csv) => repository.planBookImport(
    document: parseCsvDocument(text: csv, kind: ImportKind.book),
    defaults: _defaults,
    fingerprint: csvFingerprint(csv),
  );

  Future<Subject> importBook(String csv) async {
    final ImportPlan plan = await buildPlan(csv);
    expect(plan.canApply, isTrue);
    await repository.applyImport(plan);
    return (await repository.listSubjects()).single;
  }

  Future<(Subject, Lesson)> seedRichLibrary() async {
    final LocalStudyRepository seed = LocalStudyRepository(
      database: database,
      access: access,
      environmentId: 'test-env',
      clock: () => DateTime.utc(2026, 5, 1, 9),
      idFactory: (() {
        int sequence = 0;
        return () => 'seed-${++sequence}';
      })(),
      remote: const _RichLibrary(),
    );
    final LibrarySyncResult synced = await seed.syncLibrary();
    expect(synced.changed, isTrue);
    final Subject subject = (await repository.listSubjects()).single;
    final Lesson? lesson = await repository.findLessonByPortableId(
      '${managedPortablePrefix}lesson-cells',
    );
    expect(lesson, isNotNull);
    return (subject, lesson!);
  }

  Future<void> scrollStudyTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(StudySessionScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  GoRouter buildRouter(String location, WidgetBuilder builder) {
    final GoRouter router = GoRouter(
      initialLocation: location,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.subjects,
          builder: (BuildContext context, GoRouterState state) =>
              builder(context),
          routes: <RouteBase>[
            GoRoute(
              path: 'study',
              builder: (_, _) => const StudySessionScreen(),
            ),
            GoRoute(
              path: ':id',
              builder: (_, GoRouterState state) =>
                  SubjectDetailScreen(subjectId: state.pathParameters['id']!),
              routes: <RouteBase>[
                GoRoute(
                  path: 'lessons/:lessonId',
                  builder: (_, GoRouterState state) => LessonReaderScreen(
                    subjectId: state.pathParameters['id']!,
                    lessonId: state.pathParameters['lessonId']!,
                    initialPartId: state.uri.queryParameters['part'],
                  ),
                ),
                GoRoute(
                  path: 'study',
                  builder: (_, GoRouterState state) => StudySessionScreen(
                    subjectId: state.pathParameters['id']!,
                  ),
                ),
                GoRoute(
                  path: 'cards',
                  builder: (_, GoRouterState state) =>
                      CardManagerScreen(subjectId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: Routes.exams,
          builder: (_, _) => const Scaffold(body: Text('EXAMS')),
        ),
        GoRoute(
          path: Routes.adaptive,
          builder: (_, _) => const Scaffold(body: Text('ADAPTIVE')),
        ),
        GoRoute(
          path: Routes.materials,
          builder: (_, _) => const Scaffold(body: Text('MATERIALS')),
        ),
        GoRoute(
          path: Routes.packages,
          builder: (_, _) => const Scaffold(body: Text('PACKAGES')),
        ),
        GoRoute(
          path: Routes.settings,
          builder: (_, _) => const Scaffold(body: Text('SETTINGS')),
        ),
      ],
    );
    addTearDown(router.dispose);
    return router;
  }

  Future<void> pump(
    WidgetTester tester,
    GoRouter router, {
    String language = 'ar',
    double width = 390,
    double height = 900,
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp.router(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Future<void> pumpHub(
    WidgetTester tester, {
    String language = 'ar',
    double width = 390,
    double height = 900,
    double scale = 1,
    bool dark = false,
  }) => pump(
    tester,
    buildRouter(Routes.subjects, (_) => const SubjectsHubScreen()),
    language: language,
    width: width,
    height: height,
    scale: scale,
    dark: dark,
  );

  Future<void> pumpDetail(
    WidgetTester tester,
    Subject subject, {
    String language = 'ar',
    double width = 390,
    double height = 900,
    double scale = 1,
    bool dark = false,
  }) => pump(
    tester,
    buildRouter(
      Routes.subjects,
      (_) => SubjectDetailScreen(subjectId: subject.id),
    ),
    language: language,
    width: width,
    height: height,
    scale: scale,
    dark: dark,
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    String language = 'ar',
    double width = 390,
    double scale = 1,
    bool dark = false,
  }) async {
    when(
      () => exams.list(
        any(),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer(
      (_) async =>
          const ExamPage(items: <ExamSummary>[], total: 0, limit: 6, skip: 0),
    );
    when(() => exams.myUnlocks()).thenAnswer((_) async => <UnlockedExam>[]);
    await pump(
      tester,
      GoRouter(
        initialLocation: '/home',
        routes: <RouteBase>[
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(
            path: Routes.subjects,
            builder: (_, _) => const Scaffold(body: Text('SUBJECTS')),
          ),
          GoRoute(
            path: Routes.exams,
            builder: (_, _) => const Scaffold(body: Text('EXAMS')),
          ),
          GoRoute(
            path: Routes.practice,
            builder: (_, _) => const Scaffold(body: Text('PRACTICE')),
          ),
          GoRoute(
            path: Routes.packages,
            builder: (_, _) => const Scaffold(body: Text('PACKAGES')),
          ),
          GoRoute(
            path: Routes.settings,
            builder: (_, _) => const Scaffold(body: Text('SETTINGS')),
          ),
        ],
      ),
      language: language,
      width: width,
      scale: scale,
      dark: dark,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home fits a small English screen in the dark at large text', (
    tester,
  ) async {
    await pumpHome(tester, language: 'en', width: 320, scale: 2, dark: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home applies an unpublish without opening the subjects hub', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    when(() => services.studyRepository).thenReturn(
      LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: const _EmptyLibrary(),
      ),
    );
    await pumpHome(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.subjectsSyncStale), findsNothing);
    expect(find.text(subject.name), findsNothing);
    expect(find.text(l10n.subjectsEmpty), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home keeps saved subjects and says when the refresh failed', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    final _FlipLibrary library = _FlipLibrary();
    when(() => services.studyRepository).thenReturn(
      LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 1, 9),
        remote: library,
      ),
    );
    await pumpHome(tester, width: 320, scale: 1.6);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.subjectsSyncStale), findsOneWidget);
    expect(find.text(subject.name), findsOneWidget);
    expect(find.text(l10n.subjectsEmpty), findsNothing);

    library.fail = false;
    await tester.ensureVisible(find.byTooltip(l10n.retry));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.retry));
    await tester.pumpAndSettle();

    expect(find.text(l10n.subjectsSyncStale), findsNothing);
    expect(find.text(subject.name), findsNothing);
    expect(find.text(l10n.subjectsEmpty), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty library points the student at the school feed', (
    tester,
  ) async {
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.subjectsEmpty), findsOneWidget);
    expect(find.text(l10n.subjectsEmptyHint), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, l10n.subjectsRefresh),
      findsOneWidget,
    );
    expect(find.text(l10n.subjectsIntro), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a failed school sync reads as an error, never as an empty library',
    (tester) async {
      when(() => services.studyRepository).thenReturn(
        LocalStudyRepository(
          database: database,
          access: access,
          environmentId: 'test-env',
          remote: _FailLibrary(),
          clock: () => DateTime.utc(2026, 5, 1, 9),
        ),
      );
      await pumpHub(tester);
      final AppLocalizations l10n = l10nOf(tester);

      expect(find.text(l10n.subjectsSyncFailedTitle), findsOneWidget);
      expect(find.textContaining(l10n.subjectsSyncFailedHint), findsOneWidget);
      expect(find.text(l10n.subjectsEmpty), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(PrimaryButton, l10n.retry));
      await tester.pumpAndSettle();
      expect(find.text(l10n.subjectsSyncFailed), findsOneWidget);
    },
  );

  testWidgets('kept subjects stay readable when the refresh check fails', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    when(() => services.studyRepository).thenReturn(
      LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        remote: _FailLibrary(),
        clock: () => DateTime.utc(2026, 5, 1, 9),
      ),
    );
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.textContaining(l10n.subjectsSyncStale), findsOneWidget);
    expect(find.text(subject.name), findsOneWidget);
    expect(find.text(l10n.bookMeta(1, 2), findRichText: true), findsOneWidget);
    expect(find.text(l10n.subjectsEmpty), findsNothing);
    expect(find.text(l10n.subjectsSyncFailedTitle), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('imported books show real counts and open the subject detail', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);
    final Formatters fmt = Provider.of<Formatters>(
      tester.element(find.byType(SubjectsHubScreen)),
      listen: false,
    );

    expect(find.text(subject.name), findsOneWidget);
    expect(find.text(l10n.bookMeta(1, 2), findRichText: true), findsOneWidget);
    final GoldProgress progress = tester.widget<GoldProgress>(
      find.byType(GoldProgress),
    );
    expect(progress.value, 0);
    final Semantics semantics = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.byType(BookCover),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(
      semantics.properties.label,
      <String>[
        subject.name,
        l10n.subjectsLessonCount(2),
        l10n.completedPercent(fmt.integer(0)),
      ].join('، '),
    );
    expect(find.text(l10n.subjectsIntro), findsOneWidget);

    await tester.tap(find.text(subject.name));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SubjectDetailScreen), findsOneWidget);
    expect(find.text('كتاب الطالب'), findsOneWidget);
    expect(find.text('الدرس الأول'), findsOneWidget);
    expect(find.text('الدرس الثاني'), findsOneWidget);
  });

  testWidgets('the continue action follows the first incomplete lesson', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    final List<Lesson> lessons = <Lesson>[
      for (final BookTree tree in await repository.treesFor(subject.id))
        for (final UnitNode unit in tree.units) ...unit.lessons,
    ];
    expect(lessons.map((Lesson lesson) => lesson.title), <String>[
      'الدرس الأول',
      'الدرس الثاني',
    ]);

    await pumpDetail(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);
    expect(find.text(l10n.continueLesson('الدرس الأول')), findsOneWidget);
    expect(find.text(l10n.startStudy), findsNothing);

    await tester.tap(find.text(l10n.continueLesson('الدرس الأول')));
    await tester.pumpAndSettle();
    expect(find.text('محتوى الدرس الأول'), findsOneWidget);

    await repository.setLessonCompleted(lessons.first.id, completed: true);
    await pumpDetail(tester, subject);
    expect(find.text(l10n.continueLesson('الدرس الثاني')), findsOneWidget);
    expect(find.text(l10n.lessonCurrent), findsOneWidget);

    await tester.tap(find.text(l10n.continueLesson('الدرس الثاني')));
    await tester.pumpAndSettle();
    expect(find.text('محتوى الدرس الثاني'), findsOneWidget);

    await repository.setLessonCompleted(lessons.last.id, completed: true);
    await pumpDetail(tester, subject);
    expect(find.text(l10n.startStudy), findsOneWidget);
    expect(find.text(l10n.lessonCurrent), findsNothing);

    await tester.tap(find.text(l10n.startStudy));
    await tester.pumpAndSettle();
    expect(find.byType(StudySessionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the current lesson row is styled and announced', (tester) async {
    final Subject subject = await importBook(_twoLessons);
    final List<Lesson> lessons = <Lesson>[
      for (final BookTree tree in await repository.treesFor(subject.id))
        for (final UnitNode unit in tree.units) ...unit.lessons,
    ];
    await repository.setLessonCompleted(lessons.first.id, completed: true);
    await pumpDetail(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);
    final Formatters fmt = Provider.of<Formatters>(
      tester.element(find.byType(SubjectDetailScreen)),
      listen: false,
    );

    Finder rowAnnounced(String title, int page, String status) =>
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.button == true &&
              widget.properties.label ==
                  <String>[
                    title,
                    l10n.subjectLessonPage(fmt.integer(page)),
                    status,
                  ].join('، '),
        );
    final Finder current = rowAnnounced(
      'الدرس الثاني',
      12,
      l10n.lessonStatusCurrent,
    );
    expect(current, findsOneWidget);
    expect(
      rowAnnounced('الدرس الأول', 10, l10n.subjectLessonComplete),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.text(l10n.lessonCurrent), findsOneWidget);

    final ManuscriptTheme manuscript = Theme.of(
      tester.element(find.byType(SubjectDetailScreen)),
    ).extension<ManuscriptTheme>()!;
    final Material highlight = tester.widget<Material>(
      find.descendant(of: current, matching: find.byType(Material)).first,
    );
    expect(highlight.color, manuscript.selected);
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the unit holding the current lesson starts expanded', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoUnits);
    final List<UnitNode> units = (await repository.treesFor(
      subject.id,
    )).single.units;
    expect(units, hasLength(2));

    await pumpDetail(tester, subject);
    expect(find.text('الوحدة ٢'), findsOneWidget);
    expect(find.text('الدرس الأول'), findsOneWidget);
    expect(find.text('الدرس الثاني'), findsNothing);

    await repository.setLessonCompleted(
      units.first.lessons.single.id,
      completed: true,
    );
    await pumpDetail(tester, subject);
    expect(find.text('الدرس الثاني'), findsOneWidget);
    expect(find.text('الدرس الأول'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the table of contents fits long titles on a small screen', (
    tester,
  ) async {
    final Subject subject = await importBook(_longToc);
    await pumpDetail(tester, subject, width: 320, height: 640, scale: 2);
    expect(find.byType(SubjectDetailScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shelf ribbon appears only when cards are waiting', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);
    expect(find.text(l10n.reviewAction), findsNothing);

    await repository.createCard(
      subjectId: subject.id,
      front: 'ما وظيفة النواة؟',
      back: 'تنظيم الخلية',
    );
    await pumpHub(tester);
    expect(find.text(l10n.reviewNew(1)), findsOneWidget);
    expect(find.text(l10n.reviewFrom(1)), findsOneWidget);
    expect(find.text(l10n.reviewAction), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shelf ribbon counts only due cards when none are new', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    final Flashcard card = await repository.createCard(
      subjectId: subject.id,
      front: 'ما وظيفة النواة؟',
      back: 'تنظيم الخلية',
    );
    final StudySession session = await repository.startSession(
      subjectId: subject.id,
    );
    final CardWithState queued = (await repository.queue(
      subjectId: subject.id,
    )).single;
    await repository.rateCard(
      sessionId: session.id,
      eventId: 'event-1',
      cardId: card.id,
      grade: SrsGrade.good,
      expectedRevision: queued.state.revision,
    );
    // The card is scheduled for 2026-05-02; the hub reads three days later.
    when(() => services.studyRepository).thenReturn(
      LocalStudyRepository(
        database: database,
        access: access,
        environmentId: 'test-env',
        clock: () => DateTime.utc(2026, 5, 3, 9),
      ),
    );

    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);
    expect(find.text(l10n.reviewToday(1)), findsOneWidget);
    expect(find.text(l10n.reviewNew(1)), findsNothing);
    expect(find.text(l10n.reviewFrom(1)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shelf hides progress for a subject with no lessons', (
    tester,
  ) async {
    await repository.createSubject(
      name: 'الرياضيات',
      classLevel: '3',
      language: 'ar',
    );
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text('الرياضيات'), findsOneWidget);
    expect(find.text(l10n.bookMeta(0, 0), findRichText: true), findsOneWidget);
    expect(find.byType(GoldProgress), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shelf groups subjects by class with the own class first', (
    tester,
  ) async {
    final Subject own = await importBook(_twoLessons);
    await repository.createSubject(
      name: 'الرياضيات',
      classLevel: '2',
      language: 'ar',
    );
    when(
      () => auth.profile,
    ).thenReturn(const StudentProfile(classLevel: 'secondary_3'));
    await pumpHub(tester);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.shelfOf(l10n.secondary3)), findsOneWidget);
    expect(find.text(l10n.shelfOf(l10n.secondary2)), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(l10n.shelfOf(l10n.secondary3))).dy,
      lessThan(tester.getTopLeft(find.text(l10n.shelfOf(l10n.secondary2))).dy),
    );
    expect(find.text(own.name), findsOneWidget);
    expect(find.text('الرياضيات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shelf and detail render in both directions and sizes', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await repository.createCard(
      subjectId: subject.id,
      front: 'ما وظيفة النواة؟',
      back: 'تنظيم الخلية',
    );
    for (final (String language, bool dark, double width, double scale)
        in <(String, bool, double, double)>[
          ('ar', false, 320, 2),
          ('en', true, 360, 1),
        ]) {
      await pumpHub(
        tester,
        language: language,
        width: width,
        scale: scale,
        dark: dark,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'hub $language ${width}dp ×$scale',
      );

      await pumpDetail(
        tester,
        subject,
        language: language,
        width: width,
        scale: scale,
        dark: dark,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'detail $language ${width}dp ×$scale',
      );
    }
  });

  testWidgets(
    'the reader opens a lesson, persists completion and moves to the next lesson',
    (tester) async {
      final Subject subject = await importBook(_twoLessons);
      await pump(
        tester,
        buildRouter(
          Routes.subjects,
          (_) => SubjectDetailScreen(subjectId: subject.id),
        ),
      );
      final AppLocalizations l10n = l10nOf(tester);

      await tester.tap(find.text('الدرس الأول'));
      await tester.pumpAndSettle();
      expect(find.byType(LessonReaderScreen), findsOneWidget);
      expect(find.text('محتوى الدرس الأول'), findsOneWidget);

      final Finder complete = find.widgetWithText(
        SecondaryButton,
        l10n.readerComplete,
      );
      await tester.ensureVisible(complete);
      await tester.pumpAndSettle();
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.widgetWithText(SecondaryButton, l10n.readerIncomplete),
        findsOneWidget,
      );
      final SubjectStats stats = await repository.statsFor(subject.id);
      expect(stats.completedLessons, 1);

      final Finder next = find.text(l10n.readerNext);
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('الدرس الثاني'), findsWidgets);
      expect(find.text('محتوى الدرس الثاني'), findsOneWidget);
    },
  );

  testWidgets('a lesson without text reports the gap instead of a blank page', (
    tester,
  ) async {
    final Subject subject = await importBook(_noContent);
    await pump(
      tester,
      buildRouter(
        Routes.subjects,
        (_) => SubjectDetailScreen(subjectId: subject.id),
      ),
    );
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.text('درس بلا نص'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.readerMissingTitle), findsOneWidget);
    expect(find.text(l10n.readerMissingBody), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the subject detail offers no CSV import or export', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await pump(
      tester,
      buildRouter(
        Routes.subjects,
        (_) => SubjectDetailScreen(subjectId: subject.id),
      ),
    );
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.subjectExport), findsNothing);
    expect(find.byTooltip(l10n.subjectExport), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.text(l10n.tutorShort), findsOneWidget);
    expect(find.byTooltip(l10n.downloadsTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home and practice both open the private library', (
    tester,
  ) async {
    when(
      () => exams.list(
        any(),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer(
      (_) async =>
          const ExamPage(items: <ExamSummary>[], total: 0, limit: 6, skip: 0),
    );
    when(() => exams.myUnlocks()).thenAnswer((_) async => <UnlockedExam>[]);

    await pump(
      tester,
      buildRouter(Routes.subjects, (_) => const SubjectsHubScreen()),
    );
    final AppLocalizations l10n = l10nOf(tester);
    expect(find.byType(SubjectsHubScreen), findsOneWidget);

    await pump(
      tester,
      GoRouter(
        initialLocation: '/home',
        routes: <RouteBase>[
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(
            path: Routes.subjects,
            builder: (_, _) => const Scaffold(body: Text('SUBJECTS-HOME')),
          ),
          GoRoute(
            path: Routes.exams,
            builder: (_, _) => const Scaffold(body: Text('EXAMS')),
          ),
          GoRoute(
            path: Routes.practice,
            builder: (_, _) => const Scaffold(body: Text('PRACTICE')),
          ),
          GoRoute(
            path: Routes.packages,
            builder: (_, _) => const Scaffold(body: Text('PACKAGES')),
          ),
          GoRoute(
            path: Routes.settings,
            builder: (_, _) => const Scaffold(body: Text('SETTINGS')),
          ),
        ],
      ),
    );
    expect(find.text(l10n.subjectsTitle), findsOneWidget);
    await tester.ensureVisible(find.text(l10n.subjectsTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.subjectsTitle));
    await tester.pumpAndSettle();
    expect(find.text('SUBJECTS-HOME'), findsOneWidget);

    await pump(
      tester,
      GoRouter(
        initialLocation: Routes.practice,
        routes: <RouteBase>[
          GoRoute(
            path: Routes.practice,
            builder: (_, _) => const PracticeHubScreen(),
          ),
          GoRoute(
            path: Routes.subjects,
            builder: (_, _) => const Scaffold(body: Text('SUBJECTS-PRACTICE')),
          ),
          GoRoute(
            path: Routes.adaptive,
            builder: (_, _) => const Scaffold(body: Text('ADAPTIVE')),
          ),
          GoRoute(
            path: Routes.materials,
            builder: (_, _) => const Scaffold(body: Text('MATERIALS')),
          ),
          GoRoute(
            path: Routes.exams,
            builder: (_, _) => const Scaffold(body: Text('EXAMS')),
          ),
        ],
      ),
    );
    expect(find.text(l10n.subjectsTitle), findsOneWidget);
    await tester.tap(find.text(l10n.subjectsTitle));
    await tester.pumpAndSettle();
    expect(find.text('SUBJECTS-PRACTICE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final String language in <String>['ar', 'en']) {
    for (final double width in <double>[320, 390]) {
      for (final bool dark in <bool>[false, true]) {
        testWidgets(
          '$language library stays readable at ${width.toInt()}px with large text (${dark ? 'dark' : 'light'})',
          (tester) async {
            final Subject subject = await importBook(_twoLessons);
            await pump(
              tester,
              buildRouter(Routes.subjects, (_) => const SubjectsHubScreen()),
              language: language,
              width: width,
              scale: 1.6,
              dark: dark,
            );
            expect(tester.takeException(), isNull);
            final AppLocalizations l10n = l10nOf(tester);
            expect(
              Directionality.of(tester.element(find.byType(SubjectsHubScreen))),
              language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            );
            expect(find.text(subject.name), findsOneWidget);
            expect(find.text(l10n.subjectsIntro), findsOneWidget);

            await tester.tap(find.text(subject.name));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.byType(SubjectDetailScreen), findsOneWidget);
            await tester.scrollUntilVisible(
              find.text('الدرس الأول'),
              200,
              scrollable: find
                  .descendant(
                    of: find.byType(SubjectDetailScreen),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            expect(find.text('الدرس الأول'), findsOneWidget);
          },
        );
      }
    }
  }

  Future<void> pumpCards(WidgetTester tester, Subject subject) => pump(
    tester,
    buildRouter(
      '/subjects/${subject.id}/cards',
      (_) => const SizedBox.shrink(),
    ),
  );

  testWidgets('the card manager starts empty and saves a new card', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.cardsEmpty), findsOneWidget);
    expect(find.text(l10n.cardsEmptyHint), findsOneWidget);
    expect(find.text(l10n.cardsCountLine(0)), findsOneWidget);
    expect(find.text(l10n.cardsImportAction), findsNothing);
    expect(find.byTooltip(l10n.cardsImportAction), findsNothing);
    expect(find.byTooltip(l10n.subjectExport), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.cardAdd), findsWidgets);

    final Finder fields = find.descendant(
      of: find.byType(CardEditorSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'ما هي الخلية؟');
    await tester.enterText(fields.at(1), 'وحدة بناء الكائن الحي');
    final Finder saveFinder = find.widgetWithText(PrimaryButton, l10n.save);
    await tester.ensureVisible(saveFinder);
    await tester.pumpAndSettle();
    await tester.tap(saveFinder);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ما هي الخلية؟'), findsOneWidget);
    expect(find.text('وحدة بناء الكائن الحي'), findsOneWidget);
    expect(find.text(l10n.cardNewBadge), findsOneWidget);
    expect(find.text(l10n.cardSourceManual), findsOneWidget);
    expect(find.text(l10n.cardsCountLine(1)), findsOneWidget);

    final List<CardWithState> cards = await repository.cardsWithState(
      subject.id,
    );
    expect(cards.single.card.front, 'ما هي الخلية؟');
    expect(cards.single.card.back, 'وحدة بناء الكائن الحي');
    expect(cards.single.state.isNew, isTrue);
  });

  testWidgets('card search is debounced and the due filter is honest', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await repository.createCard(
      subjectId: subject.id,
      front: 'الخلية',
      back: 'وحدة البناء',
    );
    await repository.createCard(
      subjectId: subject.id,
      front: 'النسيج',
      back: 'مجموعة خلايا',
    );
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text('الخلية'), findsOneWidget);
    expect(find.text('النسيج'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'نسيج');
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.text('الخلية'),
      findsOneWidget,
      reason: 'search waits for the debounce',
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('الخلية'), findsNothing);
    expect(find.text('النسيج'), findsOneWidget);

    await tester.tap(find.text(l10n.cardsFilterDue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.cardsNoMatch), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> pumpStudy(WidgetTester tester, Subject subject) => pump(
    tester,
    buildRouter(
      '/subjects/${subject.id}/study',
      (_) => const SizedBox.shrink(),
    ),
  );

  testWidgets('study reveals before rating and advances through the queue', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await repository.createCard(
      subjectId: subject.id,
      front: 'ما هي الخلية؟',
      back: 'وحدة بناء الكائن الحي',
    );
    await repository.createCard(
      subjectId: subject.id,
      front: 'ما هو النسيج؟',
      back: 'مجموعة من الخلايا',
    );
    await pumpStudy(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text('ما هي الخلية؟'), findsOneWidget);
    expect(find.text('وحدة بناء الكائن الحي'), findsNothing);
    expect(
      find.text(l10n.studyRatingGood),
      findsNothing,
      reason: 'ratings wait for the reveal',
    );

    await tester.tap(find.widgetWithText(PrimaryButton, l10n.studyShowAnswer));
    await tester.pumpAndSettle();
    expect(find.text('وحدة بناء الكائن الحي'), findsOneWidget);
    expect(find.text(l10n.studyRatingAgain), findsOneWidget);
    expect(find.text(l10n.studyMinutes(10)), findsOneWidget);
    expect(find.text(l10n.studyDays(1)), findsWidgets);

    await tester.tap(find.text(l10n.studyRatingGood));
    await tester.pumpAndSettle();
    expect(find.text('ما هو النسيج؟'), findsOneWidget);
    expect(find.text('ما هي الخلية؟'), findsNothing);

    await tester.tap(find.widgetWithText(PrimaryButton, l10n.studyShowAnswer));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.studyRatingAgain));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.studySummaryTitle), findsOneWidget);
    expect(find.text(l10n.studyReviewedLine(2)), findsOneWidget);
    expect(find.text(l10n.studyAgainLine(1)), findsOneWidget);

    final List<CardWithState> cards = await repository.cardsWithState(
      subject.id,
    );
    final CardWithState first = cards.singleWhere(
      (CardWithState item) => item.card.front == 'ما هي الخلية؟',
    );
    expect(first.state.phase, SrsPhase.review);
    expect(first.state.intervalDays, 1);
    final CardWithState second = cards.singleWhere(
      (CardWithState item) => item.card.front == 'ما هو النسيج؟',
    );
    expect(second.state.phase, SrsPhase.learning);
    expect(second.state.dueAt, DateTime.utc(2026, 5, 1, 9, 10));
  });

  testWidgets('study resumes the saved session where it stopped', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    final Flashcard first = await repository.createCard(
      subjectId: subject.id,
      front: 'البطاقة الأولى',
      back: 'جواب أول',
    );
    await repository.createCard(
      subjectId: subject.id,
      front: 'البطاقة الثانية',
      back: 'جواب ثان',
    );
    final StudySession session = await repository.startSession(
      subjectId: subject.id,
    );
    await repository.rateCard(
      sessionId: session.id,
      eventId: 'seed-rating',
      cardId: first.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );

    await pumpStudy(tester, subject);

    expect(find.text('البطاقة الثانية'), findsOneWidget);
    expect(find.text('البطاقة الأولى'), findsNothing);
    expect(find.text(l10nOf(tester).studyShowAnswer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('study explains when there is nothing to review', (tester) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpStudy(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.studyEmpty), findsOneWidget);
    expect(find.text(l10n.studyEmptyHint), findsOneWidget);
    expect(find.text(l10n.studyShowAnswer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the due banner opens the all-subjects study run', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await repository.createCard(
      subjectId: subject.id,
      front: 'سؤال من البانر',
      back: 'جواب',
    );
    await pump(
      tester,
      buildRouter(Routes.subjects, (_) => const SubjectsHubScreen()),
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.reviewNew(1)), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, l10n.reviewAction));
    await tester.pumpAndSettle();

    expect(find.byType(StudySessionScreen), findsOneWidget);
    expect(find.text('سؤال من البانر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting a card asks first and removes it from the library', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await repository.createCard(
      subjectId: subject.id,
      front: 'بطاقة للحذف',
      back: 'جواب',
    );
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.byTooltip(l10n.cardOpen));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.cardDeleteAction).last);
    await tester.pumpAndSettle();
    expect(find.text(l10n.cardDeleteTitle), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, l10n.cardDeleteAction));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(l10n.cardsEmpty), findsOneWidget);
    expect(await repository.cardsWithState(subject.id), isEmpty);
  });

  testWidgets('a structured lesson shows its parts in order', (tester) async {
    final (Subject subject, Lesson lesson) = await seedRichLibrary();
    await pump(
      tester,
      buildRouter(
        '/subjects/${subject.id}/lessons/${lesson.id}',
        (_) => const SizedBox.shrink(),
      ),
      height: 640,
    );
    final AppLocalizations l10n = l10nOf(tester);
    const Formatters fmt = Formatters();

    expect(find.text(l10n.lessonContents), findsOneWidget);
    expect(find.text('مقدمة'), findsOneWidget);
    expect(find.text('مكونات الخلية'), findsOneWidget);
    expect(find.text('تدريب'), findsOneWidget);
    expect(find.text('الخلية هي وحدة بناء الكائن الحي.'), findsOneWidget);
    expect(find.text('الخلية تحتوي على السيتوبلازم والنواة.'), findsOneWidget);
    expect(find.text(l10n.subjectLessonPage(fmt.integer(10))), findsOneWidget);
    expect(find.text(l10n.subjectLessonPage(fmt.integer(11))), findsOneWidget);
    expect(find.text(l10n.subjectLessonPage(fmt.integer(12))), findsOneWidget);

    final double intro = tester.getTopLeft(find.text('مقدمة')).dy;
    final double parts = tester.getTopLeft(find.text('مكونات الخلية')).dy;
    final double apply = tester.getTopLeft(find.text('تدريب')).dy;
    expect(intro, lessThan(parts));
    expect(parts, lessThan(apply));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a part deep link scrolls there and a missing part says so', (
    tester,
  ) async {
    final (Subject subject, Lesson lesson) = await seedRichLibrary();
    await pump(
      tester,
      buildRouter(
        '/subjects/${subject.id}/lessons/${lesson.id}?part=part-apply',
        (_) => const SizedBox.shrink(),
      ),
      height: 640,
    );

    final ScrollableState scrolled = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(LessonReaderScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      scrolled.position.pixels,
      greaterThan(0),
      reason: 'the reader jumps to the cited part',
    );

    await pump(
      tester,
      buildRouter(
        '/subjects/${subject.id}/lessons/${lesson.id}?part=ghost',
        (_) => const SizedBox.shrink(),
      ),
      height: 640,
    );
    final AppLocalizations l10n = l10nOf(tester);
    expect(find.text(l10n.lessonPartMissing), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a rich card hides its hint and answer until asked', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    await pumpStudy(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text('ما وظيفة الميتوكوندريا؟'), findsOneWidget);
    expect(find.text('كل خلية تحتاج إلى طاقة لكي تعمل.'), findsOneWidget);
    expect(find.text('عضو ينتج الطاقة.'), findsNothing);
    expect(find.text('إنتاج الطاقة'), findsNothing);
    expect(find.text(l10n.studyRatingGood), findsNothing);
    expect(find.text(l10n.studySources), findsNothing);
    expect(find.text(l10n.studyShowHint), findsOneWidget);

    await tester.tap(find.text(l10n.studyShowHint));
    await tester.pumpAndSettle();
    expect(find.text(l10n.studyHintTitle), findsOneWidget);
    expect(find.text('عضو ينتج الطاقة.'), findsOneWidget);
    expect(find.text('إنتاج الطاقة'), findsNothing);
    expect(find.text(l10n.studyRatingGood), findsNothing);

    await scrollStudyTo(tester, find.text(l10n.studyShowAnswer));
    await tester.tap(find.text(l10n.studyShowAnswer));
    await tester.pumpAndSettle();

    expect(find.text('إنتاج الطاقة'), findsOneWidget);
    expect(find.text('تُنتج الميتوكوندريا جزيئات ATP.'), findsOneWidget);
    expect(find.text(l10n.studySources), findsOneWidget);
    expect(find.text(l10n.sourceOriginAdmin), findsOneWidget);

    await scrollStudyTo(tester, find.text(l10n.studySourceOpen));
    expect(
      find.text('تقوم الميتوكوندريا بإنتاج الطاقة في صورة ATP.'),
      findsOneWidget,
      reason: 'the citation is shown in the sources card',
    );
    await tester.tap(find.text(l10n.studySourceOpen));
    await tester.pumpAndSettle();

    expect(find.byType(LessonReaderScreen), findsOneWidget);
    final ScrollableState reader = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(LessonReaderScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(reader.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('one rating advances the session by exactly one card', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    await repository.createCard(
      subjectId: subject.id,
      front: 'بطاقة شخصية',
      back: 'جواب شخصي',
    );
    await pumpStudy(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);
    const Formatters fmt = Formatters();

    final StudySession before = (await repository.activeSession(
      subjectId: subject.id,
    ))!;
    expect(before.cursor, 0);
    expect(before.total, 2);

    await scrollStudyTo(tester, find.text(l10n.studyShowAnswer));
    await tester.tap(find.text(l10n.studyShowAnswer));
    await tester.pumpAndSettle();
    await scrollStudyTo(tester, find.text(l10n.studyRatingGood));
    await tester.tap(find.text(l10n.studyRatingGood));
    await tester.pumpAndSettle();

    final StudySession after = (await repository.activeSession(
      subjectId: subject.id,
    ))!;
    expect(after.id, before.id);
    expect(after.cursor, 1);
    expect(after.reviewedCount, 1);
    expect(
      find.text(l10n.studyProgress(fmt.integer(2), fmt.integer(2))),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a managed card is read-only and previews instead of editing', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    expect(find.text(l10n.cardManagedBadge), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
    expect(find.byType(CardEditorSheet), findsNothing);

    await tester.tap(find.text('ما وظيفة الميتوكوندريا؟'));
    await tester.pumpAndSettle();

    expect(find.byType(CardPreviewSheet), findsOneWidget);
    expect(find.text(l10n.cardPreviewTitle), findsOneWidget);
    expect(find.text(l10n.cardManagedNotice), findsOneWidget);
    expect(find.text(l10n.cardFaceFront), findsOneWidget);
    expect(find.text(l10n.cardFaceHint), findsOneWidget);
    expect(find.text(l10n.cardFaceBack), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardPreviewSheet),
        matching: find.text('إنتاج الطاقة'),
      ),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the editor saves a quotation on the front and a formula on the '
      'back in order', (tester) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final Finder frontText = find.widgetWithText(
      TextField,
      l10n.blockTextFieldLabel,
    );
    await tester.enterText(frontText.first, 'ما هي الخلية؟');
    await tester.enterText(frontText.last, 'وحدة بناء الكائن الحي');

    await tester.ensureVisible(find.byTooltip(l10n.cardAddBlock).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.cardAddBlock).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.blockTypeQuote));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, l10n.blockQuoteTextLabel),
      'الخلية وحدة بناء.',
    );

    await tester.ensureVisible(find.byTooltip(l10n.cardAddBlock).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.cardAddBlock).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.blockTypeMath));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, l10n.blockFormulaTexLabel),
      r'\frac{1}{2}',
    );

    final Finder save = find.widgetWithText(PrimaryButton, l10n.save);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CardEditorSheet), findsNothing);
    final CardWithState saved = (await repository.cardsWithState(
      subject.id,
    )).single;
    expect(
      saved.card.frontBlocks.map((StudyBlock block) => block.type).toList(),
      <String>['text', 'quote'],
      reason: 'the question stays before the quotation',
    );
    expect(
      saved.card.backBlocks.map((StudyBlock block) => block.type).toList(),
      <String>['text', 'math'],
    );
    expect(saved.card.frontBlocks.last.data['text'], 'الخلية وحدة بناء.');
    expect(saved.card.backBlocks.last.data['tex'], r'\frac{1}{2}');
    expect(saved.card.contentVersion, 1);
    expect(saved.card.contentRevision, 1);
  });

  testWidgets('the editor refuses an empty formula and saves nothing', (
    tester,
  ) async {
    final Subject subject = await importBook(_twoLessons);
    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final Finder frontText = find.widgetWithText(
      TextField,
      l10n.blockTextFieldLabel,
    );
    await tester.enterText(frontText.first, 'سؤال');
    await tester.enterText(frontText.last, 'جواب');

    await tester.ensureVisible(find.byTooltip(l10n.cardAddBlock).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.cardAddBlock).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.blockTypeMath));
    await tester.pumpAndSettle();

    final Finder save = find.widgetWithText(PrimaryButton, l10n.save);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text(l10n.blockFormulaRequired), findsOneWidget);
    expect(find.byType(CardEditorSheet), findsOneWidget);
    expect(await repository.cardsWithState(subject.id), isEmpty);
  });

  testWidgets('editing a card keeps its study schedule', (tester) async {
    final Subject subject = await importBook(_twoLessons);
    final Flashcard card = await repository.createCard(
      subjectId: subject.id,
      front: 'سؤال قديم',
      back: 'جواب قديم',
    );
    final StudySession session = await repository.startSession(
      subjectId: subject.id,
    );
    await repository.rateCard(
      sessionId: session.id,
      eventId: 'seed-rating',
      cardId: card.id,
      grade: SrsGrade.good,
      expectedRevision: 0,
    );
    final CardWithState before = (await repository.cardsWithState(
      subject.id,
    )).single;

    await pumpCards(tester, subject);
    final AppLocalizations l10n = l10nOf(tester);
    await tester.tap(find.text('سؤال قديم'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.cardEditKeepsSchedule), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, l10n.blockTextFieldLabel).last,
      'جواب محدّث',
    );
    final Finder save = find.widgetWithText(PrimaryButton, l10n.save);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final CardWithState after = (await repository.cardsWithState(
      subject.id,
    )).single;
    expect(after.card.back, 'جواب محدّث');
    expect(after.card.contentRevision, 2);
    expect(after.state.reps, before.state.reps);
    expect(after.state.dueAt, before.state.dueAt);
    expect(after.state.phase, before.state.phase);
    expect(after.state.intervalDays, before.state.intervalDays);
    expect(after.state.revision, before.state.revision);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rich lesson and study screens fit a small English screen', (
    tester,
  ) async {
    final (Subject subject, Lesson lesson) = await seedRichLibrary();
    await pump(
      tester,
      buildRouter(
        '/subjects/${subject.id}/lessons/${lesson.id}?part=part-apply',
        (_) => const SizedBox.shrink(),
      ),
      language: 'en',
      width: 320,
      height: 640,
      scale: 1.3,
      dark: true,
    );
    expect(find.byType(LessonReaderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pump(
      tester,
      buildRouter(
        '/subjects/${subject.id}/study',
        (_) => const SizedBox.shrink(),
      ),
      language: 'en',
      width: 320,
      height: 640,
      scale: 1.3,
      dark: true,
    );
    final AppLocalizations l10n = l10nOf(tester);
    await scrollStudyTo(tester, find.text(l10n.studyShowAnswer));
    await tester.tap(find.text(l10n.studyShowAnswer));
    await tester.pumpAndSettle();

    expect(find.text('إنتاج الطاقة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the parts sheet excludes exercises and needs a tested part', (
    tester,
  ) async {
    final (Subject subject, Lesson lesson) = await seedRichLibrary();
    final List<BookTree> trees = await repository.treesFor(subject.id);
    final StudySourceLimits limits = StudySourceLimits.forFeature(
      AiFeature.flashcards,
      null,
    );
    StudyScope? applied;
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => TextButton(
                onPressed: () async {
                  applied = await showStudyScopeSheet(
                    context,
                    trees: trees,
                    lessonIds: <String>{lesson.id},
                    current: const StudyScope(defaultExcludeAssessments: true),
                    limits: limits,
                  );
                },
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    final AppLocalizations l10n = AppLocalizations.of(
      tester.element(find.text('OPEN')),
    );

    expect(find.text('تدريب'), findsOneWidget);
    expect(find.textContaining(l10n.studyScopeExcluded), findsOneWidget);
    expect(find.text(l10n.studyScopeSummary(2, 0)), findsOneWidget);

    await tester.tap(
      find.widgetWithText(TextButton, l10n.studyScopeTarget).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.studyScopeSummary(1, 1)), findsOneWidget);

    final Finder partsTile = find.widgetWithText(
      CheckboxListTile,
      'مكونات الخلية',
    );
    final Finder partsBox = find.descendant(
      of: partsTile,
      matching: find.byType(Checkbox),
    );
    await tester.tap(partsBox);
    await tester.pumpAndSettle();
    expect(find.text(l10n.studyScopeEmpty), findsOneWidget);
    await tester.tap(find.text(l10n.studyScopeApply));
    await tester.pumpAndSettle();
    expect(applied, isNull, reason: 'context-only selections cannot be sent');

    await tester.tap(partsBox);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.studyScopeApply));
    await tester.pumpAndSettle();
    expect(applied, isNotNull);

    final StudySourcePack pack = buildStudySourcePack(
      trees: trees,
      lessonIds: <String>{lesson.id},
      limits: limits,
      scope: applied!,
    );
    final StudySource source = pack.sources.single;
    expect(source.origin, 'admin_library');
    expect(pack.targetChunks, 1);
    expect(pack.supportChunks, 1);
    expect(
      source.chunks.every((StudyChunk chunk) => chunk.partId != 'part-apply'),
      isTrue,
      reason: 'the exercise part stays excluded by default',
    );
    expect(
      source.chunks
          .singleWhere((StudyChunk chunk) => chunk.context == 'support')
          .partId,
      'part-intro',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tutor loads its setup instead of spinning forever', (
    tester,
  ) async {
    final (Subject subject, _) = await seedRichLibrary();
    final _MockAi ai = _MockAi();
    when(
      () => ai.capabilities(),
    ).thenAnswer((_) async => AiCapabilities.offline);
    when(() => services.studyAiRepository).thenReturn(ai);

    await pump(
      tester,
      buildRouter(Routes.subjects, (_) => TutorScreen(subjectId: subject.id)),
    );

    final AppLocalizations l10n = l10nOf(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(l10n.tutorIntro), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
