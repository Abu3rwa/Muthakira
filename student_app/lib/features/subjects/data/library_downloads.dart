/// Release-staged offline downloads for the published library.
///
/// A subject download mirrors exactly the active release's asset list. Each
/// binary is fetched in bounded ranges into a `.part` file, so an interrupted
/// run resumes instead of restarting, and is only accepted once its SHA-256
/// matches the manifest. The previous release of the same subject is removed
/// only after every asset of the new one has verified, so a failed or
/// interrupted update never leaves a student without a readable book.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../core/errors/failure.dart';
import '../domain/study_downloads.dart';
import '../domain/study_session.dart';
import 'study_database.dart';

/// Download roots are per environment and per account, so two students sharing
/// a device can never resolve each other's files even by asset id.
String _safeSegment(String value) =>
    value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

class LibraryDownloads extends ChangeNotifier {
  LibraryDownloads({
    required this.database,
    required this.access,
    required String environmentId,
    required Directory root,
    required StudyDownloadSource source,
    this.quotaBytes = defaultQuotaBytes,
  }) : _environmentId = environmentId,
       _root = root,
       _source = source;

  /// 512 MiB keeps a full secondary-school library inside a cheap phone while
  /// leaving room for the app, the database and the camera roll.
  static const int defaultQuotaBytes = 512 * 1024 * 1024;

  /// Range size: small enough that progress moves during a slow connection and
  /// a dropped request loses little work, large enough to stay cheap.
  static const int rangeBytes = 256 * 1024;

  final StudyDatabase database;
  final StudyAccess access;
  final int quotaBytes;
  final Directory _root;
  final StudyDownloadSource _source;
  final String _environmentId;

  final Map<String, DownloadedAsset> _assets = <String, DownloadedAsset>{};
  final Map<String, DownloadProgress> _progress = <String, DownloadProgress>{};
  final Set<String> _active = <String>{};

  bool _disposed = false;

  StudyOwner? get _owner {
    final StudyOwner? owner = access.owner;
    if (owner == null || !owner.isValid) return null;
    if (owner.environmentId != _environmentId) return null;
    return owner;
  }

  StudyOwner _requireOwner() {
    final StudyOwner? owner = _owner;
    if (owner == null) {
      throw const DownloadFailed(
        'LIBRARY_SIGNED_OUT',
        'No student is signed in',
      );
    }
    return owner;
  }

  /// Filled after [load]; widgets read it synchronously while rebuilding.
  DownloadedAsset? findAsset(String assetId) {
    if (_owner == null) return null;
    return _assets[assetId];
  }

  DownloadProgress? progressFor(String subjectId) => _progress[subjectId];

  /// The server's current plan for one subject. Read-only: nothing is written
  /// until [downloadSubject] runs.
  Future<LibraryDownloadManifest> manifestFor(String subjectId) =>
      _source.fetchManifest(subjectId);

  bool isBusy(String subjectId) => _active.contains(subjectId);

  int get usedBytes => _assets.values.fold<int>(
    0,
    (int sum, DownloadedAsset asset) => sum + asset.bytes,
  );

  int get freeBytes => math.max(0, quotaBytes - usedBytes);

  List<DownloadedAsset> assetsFor(String subjectId) => _assets.values
      .where((DownloadedAsset asset) => asset.subjectId == subjectId)
      .toList(growable: false);

