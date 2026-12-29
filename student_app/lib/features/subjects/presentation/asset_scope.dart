/// Lets any reading surface resolve a downloaded asset id to a local file.
///
/// The scope is optional on purpose: widget tests and previews run without a
/// download manager and simply keep the explicit "not on this device" frame.
library;

import 'dart:io';

import 'package:flutter/widgets.dart';

import '../data/library_downloads.dart';
import '../domain/study_downloads.dart';

class LibraryAssetScope extends InheritedNotifier<LibraryDownloads> {
  const LibraryAssetScope({
    super.key,
    required LibraryDownloads downloads,
    required super.child,
  }) : super(notifier: downloads);

  static LibraryDownloads? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LibraryAssetScope>()?.notifier;

  static DownloadedAsset? assetOf(BuildContext context, String assetId) =>
      maybeOf(context)?.findAsset(assetId);

  static File? fileOf(BuildContext context, String assetId) {
    final DownloadedAsset? asset = assetOf(context, assetId);
    return asset == null ? null : File(asset.path);
  }
}
