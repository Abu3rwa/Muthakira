import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';
import 'package:student_app/features/activities/domain/activity_sanitizer.dart';

void main() {
  group('prepareActivityHtml', () {
    test('injects the CSP meta right after <head>', () {
      final String out = prepareActivityHtml(
        '<!doctype html><html><head><title>x</title></head><body></body></html>',
      );
      final int meta = out.indexOf('http-equiv="Content-Security-Policy"');
      final int head = out.indexOf('<head>') + '<head>'.length;
      expect(meta, greaterThan(head - 1));
      expect(out.contains(activityCsp), isTrue);
      expect(out.contains('id="bakir-activity-csp"'), isTrue);
      // Everything else is preserved.
      expect(out.contains('<title>x</title>'), isTrue);
    });

    test('creates a head when only <html> exists', () {
      final String out = prepareActivityHtml(
        '<html lang="ar"><body>hi</body></html>',
      );
      expect(out.contains('<head><meta'), isTrue);
      expect(out.contains('</head>'), isTrue);
      expect(out.contains('<body>hi</body>'), isTrue);
    });

    test('creates a head after the doctype when no html tag exists', () {
      final String out = prepareActivityHtml('<!doctype html><body>hi</body>');
      expect(
        out.startsWith(
          '<!doctype html><head><meta id="bakir-activity-csp"',
        ),
        isTrue,
      );
    });

    test('is idempotent', () {
      final String once = prepareActivityHtml('<html><head></head></html>');
      final String twice = prepareActivityHtml(once);
      expect(twice, once);
      expect('bakir-activity-csp'.allMatches(twice).length, 1);
    });

    test('counts bytes as UTF-8', () {
      expect(activityHtmlBytes('abc'), 3);
      // Arabic letters are two bytes each in UTF-8.
      expect(activityHtmlBytes('خرطوم'), 10);
    });
  });

  group('parseActivityMessage', () {
    test('returns null for empty, malformed and unknown messages', () {
      expect(parseActivityMessage(null), isNull);
      expect(parseActivityMessage(''), isNull);
      expect(parseActivityMessage('not json'), isNull);
      expect(parseActivityMessage('{"type":"unknown"}'), isNull);
      expect(parseActivityMessage('{"noType":true}'), isNull);
    });

    test('recognises ready and complete', () {
      expect(
        parseActivityMessage('{"type":"ready"}'),
        isA<ActivityReadyMessage>(),
      );
      expect(
        parseActivityMessage('{"type":"complete"}'),
        isA<ActivityCompleteMessage>(),
      );
    });

    test('reads a task from both "task" and "answer" envelopes', () {
      const String task =
          '{"id":"t1","status":"correct","attempts":1,"hints":0,"reveals":0}';
      final ActivityMessage? fromTask = parseActivityMessage(
        '{"type":"task","task":$task}',
      );
      final ActivityMessage? fromAnswer = parseActivityMessage(
        '{"type":"answer","task":$task}',
      );
      expect(fromTask, isA<ActivityTaskMessage>());
      expect(fromAnswer, isA<ActivityTaskMessage>());
      final ActivityTask parsed = (fromTask as ActivityTaskMessage).task;
      expect(parsed.id, 't1');
      expect(parsed.isFirstTryCorrect, isTrue);
    });

    test('drops a task with an invalid status', () {
      expect(
        parseActivityMessage(
          '{"type":"task","task":{"id":"t1","status":"meh"}}',
        ),
        isNull,
      );
    });

    test('reads a checkpoint state map', () {
      final ActivityMessage? message = parseActivityMessage(
        '{"type":"checkpoint","state":{"step":3}}',
      );
      expect(message, isA<ActivityCheckpointMessage>());
      expect(
        (message as ActivityCheckpointMessage).state,
        <String, Object?>{'step': 3},
      );
    });

    test('drops a checkpoint whose state is not a map', () {
      expect(
        parseActivityMessage('{"type":"checkpoint","state":"nope"}'),
        isNull,
      );
    });

    test('drops an oversized message', () {
      final String big = 'x' * (activityMaxMessageBytes + 1);
      expect(parseActivityMessage('{"type":"ready","pad":"$big"}'), isNull);
    });
  });
}
