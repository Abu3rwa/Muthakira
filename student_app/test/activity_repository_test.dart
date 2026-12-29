import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/network/api_client.dart';
import 'package:student_app/core/storage/app_database.dart';
import 'package:student_app/core/storage/cache_store.dart';
import 'package:student_app/core/storage/secret_box.dart';
import 'package:student_app/core/storage/secure_token_store.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/features/activities/data/activity_device_gateway.dart';
import 'package:student_app/features/activities/data/api_activities_repository.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';

class _Call {
  _Call(this.method, this.path, {this.query, this.body});

  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final Object? body;
}

typedef _Handler =
    Object? Function(
      String method,
      String path,
      Map<String, dynamic>? query,
      Object? body,
    );

/// Records every request and answers from a per-test [handler]. The real Dio
/// stack is never exercised.
class _RecordingApi extends ApiClient {
  _RecordingApi(this.handler)
    : super(tokens: TokenStore(), onSessionExpired: (String _) {});

  final _Handler handler;
  final List<_Call> calls = <_Call>[];

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) async {
    calls.add(_Call('GET', path, query: query));
    final Object? reply = handler('GET', path, query, null);
    return (reply as Map).cast<String, dynamic>();
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    Duration? receiveTimeout,
  }) async {
    calls.add(_Call('POST', path, body: body));
    final Object? reply = handler('POST', path, null, body);
    return (reply as Map).cast<String, dynamic>();
  }

  @override
  Future<Map<String, dynamic>> patchJson(String path, {Object? body}) async {
    calls.add(_Call('PATCH', path, body: body));
    final Object? reply = handler('PATCH', path, null, body);
    return (reply as Map).cast<String, dynamic>();
  }

  @override
  Future<Map<String, dynamic>> requestJson(
    String method,
    String path, {
    String? rawBody,
    Map<String, String>? headers,
    Duration? receiveTimeout,
  }) async {
    calls.add(_Call(method, path, body: headers));
    final Object? reply = handler(method, path, null, headers);
    return (reply as Map).cast<String, dynamic>();
  }

  @override
  Future<String> getText(
    String path, {
    Duration? receiveTimeout,
    Map<String, String>? headers,
  }) async {
    calls.add(_Call('GETTEXT', path, body: headers));
    return handler('GETTEXT', path, null, headers) as String;
  }
}

Map<String, Object?> _attemptJson([
  Map<String, Object?> overrides = const {},
]) => <String, Object?>{
  'id': 'at1',
  'simulation_id': 'a1',
  'html_version': 1,
  'connected': true,
  'status': 'open',
  'state': <String, Object?>{},
  'tasks': <Object?>[],
  'summary': <String, Object?>{
    'total_tasks': 0,
    'first_try_correct': 0,
    'needs_review': 0,
    'hints': 0,
    'reveals': 0,
  },
  ...overrides,
};