  /// Rebuilds the in-memory index for the signed-in account. A row whose file
  /// disappeared is dropped rather than served as a broken figure.
  Future<void> load() async {
    final StudyOwner? owner = _owner;
    _assets.clear();
    if (owner == null) {
      _notify();
      return;
    }
    final List<StudyDownloadRow> rows =
        await (database.select(database.studyDownloads)..where(
              (StudyDownloads row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId),
            ))
            .get();
    final List<StudyDownloadRow> stale = <StudyDownloadRow>[];
    for (final StudyDownloadRow row in rows) {
      if (File(row.path).existsSync()) {
        _assets[row.assetId] = DownloadedAsset(
          subjectId: row.subjectId,
          releaseId: row.releaseId,
          assetId: row.assetId,
          kind: row.kind,
          mime: row.mime,
          sha256: row.sha256,
          bytes: row.bytes,
          path: row.path,
        );
      } else {
        stale.add(row);
      }
    }
    for (final StudyDownloadRow row in stale) {
      await (database.delete(database.studyDownloads)..where(
            (StudyDownloads candidate) =>
                candidate.environmentId.equals(row.environmentId) &
                candidate.userId.equals(row.userId) &
                candidate.subjectId.equals(row.subjectId) &
                candidate.releaseId.equals(row.releaseId) &
                candidate.assetId.equals(row.assetId),
          ))
          .go();
    }
    _notify();
  }

  Future<SubjectDownloadStatus> statusFor(String subjectId) async {
    final List<DownloadedAsset> assets = assetsFor(subjectId);
    final Set<String> releases = assets
        .map((DownloadedAsset asset) => asset.releaseId)
        .toSet();
    final int partials = await _partialCount(subjectId);
    return SubjectDownloadStatus(
      subjectId: subjectId,
      releaseId: releases.length == 1 ? releases.first : null,
      assetCount: assets.length,
      bytes: assets.fold<int>(
        0,
        (int sum, DownloadedAsset asset) => sum + asset.bytes,
      ),
      pending: partials,
    );
  }

