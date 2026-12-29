import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';

Map<String, Object?> _activityJson([Map<String, Object?> overrides = const {}]) =>
    <String, Object?>{
      'id': 'a1',
      'title': 'The map of Sudan',
      'language': 'ar',
      'instructions': 'Explore the map.',
      'kind': 'map',
      'objectives': <Object?>['Locate states', 3, 'Name neighbours'],
      'tags': <Object?>['geography'],
      'difficulty': 'easy',
      'minutes': 10,
      'html_bytes': 1200,
      'html_version': 2,
      'tracking': 'connected',
      'status': 'published',
      'subject': <String, Object?>{'id': 's1', 'name': 'أحياء'},
      'published_at': '2026-12-01T00:00:00.000Z',
      'updated_at': '2026-12-02T00:00:00.000Z',
      ...overrides,
    };

Map<String, Object?> _attemptJson([Map<String, Object?> overrides = const {}]) =>
    <String, Object?>{
      'id': 'at1',
      'simulation_id': 'a1',
      'html_version': 2,
      'connected': true,
      'status': 'open',
      'state': <String, Object?>{'step': 2},
      'tasks': <Object?>[
        <String, Object?>{
          'id': 't1',
          'status': 'correct',
          'attempts': 1,
          'hints': 0,
          'reveals': 0,
        },
        <String, Object?>{'id': 't2', 'status': 'partial', 'attempts': 2},
      ],
      'summary': <String, Object?>{
        'total_tasks': 2,
        'first_try_correct': 1,
        'needs_review': 1,
        'hints': 0,
        'reveals': 0,
      },
      ...overrides,
    };

void main() {
  group('Activity.fromJson', () {
    test('reads every field and the nested subject name', () {
      final Activity activity = Activity.fromJson(_activityJson());
      expect(activity.id, 'a1');
      expect(activity.title, 'The map of Sudan');
      expect(activity.language, 'ar');
      expect(activity.isRtl, isTrue);
      expect(activity.kind, 'map');
      expect(activity.objectives, <String>['Locate states', 'Name neighbours']);
      expect(activity.tags, <String>['geography']);
      expect(activity.minutes, 10);
      expect(activity.htmlBytes, 1200);
      expect(activity.htmlVersion, 2);
      expect(activity.isConnected, isTrue);
      expect(activity.subjectName, 'أحياء');
      expect(activity.isGeneral, isFalse);
      expect(activity.publishedAt, DateTime.utc(2026, 12, 1));
    });

    test('falls back to safe defaults and treats a missing subject as general', () {
      final Activity activity = Activity.fromJson(<String, Object?>{'id': 'a2'});
      expect(activity.language, 'ar');
      expect(activity.kind, 'other');
      expect(activity.difficulty, 'medium');
      expect(activity.tracking, 'standalone');
      expect(activity.isConnected, isFalse);
      expect(activity.status, 'draft');
      expect(activity.minutes, isNull);
      expect(activity.subjectName, isNull);
      expect(activity.isGeneral, isTrue);
      expect(activity.objectives, isEmpty);
    });

    test('a blank subject name counts as general', () {
      final Activity activity = Activity.fromJson(
        _activityJson(<String, Object?>{
          'subject': <String, Object?>{'id': 's1', 'name': '   '},
        }),
      );
      expect(activity.isGeneral, isTrue);
    });
  });

  group('ActivityTask.tryParse', () {
    test('accepts a valid task and clamps counts to 0..50', () {
      final ActivityTask? task = ActivityTask.tryParse(<String, Object?>{
        'id': 't1',
        'status': 'correct',
        'attempts': 1,
        'hints': -4,
        'reveals': 99,
      });
      expect(task, isNotNull);
      expect(task!.id, 't1');
      expect(task.isCorrect, isTrue);
      expect(task.isFirstTryCorrect, isTrue);
      expect(task.attempts, 1);
      expect(task.hints, 0);
      expect(task.reveals, 50);
    });

    test('drops an empty or overlong id', () {
      expect(
        ActivityTask.tryParse(<String, Object?>{'id': '  ', 'status': 'correct'}),
        isNull,
      );
      expect(
        ActivityTask.tryParse(<String, Object?>{
          'id': 'x' * 81,
          'status': 'correct',
        }),
        isNull,
      );
    });

    test('drops an unknown status', () {
      expect(
        ActivityTask.tryParse(<String, Object?>{
          'id': 't1',
          'status': 'maybe',
        }),
        isNull,
      );
    });

    test('first-try-correct needs a single attempt', () {
      final ActivityTask task = ActivityTask.tryParse(<String, Object?>{
        'id': 't1',
        'status': 'correct',
        'attempts': 3,
      })!;
      expect(task.isCorrect, isTrue);
      expect(task.isFirstTryCorrect, isFalse);
    });

    test('serialises back to the server shape', () {
      const ActivityTask task = ActivityTask(
        id: 't1',
        status: 'partial',
        attempts: 2,
        hints: 1,
      );
      expect(task.toJson(), <String, Object?>{
        'id': 't1',
        'status': 'partial',
        'attempts': 2,
        'hints': 1,
        'reveals': 0,
      });
    });
  });

  group('AttemptSummary.fromTasks', () {
    test('mirrors the server arithmetic', () {
      final AttemptSummary summary = AttemptSummary.fromTasks(<ActivityTask>[
        const ActivityTask(id: 't1', status: 'correct', hints: 1),
        const ActivityTask(id: 't2', status: 'correct', attempts: 2, reveals: 1),
        const ActivityTask(id: 't3', status: 'partial', hints: 2),
        const ActivityTask(id: 't4', status: 'incorrect', reveals: 3),
      ]);
      expect(summary.totalTasks, 4);
      expect(summary.firstTryCorrect, 1);
      expect(summary.needsReview, 2);
      expect(summary.hints, 3);
      expect(summary.reveals, 4);
    });

    test('reads the server summary JSON', () {
      final AttemptSummary summary = AttemptSummary.fromJson(<String, Object?>{
        'total_tasks': 2,
        'first_try_correct': 1,
        'needs_review': 1,
        'hints': 2,
        'reveals': 3,
      });
      expect(summary.totalTasks, 2);
      expect(summary.firstTryCorrect, 1);
      expect(summary.needsReview, 1);
      expect(summary.hints, 2);
      expect(summary.reveals, 3);
    });
  });

  group('ActivityAttempt.fromJson', () {
    test('parses tasks, state and summary and drops invalid tasks', () {
      final ActivityAttempt attempt = ActivityAttempt.fromJson(
        _attemptJson(<String, Object?>{
          'tasks': <Object?>[
            <String, Object?>{'id': 't1', 'status': 'correct'},
            <String, Object?>{'id': 'bad', 'status': 'exploded'},
            'not a map',
          ],
        }),
      );
      expect(attempt.id, 'at1');
      expect(attempt.activityId, 'a1');
      expect(attempt.isOpen, isTrue);
      expect(attempt.connected, isTrue);
      expect(attempt.tasks.length, 1);
      expect(attempt.tasks.single.id, 't1');
      expect(attempt.state, <String, Object?>{'step': 2});
      expect(attempt.summary.totalTasks, 2);
    });

    test('treats a non-map state as no state', () {
      final ActivityAttempt attempt = ActivityAttempt.fromJson(
        _attemptJson(<String, Object?>{'state': 'oops'}),
      );
      expect(attempt.state, isNull);
    });
  });

  test('documented caps match the plan', () {
    expect(activityMaxHtmlBytes, 5 * 1024 * 1024);
    expect(activityMaxStateBytes, 64 * 1024);
    expect(activityMaxTasks, 200);
  });
}
