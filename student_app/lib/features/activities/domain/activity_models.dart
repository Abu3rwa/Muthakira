/// Student-facing interactive activity models. Every server field is treated
/// as untrusted: unknown task statuses and oversized identifiers are dropped
/// rather than trusted.
library;

import '../../../core/utils/parse.dart';

/// A pasted activity document is capped at 5 MiB by the API; the phone refuses
/// anything larger before it reaches the WebView.
const int activityMaxHtmlBytes = 5 * 1024 * 1024;

/// Bounded restoration state and task list, matching the server.
const int activityMaxStateBytes = 64 * 1024;
const int activityMaxTasks = 200;

const Set<String> activityTaskStatuses = <String>{
  'correct',
  'partial',
  'incorrect',
};

const Set<String> activityKinds = <String>{
  'map',
  'experiment',
  'matching',
  'fill_in',
  'other',
};

const int activityPageSize = 20;

class ActivitySubject {
  const ActivitySubject({
    this.id,
    this.name,
    this.count = 0,
    this.classLevel,
    this.academicYear,
  });

  final String? id;
  final String? name;
  final int count;
  final String? classLevel;
  final String? academicYear;

  String get key => id ?? 'general';

  factory ActivitySubject.fromJson(Map<String, Object?> json) =>
      ActivitySubject(
        id: Parse.stringOrNull(json['id']),
        name: Parse.stringOrNull(json['name']),
        count: Parse.integer(json['count']),
        classLevel: Parse.stringOrNull(json['class_level']),
        academicYear: Parse.stringOrNull(json['academic_year']),
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'count': count,
    'class_level': classLevel,
    'academic_year': academicYear,
  };
}

class ActivityPage {
  const ActivityPage({required this.items, required this.total, this.skip = 0});

  final List<Activity> items;
  final int total;
  final int skip;

  int get nextSkip => skip + items.length;
  bool get hasMore => items.isNotEmpty && nextSkip < total;

  factory ActivityPage.fromJson(Map<String, Object?> json) => ActivityPage(
    items: Parse.mapList(
      json['items'],
    ).map(Activity.fromJson).toList(growable: false),
    total: Parse.integer(json['total']),
    skip: Parse.integer(json['skip']),
  );
}

int _clampCount(int value) => value < 0 ? 0 : (value > 50 ? 50 : value);

/// The exact access states the API reports. The UI never invents a state; a
/// missing payload is treated as legacy free content.
class ActivityAccessState {
  const ActivityAccessState._();

  static const String free = 'free';
  static const String locked = 'locked';
  static const String unlocked = 'unlocked';
  static const String expired = 'expired';
  static const String otherDevice = 'other_device';
  static const String unavailable = 'unavailable';

  static const Set<String> all = <String>{
    free,
    locked,
    unlocked,
    expired,
    otherDevice,
    unavailable,
  };
}

class ActivityAccess {
  const ActivityAccess({
    required this.state,
    this.mode = 'free',
    this.priceCredits = 0,
    this.durationDays,
    this.pricingVersion = 1,
    this.expiresAt,
    this.purchasedAt,
    this.archived = false,
    this.canPurchase = false,
    this.requiresTransfer = false,
    this.nextTransferAt,
  });

  final String state;
  final String mode;
  final int priceCredits;
  final int? durationDays;
  final int pricingVersion;
  final DateTime? expiresAt;
  final DateTime? purchasedAt;
  final bool archived;
  final bool canPurchase;
  final bool requiresTransfer;
  final DateTime? nextTransferAt;

  bool get isPaid => mode == 'paid';
  bool get isFree => state == ActivityAccessState.free;
  bool get isUnlocked => state == ActivityAccessState.unlocked;
  bool get isLocked => state == ActivityAccessState.locked;
  bool get isExpired => state == ActivityAccessState.expired;
  bool get isOtherDevice => state == ActivityAccessState.otherDevice;
  bool get isUnavailable => state == ActivityAccessState.unavailable;

  /// Content may open online in this state. A paid entitlement is only usable
  /// on the approved phone; the caller compares the phone separately.
  bool get isOpenable =>
      state == ActivityAccessState.free ||
      state == ActivityAccessState.unlocked;

  ActivityAccess copyWith({String? state, DateTime? expiresAt}) =>
      ActivityAccess(
        state: state ?? this.state,
        mode: mode,
        priceCredits: priceCredits,
        durationDays: durationDays,
        pricingVersion: pricingVersion,
        expiresAt: expiresAt ?? this.expiresAt,
        purchasedAt: purchasedAt,
        archived: archived,
        canPurchase: canPurchase,
        requiresTransfer: requiresTransfer,
        nextTransferAt: nextTransferAt,
      );

