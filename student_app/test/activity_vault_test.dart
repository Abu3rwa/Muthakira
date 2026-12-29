import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/features/activities/data/activity_vault.dart';
import 'package:student_app/features/activities/domain/activity_models.dart';

class _PlainCipher implements ActivityVaultCipher {
  @override
  Future<String> seal(String plain) async => base64.encode(utf8.encode(plain));

  @override
  Future<String> open(String sealed) async =>
      utf8.decode(base64.decode(sealed));
}

Activity _activity(String id) => Activity.fromJson(<String, Object?>{
  'id': id,
  'title': 'نشاط $id',
  'language': 'ar',
  'kind': 'matching',
  'minutes': 15,
  'html_bytes': 2048,
  'html_version': 2,
  'tracking': 'connected',
  'status': 'published',
});

ActivityLease _lease({int revision = 2}) => ActivityLease(
  token: 'header.payload.signature',
  payload: <String, Object?>{
    'revision': revision,
    'access': 'paid',
    'expires_at': '2027-01-01T00:00:00.000Z',
    'offline_deadline': '2026-12-31T00:00:00.000Z',
  },
  version: revision,
  sha256: 'digest',
);

ActivityLocalRun _run(
  String id, {
  String activityId = 'act0001',
  required DateTime at,
  bool closed = false,
}) => ActivityLocalRun(
  clientAttemptId: id,
  activityId: activityId,
  htmlVersion: 2,
  updatedAt: at,
  state: <String, Object?>{'progress': id},
  closed: closed,
);

