/// The shelf: every published subject as a bound book on its class plank,
/// with an honest review ribbon and the local study counts underneath.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/theme/manuscript.dart';
import '../../../shared/manuscript/book_cover.dart';
import '../../../shared/manuscript/gold_progress.dart';
import '../../../shared/manuscript/library_top_bar.dart';
import '../../../shared/manuscript/section_rule.dart';
import '../../../shared/manuscript/shelf_plank.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/study_entities.dart';
import '../domain/study_library_sync.dart';
import '../domain/study_repository.dart';
import 'study_ui.dart';

class _HubEntry {
  const _HubEntry(this.subject, this.stats);

  final Subject subject;
  final SubjectStats stats;
}

class _HubData {
  const _HubData(this.entries);

  final List<_HubEntry> entries;

  int get dueCards =>
      entries.fold(0, (int sum, _HubEntry entry) => sum + entry.stats.dueCards);
  int get newCards =>
      entries.fold(0, (int sum, _HubEntry entry) => sum + entry.stats.newCards);

  /// Subjects that actually have cards waiting; the ribbon never inflates it.
  int get reviewSubjects => entries
      .where(
        (_HubEntry entry) =>
            entry.stats.dueCards > 0 || entry.stats.newCards > 0,
      )
      .length;
}

class SubjectsHubScreen extends StatefulWidget {
  const SubjectsHubScreen({super.key});

  @override
  State<SubjectsHubScreen> createState() => _SubjectsHubScreenState();
}

