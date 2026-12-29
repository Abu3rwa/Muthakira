import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:student_app/features/subjects/data/library_downloads.dart';
import 'package:student_app/features/subjects/data/study_database.dart';
import 'package:student_app/features/subjects/domain/study_downloads.dart';
import 'package:student_app/features/subjects/domain/study_session.dart';

const StudyOwner _owner = StudyOwner(
  environmentId: 'test-env',
  userId: 'user-a',
);

Uint8List _bytes(int length, int seed) => Uint8List.fromList(
  List<int>.generate(length, (int index) => (index * 31 + seed) % 256),
);

String _digest(Uint8List bytes) => sha256.convert(bytes).toString();

RemoteLibraryAsset _asset(
  String id,
  Uint8List body, {
  String kind = 'image',
  String mime = 'image/png',
}) => RemoteLibraryAsset(
  id: id,
  kind: kind,
  mime: mime,
  bytes: body.length,
  sha256: _digest(body),
);

LibraryDownloadManifest _manifest(
  List<RemoteLibraryAsset> assets, {
  String subjectId = 'subject-1',
  String releaseId = 'release-1',
  int releaseNumber = 1,
}) => LibraryDownloadManifest(
  subjectId: subjectId,
  releaseId: releaseId,
  releaseNumber: releaseNumber,
  lessonCount: 3,
  assets: assets,
  totalBytes: assets.fold<int>(
    0,
    (int sum, RemoteLibraryAsset asset) => sum + asset.bytes,
  ),
);

class _FakeSource implements StudyDownloadSource {
  _FakeSource(this.bodies, {this.manifest});

  final Map<String, Uint8List> bodies;
  LibraryDownloadManifest? manifest;
  final List<int> starts = <int>[];
  bool ignoreRanges = false;
  bool fail = false;

  @override
  Future<LibraryDownloadManifest> fetchManifest(String subjectId) async {
    final LibraryDownloadManifest? current = manifest;
    if (current == null) throw const DownloadFailed('NO_MANIFEST', 'none');
    return current;
  }

  @override
  Future<Uint8List> readAsset(String assetId, {int start = 0, int? end}) async {
    starts.add(start);
    if (fail) throw const DownloadFailed('NETWORK', 'offline');
    final Uint8List body = bodies[assetId]!;
    if (ignoreRanges) return body;
    final int last = math.min((end ?? body.length - 1) + 1, body.length);
    return Uint8List.sublistView(body, start, last);
  }
}

