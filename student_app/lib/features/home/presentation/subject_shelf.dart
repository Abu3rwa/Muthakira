/// The home subject shelf: syncs the school library, states honestly when the
/// copy may be stale, and renders the published subjects as bound books.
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
import '../../subjects/domain/study_repository.dart';
import '../../subjects/presentation/study_ui.dart';
import 'manuscript_style.dart';
import 'subject_books.dart';

class SubjectShelf extends StatefulWidget {
  const SubjectShelf({super.key});

  @override
  State<SubjectShelf> createState() => SubjectShelfState();
}

class SubjectShelfState extends State<SubjectShelf> {
  late Future<List<SubjectBookData>> _future = _load();
  bool _started = false;
  bool _syncing = false;
  bool _stale = false;
  Object? _lastFailure;

  Future<List<SubjectBookData>> _load() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final List<Subject> subjects = await library.listSubjects();
    final List<SubjectBookData> books = <SubjectBookData>[];
    for (final Subject subject in subjects) {
      books.add(
        SubjectBookData(
          subject: subject,
          stats: await library.statsFor(subject.id),
        ),
      );
    }
    return books;
  }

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

  /// Pull-to-refresh entry point from the home screen: reload the local rows,
  /// then check the school feed.
  Future<void> refresh() async {
    setState(() {
      _future = _load();
    });
    await _sync();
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
        _lastFailure = null;
        if (result.changed) {
          _future = _load();
        }
      });
    } on Object catch (error) {
      if (!mounted) return;
      // A failed check is not an empty library: keep the saved shelf and say
      // that this copy may be out of date.
      setState(() {
        _syncing = false;
        _stale = true;
        _lastFailure = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.md,
            end: AppSpacing.md,
          ),
          child: ManuscriptSectionHeader(
            title: context.l10n.shelfTitle,
            actionLabel: context.l10n.seeAll,
            onAction: () => context.go(Routes.subjects),
          ),
        ),
        if (_stale)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.md,
              end: AppSpacing.md,
              bottom: AppSpacing.xs,
            ),
            child: _ShelfStaleLine(
              text: context.l10n.subjectsSyncStale,
              detail: _lastFailure == null
                  ? null
                  : studySyncCause(context.l10n, _lastFailure!),
              onRetry: _syncing ? null : _sync,
            ),
          ),
        FutureBuilder<List<SubjectBookData>>(
          future: _future,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<SubjectBookData>> snapshot,
              ) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 140,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final List<SubjectBookData> books =
                    snapshot.data ?? const <SubjectBookData>[];
                if (books.isEmpty) return const _ShelfEmpty();
                return SubjectBooks(
                  books: books,
                  onOpen: (Subject subject) =>
                      context.push(Routes.subject(subject.id)),
                );
              },
        ),
      ],
    );
  }
}

/// One quiet "this copy may be out of date" line, with the retry one tap away.
class _ShelfStaleLine extends StatelessWidget {
  const _ShelfStaleLine({
    required this.text,
    required this.onRetry,
    this.detail,
  });

  final String text;
  final String? detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return Row(
      children: <Widget>[
        Icon(Icons.cloud_off_outlined, size: 14, color: colors.inkMuted),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                text,
                style: context.text.bodySmall?.copyWith(
                  fontSize: 12,
                  color: colors.inkMuted,
                  height: 1.4,
                ),
              ),
              if (detail != null)
                Text(
                  detail!,
                  style: context.text.labelSmall?.copyWith(
                    color: colors.inkFaint,
                    height: 1.3,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 20),
          tooltip: context.l10n.retry,
          color: colors.inkMuted,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// Empty library: one quiet line and a way to the subjects hub. No panel.
class _ShelfEmpty extends StatelessWidget {
  const _ShelfEmpty();

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        end: AppSpacing.md,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            context.l10n.subjectsEmpty,
            style: context.text.bodySmall?.copyWith(color: colors.inkMuted),
          ),
          TextButton(
            onPressed: () => context.go(Routes.subjects),
            child: Text(context.l10n.subjectsTitle),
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
