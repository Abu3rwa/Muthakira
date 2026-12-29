/// Activities over the authenticated client. The HTML is fetched by the app,
/// never by the WebView, so no page controls authentication. Paid documents
/// travel only with a signed request from the approved phone.
///
/// The subjects list and activity pages are cached per account so the screen
/// opens offline; an online visit always fetches fresh and replaces the cache.
library;

import 'dart:convert';

import '../../../core/config/constants.dart';
import '../../../core/errors/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/cache_store.dart';
import '../../../core/storage/user_scope.dart';
import '../../../core/utils/parse.dart';
import '../domain/activity_models.dart';
import '../domain/activity_repository.dart';
import 'activity_device_gateway.dart';

class ApiActivitiesRepository implements ActivitiesRepository {
  ApiActivitiesRepository(
    this._api, {
    required CacheStore cache,
    required UserScope scope,
    ActivityDeviceGateway? access,
  }) : _cache = cache,
       _scope = scope,
       _access = access;

  static const String _subjectsKey = 'activities.subjects';

  final ApiClient _api;
  final CacheStore _cache;
  final UserScope _scope;
  final ActivityDeviceGateway? _access;

  ActivityDeviceGateway get _gateway {
    final ActivityDeviceGateway? access = _access;
    if (access == null) throw const AppFailure.unknown();
    return access;
  }

  @override
  Future<List<ActivitySubject>> subjects() async {
    final String owner = _scope.cacheOwner;
    try {
      final Map<String, dynamic> json = await _api.getJson(
        ApiPaths.activitySubjects,
      );
      final List<ActivitySubject> items = Parse.mapList(
        json['items'],
      ).map(ActivitySubject.fromJson).toList(growable: false);
      await _cache.put(owner, _subjectsKey, <String, Object?>{
        'items': items
            .map((ActivitySubject item) => item.toJson())
            .toList(growable: false),
      });
      return items;
    } on AppFailure catch (failure) {
      if (!failure.isOffline) rethrow;
      final CacheHit? hit = await _cache.read(owner, _subjectsKey);
      if (hit == null) rethrow;
      return Parse.mapList(
        Parse.map(hit.value)['items'],
      ).map(ActivitySubject.fromJson).toList(growable: false);
    }
  }

  @override
  Future<ActivityPage> listActivities({
    String? subjectId,
    bool general = false,
    int skip = 0,
  }) async {
    final String owner = _scope.cacheOwner;
    final String key = _listKey(subjectId: subjectId, general: general);
    try {
      final Map<String, dynamic> json = await _api.getJson(
        ApiPaths.activities,
        query: <String, dynamic>{
          'limit': activityPageSize,
          'skip': skip,
          if (general) 'general': 'true',
          if (!general && subjectId != null && subjectId.isNotEmpty)
            'subject_id': subjectId,
        },
      );
      final ActivityPage page = ActivityPage.fromJson(json);
      await _rememberPage(owner, key, page, skip: skip);
      return page;
    } on AppFailure catch (failure) {
      if (!failure.isOffline) rethrow;
      final CacheHit? hit = await _cache.read(owner, key);
      if (hit == null) rethrow;
      final List<Activity> items = _cachedItems(hit);
      // A terminal page: everything already seen offline, with no dead
      // "load more" button that could only fail.
      return ActivityPage(items: items, total: items.length);
    }
  }

  static String _listKey({String? subjectId, required bool general}) {
    final String placement = general
        ? 'general'
        : (subjectId == null || subjectId.isEmpty ? 'all' : subjectId);
    return 'activities.list.$placement';
  }

  static List<Activity> _cachedItems(CacheHit hit) => Parse.mapList(
    Parse.map(hit.value)['items'],
  ).map(Activity.fromJson).toList(growable: false);

  /// Pages seen online accumulate in one cached list per placement, so the
  /// offline list shows every activity the student already scrolled through.
  /// A first-page refresh replaces the list, so removed or edited activities
  /// disappear on the next online visit.
  Future<void> _rememberPage(
    String owner,
    String key,
    ActivityPage page, {
    required int skip,
  }) async {
    List<Activity> items = page.items;
    if (skip > 0) {
      final CacheHit? hit = await _cache.read(owner, key);
      if (hit != null) {
        final Map<String, Activity> unique = <String, Activity>{
          for (final Activity item in _cachedItems(hit)) item.id: item,
          for (final Activity item in page.items) item.id: item,
        };
        items = unique.values.toList(growable: false);
      }
    }
    await _cache.put(owner, key, <String, Object?>{
      'items': items
          .map((Activity item) => item.toJson())
          .toList(growable: false),
      'total': page.total,
    });
  }

