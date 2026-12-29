/// Registers this phone, signs protected requests, and recovers purchases.
///
/// The server owns every decision; this class only carries the phone's proof
/// and the exact bodies those proofs cover.
library;

import 'dart:convert';

import '../../../core/config/constants.dart';
import '../../../core/config/env.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/prefs_store.dart';
import '../../../core/storage/user_scope.dart';
import '../domain/activity_device.dart';
import '../domain/activity_models.dart';

class ActivityDeviceGateway {
  ActivityDeviceGateway({
    required ApiClient api,
    required ActivityDevice device,
    required PrefsStore prefs,
    required UserScope scope,
    required String environmentId,
    ActivityProofBuilder? proofs,
    DateTime Function()? clock,
  }) : _api = api,
       _device = device,
       _prefs = prefs,
       _scope = scope,
       _environmentId = environmentId,
       _proofs = proofs ?? const ActivityProofBuilder(),
       _clock = clock ?? DateTime.now;

  final ApiClient _api;
  final ActivityDevice _device;
  final PrefsStore _prefs;
  final UserScope _scope;
  final String _environmentId;
  final ActivityProofBuilder _proofs;
  final DateTime Function() _clock;

  String? _deviceId;
  ActivityDeviceBinding? _binding;

  ActivityDeviceBinding? get cachedBinding => _binding;

  String? get knownDeviceId => _deviceId;

  String get _cacheScope {
    final String? userId = _scope.userId;
    if (userId == null || userId.isEmpty) {
      throw AppFailure.api(code: ErrorCodes.unauthorized, status: 401);
    }
    return '$_environmentId:$userId';
  }

  /// The registered id for this account on this environment. Never registers
  /// on its own; callers decide when a phone check is warranted.
  String? loadKnownDeviceId() {
    if (_deviceId != null) return _deviceId;
    try {
      _deviceId = _prefs.activityDevice(_cacheScope);
    } on AppFailure {
      return null;
    }
    return _deviceId;
  }

  Future<ActivityDeviceIdentity> _identity() async {
    try {
      return await _device.identity();
    } on ActivityDeviceException catch (error) {
      throw _deviceFailure(error);
    } on Object {
      throw AppFailure.api(
        code: ErrorCodes.activityDeviceUnsupported,
        status: 0,
      );
    }
  }

  AppFailure _deviceFailure(ActivityDeviceException error) =>
      AppFailure.api(code: _codeOf(error.code), status: 0);

  static String _codeOf(String nativeCode) => switch (nativeCode) {
    'DEVICE_PROOF_INVALID' => ErrorCodes.activityDeviceProofInvalid,
    'DEVICE_KEY_INVALID' => ErrorCodes.activityDeviceProofInvalid,
    'DEVICE_HARDWARE_UNSUPPORTED' => ErrorCodes.activityDeviceUnsupported,
    'DEVICE_UNSUPPORTED' => ErrorCodes.activityDeviceUnsupported,
    _ => ErrorCodes.activityDeviceUnsupported,
  };

  /// Re-enrols this phone. A new key for the same recognised phone replaces
  /// only the proof key; it never changes the approved phone or the paid term.
  Future<ActivityDeviceRegistration> register() async {
    final String scope = _cacheScope;
    final ActivityDeviceIdentity identity = await _identity();
    final Map<String, dynamic> challenge = await _api.postJson(
      ApiPaths.activityDeviceChallenge,
    );
    final String value = challenge['challenge'] is String
        ? challenge['challenge'] as String
        : '';
    if (value.isEmpty) {
      throw AppFailure.api(
        code: ErrorCodes.activityDeviceProofInvalid,
        status: 0,
      );
    }
    String signature;
    try {
      signature = await _device.sign(value);
    } on ActivityDeviceException catch (error) {
      throw _deviceFailure(error);
    }
    final Map<String, dynamic> json = await _api.postJson(
      ApiPaths.activityDeviceRegister,
      body: <String, Object?>{
        'challenge': value,
        'hardware': identity.hardware,
        'public_key': identity.publicKeyDer,
        'signature': signature,
        'label': identity.label,
        'app_version': Env.appVersion,
      },
    );
    final ActivityDeviceRegistration registration =
        ActivityDeviceRegistration.fromJson(json);
    if (registration.deviceId.isEmpty) {
      throw const AppFailure.unknown();
    }
    _deviceId = registration.deviceId;
    _binding = registration.binding;
    await _prefs.setActivityDevice(scope, registration.deviceId);
    return registration;
  }

