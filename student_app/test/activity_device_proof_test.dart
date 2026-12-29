import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/activities/domain/activity_device.dart';

void main() {
  const ActivityProofBuilder builder = ActivityProofBuilder(basePath: '/api/v1');

  test('the signed URL is exactly what Express reports', () {
    expect(builder.canonicalUrl('/activities/a1/html'), '/api/v1/activities/a1/html');
    expect(builder.canonicalUrl('activities/a1/html'), '/api/v1/activities/a1/html');
    expect(
      const ActivityProofBuilder(basePath: '/api/v1/').canonicalUrl('/x'),
      '/api/v1/x',
    );
  });

  test('headers sign method, URL, body digest, phone, nonce and time', () async {
    String? signed;
    final Map<String, String> headers = await builder.headers(
      method: 'post',
      path: '/activities/a1/purchase',
      deviceId: 'abc123abc123',
      rawBody: '{"operation_key":"k"}',
      now: DateTime.fromMillisecondsSinceEpoch(1764547200000, isUtc: true),
      nonce: 'fixed-nonce',
      sign: (String message) async {
        signed = message;
        return 'sig';
      },
    );

    final String digest = sha256
        .convert(utf8.encode('{"operation_key":"k"}'))
        .toString();
    expect(
      signed,
      'POST\n'
      '/api/v1/activities/a1/purchase\n'
      '$digest\n'
      'abc123abc123\n'
      'fixed-nonce\n'
      '1764547200000',
    );
    expect(headers, <String, String>{
      'x-activity-device': 'abc123abc123',
      'x-activity-nonce': 'fixed-nonce',
      'x-activity-timestamp': '1764547200000',
      'x-activity-signature': 'sig',
    });
  });

  test('an empty body signs the empty digest, never a GET body', () async {
    String? signed;
    await builder.headers(
      method: 'GET',
      path: '/activities/a1/offline-lease',
      deviceId: 'd',
      now: DateTime.fromMillisecondsSinceEpoch(1000),
      nonce: 'n',
      sign: (String message) async {
        signed = message;
        return 's';
      },
    );
    expect(signed!.split('\n')[2], sha256.convert(const <int>[]).toString());
  });

  test('the nonce is URL-safe, unpadded and different every time', () {
    final Set<String> seen = <String>{};
    for (int index = 0; index < 32; index++) {
      final String nonce = ActivityProofBuilder.randomNonce();
      expect(nonce, isNotEmpty);
      expect(nonce.contains('='), isFalse);
      expect(RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(nonce), isTrue);
      seen.add(nonce);
    }
    expect(seen.length, 32);
  });

  test('operation keys and attempt ids fit the server bounds', () {
    final String key = newActivityOperationKey();
    expect(key.length, greaterThanOrEqualTo(8));
    expect(key.length, lessThanOrEqualTo(120));
    expect(key, startsWith('act-'));

    final String attempt = newActivityAttemptId();
    expect(attempt.length, greaterThanOrEqualTo(8));
    expect(attempt.length, lessThanOrEqualTo(80));
    expect(attempt, startsWith('run-'));
    expect(newActivityAttemptId() == attempt, isFalse);
  });
}
