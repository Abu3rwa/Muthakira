/// Durable, encrypted activity storage, separate from the logout-wiped cache.
///
/// Holds downloaded HTML (encrypted), the signed lease that permits offline
/// use, the public lease key, a trusted-time anchor, local run checkpoints and
/// the sync outbox. One vault per API environment + account.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../core/storage/secret_box.dart';
import '../../../core/storage/user_scope.dart';
import '../domain/activity_models.dart';

/// The cipher boundary. Production uses [ActivitySecretBoxCipher]; tests use a
/// deterministic fake so vault behaviour is checked without plugins.
abstract interface class ActivityVaultCipher {
  Future<String> seal(String plain);

  Future<String> open(String sealed);
}

class ActivitySecretBoxCipher implements ActivityVaultCipher {
  ActivitySecretBoxCipher([SecretBox? box]) : _box = box ?? SecretBox();

  final SecretBox _box;

  @override
  Future<String> seal(String plain) => _box.seal(plain);

  @override
  Future<String> open(String sealed) => _box.open(sealed);
}

class ActivityDownload {
  const ActivityDownload({
    required this.activity,
    required this.lease,
    required this.sha256,
    required this.revision,
    required this.savedAt,
    required this.sizeBytes,
  });

  final Activity activity;
  final ActivityLease lease;
  final String sha256;
  final int revision;
  final DateTime savedAt;
  final int sizeBytes;

  DateTime? get deadline => lease.offlineDeadline;
}

