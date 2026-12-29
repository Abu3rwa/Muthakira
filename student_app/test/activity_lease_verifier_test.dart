import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/activities/domain/activity_lease_verifier.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';

/// Signed leases made with a throwaway P-256 key by a one-off script. Keeping
/// them fixed means the test proves the real ES256 path without a server.
class _Fixtures {
  _Fixtures(Map<String, Object?> json)
    : x = json['x']! as String,
      y = json['y']! as String,
      keyId = json['keyId']! as String,
      tokens = (json['tokens']! as Map).cast<String, Object?>();

  final String x;
  final String y;
  final String keyId;
  final Map<String, Object?> tokens;

  ActivityLeaseKey get key =>
      ActivityLeaseKey(keyId: keyId, x: x, y: y);

  ActivityLease lease(String name) {
    final String token = tokens[name]! as String;
    final Map<String, Object?> payload =
        (jsonDecode(
                  utf8.decode(
                    base64Url.decode(
                      base64Url.normalize(token.split('.')[1]),
                    ),
                  ),
                )
                as Map)
            .cast<String, Object?>();
    return ActivityLease(
      token: token,
      payload: payload,
      version: (payload['revision'] as num).toInt(),
      sha256: payload['sha256'] as String?,
    );
  }
}

void main() {
  late _Fixtures fixtures;
  const ActivityLeaseVerifier verifier = ActivityLeaseVerifier();
  final DateTime now = DateTime.utc(2026, 12, 2);

  setUpAll(() {
    fixtures = _Fixtures(
      (jsonDecode(
                File('test/fixtures/activity_lease.json').readAsStringSync(),
              )
              as Map)
          .cast<String, Object?>(),
    );
  });

  ActivityLeaseVerdict check(
    String name, {
    ActivityLeaseKey? key,
    String activityId = 'a1',
    String userId = 'u1',
    String deviceId = 'd1',
    String? sha256 = 's1',
    int? revision = 2,
    DateTime? at,
    DateTime? trustedTime,
  }) {
    return verifier.verify(
      fixtures.lease(name),
      key: key ?? fixtures.key,
      activityId: activityId,
      userId: userId,
      deviceId: deviceId,
      sha256: sha256,
      revision: revision,
      now: at ?? now,
      trustedTime: trustedTime,
    );
  }

  test('a paid lease for this phone, account and revision is accepted', () {
    final ActivityLeaseVerdict verdict = check('valid_paid');
    expect(verdict.problem, ActivityLeaseProblem.ok);
    expect(verdict.deadline, DateTime.utc(2026, 12, 8));
    expect(verdict.accessExpiresAt, DateTime.utc(2026, 12, 31));
  });

  test('a free lease may omit the phone', () {
    expect(
      check('valid_free', deviceId: 'any-phone').problem,
      ActivityLeaseProblem.ok,
    );
  });

  test('a token altered after signing is a signature failure', () {
    expect(check('tampered').problem, ActivityLeaseProblem.signature);
  });

  test('a lease signed by another key is refused', () {
    final ActivityLeaseKey other = ActivityLeaseKey(
      keyId: 'test-key',
      x: fixtures.y,
      y: fixtures.x,
    );
    expect(check('valid_paid', key: other).problem, ActivityLeaseProblem.signature);
  });

  test('another phone cannot use the lease even off the network', () {
    expect(check('valid_paid', deviceId: 'd2').problem, ActivityLeaseProblem.wrongDevice);
    expect(check('wrong_device').problem, ActivityLeaseProblem.wrongDevice);
  });

  test('account, activity, environment and audience are all bound', () {
    expect(check('wrong_account').problem, ActivityLeaseProblem.wrongAccount);
    expect(
      check('valid_paid', userId: 'u9').problem,
      ActivityLeaseProblem.wrongAccount,
    );
    expect(check('wrong_activity').problem, ActivityLeaseProblem.wrongActivity);
    expect(
      check('valid_paid', activityId: 'a9').problem,
      ActivityLeaseProblem.wrongActivity,
    );
    expect(
      check('wrong_environment').problem,
      ActivityLeaseProblem.wrongEnvironment,
    );
    expect(check('wrong_audience').problem, ActivityLeaseProblem.wrongAudience);
  });

  test('a stored revision or digest that disagrees with the token is refused', () {
    expect(
      check('valid_paid', revision: 3).problem,
      ActivityLeaseProblem.wrongRevision,
    );
    expect(
      check('valid_paid', sha256: 'other').problem,
      ActivityLeaseProblem.wrongRevision,
    );
  });

  test('malformed tokens never reach the claims', () {
    expect(
      verifier
          .verify(
            const ActivityLease(token: 'abc', payload: <String, Object?>{}, version: 0),
            key: fixtures.key,
            activityId: 'a1',
            userId: 'u1',
            deviceId: 'd1',
          )
          .problem,
      ActivityLeaseProblem.malformed,
    );
    expect(check('no_deadline').problem, ActivityLeaseProblem.malformed);
  });

  test('the offline deadline ends saved play and paid expiry ends sooner', () {
    expect(
      check('expired_lease', at: DateTime.utc(2026, 12, 9)).problem,
      ActivityLeaseProblem.expiredLease,
    );
    expect(
      check('expired_access', at: DateTime.utc(2026, 12, 1)).problem,
      ActivityLeaseProblem.expiredAccess,
    );
  });

  test('turning the clock back is refused', () {
    expect(
      check('future_issued', at: DateTime.utc(2026, 11, 1)).problem,
      ActivityLeaseProblem.clockRollback,
    );
    expect(
      check('valid_paid', trustedTime: DateTime.utc(2026, 12, 4)).problem,
      ActivityLeaseProblem.clockRollback,
    );
  });
}