  factory ActivityAccess.fromJson(Map<String, Object?> json) {
    if (json.isEmpty) {
      return const ActivityAccess(state: ActivityAccessState.free);
    }
    final String rawState = Parse.string(json['state'], fallback: 'free');
    return ActivityAccess(
      state: ActivityAccessState.all.contains(rawState)
          ? rawState
          : ActivityAccessState.unavailable,
      mode: Parse.string(json['mode'], fallback: 'free'),
      priceCredits: Parse.integer(json['price_credits']),
      durationDays: Parse.integerOrNull(json['duration_days']),
      pricingVersion: Parse.integer(json['pricing_version'], fallback: 1),
      expiresAt: Parse.date(json['expires_at']),
      purchasedAt: Parse.date(json['purchased_at']),
      archived: Parse.boolean(json['archived']),
      canPurchase: Parse.boolean(json['can_purchase']),
      requiresTransfer: Parse.boolean(json['requires_transfer']),
      nextTransferAt: Parse.date(json['next_transfer_at']),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'state': state,
    'mode': mode,
    'price_credits': priceCredits,
    'duration_days': durationDays,
    'pricing_version': pricingVersion,
    'expires_at': expiresAt?.toUtc().toIso8601String(),
    'purchased_at': purchasedAt?.toUtc().toIso8601String(),
    'archived': archived,
    'can_purchase': canPurchase,
    'requires_transfer': requiresTransfer,
    'next_transfer_at': nextTransferAt?.toUtc().toIso8601String(),
  };
}

/// One published activity. The list omits [instructions]; the detail call
/// includes them.
class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.language,
    required this.instructions,
    required this.kind,
    required this.objectives,
    required this.tags,
    required this.difficulty,
    required this.minutes,
    required this.htmlBytes,
    required this.htmlVersion,
    required this.tracking,
    required this.status,
    required this.subjectName,
    this.access = const ActivityAccess(state: ActivityAccessState.free),
    this.publishedAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String language;
  final String instructions;
  final String kind;
  final List<String> objectives;
  final List<String> tags;
  final String difficulty;
  final int? minutes;
  final int htmlBytes;
  final int htmlVersion;

  /// `connected` when the page posts progress through the Bakir adapter,
  /// otherwise `standalone`.
  final String tracking;
  final String status;
  final String? subjectName;
  final ActivityAccess access;
  final DateTime? publishedAt;
  final DateTime? updatedAt;

  bool get isConnected => tracking == 'connected';
  bool get isGeneral => subjectName == null || subjectName!.trim().isEmpty;
  bool get isRtl => language == 'ar';

  factory Activity.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> subject = Parse.map(json['subject']);
    return Activity(
      id: Parse.string(json['id']),
      title: Parse.string(json['title']),
      language: Parse.string(json['language'], fallback: 'ar'),
      instructions: Parse.string(json['instructions']),
      kind: Parse.string(json['kind'], fallback: 'other'),
      objectives: Parse.stringList(json['objectives']),
      tags: Parse.stringList(json['tags']),
      difficulty: Parse.string(json['difficulty'], fallback: 'medium'),
      minutes: Parse.integerOrNull(json['minutes']),
      htmlBytes: Parse.integer(json['html_bytes']),
      htmlVersion: Parse.integer(json['html_version']),
      tracking: Parse.string(json['tracking'], fallback: 'standalone'),
      status: Parse.string(json['status'], fallback: 'draft'),
      subjectName: Parse.stringOrNull(subject['name']),
      access: ActivityAccess.fromJson(Parse.map(json['access'])),
      publishedAt: Parse.date(json['published_at']),
      updatedAt: Parse.date(json['updated_at']),
    );
  }

  /// Round-trippable copy for the offline vault; the same shape the list and
  /// detail calls return.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'language': language,
    'instructions': instructions,
    'kind': kind,
    'objectives': objectives,
    'tags': tags,
    'difficulty': difficulty,
    'minutes': minutes,
    'html_bytes': htmlBytes,
    'html_version': htmlVersion,
    'tracking': tracking,
    'status': status,
    'subject': subjectName == null
        ? null
        : <String, Object?>{'name': subjectName},
    'access': access.toJson(),
    'published_at': publishedAt?.toUtc().toIso8601String(),
    'updated_at': updatedAt?.toUtc().toIso8601String(),
  };
}