class ActivityLocalRun {
  const ActivityLocalRun({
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

  ActivitySyncDraft toDraft() => ActivitySyncDraft(
    clientAttemptId: clientAttemptId,
    activityId: activityId,
    htmlVersion: htmlVersion,
    updatedAt: updatedAt,
    state: state,
    tasks: tasks,
    closed: closed,
  );
}

class ActivityVault {
  ActivityVault({
    required Directory root,
    required ActivityVaultCipher cipher,
    required String environmentId,
    required UserScope scope,
    DateTime Function()? clock,
  }) : _root = root,
       _cipher = cipher,
       _environmentId = environmentId,
       _scope = scope,
       _clock = clock ?? DateTime.now;

  final Directory _root;
  final ActivityVaultCipher _cipher;
  final String _environmentId;
  final UserScope _scope;
  final DateTime Function() _clock;

  static const int maxDownloads = 12;
  static const int maxDownloadBytes = 60 * 1024 * 1024;

  bool _loaded = false;
  Map<String, _DownloadRecord> _downloads = <String, _DownloadRecord>{};
  Map<String, ActivityLocalRun> _runs = <String, ActivityLocalRun>{};
  Map<String, ActivitySyncDraft> _outbox = <String, ActivitySyncDraft>{};
  ActivityLeaseKey? _leaseKey;
  DateTime? _trustedTime;
  Future<void> _writeChain = Future<void>.value();

  ActivityLeaseKey? get leaseKey => _leaseKey;
  DateTime? get trustedTime => _trustedTime;

  bool get _signedIn =>
      _scope.userId != null && _scope.userId!.isNotEmpty;

  Directory get _dir {
    final String env = _fingerprint(_environmentId);
    final String user = _fingerprint(_scope.userId ?? '');
    return Directory('${_root.path}${Platform.pathSeparator}$env${Platform.pathSeparator}$user');
  }

  File get _indexFile => File('${_dir.path}${Platform.pathSeparator}index.enc');

  File _contentFile(String activityId, int revision) => File(
    '${_dir.path}${Platform.pathSeparator}content'
    '${Platform.pathSeparator}$activityId.r$revision.enc',
  );

  static String _fingerprint(String value) =>
      sha256.convert(utf8.encode(value)).toString().substring(0, 20);

  static bool _validActivityId(String id) =>
      RegExp(r'^[A-Za-z0-9]{6,64}$').hasMatch(id);

  /// Drops in-memory state when the account changes. Files stay on disk so the
  /// same student keeps their downloads on the next sign-in.
  void signOut() {
    _loaded = false;
    _downloads = <String, _DownloadRecord>{};
    _runs = <String, ActivityLocalRun>{};
    _outbox = <String, ActivitySyncDraft>{};
    _leaseKey = null;
    _trustedTime = null;
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    if (!_signedIn) return;
    try {
      final File file = _indexFile;
      if (!await file.exists()) return;
      final String sealed = await file.readAsString();
      final String plain = await _cipher.open(sealed);
      final Object? decoded = jsonDecode(plain);
      if (decoded is! Map) return;
      _restore(decoded.cast<String, Object?>());
    } on Object {
      // An unreadable vault is treated as empty; paid content can always be
      // downloaded again after the next online check.
      _downloads = <String, _DownloadRecord>{};
      _runs = <String, ActivityLocalRun>{};
      _outbox = <String, ActivitySyncDraft>{};
      _leaseKey = null;
      _trustedTime = null;
    }
  }

  void _restore(Map<String, Object?> json) {
    final Map<String, Object?> key = _map(json['leaseKey']);
    _leaseKey = key.isEmpty ? null : ActivityLeaseKey.fromJson(key);
    _trustedTime = _date(json['trusted']);
    _downloads = <String, _DownloadRecord>{};
    for (final MapEntry<String, Object?> entry in _map(json['downloads']).entries) {
      final _DownloadRecord? record = _DownloadRecord.fromJson(entry.value);
      if (record != null) _downloads[entry.key] = record;
    }
    _runs = <String, ActivityLocalRun>{};
    for (final MapEntry<String, Object?> entry in _map(json['runs']).entries) {
      final ActivityLocalRun? run = _runFromJson(entry.value);
      if (run != null) _runs[entry.key] = run;
    }
    _outbox = <String, ActivitySyncDraft>{};
    for (final Object? item in json['outbox'] is List ? json['outbox']! as List : const <Object?>[]) {
      if (item is! Map) continue;
      final ActivitySyncDraft draft = ActivitySyncDraft.fromJson(
        item.cast<String, Object?>(),
      );
      if (draft.clientAttemptId.isEmpty) continue;
      _outbox[draft.clientAttemptId] = draft;
    }
  }

  Map<String, Object?> _snapshot() => <String, Object?>{
    'v': 1,
    'leaseKey': _leaseKey?.toJson(),
    'trusted': _trustedTime?.toUtc().toIso8601String(),
    'downloads': <String, Object?>{
      for (final MapEntry<String, _DownloadRecord> entry in _downloads.entries)
        entry.key: entry.value.toJson(),
    },
    'runs': <String, Object?>{
      for (final MapEntry<String, ActivityLocalRun> entry in _runs.entries)
        entry.key: _runToJson(entry.value),
    },
    'outbox': _outbox.values
        .map((ActivitySyncDraft draft) => draft.toJson())
        .toList(growable: false),
  };

  /// Serialises index writes so two saves cannot interleave.
  Future<bool> _persist() {
    final Completer<bool> done = Completer<bool>();
    _writeChain = _writeChain.then((_) async {
      try {
        if (!_signedIn) {
          done.complete(false);
          return;
        }
        await _dir.create(recursive: true);
        final File target = _indexFile;
        final File temp = File('${target.path}.tmp');
        await temp.writeAsString(
          await _cipher.seal(jsonEncode(_snapshot())),
          flush: true,
        );
        if (await target.exists()) await target.delete();
        await temp.rename(target.path);
        done.complete(true);
      } on Object {
        done.complete(false);
      }
    });
    return done.future;
  }

  Future<void> saveLeaseKey(ActivityLeaseKey key) async {
    await load();
    _leaseKey = key;
    await _persist();
  }

  Future<void> touchTrustedTime(DateTime serverTime) async {
    await load();
    final DateTime utc = serverTime.toUtc();
    if (_trustedTime == null || utc.isAfter(_trustedTime!)) {
      _trustedTime = utc;
      await _persist();
    }
  }

  Future<List<ActivityDownload>> downloads() async {
    await load();
    final List<_DownloadRecord> records = _downloads.values.toList()
      ..sort((_DownloadRecord a, _DownloadRecord b) => b.savedAt.compareTo(a.savedAt));
    return <ActivityDownload>[
      for (final _DownloadRecord record in records) record.download,
    ];
  }

  Future<ActivityDownload?> download(String activityId) async {
    await load();
    return _downloads[activityId]?.download;
  }

  Future<bool> hasDownload(String activityId) async {
    await load();
    return _downloads.containsKey(activityId);
  }

  /// Saves verified HTML and its lease. Returns false when anything could not
  /// be written; the caller must then say the copy was not saved.
  Future<bool> saveDownload({
    required Activity activity,
    required String html,
    required ActivityLease lease,
    required String sha256,
  }) async {
    await load();
    if (!_signedIn || !_validActivityId(activity.id)) return false;
    final int revision = lease.revision;
    final File file = _contentFile(activity.id, revision);
    try {
      await _dir.create(recursive: true);
      await Directory(file.parent.path).create(recursive: true);
      await file.writeAsString(await _cipher.seal(html), flush: true);
    } on Object {
      return false;
    }
    final _DownloadRecord? previous = _downloads[activity.id];
    if (previous != null && previous.revision != revision) {
      unawaited(_deleteQuietly(_contentFile(activity.id, previous.revision)));
    }
    _downloads[activity.id] = _DownloadRecord(
      activityJson: activity.toJson(),
      lease: lease,
      sha256: sha256,
      revision: revision,
      savedAt: _clock(),
      sizeBytes: utf8.encode(html).length,
    );
    await _evict();
    return _persist();
  }

  Future<String?> readHtml(String activityId) async {
    await load();
    final _DownloadRecord? record = _downloads[activityId];
    if (record == null) return null;
    try {
      final File file = _contentFile(activityId, record.revision);
      if (!await file.exists()) return null;
      return await _cipher.open(await file.readAsString());
    } on Object {
      return null;
    }
  }

  Future<void> removeDownload(String activityId) async {
    await load();
    final _DownloadRecord? record = _downloads.remove(activityId);
    if (record == null) return;
    await _deleteQuietly(_contentFile(activityId, record.revision));
    await _persist();
  }

  /// Forgets everything this account holds for one activity: the downloaded
  /// copy, local runs and unsent drafts. Used when the phone is no longer the
  /// approved one and must not replay paid work it already has.
  Future<void> purge(String activityId) async {
    await load();
    bool changed = false;
    final _DownloadRecord? record = _downloads.remove(activityId);
    if (record != null) {
      await _deleteQuietly(_contentFile(activityId, record.revision));
      changed = true;
    }
    final int runsBefore = _runs.length;
    _runs.removeWhere(
      (String _, ActivityLocalRun run) => run.activityId == activityId,
    );
    final int outboxBefore = _outbox.length;
    _outbox.removeWhere(
      (String _, ActivitySyncDraft draft) => draft.activityId == activityId,
    );
    if (changed || _runs.length != runsBefore || _outbox.length != outboxBefore) {
      await _persist();
    }
  }

  Future<void> _evict() async {
    if (_downloads.length <= maxDownloads) {
      final int total = _downloads.values.fold<int>(
        0,
        (int sum, _DownloadRecord row) => sum + row.sizeBytes,
      );
      if (total <= maxDownloadBytes) return;
    }
    final List<MapEntry<String, _DownloadRecord>> ordered = _downloads.entries
        .toList()
      ..sort(
        (MapEntry<String, _DownloadRecord> a, MapEntry<String, _DownloadRecord> b) =>
            a.value.savedAt.compareTo(b.value.savedAt),
      );
    int total = _downloads.values.fold<int>(
      0,
      (int sum, _DownloadRecord row) => sum + row.sizeBytes,
    );
    for (final MapEntry<String, _DownloadRecord> entry in ordered) {
      if (_downloads.length <= maxDownloads && total <= maxDownloadBytes) break;
      total -= entry.value.sizeBytes;
      _downloads.remove(entry.key);
      await _deleteQuietly(_contentFile(entry.key, entry.value.revision));
    }
  }

  Future<void> saveRun(ActivityLocalRun run) async {
    await load();
    if (!_signedIn) return;
    _runs[run.clientAttemptId] = run;
    if (run.closed) _outbox[run.clientAttemptId] = run.toDraft();
    await _persist();
  }

  ActivityLocalRun? run(String clientAttemptId) {
    final ActivityLocalRun? value = _runs[clientAttemptId];
    if (value != null) return value;
    final ActivitySyncDraft? draft = _outbox[clientAttemptId];
    if (draft == null) return null;
    return ActivityLocalRun(
      clientAttemptId: draft.clientAttemptId,
      activityId: draft.activityId,
      htmlVersion: draft.htmlVersion,
      updatedAt: draft.updatedAt,
      state: draft.state,
      tasks: draft.tasks,
      closed: draft.closed,
    );
  }

  /// The newest unfinished local run of an activity, so reopening offline
  /// resumes where the student stopped instead of starting over.
  ActivityLocalRun? openRun(String activityId) {
    ActivityLocalRun? best;
    for (final ActivityLocalRun run in _runs.values) {
      if (run.activityId != activityId || run.closed) continue;
      if (best == null || run.updatedAt.isAfter(best.updatedAt)) best = run;
    }
    return best;
  }

  Future<List<ActivitySyncDraft>> pendingSync() async {
    await load();
    final List<ActivitySyncDraft> pending = _outbox.values.toList()
      ..sort(
        (ActivitySyncDraft a, ActivitySyncDraft b) =>
            a.updatedAt.compareTo(b.updatedAt),
      );
    return pending;
  }

  Future<void> clearSynced(Set<String> clientAttemptIds) async {
    await load();
    bool changed = false;
    for (final String id in clientAttemptIds) {
      if (_outbox.remove(id) != null) changed = true;
      if (_runs.remove(id) != null) changed = true;
    }
    if (changed) await _persist();
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object {
      // Eviction must never fail a save.
    }
  }

  static Map<String, Object?> _map(Object? value) =>
      value is Map ? value.cast<String, Object?>() : <String, Object?>{};

  static DateTime? _date(Object? value) =>
      value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

  static Map<String, Object?> _runToJson(ActivityLocalRun run) =>
      <String, Object?>{
        'client_attempt_id': run.clientAttemptId,
        'activity_id': run.activityId,
        'html_version': run.htmlVersion,
        'state': run.state,
        'tasks': run.tasks
            .map((ActivityTask task) => task.toJson())
            .toList(growable: false),
        'closed': run.closed,
        'updated_at': run.updatedAt.toUtc().toIso8601String(),
      };

  static ActivityLocalRun? _runFromJson(Object? value) {
    if (value is! Map) return null;
    final Map<String, Object?> json = value.cast<String, Object?>();
    final String id = json['client_attempt_id'] is String
        ? json['client_attempt_id'] as String
        : '';
    if (id.isEmpty) return null;
    return ActivityLocalRun(
      clientAttemptId: id,
      activityId: json['activity_id'] is String ? json['activity_id'] as String : '',
      htmlVersion: json['html_version'] is num
          ? (json['html_version'] as num).round()
          : 0,
      updatedAt: _date(json['updated_at']) ?? DateTime.now(),
      state: json['state'] is Map
          ? (json['state'] as Map).cast<String, Object?>()
          : null,
      tasks: (json['tasks'] is List ? json['tasks']! as List : const <Object?>[])
          .map(ActivityTask.tryParse)
          .whereType<ActivityTask>()
          .toList(growable: false),
      closed: json['closed'] == true,
    );
  }
}

class _DownloadRecord {
  const _DownloadRecord({
    required this.activityJson,
    required this.lease,
    required this.sha256,
    required this.revision,
    required this.savedAt,
    required this.sizeBytes,
  });

  final Map<String, Object?> activityJson;
  final ActivityLease lease;
  final String sha256;
  final int revision;
  final DateTime savedAt;
  final int sizeBytes;

  ActivityDownload get download => ActivityDownload(
    activity: Activity.fromJson(activityJson),
    lease: lease,
    sha256: sha256,
    revision: revision,
    savedAt: savedAt,
    sizeBytes: sizeBytes,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'activity': activityJson,
    'lease': lease.toJson(),
    'sha256': sha256,
    'revision': revision,
    'saved_at': savedAt.toUtc().toIso8601String(),
    'size': sizeBytes,
  };

  static _DownloadRecord? fromJson(Object? value) {
    if (value is! Map) return null;
    final Map<String, Object?> json = value.cast<String, Object?>();
    final Map<String, Object?> activity = json['activity'] is Map
        ? (json['activity'] as Map).cast<String, Object?>()
        : <String, Object?>{};
    if (activity.isEmpty) return null;
    final Map<String, Object?> lease = json['lease'] is Map
        ? (json['lease'] as Map).cast<String, Object?>()
        : <String, Object?>{};
    if (lease.isEmpty) return null;
    return _DownloadRecord(
      activityJson: activity,
      lease: ActivityLease.fromJson(lease),
      sha256: json['sha256'] is String ? json['sha256'] as String : '',
      revision: json['revision'] is num ? (json['revision'] as num).round() : 0,
      savedAt: json['saved_at'] is String
          ? DateTime.tryParse(json['saved_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      sizeBytes: json['size'] is num ? (json['size'] as num).round() : 0,
    );
  }
}
