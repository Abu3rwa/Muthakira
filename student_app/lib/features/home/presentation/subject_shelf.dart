/// The home subject shelf: horizontal typographic covers drawn from the real
/// published library. An empty library is stated honestly, never faked.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../../subjects/domain/study_entities.dart';
import '../../subjects/domain/study_library_sync.dart';
import '../../subjects/presentation/study_ui.dart';

class SubjectShelf extends StatefulWidget {
  const SubjectShelf({super.key});

  @override
  State<SubjectShelf> createState() => _SubjectShelfState();
}

class _SubjectShelfState extends State<SubjectShelf> {
  late Future<List<Subject>> _future = context.studyLibrary.listSubjects();
  bool _started = false;
  bool _syncing = false;
  bool _stale = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Home is where most students start, so the school feed is refreshed here
    // too: an unpublished subject must leave the device without a detour to
    // the subjects hub.
    unawaited(_sync());
  }

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final LibrarySyncResult result = await context.studyLibrary.syncLibrary();
      if (!mounted) return;
      setState(() {
        _syncing = false;
        _stale = false;
        if (result.changed) {
          _future = context.studyLibrary.listSubjects();
        }
      });
    } on Object {
      if (!mounted) return;
      // A failed check is not an empty library: keep the saved shelf and say
      // that this copy may be out of date.
      setState(() {
        _syncing = false;
        _stale = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.l10n.shelfTitle,
                style: context.text.titleMedium,
              ),
            ),
            TextButton(
              onPressed: () => context.push(Routes.subjects),
              child: Text(context.l10n.seeAll),
            ),
          ],
        ),
        if (_stale) ...<Widget>[
          _ShelfStaleNotice(
            text: context.l10n.subjectsSyncStale,
            onRetry: _syncing ? null : _sync,
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.xxs),
        FutureBuilder<List<Subject>>(
          future: _future,
          builder:
              (BuildContext context, AsyncSnapshot<List<Subject>> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 190,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final List<Subject> subjects =
                    snapshot.data ?? const <Subject>[];
                if (subjects.isEmpty) return const _ShelfEmpty();
                return SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: subjects.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (BuildContext context, int index) {
                      final Subject subject = subjects[index];
                      return SubjectCover(
                        subject: subject,
                        onTap: () => context.push(Routes.subject(subject.id)),
                      );
                    },
                  ),
                );
              },
        ),
      ],
    );
  }
}

/// A compact "this copy may be out of date" line: the shelf keeps whatever the
/// device already had, and the retry is one tap away.
class _ShelfStaleNotice extends StatelessWidget {
  const _ShelfStaleNotice({required this.text, required this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm,
        AppSpacing.xxs,
        0,
        AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: AppRadii.cardAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: context.scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
          // An icon, not a labelled button: the Arabic retry label overflows a
          // 320dp shelf at large text sizes.
          IconButton(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: context.l10n.retry,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ShelfEmpty extends StatelessWidget {
  const _ShelfEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerLow,
        borderRadius: AppRadii.cardAll,
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.library_books_outlined,
                color: context.scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.l10n.subjectsEmpty,
                  style: context.text.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            context.l10n.subjectsEntryHint,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => context.push(Routes.subjects),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(context.l10n.subjectsTitle),
            ),
          ),
        ],
      ),
    );
  }
}

/// One typographic cover: the subject name in large Naskh on its pastel family
/// tint, a single small motif, and the class line. No imagery is invented.
class SubjectCover extends StatelessWidget {
  const SubjectCover({super.key, required this.subject, required this.onTap});

  final Subject subject;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final SubjectTint tint = subjectTintFor(subject);
    final Color background = tint.background(brightness);
    final Color ink = tint.ink(brightness);
    final String meta = <String>[
      subjectClassLabel(context, subject.classLevel),
      if (subjectStreamLabel(context, subject.stream).isNotEmpty)
        subjectStreamLabel(context, subject.stream),
    ].join(' · ');
    return SizedBox(
      width: 150,
      height: 190,
      child: Material(
        color: background,
        borderRadius: AppRadii.cardAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                top: -30,
                end: -30,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ink.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(subjectIcon(subject.iconKey), size: 22, color: ink),
                    const SizedBox(height: AppSpacing.xs),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: ContentText(
                          subject.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppType.readingFamily,
                            fontSize: 23,
                            height: 1.4,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelSmall?.copyWith(
                        color: ink.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
