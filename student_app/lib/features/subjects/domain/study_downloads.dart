/// Offline staging for one published book.
///
/// The server decides which binaries belong to the active release; this layer
/// only mirrors that list. Text is already stored by the library sync, so the
/// manifest exists to pair those lessons with the figures, audio, video and
/// documents they reference. Nothing here is reachable while signed out.
library;

import 'dart:typed_data';

class RemoteLibraryAsset {
  const RemoteLibraryAsset({
    required this.id,
    required this.kind,
    required this.mime,
    required this.bytes,
    required this.sha256,
    this.filename,
  });

  final String id;
  final String kind;
  final String mime;
  final int bytes;

  /// Hex digest of the stored bytes. A download is only accepted after the
  /// local file reproduces it.
  final String sha256;
  final String? filename;

  bool get isImage => kind == 'image' || kind == 'svg';
}

class LibraryDownloadManifest {
  const LibraryDownloadManifest({
    required this.subjectId,
    required this.releaseId,
    required this.releaseNumber,
    required this.lessonCount,
    required this.assets,
    required this.totalBytes,
  });

  final String subjectId;
  final String releaseId;
  final int releaseNumber;
  final int lessonCount;
  final List<RemoteLibraryAsset> assets;
  final int totalBytes;
}

abstract interface class StudyDownloadSource {
  /// The active release's deliverable binaries for one published subject.
  Future<LibraryDownloadManifest> fetchManifest(String subjectId);

  /// One byte range of an authorized asset. `end` is inclusive.
  Future<Uint8List> readAsset(String assetId, {int start = 0, int? end});
}

class DownloadQuotaExceeded implements Exception {
  const DownloadQuotaExceeded({
    required this.neededBytes,
    required this.freeBytes,
  });

  final int neededBytes;
  final int freeBytes;

  @override
  String toString() =>
      'Download needs $neededBytes bytes but only $freeBytes are free';
}

class DownloadFailed implements Exception {
  const DownloadFailed(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}

/// What one subject currently has on this device.
class SubjectDownloadStatus {
  const SubjectDownloadStatus({
    required this.subjectId,
    this.releaseId,
    this.assetCount = 0,
    this.bytes = 0,
    this.pending = 0,
  });

  final String subjectId;
  final String? releaseId;
  final int assetCount;
  final int bytes;

  /// Assets that failed or were interrupted and still have a partial file.
  final int pending;

  bool get hasData => assetCount > 0;
  bool get isComplete => assetCount > 0 && pending == 0;
}

/// One verified binary on disk.
class DownloadedAsset {
  const DownloadedAsset({
    required this.subjectId,
    required this.releaseId,
    required this.assetId,
    required this.kind,
    required this.mime,
    required this.sha256,
    required this.bytes,
    required this.path,
  });

  final String subjectId;
  final String releaseId;
  final String assetId;
  final String kind;
  final String mime;
  final String sha256;
  final int bytes;
  final String path;
}

/// Progress for one subject while staging. `doneBytes` counts verified bytes
/// plus the bytes already present before the run started.
class DownloadProgress {
  const DownloadProgress({
    required this.doneBytes,
    required this.totalBytes,
    required this.doneAssets,
    required this.totalAssets,
  });

  final int doneBytes;
  final int totalBytes;
  final int doneAssets;
  final int totalAssets;

  double get ratio =>
      totalBytes <= 0 ? 1 : (doneBytes / totalBytes).clamp(0.0, 1.0);
}