  Future<ActivityDeviceRegistration> ensureDevice({bool force = false}) async {
    final String? cached = force ? null : loadKnownDeviceId();
    if (cached != null && cached.isNotEmpty) {
      final ActivityDeviceBinding current = _binding ?? await binding();
      return ActivityDeviceRegistration(
        deviceId: cached,
        binding: current,
        active:
            current.activeDeviceId == null || current.activeDeviceId == cached,
      );
    }
    return register();
  }

  Future<ActivityDeviceBinding> binding({bool refresh = false}) async {
    final ActivityDeviceBinding? cached = _binding;
    if (cached != null && !refresh) return cached;
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.activityDevices,
    );
    final ActivityDeviceBinding next = ActivityDeviceBinding.fromJson(json);
    _binding = next;
    return next;
  }

  /// Null until this account has registered a phone once.
  Future<Map<String, String>?> signedHeaders({
    required String method,
    required String path,
    String rawBody = '',
  }) async {
    final String? deviceId = loadKnownDeviceId();
    if (deviceId == null || deviceId.isEmpty) return null;
    try {
      return await _proofs.headers(
        method: method,
        path: path,
        deviceId: deviceId,
        rawBody: rawBody,
        now: _clock(),
        sign: _device.sign,
      );
    } on ActivityDeviceException catch (error) {
      throw _deviceFailure(error);
    }
  }

  Future<ActivityLeaseKey> leaseKey() async {
    final Map<String, dynamic> json = await _api.getJson(ApiPaths.activityLeaseKey);
    final ActivityLeaseKey key = ActivityLeaseKey.fromJson(json);
    if (key.keyId.isEmpty || key.x.isEmpty || key.y.isEmpty) {
      throw const AppFailure.unknown();
    }
    return key;
  }

  Future<ActivityUnlockResult> unlock(
    String activityId, {
    required String operationKey,
    int? expectedPricingVersion,
  }) async {
    await ensureDevice();
    final String path = ApiPaths.activityUnlock(activityId);
    final String rawBody = jsonEncode(<String, Object?>{
      'operation_key': operationKey,
      if (expectedPricingVersion != null)
        'expected_pricing_version': expectedPricingVersion,
    });
    final Map<String, String>? headers = await signedHeaders(
      method: 'POST',
      path: path,
      rawBody: rawBody,
    );
    final Map<String, dynamic> json = await _api.requestJson(
      'POST',
      path,
      rawBody: rawBody,
      headers: headers,
    );
    return ActivityUnlockResult.fromJson(json);
  }

  Future<ActivityUnlockResult> purchaseByOperation(String operationKey) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.activityPurchaseByOperation(operationKey),
    );
    return ActivityUnlockResult.fromJson(json);
  }

  Future<ActivityLease> offlineLease(
    String activityId, {
    required bool paid,
  }) async {
    final String path = ApiPaths.activityOfflineAccess(activityId);
    const String rawBody = '{}';
    Map<String, String>? headers;
    if (paid) {
      await ensureDevice();
      headers = await signedHeaders(
        method: 'POST',
        path: path,
        rawBody: rawBody,
      );
    }
    final Map<String, dynamic> json = await _api.requestJson(
      'POST',
      path,
      rawBody: rawBody,
      headers: headers,
    );
    return ActivityLease.fromJson(json);
  }

  Future<List<ActivitySyncItem>> syncAttempts(
    List<ActivitySyncDraft> drafts,
  ) async {
    if (drafts.isEmpty) return const <ActivitySyncItem>[];
    // Paid drafts are only accepted from the approved phone, so a registered
    // phone always signs the replay; the account id is never trusted from the
    // body.
    final String path = ApiPaths.activityAttemptSync;
    final String rawBody = jsonEncode(<String, Object?>{
      'attempts': drafts
          .map((ActivitySyncDraft draft) => draft.toJson())
          .toList(growable: false),
    });
    final Map<String, String>? headers = await signedHeaders(
      method: 'POST',
      path: path,
      rawBody: rawBody,
    );
    final Map<String, dynamic> json = await _api.requestJson(
      'POST',
      path,
      rawBody: rawBody,
      headers: headers,
    );
    return <ActivitySyncItem>[
      for (final Map<String, Object?> item in _mapList(json['results']))
        ActivitySyncItem.fromJson(item),
    ];
  }

  Future<ActivityPage> ownedActivities({int skip = 0}) async {
    final Map<String, dynamic> json = await _api.getJson(
      ApiPaths.activities,
      query: <String, dynamic>{
        'owned': 'true',
        'limit': activityPageSize,
        'skip': skip,
      },
    );
    return ActivityPage.fromJson(json);
  }

  static Iterable<Map<String, Object?>> _mapList(Object? value) {
    if (value is! List) return const <Map<String, Object?>>[];
    return value.whereType<Map>().map(
      (Map item) => item.cast<String, Object?>(),
    );
  }
}