/// The approved phone for paid activities. The server masks keys; only a label,
/// platform and dates ever reach the app.
class ActivityDeviceBinding {
  const ActivityDeviceBinding({
    this.activeDeviceId,
    this.deviceLabel,
    this.platform,
    this.generation = 0,
    this.activatedAt,
    this.nextTransferAt,
    this.canTransfer = true,
  });

  final String? activeDeviceId;
  final String? deviceLabel;
  final String? platform;
  final int generation;
  final DateTime? activatedAt;
  final DateTime? nextTransferAt;
  final bool canTransfer;

  bool matches(String? deviceId) =>
      deviceId != null && activeDeviceId != null && activeDeviceId == deviceId;
  bool get hasDevice => activeDeviceId != null;

  factory ActivityDeviceBinding.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> device = Parse.map(json['device']);
    return ActivityDeviceBinding(
      activeDeviceId: Parse.stringOrNull(json['active_device_id']),
      deviceLabel: Parse.stringOrNull(device['label']),
      platform: Parse.stringOrNull(device['platform']),
      generation: Parse.integer(json['generation']),
      activatedAt: Parse.date(json['activated_at']),
      nextTransferAt: Parse.date(json['next_transfer_at']),
      canTransfer: Parse.boolean(json['can_transfer'], fallback: true),
    );
  }
}

class ActivityDeviceRegistration {
  const ActivityDeviceRegistration({
    required this.deviceId,
    required this.binding,
    required this.active,
    this.activated = false,
    this.reinstall = false,
  });

  final String deviceId;
  final ActivityDeviceBinding binding;
  final bool active;
  final bool activated;
  final bool reinstall;

  factory ActivityDeviceRegistration.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> device = Parse.map(json['device']);
    return ActivityDeviceRegistration(
      deviceId: Parse.string(device['id']),
      binding: ActivityDeviceBinding.fromJson(Parse.map(json['binding'])),
      active: Parse.boolean(json['active']),
      activated: Parse.boolean(json['activated']),
      reinstall: Parse.boolean(json['reinstall']),
    );
  }
}

class ActivityPurchase {
  const ActivityPurchase({
    required this.id,
    required this.credits,
    required this.durationDays,
    required this.operationKey,
    this.startsAt,
    this.expiresAt,
  });

  final String id;
  final int credits;
  final int durationDays;
  final String operationKey;
  final DateTime? startsAt;
  final DateTime? expiresAt;

  factory ActivityPurchase.fromJson(Map<String, Object?> json) =>
      ActivityPurchase(
        id: Parse.string(json['id']),
        credits: Parse.integer(json['credits']),
        durationDays: Parse.integer(json['duration_days']),
        operationKey: Parse.string(json['operation_key']),
        startsAt: Parse.date(json['starts_at']),
        expiresAt: Parse.date(json['expires_at']),
      );
}

class ActivityUnlockResult {
  const ActivityUnlockResult({
    required this.access,
    this.charged = false,
    this.replay = false,
    this.already = false,
    this.free = false,
    this.purchase,
  });

  final ActivityAccess access;
  final bool charged;
  final bool replay;
  final bool already;
  final bool free;
  final ActivityPurchase? purchase;

  factory ActivityUnlockResult.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> purchase = Parse.map(json['purchase']);
    return ActivityUnlockResult(
      access: ActivityAccess.fromJson(Parse.map(json['access'])),
      charged: Parse.boolean(json['charged']),
      replay: Parse.boolean(json['replay']),
      already: Parse.boolean(json['already']),
      free: Parse.boolean(json['free']),
      purchase: purchase.isEmpty ? null : ActivityPurchase.fromJson(purchase),
    );
  }
}

/// A signed offline lease. The payload is bound to the account, environment,
/// device and exact HTML revision; the token carries the server's signature.
class ActivityLease {
  const ActivityLease({
    required this.token,
    required this.payload,
    required this.version,
    this.sha256,
  });

  final String token;
  final Map<String, Object?> payload;
  final int version;
  final String? sha256;