class _SubjectsHubScreenState extends State<SubjectsHubScreen> {
  late Future<_HubData> _future = _load();
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;
  int _subjectCount = 0;
  bool _syncedOnce = false;
  bool _syncing = false;
  bool _syncFailed = false;
  bool _hasSynced = false;
  Object? _lastFailure;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_HubData> _load() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final List<Subject> subjects = await library.listSubjects();
    final List<_HubEntry> entries = <_HubEntry>[];
    for (final Subject subject in subjects) {
      entries.add(_HubEntry(subject, await library.statsFor(subject.id)));
    }
    if (mounted && _subjectCount != subjects.length) {
      setState(() => _subjectCount = subjects.length);
    }
    return _HubData(entries);
  }

  void _reload() => setState(() {
    _future = _load();
  });

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) _search.clear();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_syncedOnce) return;
    _syncedOnce = true;
    unawaited(_sync(silent: true));
  }

  Future<void> _sync({required bool silent}) async {
    if (_syncing) return;
    final StudyLibraryRepository library = context.studyLibrary;
    setState(() => _syncing = true);
    try {
      final LibrarySyncResult result = await library.syncLibrary();
      if (!mounted) return;
      setState(() {
        _hasSynced = true;
        _syncFailed = false;
        _lastFailure = null;
      });
      if (result.changed) _reload();
      if (!silent) {
        context.snack(
          result.changed
              ? context.l10n.subjectsSynced
              : context.l10n.subjectsUpToDate,
        );
      }
    } on Object catch (error) {
      if (!mounted) return;
      // A failed check is not an empty school feed; the shelf says so and keeps
      // whatever the device already had.
      setState(() {
        _syncFailed = true;
        _lastFailure = error;
      });
      if (!silent) context.snack(context.l10n.subjectsSyncFailed);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _review() async {
    await context.push<void>(Routes.subjectsStudy);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return LibraryPage(
      menu: true,
      title: context.l10n.navSubjects,
      actions: <Widget>[
        if (_searchOpen)
          TopBarAction(
            icon: Icons.close_rounded,
            tooltip: context.l10n.clearSearch,
            onPressed: _toggleSearch,
          )
        else if (_subjectCount >= 6)
          TopBarAction(
            icon: Icons.search_rounded,
            tooltip: context.l10n.search,
            onPressed: _toggleSearch,
          ),
      ],
      child: FutureBuilder<_HubData>(
        future: _future,
        builder: (BuildContext context, AsyncSnapshot<_HubData> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _ShelfSkeleton();
          }
          if (snapshot.hasError) {
            return EmptyView(
              title: context.l10n.errorTitle,
              message: studyFailureMessage(context.l10n, snapshot.error!),
              icon: Icons.error_outline,
              action: PrimaryButton(
                label: context.l10n.retry,
                onPressed: _reload,
                expanded: false,
              ),
            );
          }
          final _HubData data = snapshot.data ?? const _HubData(<_HubEntry>[]);
          if (data.entries.isEmpty) return _empty();
          return _shelf(data);
        },
      ),
    );
  }

  Widget _empty() {
    if (_syncing && !_hasSynced) {
      return const _ShelfSkeleton();
    }
    final ManuscriptTheme theme = context.manuscript;
    final bool failed = _syncFailed;
    final String message = failed
        ? _lastFailure == null
              ? context.l10n.subjectsSyncFailedHint
              : '${context.l10n.subjectsSyncFailedHint}\n'
                    '${studySyncCause(context.l10n, _lastFailure!)}'
        : context.l10n.subjectsEmptyHint;
    return RefreshIndicator(
      onRefresh: () => _sync(silent: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(22, 28, 22, 32),
        children: <Widget>[
          Center(
            child: Icon(
              Icons.auto_stories_outlined,
              size: 44,
              color: theme.goldDeep,
            ),
          ),
          const SizedBox(height: 18),
          const ShelfPlank(),
          const SizedBox(height: 10),
          const ShelfPlank(),
          const SizedBox(height: 24),
          Text(
            failed
                ? context.l10n.subjectsSyncFailedTitle
                : context.l10n.subjectsEmpty,
            textAlign: TextAlign.center,
            style: theme.screenTitle.copyWith(color: theme.ink),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.meta.copyWith(fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: failed
                ? context.l10n.retry
                : context.l10n.subjectsRefresh,
            icon: Icons.refresh_rounded,
            isLoading: _syncing,
            onPressed: _syncing ? null : () => _sync(silent: false),
          ),
          const SizedBox(height: 24),
          const _PrivateNote(),
        ],
      ),
    );
  }

  Widget _shelf(_HubData data) {
    final String query = _search.text.trim().toLowerCase();
    final List<_HubEntry> visible = query.isEmpty
        ? data.entries
        : data.entries
              .where(
                (_HubEntry entry) =>
                    entry.subject.name.toLowerCase().contains(query),
              )
              .toList(growable: false);
    final String own = classLevelFromProfile(context.auth.profile?.classLevel);
    final Map<String, List<_HubEntry>> groups = <String, List<_HubEntry>>{};
    for (final _HubEntry entry in visible) {
      groups
          .putIfAbsent(entry.subject.classLevel, () => <_HubEntry>[])
          .add(entry);
    }
    final List<String> levels = groups.keys.toList()
      ..sort((String a, String b) {
        if (a == b) return 0;
        if (a == own) return -1;
        if (b == own) return 1;
        return a.compareTo(b);
      });
    return RefreshIndicator(
      onRefresh: () => _sync(silent: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(22, 4, 22, 32),
        children: <Widget>[
          if (_searchOpen) ...<Widget>[
            const SizedBox(height: 10),
            _SearchField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              onClear: () {
                _search.clear();
                setState(() {});
              },
            ),
          ],
          if (_syncFailed) ...<Widget>[
            const SizedBox(height: 8),
            _SyncLine(
              detail: _lastFailure == null
                  ? null
                  : studySyncCause(context.l10n, _lastFailure!),
              onRetry: _syncing ? null : () => _sync(silent: false),
            ),
          ],
          if (data.dueCards > 0 || data.newCards > 0) ...<Widget>[
            const SizedBox(height: 10),
            _ReviewRibbon(
              due: data.dueCards,
              fresh: data.newCards,
              from: data.reviewSubjects,
              onReview: _review,
            ),
          ],
          if (visible.isEmpty)
            const _NoMatches()
          else
            for (final String level in levels) ...<Widget>[
              const SizedBox(height: 18),
              SectionRule(
                title: _shelfTitle(context, level),
                meta: context.l10n.subjectsCount(groups[level]!.length),
              ),
              const SizedBox(height: 16),
              _ShelfRow(entries: groups[level]!),
            ],
          const SizedBox(height: 24),
          const _PrivateNote(),
        ],
      ),
    );
  }

  String _shelfTitle(BuildContext context, String level) {
    final String label = subjectClassLabel(context, level);
    return label.isEmpty ? context.l10n.navSubjects : context.l10n.shelfOf(label);
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({required this.entries});

  final List<_HubEntry> entries;

  @override
  Widget build(BuildContext context) {
    final int columns = MediaQuery.sizeOf(context).width >= 600 ? 3 : 2;
    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < entries.length; start += columns) {
      final List<_HubEntry> row = entries.sublist(
        start,
        start + columns > entries.length ? entries.length : start + columns,
      );
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int i = 0; i < columns; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 14),
              Expanded(
                child: i < row.length
                    ? _ShelfBook(entry: row[i])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
      if (start + columns < entries.length) {
        rows.add(const SizedBox(height: 26));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }
}

class _ShelfBook extends StatelessWidget {
  const _ShelfBook({required this.entry});

  static const double _width = 88;
  static const double _height = 128;

  final _HubEntry entry;

  Future<void> _open(BuildContext context) async {
    await context.push<void>(Routes.subject(entry.subject.id));
    if (context.mounted) {
      context.findAncestorStateOfType<_SubjectsHubScreenState>()?._reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Subject subject = entry.subject;
    final SubjectStats stats = entry.stats;
    final ManuscriptTheme theme = context.manuscript;
    final String lessons = context.l10n.subjectsLessonCount(stats.lessons);
    final String percent = context.l10n.completedPercent(
      context.fmt.integer((stats.progress * 100).round()),
    );
    final List<String> parts = <String>[
      subject.name,
      lessons,
      if (stats.lessons > 0) percent,
      if (stats.dueCards > 0) context.l10n.dueShort(stats.dueCards),
    ];
    return Semantics(
      button: true,
      label: parts.join('، '),
      onTap: () => _open(context),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            BookCover(
              family: bookFamilyFor(subject),
              icon: subjectIcon(subject.iconKey),
              title: subject.name,
              size: const Size(_width, _height),
            ),
            const SizedBox(height: 6),
            const SizedBox(width: _width, child: ShelfPlank()),
            const SizedBox(height: 10),
            SizedBox(
              width: _width,
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: context.l10n.bookMeta(
                        stats.books,
                        stats.lessons,
                      ),
                    ),
                    if (stats.dueCards > 0)
                      TextSpan(
                        text: ' · ${context.l10n.dueShort(stats.dueCards)}',
                        style: TextStyle(
                          color: theme.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                style: theme.meta.copyWith(height: 1.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (stats.lessons > 0) ...<Widget>[
              const SizedBox(height: 6),
              SizedBox(
                width: _width,
                child: GoldProgress(value: stats.progress),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: true,
      textInputAction: TextInputAction.search,
      style: theme.itemTitle.copyWith(color: theme.ink),
      decoration: InputDecoration(
        hintText: context.l10n.search,
        hintStyle: theme.meta.copyWith(fontSize: 13),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 19,
          color: theme.inkMuted,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.clearSearch,
                icon: Icon(Icons.close_rounded, size: 18, color: theme.inkMuted),
                onPressed: onClear,
              ),
        filled: true,
        fillColor: theme.paperRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: border(theme.rule),
        enabledBorder: border(theme.rule),
        focusedBorder: border(theme.goldDeep, 1.5),
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.search_off_rounded,
            size: 32,
            color: theme.inkFaint,
          ),
          const SizedBox(height: 10),
          Text(
            context.l10n.subjectsNoMatches,
            textAlign: TextAlign.center,
            style: theme.meta.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ReviewRibbon extends StatelessWidget {
  const _ReviewRibbon({
    required this.due,
    required this.fresh,
    required this.from,
    required this.onReview,
  });

  final int due;
  final int fresh;
  final int from;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final bool hasDue = due > 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.paperRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.reviewBorder),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: theme.maroon,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.bookmark_rounded,
              size: 16,
              color: theme.gold,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  hasDue
                      ? context.l10n.reviewToday(due)
                      : context.l10n.reviewNew(fresh),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.itemTitle.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.reviewFrom(from),
                  style: theme.meta,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onReview,
            style: TextButton.styleFrom(
              foregroundColor: theme.accentInk,
              textStyle: theme.label.copyWith(fontWeight: FontWeight.w700),
            ),
            child: Text(context.l10n.reviewAction),
          ),
        ],
      ),
    );
  }
}

class _SyncLine extends StatelessWidget {
  const _SyncLine({required this.onRetry, this.detail});

  final String? detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Row(
      children: <Widget>[
        Icon(
          Icons.cloud_off_outlined,
          size: 15,
          color: theme.inkMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            detail == null
                ? context.l10n.subjectsSyncStale
                : '${context.l10n.subjectsSyncStale}\n$detail',
            style: theme.meta,
          ),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(foregroundColor: theme.accentInk),
          child: Text(context.l10n.retry),
        ),
      ],
    );
  }
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.rule,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
    Widget book() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 88,
          height: 128,
          decoration: BoxDecoration(
            color: theme.paperRaised,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.rule),
          ),
        ),
        const SizedBox(height: 6),
        const SizedBox(width: 88, child: ShelfPlank()),
        const SizedBox(height: 10),
        bar(74, 10),
        const SizedBox(height: 6),
        bar(52, 6),
      ],
    );
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(22, 4, 22, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 10),
          bar(120, 14),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: book()),
              const SizedBox(width: 14),
              Expanded(child: book()),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivateNote extends StatelessWidget {
  const _PrivateNote();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.lock_outline_rounded,
          size: 16,
          color: theme.inkMuted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.l10n.subjectsIntro,
            style: theme.meta.copyWith(height: 1.6),
          ),
        ),
      ],
    );
  }
}
