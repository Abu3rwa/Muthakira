/// Verifies the server's ES256 offline lease before any saved activity opens.
///
/// Verification is plain P-256 ECDSA over the header and payload, so a modified
/// local file, a token from another account/phone/activity, or a lease past its
/// deadline can never be accepted. No secret material is needed here.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'activity_models.dart';

enum ActivityLeaseProblem {
  ok,
  malformed,
  signature,
  wrongAccount,
  wrongDevice,
  wrongActivity,
  wrongEnvironment,
  wrongAudience,
  wrongRevision,
  expiredLease,
  expiredAccess,
  clockRollback,
}

class ActivityLeaseVerdict {
  const ActivityLeaseVerdict(this.problem, {this.deadline, this.accessExpiresAt});

  final ActivityLeaseProblem problem;
  final DateTime? deadline;
  final DateTime? accessExpiresAt;

  bool get valid => problem == ActivityLeaseProblem.ok;
}

class ActivityLeaseVerifier {
  const ActivityLeaseVerifier({this.audience = 'bakir-activities'});

  final String audience;

  ActivityLeaseVerdict verify(
    ActivityLease lease, {
    required ActivityLeaseKey key,
    required String activityId,
    required String userId,
    required String deviceId,
    String? sha256,
    int? revision,
    DateTime? now,
    DateTime? trustedTime,
  }) {
    final DateTime clock = now ?? DateTime.now();
    final List<String> parts = lease.token.split('.');
    if (parts.length != 3 || parts.any((String part) => part.isEmpty)) {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.malformed);
    }

    final Map<String, Object?>? header = _jsonObject(parts[0]);
    if (header == null || header['alg'] != 'ES256') {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.malformed);
    }
    final String? kid = header['kid'] is String ? header['kid'] as String : null;
    if (kid != null && kid != key.keyId) {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.signature);
    }

    final Uint8List? signature = _decode(parts[2]);
    if (signature == null) {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.malformed);
    }
    final BigInt? qx = _bigIntOf(key.x);
    final BigInt? qy = _bigIntOf(key.y);
    if (qx == null || qy == null) {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.malformed);
    }
    if (!_verifyP256('${parts[0]}.${parts[1]}', signature, qx, qy)) {
      return const ActivityLeaseVerdict(ActivityLeaseProblem.signature);
    }

    final Map<String, Object?> payload = _jsonObject(parts[1]) ?? lease.payload;
    final DateTime? deadline = _date(payload['offline_deadline']);
    final DateTime? accessExpiresAt = _date(payload['expires_at']);
    ActivityLeaseVerdict fail(ActivityLeaseProblem problem) =>
        ActivityLeaseVerdict(
          problem,
          deadline: deadline,
          accessExpiresAt: accessExpiresAt,
        );

    if (payload['v'] != 1 || payload['iss'] != 'bakir-api') {
      return fail(ActivityLeaseProblem.malformed);
    }
    if (payload['aud'] != audience) {
      return fail(ActivityLeaseProblem.wrongAudience);
    }
    if (payload['env'] != key.environment) {
      return fail(ActivityLeaseProblem.wrongEnvironment);
    }
    if (payload['sub'] != userId) {
      return fail(ActivityLeaseProblem.wrongAccount);
    }
    // A free lease may be issued without a phone; when the token carries one
    // it must still be this phone. A paid lease always names the phone.
    final Object? leaseDevice = payload['device_id'];
    final String access = payload['access'] is String
        ? payload['access'] as String
        : '';
    if (access == 'paid') {
      if (leaseDevice != deviceId) {
        return fail(ActivityLeaseProblem.wrongDevice);
      }
    } else if (leaseDevice != null && leaseDevice != deviceId) {
      return fail(ActivityLeaseProblem.wrongDevice);
    }
    if (payload['activity_id'] != activityId) {
      return fail(ActivityLeaseProblem.wrongActivity);
    }
    final int payloadRevision = _int(payload['revision']) ?? 0;
    if (revision != null && payloadRevision != revision) {
      return fail(ActivityLeaseProblem.wrongRevision);
    }
    if (lease.version != payloadRevision) {
      return fail(ActivityLeaseProblem.wrongRevision);
    }
    final String? leaseSha = payload['sha256'] is String
        ? payload['sha256'] as String
        : null;
    if (sha256 != null && leaseSha != sha256) {
      return fail(ActivityLeaseProblem.wrongRevision);
    }

    if (access != 'paid' && access != 'free') {
      return fail(ActivityLeaseProblem.malformed);
    }
    if (deadline == null) return fail(ActivityLeaseProblem.malformed);
    if (access == 'paid') {
      if (accessExpiresAt == null) return fail(ActivityLeaseProblem.malformed);
      if (deadline.isAfter(accessExpiresAt.add(const Duration(minutes: 1)))) {
        return fail(ActivityLeaseProblem.malformed);
      }
      if (!clock.isBefore(accessExpiresAt)) {
        return fail(ActivityLeaseProblem.expiredAccess);
      }
    }
    if (clock.isAfter(deadline)) {
      return fail(ActivityLeaseProblem.expiredLease);
    }
    final DateTime? issuedAt = _date(payload['issued_at']);
    if (issuedAt != null &&
        clock.isBefore(issuedAt.subtract(const Duration(minutes: 10)))) {
      return fail(ActivityLeaseProblem.clockRollback);
    }
    if (trustedTime != null &&
        clock.isBefore(trustedTime.subtract(const Duration(hours: 12)))) {
      return fail(ActivityLeaseProblem.clockRollback);
    }
    return ActivityLeaseVerdict(
      ActivityLeaseProblem.ok,
      deadline: deadline,
      accessExpiresAt: accessExpiresAt,
    );
  }

  static Map<String, Object?>? _jsonObject(String part) {
    final Uint8List? bytes = _decode(part);
    if (bytes == null) return null;
    try {
      final Object? decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map ? decoded.cast<String, Object?>() : null;
    } on Object {
      return null;
    }
  }

  static Uint8List? _decode(String value) {
    try {
      return base64Url.decode(base64Url.normalize(value));
    } on Object {
      return null;
    }
  }

  static BigInt? _bigIntOf(String value) {
    final Uint8List? bytes = _decode(value);
    if (bytes == null || bytes.isEmpty) return null;
    return bytes.fold<BigInt>(BigInt.zero, (BigInt acc, int byte) => (acc << 8) | BigInt.from(byte));
  }

  static DateTime? _date(Object? value) =>
      value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

  static int? _int(Object? value) => value is int ? value : (value is num ? value.round() : null);
}