  /// Stages one subject's active release. Already verified assets are skipped,
  /// so a rerun after a quota raise or a failure only fetches what is missing.
  /// Throws [DownloadQuotaExceeded] before writing anything when the plan does
  /// not fit, and [DownloadFailed] after keeping every asset that did verify.
  Future<SubjectDownloadStatus> downloadSubject(
    String subjectId, {
    void Function(DownloadProgress progress)? onProgress,
  }) async {
    final StudyOwner owner = _requireOwner();
    if (!_active.add(subjectId)) {
      throw const DownloadFailed(
        'LIBRARY_DOWNLOAD_BUSY',
        'This subject is already downloading',
      );
    }
    try {
      final LibraryDownloadManifest manifest = await _source.fetchManifest(
        subjectId,
      );
      final Directory subjectDir = Directory(
        p.join(
          _root.path,
          _safeSegment(owner.environmentId),
          _safeSegment(owner.userId),
          _safeSegment(subjectId),
          _safeSegment(manifest.releaseId),
        ),
      );
      await subjectDir.create(recursive: true);

      final List<RemoteLibraryAsset> needed = <RemoteLibraryAsset>[];
      int alreadyBytes = 0;
      for (final RemoteLibraryAsset asset in manifest.assets) {
        final DownloadedAsset? local = _assets[asset.id];
        if (local != null &&
            local.releaseId == manifest.releaseId &&
            local.sha256 == asset.sha256 &&
            File(local.path).existsSync()) {
          alreadyBytes += asset.bytes;
        } else {
          needed.add(asset);
        }
      }

      final int already = alreadyBytes;
      final int total =
          already +
          needed.fold<int>(
            0,
            (int sum, RemoteLibraryAsset asset) => sum + asset.bytes,
          );
      if (total > 0) {
        _progress[subjectId] = DownloadProgress(
          doneBytes: already,
          totalBytes: total,
          doneAssets: manifest.assets.length - needed.length,
          totalAssets: manifest.assets.length,
        );
        onProgress?.call(_progress[subjectId]!);
      }

      // The previous release stays until this one verifies completely, so both
      // copies need room. Refusing is safer than silently deleting a book.
      if (usedBytes +
              needed.fold<int>(
                0,
                (int sum, RemoteLibraryAsset asset) => sum + asset.bytes,
              ) >
          quotaBytes) {
        throw DownloadQuotaExceeded(
          neededBytes: needed.fold<int>(
            0,
            (int sum, RemoteLibraryAsset asset) => sum + asset.bytes,
          ),
          freeBytes: freeBytes,
        );
      }

      int doneBytes = already;
      int doneAssets = manifest.assets.length - needed.length;
      final List<String> failures = <String>[];
      for (final RemoteLibraryAsset asset in needed) {
        try {
          final File target = File(
            p.join(subjectDir.path, _safeSegment(asset.id)),
          );
          final File part = File('${target.path}.part');
          await _fetchInto(
            part,
            asset,
            onChunk: (int bytes) {
              doneBytes += bytes;
              _progress[subjectId] = DownloadProgress(
                doneBytes: doneBytes,
                totalBytes: total,
                doneAssets: doneAssets,
                totalAssets: manifest.assets.length,
              );
              onProgress?.call(_progress[subjectId]!);
            },
          );
          if (target.existsSync()) await target.delete();
          await part.rename(target.path);
          await (database
              .into(database.studyDownloads)
              .insertOnConflictUpdate(
                StudyDownloadsCompanion.insert(
                  environmentId: owner.environmentId,
                  userId: owner.userId,
                  subjectId: subjectId,
                  releaseId: manifest.releaseId,
                  assetId: asset.id,
                  kind: asset.kind,
                  mime: asset.mime,
                  sha256: asset.sha256,
                  bytes: asset.bytes,
                  path: target.path,
                  downloadedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
                ),
              ));
          _assets[asset.id] = DownloadedAsset(
            subjectId: subjectId,
            releaseId: manifest.releaseId,
            assetId: asset.id,
            kind: asset.kind,
            mime: asset.mime,
            sha256: asset.sha256,
            bytes: asset.bytes,
            path: target.path,
          );
          doneAssets += 1;
        } on AppFailure catch (error) {
          failures.add(error.code);
        } on DownloadFailed catch (error) {
          failures.add(error.code);
        } on Object {
          failures.add('LIBRARY_ASSET_DOWNLOAD_FAILED');
        }
      }

      if (failures.isNotEmpty) {
        throw DownloadFailed(
          failures.first,
          '${failures.length} of ${manifest.assets.length} files could not be downloaded',
        );
      }

      // Everything verified: retire older releases of this subject only.
      final List<StudyDownloadRow> older =
          await (database.select(database.studyDownloads)..where(
                (StudyDownloads row) =>
                    row.environmentId.equals(owner.environmentId) &
                    row.userId.equals(owner.userId) &
                    row.subjectId.equals(subjectId) &
                    row.releaseId.isNotValue(manifest.releaseId),
              ))
              .get();
      for (final StudyDownloadRow row in older) {
        final File file = File(row.path);
        if (file.existsSync()) await file.delete();
        _assets.remove(row.assetId);
        await (database.delete(database.studyDownloads)..where(
              (StudyDownloads candidate) =>
                  candidate.environmentId.equals(row.environmentId) &
                  candidate.userId.equals(row.userId) &
                  candidate.subjectId.equals(row.subjectId) &
                  candidate.releaseId.equals(row.releaseId) &
                  candidate.assetId.equals(row.assetId),
            ))
            .go();
      }
      final Directory subjectRoot = Directory(p.dirname(subjectDir.path));
      await _deleteOtherDirectories(
        subjectRoot,
        keepName: p.basename(subjectDir.path),
      );

      _progress.remove(subjectId);
      return statusFor(subjectId);
    } finally {
      _active.remove(subjectId);
      _notify();
    }
  }

  /// Removes every staged binary of one subject, including partial files.
  Future<void> removeSubject(String subjectId) async {
    final StudyOwner owner = _requireOwner();
    final List<StudyDownloadRow> rows =
        await (database.select(database.studyDownloads)..where(
              (StudyDownloads row) =>
                  row.environmentId.equals(owner.environmentId) &
                  row.userId.equals(owner.userId) &
                  row.subjectId.equals(subjectId),
            ))
            .get();
    for (final StudyDownloadRow row in rows) {
      _assets.remove(row.assetId);
    }
    await (database.delete(database.studyDownloads)..where(
          (StudyDownloads row) =>
              row.environmentId.equals(owner.environmentId) &
              row.userId.equals(owner.userId) &
              row.subjectId.equals(subjectId),
        ))
        .go();
    final Directory subjectDir = Directory(
      p.join(
        _root.path,
        _safeSegment(owner.environmentId),
        _safeSegment(owner.userId),
        _safeSegment(subjectId),
      ),
    );
    if (subjectDir.existsSync()) await subjectDir.delete(recursive: true);
    _progress.remove(subjectId);
    _notify();
  }