void main() {
  late Directory root;
  late UserScope scope;
  late DateTime clock;
  late ActivityVault vault;

  setUp(() {
    root = Directory.systemTemp.createTempSync('activity_vault_test');
    scope = UserScope()..set('u1');
    clock = DateTime.utc(2026, 12, 1);
    vault = ActivityVault(
      root: root,
      cipher: _PlainCipher(),
      environmentId: 'test-env',
      scope: scope,
      clock: () => clock,
    );
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  test('a saved copy round-trips its html, lease and metadata', () async {
    final bool saved = await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );

    expect(saved, isTrue);
    expect(await vault.readHtml('act0001'), '<html>paid</html>');
    expect(await vault.hasDownload('act0001'), isTrue);
    final ActivityDownload? download = await vault.download('act0001');
    expect(download, isNotNull);
    expect(download!.revision, 2);
    expect(download.sha256, 'digest');
    expect(download.activity.id, 'act0001');
    expect(download.deadline, DateTime.utc(2026, 12, 31));
    expect(download.sizeBytes, utf8.encode('<html>paid</html>').length);
  });

  test('downloads survive signing out and back in on the same account', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );

    vault.signOut();
    expect(await vault.download('act0001'), isNotNull);
    expect(await vault.readHtml('act0001'), '<html>paid</html>');
  });

  test('another account on the same phone sees no downloads', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );

    scope.set('u2');
    final ActivityVault other = ActivityVault(
      root: root,
      cipher: _PlainCipher(),
      environmentId: 'test-env',
      scope: scope,
    );
    expect(await other.download('act0001'), isNull);
    expect(await other.readHtml('act0001'), isNull);
  });

  test('saving without a signed-in account writes nothing', () async {
    scope.clear();
    final bool saved = await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );
    expect(saved, isFalse);
    expect(await vault.readHtml('act0001'), isNull);
  });

  test('a newer revision replaces the old copy and file', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>v1</html>',
      lease: _lease(),
      sha256: 'digest',
    );
    clock = DateTime.utc(2026, 12, 2);
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>v2</html>',
      lease: _lease(),
      sha256: 'digest',
    );

    expect(await vault.readHtml('act0001'), '<html>v2</html>');
    final ActivityDownload download = (await vault.download('act0001'))!;
    expect(download.revision, 2);
    expect(download.savedAt, DateTime.utc(2026, 12, 2));
  });

  test('removing a download forgets the html', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );

    await vault.removeDownload('act0001');

    expect(await vault.hasDownload('act0001'), isFalse);
    expect(await vault.readHtml('act0001'), isNull);
  });

  test('purging drops the copy, its runs and its unsent drafts only', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );
    await vault.saveDownload(
      activity: _activity('act0002'),
      html: '<html>other</html>',
      lease: _lease(),
      sha256: 'digest',
    );
    await vault.saveRun(_run('open1', at: DateTime.utc(2026, 12, 1, 8)));
    await vault.saveRun(
      _run('done1', at: DateTime.utc(2026, 12, 1, 9), closed: true),
    );
    await vault.saveRun(
      _run('other', activityId: 'act0002', at: DateTime.utc(2026, 12, 1, 10)),
    );

    await vault.purge('act0001');

    expect(await vault.hasDownload('act0001'), isFalse);
    expect(await vault.readHtml('act0001'), isNull);
    expect(vault.openRun('act0001'), isNull);
    expect(vault.run('done1'), isNull);
    expect(
      (await vault.pendingSync()).where(
        (ActivitySyncDraft draft) => draft.activityId == 'act0001',
      ),
      isEmpty,
    );
    // The other activity is untouched.
    expect(await vault.readHtml('act0002'), '<html>other</html>');
    expect(vault.openRun('act0002'), isNotNull);
  });

  test('the oldest download is evicted once the cap is reached', () async {
    for (int index = 1; index <= ActivityVault.maxDownloads + 1; index++) {
      clock = DateTime.utc(2026, 12, index);
      final String id = 'act${index.toString().padLeft(4, '0')}';
      await vault.saveDownload(
        activity: _activity(id),
        html: '<html>$id</html>',
        lease: _lease(),
        sha256: 'digest',
      );
    }

    expect((await vault.downloads()).length, ActivityVault.maxDownloads);
    expect(await vault.hasDownload('act0001'), isFalse);
    expect(await vault.hasDownload('act0013'), isTrue);
  });

  test('an unfinished run reopens at the newest checkpoint', () async {
    await vault.saveRun(_run('r1', at: DateTime.utc(2026, 12, 1, 8)));
    await vault.saveRun(_run('r2', at: DateTime.utc(2026, 12, 1, 9)));
    await vault.saveRun(_run('r3', at: DateTime.utc(2026, 12, 1, 10), closed: true));

    final ActivityLocalRun? open = vault.openRun('act0001');
    expect(open, isNotNull);
    expect(open!.clientAttemptId, 'r2');
    expect(open.state, <String, Object?>{'progress': 'r2'});
    expect(vault.run('r1')?.clientAttemptId, 'r1');
  });

  test('only closed runs wait in the outbox, and clearing removes them', () async {
    await vault.saveRun(_run('open', at: DateTime.utc(2026, 12, 1, 8)));
    await vault.saveRun(
      _run('done', at: DateTime.utc(2026, 12, 1, 9), closed: true),
    );

    final List<ActivitySyncDraft> pending = await vault.pendingSync();
    expect(pending.map((ActivitySyncDraft draft) => draft.clientAttemptId), <String>['done']);
    expect(pending.single.closed, isTrue);
    expect(pending.single.tasks, isEmpty);

    await vault.clearSynced(<String>{'done'});
    expect(await vault.pendingSync(), isEmpty);
    expect(vault.run('done'), isNull);
  });

  test('runs and outbox travel through sign-out on the same account', () async {
    await vault.saveRun(
      _run('done', at: DateTime.utc(2026, 12, 1, 9), closed: true),
    );

    vault.signOut();

    expect((await vault.pendingSync()).single.clientAttemptId, 'done');
  });

  test('an unreadable index behaves as an empty vault', () async {
    await vault.saveDownload(
      activity: _activity('act0001'),
      html: '<html>paid</html>',
      lease: _lease(),
      sha256: 'digest',
    );
    for (final File file in root
        .listSync(recursive: true)
        .whereType<File>()) {
      if (file.path.endsWith('index.enc')) file.writeAsStringSync('{not json');
    }
    vault.signOut();

    expect(await vault.downloads(), isEmpty);
    expect(await vault.readHtml('act0001'), isNull);
  });
}