void main() {
  late AppDatabase db;
  late CacheStore cache;
  late UserScope scope;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cache = CacheStore(db, SecretBox());
    scope = UserScope()..set('u1');
  });

  tearDown(() async {
    await db.close();
  });

  test('lists general activities with the general flag', () async {
    final _RecordingApi api = _RecordingApi(
      (String method, String path, Map<String, dynamic>? query, Object? body) =>
          <String, Object?>{
            'items': <Object?>[
              <String, Object?>{'id': 'a1', 'title': 'Map'},
            ],
          },
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    final ActivityPage page = await repo.listActivities(general: true);

    expect(page.items.single.title, 'Map');
    expect(page.items.single.isGeneral, isTrue);
    expect(api.calls.single.method, 'GET');
    expect(api.calls.single.path, '/simulations');
    expect(api.calls.single.query, <String, dynamic>{
      'general': 'true',
      'limit': 20,
      'skip': 0,
    });
  });

  test('lists a subject activities with subject_id', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => <String, Object?>{'items': <Object?>[]},
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    await repo.listActivities(subjectId: 's1');

    expect(api.calls.single.query, <String, dynamic>{
      'subject_id': 's1',
      'limit': 20,
      'skip': 0,
    });
  });

  test(
    'sends no placement query when neither general nor subject is set',
    () async {
      final _RecordingApi api = _RecordingApi(
        (_, __, ___, ____) => <String, Object?>{'items': <Object?>[]},
      );
      final ApiActivitiesRepository repo = ApiActivitiesRepository(
        api,
        cache: cache,
        scope: scope,
      );

      await repo.listActivities();

      expect(api.calls.single.query, <String, dynamic>{'limit': 20, 'skip': 0});
    },
  );

  test('loads only subject metadata for the picker', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => <String, Object?>{
        'items': <Object?>[
          <String, Object?>{
            'id': 's1',
            'name': 'History',
            'count': 24,
            'class_level': 'Grade 3',
            'academic_year': '2026',
          },
          <String, Object?>{'id': null, 'name': null, 'count': 2},
        ],
      },
    );
    final List<ActivitySubject> subjects = await ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    ).subjects();
    expect(subjects.first.key, 's1');
    expect(subjects.first.count, 24);
    expect(subjects.first.academicYear, '2026');
    expect(subjects.last.key, 'general');
    expect(api.calls.single.path, '/simulations/subjects');
  });

  test(
    'requests bounded pages and parses pagination without fetching HTML',
    () async {
      final _RecordingApi api = _RecordingApi(
        (_, __, ___, ____) => <String, Object?>{
          'items': <Object?>[
            <String, Object?>{'id': 'a21', 'title': 'Map'},
          ],
          'skip': 20,
          'limit': 20,
          'total': 45,
        },
      );
      final ActivityPage page = await ApiActivitiesRepository(
        api,
        cache: cache,
        scope: scope,
      ).listActivities(subjectId: 's1', skip: 20);
      expect(page.nextSkip, 21);
      expect(page.total, 45);
      expect(page.hasMore, isTrue);
      expect(api.calls.single.query, <String, dynamic>{
        'subject_id': 's1',
        'limit': 20,
        'skip': 20,
      });
    },
  );

  test('empty and final pages do not offer another request', () {
    expect(
      const ActivityPage(items: <Activity>[], total: 10, skip: 20).hasMore,
      isFalse,
    );
    final ActivityPage page = ActivityPage.fromJson(<String, Object?>{
      'items': <Object?>[
        <String, Object?>{'id': 'a21'},
      ],
      'skip': 20,
      'total': 21,
    });
    expect(page.hasMore, isFalse);
  });

  test('loads one activity detail', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => <String, Object?>{
        'id': 'a1',
        'title': 'Map',
        'instructions': 'Go',
      },
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    final Activity activity = await repo.activity('a1');

    expect(activity.instructions, 'Go');
    expect(api.calls.single.path, '/simulations/a1');
  });

  test('fetches the HTML as plain text from the content route', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => '<html><body>hi</body></html>',
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    final String html = await repo.activityHtml('a1');

    expect(html, '<html><body>hi</body></html>');
    expect(api.calls.single.method, 'GETTEXT');
    expect(api.calls.single.path, '/simulations/a1/content');
  });

  test('starts an attempt by POSTing to the activity attempts route', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(),
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    final ActivityAttempt attempt = await repo.startAttempt('a1');

    expect(attempt.id, 'at1');
    expect(attempt.activityId, 'a1');
    expect(api.calls.single.method, 'POST');
    expect(api.calls.single.path, '/simulations/a1/attempts');
    expect(api.calls.single.body, isNull);
  });

  test('saves state and tasks with a PATCH', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(),
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    await repo.saveAttempt(
      'at1',
      state: <String, Object?>{'step': 2},
      tasks: const <ActivityTask>[ActivityTask(id: 't1', status: 'correct')],
    );

    final _Call call = api.calls.single;
    expect(call.method, 'PATCH');
    expect(call.path, '/simulations/attempts/at1');
    final Map<String, Object?> body = call.body! as Map<String, Object?>;
    expect(body['state'], <String, Object?>{'step': 2});
    expect(body['tasks'], <Object?>[
      <String, Object?>{
        'id': 't1',
        'status': 'correct',
        'attempts': 1,
        'hints': 0,
        'reveals': 0,
      },
    ]);
  });

  test('saves an empty body when nothing changed', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(),
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    await repo.saveAttempt('at1');

    expect(api.calls.single.body, isEmpty);
  });

  test('completes an attempt and returns the server summary', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(<String, Object?>{
        'status': 'closed',
        'summary': <String, Object?>{
          'total_tasks': 3,
          'first_try_correct': 2,
          'needs_review': 1,
          'hints': 1,
          'reveals': 0,
        },
      }),
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );

    final ActivityAttempt attempt = await repo.completeAttempt(
      'at1',
      tasks: const <ActivityTask>[ActivityTask(id: 't1', status: 'correct')],
    );

    expect(attempt.isOpen, isFalse);
    expect(attempt.summary.totalTasks, 3);
    expect(attempt.summary.firstTryCorrect, 2);
    final _Call call = api.calls.single;
    expect(call.method, 'POST');
    expect(call.path, '/simulations/attempts/at1/complete');
    expect((call.body! as Map<String, Object?>)['tasks'], isA<List<Object?>>());
  });

  test('paid html travels only with the approved phone signature', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => '<html>paid</html>',
    );
    final _SignedGateway gateway = _SignedGateway();
    when(
      () =>
          gateway.signedHeaders(method: 'GET', path: '/simulations/a1/content'),
    ).thenAnswer((_) async => gateway.headers);
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
      access: gateway,
    );

    await repo.activityHtml('a1', paid: true);

    expect(api.calls.single.path, '/simulations/a1/content');
    expect(
      (api.calls.single.body! as Map<String, String>)['x-activity-device'],
      'd1',
    );
    verify(
      () =>
          gateway.signedHeaders(method: 'GET', path: '/simulations/a1/content'),
    ).called(1);
  });

  test('free html never signs or asks for phone identity', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => '<html>free</html>',
    );
    final _SignedGateway gateway = _SignedGateway();
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
      access: gateway,
    );

    await repo.activityHtml('a1');

    expect(api.calls.single.body, isNull);
    verifyNever(
      () => gateway.signedHeaders(
        method: any(named: 'method'),
        path: any(named: 'path'),
        rawBody: any(named: 'rawBody'),
      ),
    );
  });

  test('paid saves and completions are signed by the approved phone', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(<String, Object?>{'status': 'closed'}),
    );
    final _SignedGateway gateway = _SignedGateway();
    when(
      () => gateway.signedHeaders(
        method: any(named: 'method'),
        path: any(named: 'path'),
        rawBody: any(named: 'rawBody'),
      ),
    ).thenAnswer((_) async => gateway.headers);
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
      access: gateway,
    );

    await repo.saveAttempt(
      'at1',
      state: <String, Object?>{'step': 1},
      tasks: const <ActivityTask>[ActivityTask(id: 't1', status: 'correct')],
      paid: true,
    );
    await repo.completeAttempt(
      'at1',
      tasks: const <ActivityTask>[ActivityTask(id: 't1', status: 'correct')],
      paid: true,
    );

    expect(api.calls[0].method, 'PATCH');
    expect(api.calls[0].path, '/simulations/attempts/at1');
    expect(
      (api.calls[0].body! as Map<String, String>)['x-activity-device'],
      'd1',
    );
    expect(api.calls[1].method, 'POST');
    expect(api.calls[1].path, '/simulations/attempts/at1/complete');
    expect(
      (api.calls[1].body! as Map<String, String>)['x-activity-device'],
      'd1',
    );
    verify(
      () => gateway.signedHeaders(
        method: 'PATCH',
        path: '/simulations/attempts/at1',
        rawBody: any(named: 'rawBody'),
      ),
    ).called(1);
    verify(
      () => gateway.signedHeaders(
        method: 'POST',
        path: '/simulations/attempts/at1/complete',
        rawBody: any(named: 'rawBody'),
      ),
    ).called(1);
  });

  test('re-enrolment asks the gateway to register this phone', () async {
    final _RecordingApi api = _RecordingApi(
      (_, __, ___, ____) => _attemptJson(),
    );
    final _SignedGateway gateway = _SignedGateway();
    const ActivityDeviceRegistration registration = ActivityDeviceRegistration(
      deviceId: 'd1',
      binding: ActivityDeviceBinding(activeDeviceId: 'd1'),
      active: true,
    );
    when(
      () => gateway.ensureDevice(force: true),
    ).thenAnswer((_) async => registration);
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
      access: gateway,
    );

    await repo.ensureDevice(force: true);

    verify(() => gateway.ensureDevice(force: true)).called(1);
  });

  Map<String, Object?> activityJson(String id, String title) =>
      <String, Object?>{
        'id': id,
        'title': title,
        'html_version': 1,
        'html_bytes': 10,
      };

  test('offline opens the cached subjects and activity list', () async {
    bool offline = false;
    final _RecordingApi api = _RecordingApi((
      String method,
      String path,
      Map<String, dynamic>? query,
      Object? body,
    ) {
      if (offline) throw const AppFailure.network();
      if (path == '/simulations/subjects') {
        return <String, Object?>{
          'items': <Object?>[
            <String, Object?>{'id': 's1', 'name': 'History', 'count': 1},
          ],
        };
      }
      return <String, Object?>{
        'items': <Object?>[activityJson('a1', 'Map')],
        'total': 1,
      };
    });
    final ApiActivitiesRepository online = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );
    await online.subjects();
    await online.listActivities(subjectId: 's1');

    offline = true;
    final ApiActivitiesRepository launch = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );
    final List<ActivitySubject> subjects = await launch.subjects();
    final ActivityPage page = await launch.listActivities(subjectId: 's1');

    expect(subjects.single.name, 'History');
    expect(subjects.single.count, 1);
    expect(page.items.single.title, 'Map');
    expect(page.hasMore, isFalse);
  });

  test(
    'an online refresh replaces the cached list with new and removed activities',
    () async {
      bool offline = false;
      List<Map<String, Object?>> items = <Map<String, Object?>>[
        activityJson('a1', 'Map'),
      ];
      final _RecordingApi api = _RecordingApi((
        String method,
        String path,
        Map<String, dynamic>? query,
        Object? body,
      ) {
        if (offline) throw const AppFailure.network();
        return <String, Object?>{'items': items, 'total': items.length};
      });
      final ApiActivitiesRepository repo = ApiActivitiesRepository(
        api,
        cache: cache,
        scope: scope,
      );
      await repo.listActivities(subjectId: 's1');

      items = <Map<String, Object?>>[
        activityJson('a2', 'Map v2'),
        activityJson('a3', 'Quiz'),
      ];
      final ActivityPage refreshed = await repo.listActivities(subjectId: 's1');
      expect(refreshed.items.first.title, 'Map v2');

      offline = true;
      final ActivityPage page = await repo.listActivities(subjectId: 's1');
      expect(page.items.map((Activity item) => item.title), <String>[
        'Map v2',
        'Quiz',
      ]);
    },
  );

  test(
    'cached pages accumulate so offline keeps everything already loaded',
    () async {
      bool offline = false;
      final _RecordingApi api = _RecordingApi((
        String method,
        String path,
        Map<String, dynamic>? query,
        Object? body,
      ) {
        if (offline) throw const AppFailure.network();
        final int skip = query?['skip'] as int? ?? 0;
        return <String, Object?>{
          'items': <Object?>[
            skip == 0 ? activityJson('a1', 'Map') : activityJson('a2', 'Quiz'),
          ],
          'total': 2,
          'skip': skip,
        };
      });
      final ApiActivitiesRepository repo = ApiActivitiesRepository(
        api,
        cache: cache,
        scope: scope,
      );
      await repo.listActivities(subjectId: 's1');
      await repo.listActivities(subjectId: 's1', skip: 1);

      offline = true;
      final ActivityPage page = await repo.listActivities(subjectId: 's1');
      expect(page.items.map((Activity item) => item.title), <String>[
        'Map',
        'Quiz',
      ]);
      expect(page.total, 2);
      expect(page.hasMore, isFalse);
    },
  );

  test('general and subject placements keep separate offline lists', () async {
    bool offline = false;
    final _RecordingApi api = _RecordingApi((
      String method,
      String path,
      Map<String, dynamic>? query,
      Object? body,
    ) {
      if (offline) throw const AppFailure.network();
      final bool general = query?['general'] == 'true';
      return <String, Object?>{
        'items': <Object?>[
          activityJson(general ? 'g1' : 'a1', general ? 'General' : 'Map'),
        ],
        'total': 1,
      };
    });
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );
    await repo.listActivities(general: true);
    await repo.listActivities(subjectId: 's1');

    offline = true;
    expect(
      (await repo.listActivities(general: true)).items.single.title,
      'General',
    );
    expect(
      (await repo.listActivities(subjectId: 's1')).items.single.title,
      'Map',
    );
  });

  test('one account never reads another account cache offline', () async {
    bool offline = false;
    final _RecordingApi api = _RecordingApi((
      String method,
      String path,
      Map<String, dynamic>? query,
      Object? body,
    ) {
      if (offline) throw const AppFailure.network();
      if (path == '/simulations/subjects') {
        return <String, Object?>{
          'items': <Object?>[
            <String, Object?>{'id': 's1', 'name': 'History', 'count': 1},
          ],
        };
      }
      return <String, Object?>{
        'items': <Object?>[activityJson('a1', 'Map')],
        'total': 1,
      };
    });
    await ApiActivitiesRepository(api, cache: cache, scope: scope).subjects();

    offline = true;
    scope.set('u2');
    final ApiActivitiesRepository other = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
    );
    await expectLater(other.subjects(), throwsA(isA<NetworkFailure>()));
    await expectLater(
      other.listActivities(subjectId: 's1'),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('a rejected request is never answered from cache', () async {
    final _RecordingApi seeding = _RecordingApi(
      (String method, String path, Map<String, dynamic>? query, Object? body) =>
          <String, Object?>{
            'items': <Object?>[activityJson('a1', 'Map')],
            'total': 1,
          },
    );
    await ApiActivitiesRepository(
      seeding,
      cache: cache,
      scope: scope,
    ).listActivities(subjectId: 's1');

    final _RecordingApi rejecting = _RecordingApi(
      (String method, String path, Map<String, dynamic>? query, Object? body) =>
          throw AppFailure.api(code: 'VALIDATION_ERROR', status: 422),
    );
    final ApiActivitiesRepository repo = ApiActivitiesRepository(
      rejecting,
      cache: cache,
      scope: scope,
    );
    await expectLater(
      repo.listActivities(subjectId: 's1'),
      throwsA(isA<ApiFailure>()),
    );
  });
}

class _SignedGateway extends Mock implements ActivityDeviceGateway {
  final Map<String, String> headers = <String, String>{
    'x-activity-device': 'd1',
    'x-activity-nonce': 'n',
    'x-activity-timestamp': '1',
    'x-activity-signature': 's',
  };
}