  @override
  Future<Activity> activity(String id) async {
    final Map<String, dynamic> json = await _api.getJson(ApiPaths.activity(id));
    return Activity.fromJson(json);
  }

  @override
  Future<String> activityHtml(String id, {bool paid = false}) async {
    final String path = ApiPaths.activityContent(id);
    final Map<String, String>? headers = paid
        ? await _gateway.signedHeaders(method: 'GET', path: path)
        : null;
    return _api.getText(path, headers: headers);
  }

  @override
  Future<ActivityAttempt> startAttempt(String id, {bool paid = false}) async {
    final String path = ApiPaths.activityAttempts(id);
    if (!paid) {
      final Map<String, dynamic> json = await _api.postJson(path);
      return ActivityAttempt.fromJson(json);
    }
    final Map<String, String>? headers = await _gateway.signedHeaders(
      method: 'POST',
      path: path,
      rawBody: '{}',
    );
    final Map<String, dynamic> json = await _api.requestJson(
      'POST',
      path,
      rawBody: '{}',
      headers: headers,
    );
    return ActivityAttempt.fromJson(json);
  }

  @override
  Future<ActivityAttempt> saveAttempt(
    String attemptId, {
    Map<String, Object?>? state,
    List<ActivityTask>? tasks,
    bool paid = false,
  }) async {
    final String path = ApiPaths.activityAttempt(attemptId);
    final Map<String, Object?> body = <String, Object?>{
      if (state != null) 'state': state,
      if (tasks != null)
        'tasks': tasks
            .map((ActivityTask task) => task.toJson())
            .toList(growable: false),
    };
    if (!paid) {
      return ActivityAttempt.fromJson(await _api.patchJson(path, body: body));
    }
    final String rawBody = jsonEncode(body);
    final Map<String, String>? headers = await _gateway.signedHeaders(
      method: 'PATCH',
      path: path,
      rawBody: rawBody,
    );
    final Map<String, dynamic> json = await _api.requestJson(
      'PATCH',
      path,
      rawBody: rawBody,
      headers: headers,
    );
    return ActivityAttempt.fromJson(json);
  }

  @override
  Future<ActivityAttempt> completeAttempt(
    String attemptId, {
    required List<ActivityTask> tasks,
    bool paid = false,
  }) async {
    final String path = ApiPaths.activityAttemptComplete(attemptId);
    final Map<String, Object?> body = <String, Object?>{
      'tasks': tasks
          .map((ActivityTask task) => task.toJson())
          .toList(growable: false),
    };
    if (!paid) {
      return ActivityAttempt.fromJson(await _api.postJson(path, body: body));
    }
    final String rawBody = jsonEncode(body);
    final Map<String, String>? headers = await _gateway.signedHeaders(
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
    return ActivityAttempt.fromJson(json);
  }

  @override
  Future<ActivityDeviceBinding> deviceBinding() =>
      _gateway.binding(refresh: true);

  @override
  String? knownDeviceId() => _access?.loadKnownDeviceId();

  @override
  Future<ActivityDeviceRegistration> ensureDevice({bool force = false}) =>
      _gateway.ensureDevice(force: force);

  @override
  Future<ActivityUnlockResult> unlock(
    String id, {
    required String operationKey,
    int? expectedPricingVersion,
  }) => _gateway.unlock(
    id,
    operationKey: operationKey,
    expectedPricingVersion: expectedPricingVersion,
  );

  @override
  Future<ActivityUnlockResult> recoverPurchase(String operationKey) =>
      _gateway.purchaseByOperation(operationKey);

  @override
  Future<ActivityLease> offlineLease(String id, {required bool paid}) =>
      _gateway.offlineLease(id, paid: paid);

  @override
  Future<ActivityLeaseKey> leaseKey() => _gateway.leaseKey();

  @override
  Future<List<ActivitySyncItem>> syncAttempts(List<ActivitySyncDraft> drafts) =>
      _gateway.syncAttempts(drafts);

  @override
  Future<ActivityPage> ownedActivities({int skip = 0}) =>
      _gateway.ownedActivities(skip: skip);
}
