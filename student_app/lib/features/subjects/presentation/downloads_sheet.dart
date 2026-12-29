/// The per-subject offline download sheet.
///
/// It reports what the active release needs, what is already verified on this
/// device and how much of the quota is used. Downloading is a deliberate tap;
/// the sheet never starts on its own, and a failed update keeps the previous
/// release readable.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/library_downloads.dart';
import '../domain/study_downloads.dart';

String downloadSizeText(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final double kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
  final double mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
  return '${(mb / 1024).toStringAsFixed(1)} GB';
}

class SubjectDownloadsSheet extends StatefulWidget {
  const SubjectDownloadsSheet({super.key, required this.subjectId});

  final String subjectId;

  static Future<void> show(BuildContext context, String subjectId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) =>
          SubjectDownloadsSheet(subjectId: subjectId),
    );
  }

  @override
  State<SubjectDownloadsSheet> createState() => _SubjectDownloadsSheetState();
}

class _SubjectDownloadsSheetState extends State<SubjectDownloadsSheet> {
  late Future<_DownloadPlan> _future = _load();
  String? _message;

  Future<_DownloadPlan> _load() async {
    final LibraryDownloads downloads = context.services.studyDownloads;
    final SubjectDownloadStatus status = await downloads.statusFor(
      widget.subjectId,
    );
    try {
      final LibraryDownloadManifest manifest = await downloads.manifestFor(
        widget.subjectId,
      );
      return _DownloadPlan(status: status, manifest: manifest);
    } on AppFailure {
      return _DownloadPlan(status: status, manifest: null);
    }
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _download() async {
    final LibraryDownloads downloads = context.services.studyDownloads;
    setState(() => _message = null);
    try {
      await downloads.downloadSubject(widget.subjectId);
      if (!mounted) return;
      setState(() => _message = context.l10n.downloadsDone);
    } on DownloadQuotaExceeded {
      if (!mounted) return;
      setState(() => _message = context.l10n.downloadsQuotaExceeded);
    } on DownloadFailed {
      if (!mounted) return;
      setState(() => _message = context.l10n.downloadsFailed);
    } on AppFailure catch (error) {
      if (!mounted) return;
      setState(() => _message = failureMessage(context.l10n, error));
    }
    if (mounted) _reload();
  }

  Future<void> _remove() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        content: Text(context.l10n.downloadsRemoveConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.downloadsRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.services.studyDownloads.removeSubject(widget.subjectId);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final LibraryDownloads downloads = context.services.studyDownloads;
    return AnimatedBuilder(
      animation: downloads,
      builder: (BuildContext context, Widget? _) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: FutureBuilder<_DownloadPlan>(
              future: _future,
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<_DownloadPlan> snapshot,
                  ) {
                    final _DownloadPlan? plan = snapshot.data;
                    if (plan == null) {
                      return const SizedBox(
                        height: 160,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return _content(context, downloads, plan);
                  },
            ),
          ),
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    LibraryDownloads downloads,
    _DownloadPlan plan,
  ) {
    final LibraryDownloadManifest? manifest = plan.manifest;
    final SubjectDownloadStatus status = plan.status;
    final bool busy = downloads.isBusy(widget.subjectId);
    final DownloadProgress? progress = downloads.progressFor(widget.subjectId);
    final bool hasData = status.assetCount > 0;
    final bool updateAvailable =
        manifest != null &&
        status.releaseId != null &&
        status.releaseId != manifest.releaseId;
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final double quotaRatio = downloads.quotaBytes == 0
        ? 0
        : downloads.usedBytes / downloads.quotaBytes;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(context.l10n.downloadsTitle, style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(context.l10n.downloadsHint, style: muted),
          const SizedBox(height: AppSpacing.sm),
          Text(context.l10n.downloadsTextReady, style: muted),
          const SizedBox(height: AppSpacing.xs),
          if (manifest == null)
            Text(context.l10n.downloadsFailed, style: muted)
          else
            Text(
              context.l10n.downloadsIncluded(
                manifest.assets.length,
                downloadSizeText(manifest.totalBytes),
              ),
              style: muted,
            ),
          const SizedBox(height: AppSpacing.xxs),
          if (hasData)
            Text(
              context.l10n.downloadsIncluded(
                status.assetCount,
                downloadSizeText(status.bytes),
              ),
              style: muted,
            )
          else
            Text(context.l10n.downloadsNone, style: muted),
          if (updateAvailable) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.downloadsUpdateAvailable,
              style: muted?.copyWith(color: context.scheme.primary),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: busy ? progress?.ratio : quotaRatio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: context.scheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            context.l10n.downloadsQuota(
              downloadSizeText(downloads.usedBytes),
              downloadSizeText(downloads.quotaBytes),
            ),
            style: muted,
          ),
          if (busy && progress != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.downloadsProgress(
                context.fmt.integer(progress.doneAssets),
                context.fmt.integer(progress.totalAssets),
              ),
              style: muted,
            ),
          ],
          if (_message != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _message!,
              style: muted?.copyWith(color: context.scheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: busy
                ? context.l10n.downloadsBusy
                : updateAvailable
                ? context.l10n.downloadsUpdate
                : context.l10n.downloadsDownload,
            icon: Icons.download_for_offline_outlined,
            isLoading: busy,
            onPressed: busy || manifest == null ? null : _download,
          ),
          if (hasData) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            SecondaryButton(
              label: context.l10n.downloadsRemove,
              icon: Icons.delete_outline,
              onPressed: busy ? null : _remove,
            ),
          ],
        ],
      ),
    );
  }
}

class _DownloadPlan {
  const _DownloadPlan({required this.status, required this.manifest});

  final SubjectDownloadStatus status;
  final LibraryDownloadManifest? manifest;
}