void main() {
  late Directory temp;
  late StudyDatabase database;
  late StudyAccess access;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('library_downloads');
    database = StudyDatabase(NativeDatabase.memory());
    access = StudyAccess()..signIn(_owner);
  });

  tearDown(() async {
    await database.close();
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  LibraryDownloads build(StudyDownloadSource source, {int quota = 1 << 20}) =>
      LibraryDownloads(
        database: database,
        access: access,
        environmentId: 'test-env',
        root: temp,
        source: source,
        quotaBytes: quota,
      );

  test('a verified download is recorded and resolves by asset id', () async {
    final Uint8List first = _bytes(700000, 1);
    final Uint8List second = _bytes(1200, 2);
    final _FakeSource source = _FakeSource(<String, Uint8List>{
      'a1': first,
      'a2': second,
    }, manifest: _manifest(<RemoteLibraryAsset>[
      _asset('a1', first),
      _asset('a2', second, kind: 'document', mime: 'application/pdf'),
    ]));
    final LibraryDownloads downloads = build(source);
    await downloads.load();

    final List<DownloadProgress> progress = <DownloadProgress>[];
    final SubjectDownloadStatus status = await downloads.downloadSubject(
      'subject-1',
      onProgress: progress.add,
    );

    expect(status.assetCount, 2);
    expect(status.isComplete, isTrue);
    expect(status.bytes, first.length + second.length);
    expect(downloads.usedBytes, first.length + second.length);
    expect(downloads.findAsset('a1')!.sha256, _digest(first));
    expect(File(downloads.findAsset('a1')!.path).existsSync(), isTrue);
    // The first asset needs several ranges; the last one is the end of file.
    expect(source.starts.where((int start) => start > 0), isNotEmpty);
    expect(progress.last.ratio, 1);
    expect(await database.select(database.studyDownloads).get(), hasLength(2));
  });

  test('an interrupted part file resumes from its verified length', () async {
    final Uint8List body = _bytes(LibraryDownloads.rangeBytes * 3 + 10, 7);
    final _FakeSource source = _FakeSource(
      <String, Uint8List>{'a1': body},
      manifest: _manifest(<RemoteLibraryAsset>[_asset('a1', body)]),
    );
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    final Directory dir = Directory(
      p.join(temp.path, 'test-env', 'user-a', 'subject-1', 'release-1'),
    );
    await dir.create(recursive: true);
    final File part = File(p.join(dir.path, 'a1.part'));
    await part.writeAsBytes(body.sublist(0, LibraryDownloads.rangeBytes + 5));

    await downloads.downloadSubject('subject-1');

    expect(source.starts.first, LibraryDownloads.rangeBytes + 5);
    expect(part.existsSync(), isFalse);
    expect(
      File(p.join(dir.path, 'a1')).readAsBytesSync(),
      equals(body),
    );
  });

  test('a checksum mismatch is refused and leaves no verified file', () async {
    final Uint8List body = _bytes(500, 3);
    final RemoteLibraryAsset asset = RemoteLibraryAsset(
      id: 'a1',
      kind: 'image',
      mime: 'image/png',
      bytes: body.length,
      sha256: _digest(_bytes(body.length, 99)),
    );
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[asset]);
    final LibraryDownloads downloads = build(source);
    await downloads.load();

    await expectLater(
      downloads.downloadSubject('subject-1'),
      throwsA(
        isA<DownloadFailed>().having(
          (DownloadFailed error) => error.code,
          'code',
          'LIBRARY_ASSET_HASH_MISMATCH',
        ),
      ),
    );
    expect(downloads.findAsset('a1'), isNull);
    expect(await database.select(database.studyDownloads).get(), isEmpty);
    final Directory dir = Directory(
      p.join(temp.path, 'test-env', 'user-a', 'subject-1', 'release-1'),
    );
    expect(dir.listSync().whereType<File>().where(
      (File file) => !file.path.endsWith('.part'),
    ), isEmpty);
  });

  test('a quota shortfall refuses the plan before writing anything', () async {
    final Uint8List body = _bytes(4096, 4);
    final _FakeSource source = _FakeSource(
      <String, Uint8List>{'a1': body},
      manifest: _manifest(<RemoteLibraryAsset>[_asset('a1', body)]),
    );
    final LibraryDownloads downloads = build(source, quota: 1024);
    await downloads.load();

    await expectLater(
      downloads.downloadSubject('subject-1'),
      throwsA(isA<DownloadQuotaExceeded>()),
    );
    expect(source.starts, isEmpty);
    expect(downloads.usedBytes, 0);
    final Directory subjectDir = Directory(
      p.join(temp.path, 'test-env', 'user-a', 'subject-1'),
    );
    final List<File> files = subjectDir.existsSync()
        ? subjectDir.listSync(recursive: true).whereType<File>().toList()
        : <File>[];
    expect(files, isEmpty);
  });

  test('a server that ignores Range restarts the file from zero', () async {
    final Uint8List body = _bytes(3000, 5);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', body)])
      ..ignoreRanges = true;
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    final Directory dir = Directory(
      p.join(temp.path, 'test-env', 'user-a', 'subject-1', 'release-1'),
    );
    await dir.create(recursive: true);
    await File(p.join(dir.path, 'a1.part')).writeAsBytes(body.sublist(0, 500));

    final SubjectDownloadStatus status = await downloads.downloadSubject(
      'subject-1',
    );

    expect(status.isComplete, isTrue);
    expect(File(p.join(dir.path, 'a1')).readAsBytesSync(), equals(body));
  });

  test('a new release replaces the old only after it verifies', () async {
    final Uint8List v1 = _bytes(800, 6);
    final Uint8List v2 = _bytes(900, 8);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': v1})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', v1)]);
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    await downloads.downloadSubject('subject-1');
    final String oldPath = downloads.findAsset('a1')!.path;

    // The update fails: the previous release must stay readable.
    source.bodies['a2'] = v2;
    source.manifest = _manifest(
      <RemoteLibraryAsset>[_asset('a2', v2)],
      releaseId: 'release-2',
      releaseNumber: 2,
    );
    source.fail = true;
    await expectLater(
      downloads.downloadSubject('subject-1'),
      throwsA(isA<DownloadFailed>()),
    );
    expect(downloads.findAsset('a1'), isNotNull);
    expect(File(oldPath).existsSync(), isTrue);
    expect(downloads.findAsset('a2'), isNull);

    source.fail = false;
    final SubjectDownloadStatus status = await downloads.downloadSubject(
      'subject-1',
    );
    expect(status.releaseId, 'release-2');
    expect(downloads.findAsset('a2'), isNotNull);
    expect(downloads.findAsset('a1'), isNull);
    expect(File(oldPath).existsSync(), isFalse);
  });

  test('removing a subject deletes its rows and files only', () async {
    final Uint8List body = _bytes(600, 9);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', body)]);
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    await downloads.downloadSubject('subject-1');
    final String path = downloads.findAsset('a1')!.path;

    await downloads.removeSubject('subject-1');

    expect(downloads.findAsset('a1'), isNull);
    expect(File(path).existsSync(), isFalse);
    expect(await database.select(database.studyDownloads).get(), isEmpty);
  });

  test('signing out hides downloads and refuses a new one', () async {
    final Uint8List body = _bytes(400, 10);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', body)]);
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    await downloads.downloadSubject('subject-1');
    expect(downloads.findAsset('a1'), isNotNull);

    access.signOut();
    downloads.forgetSession();
    expect(downloads.findAsset('a1'), isNull);
    await expectLater(
      downloads.downloadSubject('subject-1'),
      throwsA(isA<DownloadFailed>()),
    );
    // The files stay on disk for the same account's next sign-in.
    expect(File(p.join(temp.path, 'test-env', 'user-a', 'subject-1', 'release-1', 'a1')).existsSync(), isTrue);
  });

  test('a row whose file disappeared is dropped on load', () async {
    final Uint8List body = _bytes(300, 11);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', body)]);
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    await downloads.downloadSubject('subject-1');
    final String path = downloads.findAsset('a1')!.path;
    File(path).deleteSync();

    await downloads.load();

    expect(downloads.findAsset('a1'), isNull);
    expect(await database.select(database.studyDownloads).get(), isEmpty);
  });

  test('one failed asset keeps the others and reports the failure', () async {
    final Uint8List first = _bytes(500, 12);
    final Uint8List second = _bytes(500, 13);
    final _FakeSource source = _FakeSource(<String, Uint8List>{
      'a1': first,
      'a2': second,
    }, manifest: _manifest(<RemoteLibraryAsset>[
      _asset('a1', first),
      _asset('a2', second),
    ]));
    final LibraryDownloads downloads = build(source);
    await downloads.load();
    // Fail only the second asset.
    source.bodies.remove('a2');

    await expectLater(
      downloads.downloadSubject('subject-1'),
      throwsA(isA<DownloadFailed>()),
    );
    expect(downloads.findAsset('a1'), isNotNull);
    expect(downloads.findAsset('a2'), isNull);
  });

  test('the manifest is fetched for the plan, not guessed locally', () async {
    final Uint8List body = _bytes(200, 14);
    final _FakeSource source = _FakeSource(<String, Uint8List>{'a1': body})
      ..manifest = _manifest(<RemoteLibraryAsset>[_asset('a1', body)]);
    final LibraryDownloads downloads = build(source);

    final LibraryDownloadManifest manifest = await downloads.manifestFor(
      'subject-1',
    );
    expect(manifest.releaseNumber, 1);
    expect(manifest.assets.single.sha256, _digest(body));
  });
}
