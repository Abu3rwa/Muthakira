import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/core/errors/error_codes.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/l10n/formatters.dart';
import 'package:student_app/core/l10n/generated/app_localizations.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/theme/app_theme.dart';
import 'package:student_app/features/activities/data/activity_vault.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';
import 'package:student_app/features/activities/domain/activity_repository.dart';
import 'package:student_app/features/activities/presentation/activities_screen.dart';

class _Services extends Mock implements AppServices {}

class _Activities extends Mock implements ActivitiesRepository {}

class _Vault extends Mock implements ActivityVault {}

Activity _activity(String id, String title) =>
    Activity.fromJson(<String, Object?>{
      'id': id,
      'title': title,
      'language': 'ar',
      'kind': 'matching',
      'minutes': 15,
      'html_bytes': 2048,
      'html_version': 1,
      'tracking': 'connected',
      'status': 'published',
    });

void main() {
  late _Services services;
  late _Activities activities;
  late _Vault vault;
  late PrefsStore prefs;
  const List<ActivitySubject> subjects = <ActivitySubject>[
    ActivitySubject(id: 's1', name: 'التاريخ', count: 1),
    ActivitySubject(id: 's2', name: 'الجغرافيا', count: 1),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await PrefsStore.open();
    services = _Services();
    activities = _Activities();
    vault = _Vault();
    when(() => services.activitiesRepository).thenReturn(activities);
    when(() => services.prefs).thenReturn(prefs);
    when(() => services.activitiesVault).thenReturn(vault);
    when(
      () => vault.pendingSync(),
    ).thenAnswer((_) async => <ActivitySyncDraft>[]);
    when(() => activities.subjects()).thenAnswer((_) async => subjects);
    when(
      () => activities.listActivities(
        subjectId: any(named: 'subjectId'),
        general: any(named: 'general'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer((invocation) async {
      final String id =
          invocation.namedArguments[#subjectId] as String? ?? 'general';
      return ActivityPage(
        items: <Activity>[_activity(id, 'نشاط $id')],
        total: 1,
      );
    });
  });

  Future<void> open(
    WidgetTester tester, {
    String? subjectId,
    double width = 320,
    double scale = 1.6,
    bool settle = true,
    bool dark = false,
    String locale = 'ar',
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: <Provider<Object>>[
          Provider<AppServices>.value(value: services),
          Provider<Formatters>.value(value: const Formatters()),
        ],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: ActivitiesScreen(subjectId: subjectId),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> choose(
    WidgetTester tester,
    String label, {
    bool settle = true,
  }) async {
    await tester.tap(
      find.byKey(const ValueKey<String>('activity-subject-picker')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> more(WidgetTester tester) async {
    final Finder button = find.text('تحميل المزيد من الأنشطة');
    await tester.scrollUntilVisible(
      button,
      500,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'first visit requests only the first subject, never HTML or all activities',
    (tester) async {
      await open(tester);
      verify(() => activities.subjects()).called(1);
      verify(() => activities.listActivities(subjectId: 's1')).called(1);
      verifyNever(() => activities.listActivities());
      verifyNever(() => activities.activityHtml(any()));
      expect(find.text('نشاط s1'), findsOneWidget);
      expect(prefs.activitySubject, 's1');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('switching saves the subject and restores it on the next visit', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, 'الجغرافيا');
    expect(find.text('نشاط s2'), findsOneWidget);
    expect(find.text('نشاط s1'), findsNothing);
    expect((await PrefsStore.open()).activitySubject, 's2');
    await tester.pumpWidget(const SizedBox.shrink());
    clearInteractions(activities);
    await open(tester);
    verify(() => activities.listActivities(subjectId: 's2')).called(1);
    verifyNever(() => activities.listActivities(subjectId: 's1'));
  });

  testWidgets(
    'a removed saved subject falls back to the first available subject',
    (tester) async {
      await prefs.setActivitySubject('removed');
      await open(tester);
      expect(find.text('نشاط s1'), findsOneWidget);
      expect(prefs.activitySubject, 's1');
    },
  );

  testWidgets(
    'general is explicitly filtered and its saved choice survives an empty bucket',
    (tester) async {
      await prefs.setActivitySubject('general');
      when(() => activities.listActivities(general: true)).thenAnswer(
        (_) async => const ActivityPage(items: <Activity>[], total: 0),
      );
      await open(tester);
      verify(() => activities.listActivities(general: true)).called(1);
      expect(find.text('عام'), findsOneWidget);
      expect(find.text('لا توجد أنشطة بعد'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('activity-subject-picker')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'subject-specific entry stays scoped without catalogue or preference writes',
    (tester) async {
      await prefs.setActivitySubject('s2');
      await open(tester, subjectId: 's1');
      verifyNever(() => activities.subjects());
      verify(() => activities.listActivities(subjectId: 's1')).called(1);
      expect(prefs.activitySubject, 's2');
      expect(
        find.byKey(const ValueKey<String>('activity-subject-picker')),
        findsNothing,
      );
    },
  );

  testWidgets('a slow old response cannot replace a newer subject', (
    tester,
  ) async {
    final Completer<ActivityPage> slow = Completer<ActivityPage>();
    when(
      () => activities.listActivities(subjectId: 's2'),
    ).thenAnswer((_) => slow.future);
    await open(tester);
    await choose(tester, 'الجغرافيا', settle: false);
    expect(find.text('نشاط s1'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey<String>('activity-subject-picker')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('عام').last);
    await tester.pumpAndSettle();
    slow.complete(
      ActivityPage(items: <Activity>[_activity('late', 'متأخر')], total: 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('نشاط general'), findsOneWidget);
    expect(find.text('متأخر'), findsNothing);
    expect(prefs.activitySubject, 'general');
  });

  testWidgets(
    'stale request failure does not turn the current subject into an error',
    (tester) async {
      final Completer<ActivityPage> slow = Completer<ActivityPage>();
      when(
        () => activities.listActivities(subjectId: 's2'),
      ).thenAnswer((_) => slow.future);
      await open(tester);
      await choose(tester, 'الجغرافيا', settle: false);
      await tester.tap(
        find.byKey(const ValueKey<String>('activity-subject-picker')),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('عام').last);
      await tester.pumpAndSettle();
      slow.completeError(const AppFailure.network());
      await tester.pumpAndSettle();
      expect(find.text('نشاط general'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing);
    },
  );

  testWidgets('next pages append, retain subject and stop at the end', (
    tester,
  ) async {
    when(() => activities.listActivities(subjectId: 's1')).thenAnswer(
      (_) async =>
          ActivityPage(items: <Activity>[_activity('a', 'الأول')], total: 2),
    );
    when(() => activities.listActivities(subjectId: 's1', skip: 1)).thenAnswer(
      (_) async => ActivityPage(
        items: <Activity>[_activity('b', 'الثاني')],
        total: 2,
        skip: 1,
      ),
    );
    await open(tester);
    await more(tester);
    expect(find.text('الأول'), findsOneWidget);
    expect(find.text('الثاني'), findsOneWidget);
    expect(find.text('تحميل المزيد من الأنشطة'), findsNothing);
    verify(() => activities.listActivities(subjectId: 's1', skip: 1)).called(1);
  });

  testWidgets('load-more failure retains cards and retries the same offset', (
    tester,
  ) async {
    when(() => activities.listActivities(subjectId: 's1')).thenAnswer(
      (_) async =>
          ActivityPage(items: <Activity>[_activity('a', 'الأول')], total: 2),
    );
    when(
      () => activities.listActivities(subjectId: 's1', skip: 1),
    ).thenAnswer((_) async => throw const AppFailure.network());
    await open(tester);
    await more(tester);
    expect(find.text('الأول'), findsOneWidget);
    when(() => activities.listActivities(subjectId: 's1', skip: 1)).thenAnswer(
      (_) async => ActivityPage(
        items: <Activity>[_activity('b', 'الثاني')],
        total: 2,
        skip: 1,
      ),
    );
    await tester.ensureVisible(find.byTooltip('إعادة المحاولة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('الثاني'), findsOneWidget);
    verify(() => activities.listActivities(subjectId: 's1', skip: 1)).called(2);
  });

  testWidgets('failed refresh keeps loaded cards and shows a retry', (
    tester,
  ) async {
    await open(tester);
    when(
      () => activities.listActivities(subjectId: 's1'),
    ).thenAnswer((_) async => throw const AppFailure.network());
    await tester.tap(find.byTooltip('تحديث الأنشطة'));
    await tester.pumpAndSettle();
    expect(find.text('نشاط s1'), findsOneWidget);
    expect(find.byTooltip('إعادة المحاولة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalogue failure is not an empty library and can be retried', (
    tester,
  ) async {
    when(
      () => activities.subjects(),
    ).thenAnswer((_) async => throw const AppFailure.network());
    await open(tester);
    expect(find.text('لا توجد أنشطة بعد'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    when(() => activities.subjects()).thenAnswer((_) async => subjects);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('نشاط s1'), findsOneWidget);
  });

  testWidgets(
    'a rejected list request shows retry copy, not field validation copy',
    (tester) async {
      when(() => activities.listActivities(subjectId: 's1')).thenAnswer(
        (_) async =>
            throw AppFailure.api(code: ErrorCodes.validationError, status: 422),
      );
      await open(tester);
      expect(find.text('حدث خطأ غير متوقع. حاول مرة أخرى.'), findsOneWidget);
      expect(find.text('راجع الحقول المشار إليها بالأحمر.'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('activity-subject-picker')),
        findsOneWidget,
      );
    },
  );

  testWidgets('empty school still offers general and a refresh', (
    tester,
  ) async {
    when(
      () => activities.subjects(),
    ).thenAnswer((_) async => <ActivitySubject>[]);
    when(() => activities.listActivities(general: true)).thenAnswer(
      (_) async => const ActivityPage(items: <Activity>[], total: 0),
    );
    await open(tester);
    expect(find.text('عام'), findsOneWidget);
    expect(find.text('ستظهر هنا الأنشطة التي تنشرها مدرستك.'), findsOneWidget);
    expect(find.byTooltip('تحديث الأنشطة'), findsOneWidget);
  });

  testWidgets('late catalogue after leaving is ignored', (tester) async {
    final Completer<List<ActivitySubject>> pending =
        Completer<List<ActivitySubject>>();
    when(() => activities.subjects()).thenAnswer((_) => pending.future);
    await open(tester, settle: false);
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete(subjects);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'long names and large text fit the dark Arabic picker and cards',
    (tester) async {
      const String name = 'مادة التاريخ والحضارة السودانية عبر العصور';
      when(() => activities.subjects()).thenAnswer(
        (_) async => const <ActivitySubject>[
          ActivitySubject(
            id: 's1',
            name: name,
            classLevel: 'الصف الثالث الثانوي',
            academicYear: '2026',
          ),
          ActivitySubject(
            id: 's2',
            name: name,
            classLevel: 'الصف الثالث الثانوي',
            academicYear: '2027',
          ),
        ],
      );
      await open(tester, dark: true, scale: 2);
      await tester.tap(
        find.byKey(const ValueKey<String>('activity-subject-picker')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('2027'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('English uses the same filtered flow without overflow', (
    tester,
  ) async {
    await open(tester, locale: 'en');
    await choose(tester, 'General');
    expect(find.text('نشاط general'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'duplicate rows between pages do not duplicate cards or repeat offsets',
    (tester) async {
      when(() => activities.listActivities(subjectId: 's1')).thenAnswer(
        (_) async =>
            ActivityPage(items: <Activity>[_activity('a', 'الأول')], total: 4),
      );
      when(
        () => activities.listActivities(subjectId: 's1', skip: 1),
      ).thenAnswer(
        (_) async => ActivityPage(
          items: <Activity>[_activity('a', 'الأول'), _activity('b', 'الثاني')],
          total: 4,
          skip: 1,
        ),
      );
      when(
        () => activities.listActivities(subjectId: 's1', skip: 3),
      ).thenAnswer(
        (_) async => ActivityPage(
          items: <Activity>[_activity('c', 'الثالث')],
          total: 4,
          skip: 3,
        ),
      );
      await open(tester, scale: 1);
      await more(tester);
      expect(find.text('الأول'), findsOneWidget);
      await more(tester);
      verify(
        () => activities.listActivities(subjectId: 's1', skip: 3),
      ).called(1);
      expect(find.text('الثالث'), findsOneWidget);
    },
  );

  testWidgets('an in-flight next page cannot append after switching subjects', (
    tester,
  ) async {
    final Completer<ActivityPage> pending = Completer<ActivityPage>();
    when(() => activities.listActivities(subjectId: 's1')).thenAnswer(
      (_) async =>
          ActivityPage(items: <Activity>[_activity('a', 'الأول')], total: 2),
    );
    when(
      () => activities.listActivities(subjectId: 's1', skip: 1),
    ).thenAnswer((_) => pending.future);
    await open(tester);
    await tester.tap(find.text('تحميل المزيد من الأنشطة'));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('activity-subject-picker')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('الجغرافيا').last);
    await tester.pumpAndSettle();
    pending.complete(
      ActivityPage(
        items: <Activity>[_activity('late', 'صفحة قديمة')],
        total: 2,
        skip: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('نشاط s2'), findsOneWidget);
    expect(find.text('صفحة قديمة'), findsNothing);
    verify(() => activities.listActivities(subjectId: 's1', skip: 1)).called(1);
  });

  testWidgets(
    'refresh discovers subjects and recovers when selected subject is removed',
    (tester) async {
      await open(tester);
      when(() => activities.subjects()).thenAnswer(
        (_) async => const <ActivitySubject>[
          ActivitySubject(id: 's2', name: 'الجغرافيا'),
        ],
      );
      await tester.tap(find.byTooltip('تحديث الأنشطة'));
      await tester.pumpAndSettle();
      expect(find.text('نشاط s2'), findsOneWidget);
      expect(find.text('نشاط s1'), findsNothing);
      expect(prefs.activitySubject, 's2');
    },
  );

  testWidgets('choosing the current subject does not refetch', (tester) async {
    await open(tester);
    await choose(tester, 'التاريخ');
    verify(() => activities.listActivities(subjectId: 's1')).called(1);
  });

  test('sign-out clears the saved activity subject', () async {
    await prefs.setActivitySubject('s2');
    await prefs.clearUserData();
    expect(prefs.activitySubject, isNull);
  });

  Activity paid(
    String id, {
    String state = 'locked',
    String? expiresAt,
  }) => Activity.fromJson(<String, Object?>{
    'id': id,
    'title': 'نشاط $id',
    'language': 'ar',
    'kind': 'matching',
    'minutes': 15,
    'html_bytes': 2048,
    'html_version': 1,
    'tracking': 'connected',
    'status': 'published',
    'subject_id': 's1',
    'subject_name': 'التاريخ',
    'access': <String, Object?>{
      'state': state,
      'mode': 'paid',
      'price_credits': 12,
      'duration_days': 30,
      'pricing_version': 1,
      'expires_at': expiresAt,
      'can_purchase': state == 'locked' || state == 'expired',
    },
  });

  void stubItems(List<Activity> items) {
    when(
      () => activities.listActivities(
        subjectId: any(named: 'subjectId'),
        general: any(named: 'general'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer(
      (_) async => ActivityPage(items: items, total: items.length),
    );
  }

  testWidgets('cards say free and locked with its terms', (tester) async {
    stubItems(<Activity>[_activity('a1', 'نشاط مجاني'), paid('a2')]);
    await open(tester);

    expect(find.text('مجاني'), findsOneWidget);
    expect(find.text('مقفل'), findsOneWidget);
    expect(find.text('فتح مقابل ١٢ رصيد · ٣٠ يوم'), findsOneWidget);
  });

  testWidgets('an unlocked card shows its remaining term', (tester) async {
    stubItems(<Activity>[
      paid('a3', state: 'unlocked', expiresAt: '2027-01-04T00:00:00.000Z'),
    ]);
    when(() => activities.knownDeviceId()).thenReturn('this-phone');
    when(() => activities.deviceBinding()).thenAnswer(
      (_) async => const ActivityDeviceBinding(activeDeviceId: 'this-phone'),
    );
    await open(tester);

    expect(find.text('مفتوح'), findsOneWidget);
    expect(find.textContaining('مفتوح حتى'), findsOneWidget);
  });

  testWidgets('a paid activity opened on another phone says so', (
    tester,
  ) async {
    stubItems(<Activity>[paid('a3', state: 'unlocked', expiresAt: '2027-01-04T00:00:00.000Z')]);
    when(() => activities.knownDeviceId()).thenReturn('this-phone');
    when(() => activities.deviceBinding()).thenAnswer(
      (_) async => const ActivityDeviceBinding(activeDeviceId: 'other-phone'),
    );
    await open(tester);

    expect(find.text('هاتف آخر'), findsOneWidget);
    expect(find.text('نشط على هاتف آخر'), findsOneWidget);
    expect(find.text('مفتوح'), findsNothing);
  });

  testWidgets('the unlocked filter lists owned activities only', (
    tester,
  ) async {
    when(
      () => activities.ownedActivities(skip: any(named: 'skip')),
    ).thenAnswer(
      (_) async => ActivityPage(
        items: <Activity>[paid('a3', state: 'unlocked', expiresAt: '2027-01-04T00:00:00.000Z')],
        total: 1,
      ),
    );
    await open(tester);

    await tester.tap(find.byKey(const ValueKey<String>('activity-owned-filter')));
    await tester.pumpAndSettle();

    verify(() => activities.ownedActivities(skip: 0)).called(1);
    expect(find.text('نشاط a3'), findsOneWidget);
    expect(find.text('نشاط s1'), findsNothing);
  });

  testWidgets('the unlocked filter explains an empty owned list', (
    tester,
  ) async {
    when(
      () => activities.ownedActivities(skip: any(named: 'skip')),
    ).thenAnswer((_) async => const ActivityPage(items: <Activity>[], total: 0));
    await open(tester);

    await tester.tap(find.byKey(const ValueKey<String>('activity-owned-filter')));
    await tester.pumpAndSettle();

    expect(find.text('الأنشطة المدفوعة التي تفتحها ستظهر هنا.'), findsOneWidget);
  });
}