  String? get audience => Parse.stringOrNull(payload['aud']);
  String? get environment => Parse.stringOrNull(payload['env']);
  String? get userId => Parse.stringOrNull(payload['sub']);
  String? get deviceId => Parse.stringOrNull(payload['device_id']);
  String? get activityId => Parse.stringOrNull(payload['activity_id']);
  String? get access => Parse.stringOrNull(payload['access']);
  int get revision => Parse.integer(payload['revision']);
  DateTime? get issuedAt => Parse.date(payload['issued_at']);
  DateTime? get serverTime => Parse.date(payload['server_time']);
  DateTime? get offlineDeadline => Parse.date(payload['offline_deadline']);
  DateTime? get paidExpiresAt => Parse.date(payload['expires_at']);

  factory ActivityLease.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> payload = Parse.map(json['payload']);
    return ActivityLease(
      token: Parse.string(json['token']),
      payload: payload,
      version: Parse.integer(
        json['version'],
        fallback: Parse.integer(payload['revision']),
      ),
      sha256:
          Parse.stringOrNull(json['sha256']) ??
          Parse.stringOrNull(payload['sha256']),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'token': token,
    'payload': payload,
    'version': version,
    'sha256': sha256,
  };
}

class ActivitySyncItem {
  const ActivitySyncItem({
    required this.clientAttemptId,
    required this.status,
    this.serverId,
    this.reason,
  });

  final String clientAttemptId;
  final String status;
  final String? serverId;
  final String? reason;

  bool get accepted =>
      status == 'created' || status == 'updated' || status == 'stale';

  factory ActivitySyncItem.fromJson(Map<String, Object?> json) =>
      ActivitySyncItem(
        clientAttemptId: Parse.string(json['client_attempt_id']),
        status: Parse.string(json['status'], fallback: 'rejected'),
        serverId: Parse.stringOrNull(json['id']),
        reason: Parse.stringOrNull(json['reason']),
      );
}

/// One offline run waiting for the next successful check. The client attempt id
/// is stable, so replaying it can never create a second run.
class ActivitySyncDraft {
  const ActivitySyncDraft({
    required this.clientAttemptId,
    required this.activityId,
    required this.htmlVersion,
    required this.updatedAt,
    this.state,
    this.tasks = const <ActivityTask>[],
    this.closed = false,
  });

  final String clientAttemptId;
  final String activityId;
  final int htmlVersion;
  final DateTime updatedAt;
  final Map<String, Object?>? state;
  final List<ActivityTask> tasks;
  final bool closed;

  ActivitySyncDraft copyWith({
    Map<String, Object?>? state,
    List<ActivityTask>? tasks,
    bool? closed,
    DateTime? updatedAt,
  }) => ActivitySyncDraft(
    clientAttemptId: clientAttemptId,
    activityId: activityId,
    htmlVersion: htmlVersion,
    updatedAt: updatedAt ?? this.updatedAt,
    state: state ?? this.state,
    tasks: tasks ?? this.tasks,
    closed: closed ?? this.closed,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'client_attempt_id': clientAttemptId,
    'simulation_id': activityId,
    'html_version': htmlVersion,
    'state': state,
    'tasks': tasks
        .map((ActivityTask task) => task.toJson())
        .toList(growable: false),
    'status': closed ? 'closed' : 'open',
  };

  factory ActivitySyncDraft.fromJson(Map<String, Object?> json) =>
      ActivitySyncDraft(
        clientAttemptId: Parse.string(json['client_attempt_id']),
        activityId: Parse.string(json['simulation_id']),
        htmlVersion: Parse.integer(json['html_version']),
        updatedAt: Parse.date(json['updated_at']) ?? DateTime.now(),
        state: json['state'] is Map
            ? (json['state'] as Map).cast<String, Object?>()
            : null,
        tasks: Parse.list(json['tasks'])
            .map(ActivityTask.tryParse)
            .whereType<ActivityTask>()
            .toList(growable: false),
        closed: Parse.string(json['status']) == 'closed',
      );
}

/// The public key that signs offline leases. Only public material; it is kept
/// beside the vault so an offline phone can still verify its own lease.
class ActivityLeaseKey {
  const ActivityLeaseKey({
    required this.keyId,
    required this.x,
    required this.y,
    this.development = false,
  });

  final String keyId;
  final String x;
  final String y;
  final bool development;

  /// The `env` value leases are signed for. A development key can only sign
  /// development leases, so a copied token can never cross environments.
  String get environment => development ? 'development' : 'production';

  factory ActivityLeaseKey.fromJson(Map<String, Object?> json) =>
      ActivityLeaseKey(
        keyId: Parse.string(json['key_id']),
        x: Parse.string(json['x']),
        y: Parse.string(json['y']),
        development: Parse.boolean(json['development']),
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'key_id': keyId,
    'x': x,
    'y': y,
    'development': development,
  };
}

