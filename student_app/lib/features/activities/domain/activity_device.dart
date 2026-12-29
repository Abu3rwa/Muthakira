/// Phone identity and request proofs for paid activities.
///
/// The phone owns a non-exportable Keystore key. Every protected request is
/// signed over the method, exact URL, body digest, device id, nonce and time,
/// so a copied token or a plain client-supplied id is never enough.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../../core/config/env.dart';

/// What the native layer reports about this phone. The raw hardware value is
/// only ever hashed by the server and never logged or displayed.
class ActivityDeviceIdentity {
  const ActivityDeviceIdentity({
    required this.hardware,
    required this.publicKeyDer,
    required this.label,
    this.platform = 'android',
  });

  final String hardware;

  /// Base64 SPKI (X.509) public key.
  final String publicKeyDer;
  final String label;
  final String platform;
}

/// Raised when the native identity layer cannot serve a request. The caller
/// maps this to an explained unsupported/verification state, never to free
/// access.
class ActivityDeviceException implements Exception {
  const ActivityDeviceException(this.code);

  final String code;
}

abstract interface class ActivityDevice {
  Future<ActivityDeviceIdentity> identity();

  /// Base64 DER signature over [message] with SHA-256.
  Future<String> sign(String message);
}

/// Builds the four headers the API verifies. Kept free of IO so it can be
/// tested byte-for-byte against the server's canonical string.
class ActivityProofBuilder {
  const ActivityProofBuilder({this.basePath});

  /// Path prefix of the API, for example `/api/v1`. Defaults to the configured
  /// base URL, which is what the server sees as `req.originalUrl`.
  final String? basePath;

  String get _basePath {
    final String? override = basePath;
    if (override != null) return override.endsWith('/') ? override.substring(0, override.length - 1) : override;
    final String path = Uri.parse(Env.apiBaseUrl).path;
    if (path.isEmpty || path == '/') return '';
    return path.endsWith('/') ? path.substring(0, path.length - 1) : path;
  }

  /// The exact URL Express reports. Signed routes never carry a query.
  String canonicalUrl(String path) {
    final String route = path.startsWith('/') ? path : '/$path';
    return '$_basePath$route';
  }

  Future<Map<String, String>> headers({
    required String method,
    required String path,
    required String deviceId,
    required Future<String> Function(String message) sign,
    String rawBody = '',
    DateTime? now,
    String? nonce,
  }) async {
    final int timestamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final String requestNonce = nonce ?? randomNonce();
    final String digest = sha256.convert(utf8.encode(rawBody)).toString();
    final String message = <String>[
      method.toUpperCase(),
      canonicalUrl(path),
      digest,
      deviceId,
      requestNonce,
      '$timestamp',
    ].join('\n');
    final String signature = await sign(message);
    return <String, String>{
      'x-activity-device': deviceId,
      'x-activity-nonce': requestNonce,
      'x-activity-timestamp': '$timestamp',
      'x-activity-signature': signature,
    };
  }

  static final Random _random = Random.secure();

  /// 24 random bytes as base64url without padding.
  static String randomNonce() {
    final List<int> bytes = List<int>.generate(24, (_) => _random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}

/// A stable operation key for an unlock. Reusing it after a timeout recovers
/// the committed purchase instead of charging twice.
String newActivityOperationKey({DateTime? now, Random? random}) {
  final Random source = random ?? Random.secure();
  final String suffix = List<int>.generate(16, (_) => source.nextInt(256))
      .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return 'act-${(now ?? DateTime.now()).millisecondsSinceEpoch}-$suffix';
}

/// Client attempt ids must be 8–80 characters. A random suffix plus the
/// timestamp is stable for the life of one offline run.
String newActivityAttemptId({DateTime? now, Random? random}) {
  final Random source = random ?? Random.secure();
  final String suffix = List<int>.generate(12, (_) => source.nextInt(256))
      .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return 'run-${(now ?? DateTime.now()).millisecondsSinceEpoch}-$suffix';
}