  /// Signing out drops the index but keeps the account's files for next time.
  void forgetSession() {
    _assets.clear();
    _progress.clear();
    _active.clear();
    _notify();
  }

  Future<int> _partialCount(String subjectId) async {
    final StudyOwner? owner = _owner;
    if (owner == null) return 0;
    final Directory subjectDir = Directory(
      p.join(
        _root.path,
        _safeSegment(owner.environmentId),
        _safeSegment(owner.userId),
        _safeSegment(subjectId),
      ),
    );
    if (!subjectDir.existsSync()) return 0;
    int count = 0;
    await for (final FileSystemEntity entity in subjectDir.list(
      recursive: true,
    )) {
      if (entity is File && entity.path.endsWith('.part')) count += 1;
    }
    return count;
  }

  Future<void> _deleteOtherDirectories(
    Directory parent, {
    required String keepName,
  }) async {
    if (!parent.existsSync()) return;
    await for (final FileSystemEntity entity in parent.list()) {
      if (entity is Directory && p.basename(entity.path) != keepName) {
        await entity.delete(recursive: true);
      }
    }
  }

  /// Appends the asset into [part] from its current length. A server that
  /// ignores the Range header returns the whole file; that is detected by a
  /// longer-than-requested first chunk and restarts the part from zero.
  Future<void> _fetchInto(
    File part,
    RemoteLibraryAsset asset, {
    required void Function(int bytes) onChunk,
  }) async {
    await part.parent.create(recursive: true);
    int written = part.existsSync() ? part.lengthSync() : 0;
    if (written > asset.bytes) {
      await part.writeAsBytes(const <int>[], flush: true);
      written = 0;
    }
    final int expected = asset.bytes;
    while (written < expected) {
      final int end = math.min(written + rangeBytes, expected) - 1;
      final Uint8List chunk = await _source.readAsset(
        asset.id,
        start: written,
        end: end,
      );
      if (chunk.isEmpty) {
        throw DownloadFailed(
          'LIBRARY_ASSET_DOWNLOAD_EMPTY',
          'The server returned no bytes for ${asset.id}',
        );
      }
      final int requested = end - written + 1;
      if (written > 0 && chunk.length != requested) {
        if (chunk.length == asset.bytes) {
          // Range was ignored: rewrite the whole part with this full body.
          await part.writeAsBytes(chunk, flush: true);
          written = chunk.length;
          onChunk(chunk.length);
          break;
        }
        throw DownloadFailed(
          'LIBRARY_ASSET_RANGE_INVALID',
          'The server returned ${chunk.length} bytes for a $requested-byte range',
        );
      }
      await part.writeAsBytes(chunk, mode: FileMode.append, flush: true);
      written += chunk.length;
      onChunk(chunk.length);
    }
    if (written != asset.bytes) {
      throw DownloadFailed(
        'LIBRARY_ASSET_SIZE_MISMATCH',
        'Expected ${asset.bytes} bytes but the file has $written',
      );
    }
    final String digest = await _sha256Of(part);
    if (digest != asset.sha256.toLowerCase()) {
      await part.delete();
      throw const DownloadFailed(
        'LIBRARY_ASSET_HASH_MISMATCH',
        'The downloaded file did not match its published checksum',
      );
    }
  }

  Future<String> _sha256Of(File file) async {
    final _DigestSink sink = _DigestSink();
    final ByteConversionSink input = sha256.startChunkedConversion(sink);
    await for (final List<int> chunk in file.openRead()) {
      input.add(chunk);
    }
    input.close();
    return sink.value.toString();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