/// One practice task as the page reported it. The server recomputes the summary
/// from these rows, so counts can never disagree.
class ActivityTask {
  const ActivityTask({
    required this.id,
    required this.status,
    this.attempts = 1,
    this.hints = 0,
    this.reveals = 0,
  });

  final String id;

  /// One of [activityTaskStatuses].
  final String status;
  final int attempts;
  final int hints;
  final int reveals;

  bool get isCorrect => status == 'correct';
  bool get isFirstTryCorrect => status == 'correct' && attempts <= 1;

  /// Parses an untrusted task event. Returns null when the id is missing or too
  /// long, or the status is not one the app accepts.
  static ActivityTask? tryParse(Object? raw) {
    final Map<String, Object?> json = Parse.map(raw);
    final String id = Parse.string(json['id']).trim();
    final String status = Parse.string(json['status']).trim();
    if (id.isEmpty || id.length > 80) return null;
    if (!activityTaskStatuses.contains(status)) return null;
    return ActivityTask(
      id: id,
      status: status,
      attempts: _clampCount(Parse.integer(json['attempts'], fallback: 1)),
      hints: _clampCount(Parse.integer(json['hints'])),
      reveals: _clampCount(Parse.integer(json['reveals'])),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'status': status,
    'attempts': attempts,
    'hints': hints,
    'reveals': reveals,
  };
}

/// Server-computed practice summary. Mirrors the API arithmetic exactly.
class AttemptSummary {
  const AttemptSummary({
    this.totalTasks = 0,
    this.firstTryCorrect = 0,
    this.needsReview = 0,
    this.hints = 0,
    this.reveals = 0,
  });

  final int totalTasks;
  final int firstTryCorrect;
  final int needsReview;
  final int hints;
  final int reveals;

  factory AttemptSummary.fromJson(Map<String, Object?> json) => AttemptSummary(
    totalTasks: Parse.integer(json['total_tasks']),
    firstTryCorrect: Parse.integer(json['first_try_correct']),
    needsReview: Parse.integer(json['needs_review']),
    hints: Parse.integer(json['hints']),
    reveals: Parse.integer(json['reveals']),
  );

  /// Same rules as the server, for the offline/no-save fallback.
  factory AttemptSummary.fromTasks(Iterable<ActivityTask> tasks) {
    int total = 0;
    int firstTry = 0;
    int review = 0;
    int hints = 0;
    int reveals = 0;
    for (final ActivityTask task in tasks) {
      total += 1;
      if (task.isFirstTryCorrect) firstTry += 1;
      if (!task.isCorrect) review += 1;
      hints += task.hints;
      reveals += task.reveals;
    }
    return AttemptSummary(
      totalTasks: total,
      firstTryCorrect: firstTry,
      needsReview: review,
      hints: hints,
      reveals: reveals,
    );
  }
}

/// One student run of one activity. Practice history, never an official mark.
class ActivityAttempt {
  const ActivityAttempt({
    required this.id,
    required this.activityId,
    required this.htmlVersion,
    required this.connected,
    required this.status,
    this.state,
    this.tasks = const <ActivityTask>[],
    this.summary = const AttemptSummary(),
    this.completedAt,
  });

  final String id;
  final String activityId;
  final int htmlVersion;
  final bool connected;

  /// `open` or `closed`.
  final String status;
  final Map<String, Object?>? state;
  final List<ActivityTask> tasks;
  final AttemptSummary summary;
  final DateTime? completedAt;

  bool get isOpen => status == 'open';

  factory ActivityAttempt.fromJson(Map<String, Object?> json) {
    final List<ActivityTask> tasks = Parse.list(json['tasks'])
        .map(ActivityTask.tryParse)
        .whereType<ActivityTask>()
        .toList(growable: false);
    final Object? rawState = json['state'];
    return ActivityAttempt(
      id: Parse.string(json['id']),
      activityId: Parse.string(json['simulation_id']),
      htmlVersion: Parse.integer(json['html_version']),
      connected: Parse.boolean(json['connected']),
      status: Parse.string(json['status'], fallback: 'open'),
      state: rawState is Map ? rawState.cast<String, Object?>() : null,
      tasks: tasks,
      summary: AttemptSummary.fromJson(Parse.map(json['summary'])),
      completedAt: Parse.date(json['completed_at']),
    );
  }
}