// --- P-256 verification ----------------------------------------------------

final BigInt _p = BigInt.parse(
  'ffffffff00000001000000000000000000000000ffffffffffffffffffffffff',
  radix: 16,
);
final BigInt _a = _p - BigInt.from(3);
final BigInt _b = BigInt.parse(
  '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b',
  radix: 16,
);
final BigInt _n = BigInt.parse(
  'ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551',
  radix: 16,
);
final BigInt _gx = BigInt.parse(
  '6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296',
  radix: 16,
);
final BigInt _gy = BigInt.parse(
  '4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5',
  radix: 16,
);
final _Point _g = _Point(_gx, _gy);

class _Point {
  const _Point(this.x, this.y);

  final BigInt x;
  final BigInt y;
}

_Point? _add(_Point? first, _Point? second) {
  if (first == null) return second;
  if (second == null) return first;
  if (first.x == second.x) {
    if ((first.y + second.y) % _p == BigInt.zero) return null;
    return _double(first);
  }
  final BigInt slope = _mod(
    (second.y - first.y) * (second.x - first.x).modInverse(_p),
    _p,
  );
  final BigInt x = _mod(slope * slope - first.x - second.x, _p);
  final BigInt y = _mod(slope * (first.x - x) - first.y, _p);
  return _Point(x, y);
}

_Point? _double(_Point point) {
  if (point.y == BigInt.zero) return null;
  final BigInt slope = _mod(
    (BigInt.from(3) * point.x * point.x + _a) *
        (BigInt.from(2) * point.y).modInverse(_p),
    _p,
  );
  final BigInt x = _mod(slope * slope - BigInt.from(2) * point.x, _p);
  final BigInt y = _mod(slope * (point.x - x) - point.y, _p);
  return _Point(x, y);
}

_Point? _multiply(BigInt scalar, _Point point) {
  _Point? result;
  _Point? addend = point;
  BigInt remaining = _mod(scalar, _n);
  while (remaining > BigInt.zero) {
    if (remaining.isOdd) result = _add(result, addend);
    final _Point? next = addend == null ? null : _double(addend);
    addend = next;
    remaining = remaining >> 1;
  }
  return result;
}

BigInt _mod(BigInt value, BigInt modulus) {
  final BigInt reduced = value % modulus;
  return reduced.isNegative ? reduced + modulus : reduced;
}

bool _verifyP256(
  String message,
  Uint8List signature,
  BigInt publicX,
  BigInt publicY,
) {
  if (signature.length != 64) return false;
  final BigInt r = _bytesToInt(signature.sublist(0, 32));
  final BigInt s = _bytesToInt(signature.sublist(32));
  if (r <= BigInt.zero || r >= _n || s <= BigInt.zero || s >= _n) {
    return false;
  }
  final _Point publicKey = _Point(publicX, publicY);
  if (!_onCurve(publicKey)) return false;

  final BigInt digest = BigInt.parse(
    sha256.convert(utf8.encode(message)).toString(),
    radix: 16,
  );
  final BigInt w = s.modInverse(_n);
  final BigInt u1 = _mod(digest * w, _n);
  final BigInt u2 = _mod(r * w, _n);
  final _Point? point = _add(_multiply(u1, _g), _multiply(u2, publicKey));
  if (point == null) return false;
  return _mod(point.x, _n) == r;
}

bool _onCurve(_Point point) {
  final BigInt left = _mod(point.y * point.y, _p);
  final BigInt right = _mod(
    point.x * point.x * point.x + _a * point.x + _b,
    _p,
  );
  return left == right;
}

BigInt _bytesToInt(List<int> bytes) =>
    bytes.fold<BigInt>(BigInt.zero, (BigInt acc, int byte) => (acc << 8) | BigInt.from(byte));
