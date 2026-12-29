import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/directional_chevron.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/states.dart';
import '../domain/activity_models.dart';
import '../domain/activity_repository.dart';
import 'activity_format.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key, this.subjectId});

  final String? subjectId;

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final ScrollController _scroll = ScrollController();
  List<ActivitySubject> _subjects = const <ActivitySubject>[];
  List<Activity> _items = const <Activity>[];
  String? _selected;
  int _request = 0;
  int _nextSkip = 0;
  int _total = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  bool _subjectsLoading = false;
  bool _owned = false;
  bool _ownedFallback = false;
  ActivityDeviceBinding? _binding;
  String? _deviceId;
  AppFailure? _failure;
  AppFailure? _moreFailure;
  AppFailure? _subjectsFailure;

  bool get _scoped => widget.subjectId != null;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant ActivitiesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subjectId != widget.subjectId) {
      _selected = null;
      _subjects = const <ActivitySubject>[];
      _items = const <Activity>[];
      _subjectsFailure = null;
      _start();
    }
  }

  void _start() {
    unawaited(_syncPending());
    if (_scoped) {
      _selected = widget.subjectId;
      _subjectsLoading = false;
      unawaited(_load());
    } else {
      unawaited(_loadSubjects());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _remember(String key) async {
    bool saved;
    try {
      saved = await context.services.prefs.setActivitySubject(key);
    } on Exception {
      saved = false;
    }
    if (!saved && mounted && _selected == key) {
      context.snack(context.l10n.activitiesSelectionNotSaved);
    }
  }

  Future<void> _loadSubjects({bool refresh = false}) async {
    final int request = ++_request;
    setState(() {
      _subjectsLoading = true;
      _subjectsFailure = null;
      _failure = null;
      _moreFailure = null;
      _loadingMore = false;
    });
    try {
      final List<ActivitySubject> subjects = <ActivitySubject>[
        ...await context.activities.subjects(),
      ];
      if (!mounted || request != _request) return;
      if (!subjects.any((ActivitySubject subject) => subject.id == null)) {
        subjects.add(const ActivitySubject());
      }
      final String? preferred =
          _selected ?? context.services.prefs.activitySubject;
      final String selected =
          subjects.any((ActivitySubject s) => s.key == preferred)
          ? preferred!
          : subjects.first.key;
      final bool sameSubject = selected == _selected;
      if (!sameSubject && _scroll.hasClients) _scroll.jumpTo(0);
      setState(() {
        _subjects = subjects;
        _selected = selected;
        _subjectsLoading = false;
      });
      unawaited(_remember(selected));
      await _load(keepItems: refresh && sameSubject);
    } on AppFailure catch (failure) {
      if (!mounted || request != _request) return;
      setState(() {
        _subjectsLoading = false;
        _loading = false;
        _subjectsFailure = failure;
      });
    }
  }

  Future<void> _load({bool more = false, bool keepItems = false}) async {
    if (_selected == null) return;
    if (more && (_loading || _loadingMore || _subjectsLoading || !_hasMore)) {
      return;
    }
    final int request = ++_request;
    final String selected = _selected!;
    final int skip = more ? _nextSkip : 0;
    setState(() {
      if (more) {
        _loadingMore = true;
        _moreFailure = null;
      } else {
        _loading = true;
        _loadingMore = false;
        _failure = null;
        _moreFailure = null;
        if (!keepItems) {
          _items = const <Activity>[];
          _hasMore = false;
          _total = 0;
        }
      }
    });
    try {
      final ActivityPage page = await context.activities.listActivities(
        subjectId: selected == 'general' ? null : selected,
        general: selected == 'general',
        skip: skip,
      );
      if (!mounted || request != _request) return;
      setState(() {
        final Map<String, Activity> unique = <String, Activity>{
          if (more)
            for (final Activity item in _items) item.id: item,
          for (final Activity item in page.items) item.id: item,
        };
        _items = unique.values.toList(growable: false);
        _total = page.total;
        _nextSkip = page.nextSkip;
        _hasMore = page.hasMore;
        _loading = false;
        _loadingMore = false;
      });
      unawaited(_loadDeviceIfNeeded());
    } on AppFailure catch (failure) {
      if (!mounted || request != _request) return;
      setState(() {
        if (more) {
          _moreFailure = failure;
        } else {
          _failure = failure;
        }
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  /// Lists pass no device id, so an active purchase reads as unlocked on every
  /// phone. Compare the account's approved phone with this one to show the
  /// honest state. The server remains the only authority; a failed check keeps
  /// its reported badge rather than guessing.
  Future<void> _loadDeviceIfNeeded() async {
    final bool needs = _items.any(
      (Activity activity) => activity.access.isPaid && activity.access.isUnlocked,
    );
    if (!needs || _binding != null || _deviceId != null) return;
    try {
      final String? known = context.activities.knownDeviceId();
      if (known == null) {
        final ActivityDeviceRegistration registration =
            await context.activities.ensureDevice();
        if (!mounted) return;
        setState(() {
          _deviceId = registration.deviceId;
          _binding = registration.binding;
        });
        return;
      }
      final ActivityDeviceBinding binding = await context.activities
          .deviceBinding();
      if (!mounted) return;
      setState(() {
        _deviceId = known;
        _binding = binding;
      });
    } on AppFailure {
      // Keep the server-reported badge; opening the activity re-checks.
    }
  }

  Future<void> _syncPending() async {
    final vault = context.services.activitiesVault;
    final ActivitiesRepository repository = context.activities;
    try {
      final drafts = await vault.pendingSync();
      if (drafts.isEmpty) return;
      final List<ActivitySyncItem> results = await repository.syncAttempts(
        drafts.take(20).toList(growable: false),
      );
      final Set<String> accepted = <String>{
        for (final ActivitySyncItem item in results)
          if (item.accepted) item.clientAttemptId,
      };
      if (accepted.isNotEmpty) {
        await vault.clearSynced(accepted);
      }
    } on AppFailure {
      // Retried on the next successful open; nothing is lost meanwhile.
    }
  }

  Future<void> _loadOwned({bool more = false}) async {
    if (more && (_loading || _loadingMore || !_hasMore)) return;
    final int request = ++_request;
    setState(() {
      if (more) {
        _loadingMore = true;
        _moreFailure = null;
      } else {
        _loading = true;
        _loadingMore = false;
        _failure = null;
        _moreFailure = null;
        _ownedFallback = false;
        _items = const <Activity>[];
        _total = 0;
        _hasMore = false;
      }
    });
    try {
      final ActivityPage page = await context.activities.ownedActivities(
        skip: more ? _nextSkip : 0,
      );
      if (!mounted || request != _request) return;
      setState(() {
        final Map<String, Activity> unique = <String, Activity>{
          if (more)
            for (final Activity item in _items) item.id: item,
          for (final Activity item in page.items) item.id: item,
        };
        _items = unique.values.toList(growable: false);
        _total = page.total;
        _nextSkip = page.nextSkip;
        _hasMore = page.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } on AppFailure catch (failure) {
      if (!mounted || request != _request) return;
      if (!more) {
        final ActivityPage? offline = await _downloadedPage();
        if (!mounted || request != _request) return;
        if (offline != null) {
          setState(() {
            _items = offline.items;
            _total = offline.total;
            _hasMore = false;
            _ownedFallback = true;
            _loading = false;
          });
          return;
        }
      }
      setState(() {
        if (more) {
          _moreFailure = failure;
        } else {
          _failure = failure;
        }
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  /// Owned activities stay reachable offline from their saved copies.
  Future<ActivityPage?> _downloadedPage() async {
    try {
      final downloads = await context.services.activitiesVault.downloads();
      final List<Activity> items = <Activity>[
        for (final download in downloads)
          if (download.activity.access.isPaid) download.activity,
      ];
      if (items.isEmpty) return null;
      return ActivityPage(items: items, total: items.length);
    } on Object {
      return null;
    }
  }

  void _setOwned(bool value) {
    if (value == _owned) return;
    setState(() {
      _owned = value;
      _items = const <Activity>[];
      _total = 0;
      _hasMore = false;
      _failure = null;
      _moreFailure = null;
      _ownedFallback = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (value) {
      unawaited(_loadOwned());
    } else {
      unawaited(_load());
    }
  }

  void _select(String? value) {
    if (value == null || value == _selected) return;
    setState(() {
      _selected = value;
      _owned = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    unawaited(_remember(value));
    unawaited(_load());
  }

  Future<void> _refresh() => _owned
      ? _loadOwned()
      : (_scoped ? _load(keepItems: true) : _loadSubjects(refresh: true));

  void _retry() {
    if (_owned) {
      unawaited(_loadOwned());
    } else {
      unawaited(_load(keepItems: true));
    }
  }

  /// Lists omit the phone, so the server reports every active purchase as
  /// unlocked. Only a confirmed different approved phone turns that into the
  /// honest "other phone" state; a failed check never changes the badge.
  String _effectiveState(Activity activity) {
    final ActivityAccess access = activity.access;
    if (access.isUnlocked && _deviceId != null && _binding != null) {
      final String? active = _binding!.activeDeviceId;
      if (active != null && active != _deviceId) {
        return ActivityAccessState.otherDevice;
      }
    }
    return access.state;
  }

  String _accessNote(Activity activity, String state) {
    final ActivityAccess access = activity.access;
    switch (state) {
      case ActivityAccessState.locked:
        final int? days = access.durationDays;
        if (access.priceCredits <= 0 || days == null) return '';
        return context.l10n.activityLockedNote(
          context.fmt.integer(access.priceCredits),
          context.fmt.integer(days),
        );
      case ActivityAccessState.unlocked:
        final DateTime? until = access.expiresAt;
        return until == null
            ? ''
            : context.l10n.activityUnlockedNote(context.fmt.date(until));
      case ActivityAccessState.expired:
        final DateTime? ended = access.expiresAt;
        return ended == null
            ? ''
            : context.l10n.activityExpiredNote(context.fmt.date(ended));
      case ActivityAccessState.otherDevice:
        return context.l10n.activityOtherDeviceNote;
      case ActivityAccessState.unavailable:
        return context.l10n.activityUnavailableNote;
    }
    return '';
  }

  String _subjectLabel(ActivitySubject subject) {
    if (subject.id == null) return context.l10n.activitiesGeneral;
    final bool duplicate =
        _subjects.where((ActivitySubject s) => s.name == subject.name).length >
        1;
    return <String>[
      subject.name!,
      if (duplicate && subject.classLevel != null) subject.classLevel!,
      if (duplicate && subject.academicYear != null) subject.academicYear!,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final double gutter = AppSpacing.gutterOf(context);
    return AppPage(
      title: context.l10n.activitiesTitle,
      actions: <Widget>[
        IconButton(
          tooltip: context.l10n.activitiesRefresh,
          onPressed: _loading || _subjectsLoading ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        children: <Widget>[
          if (!_scoped && !_owned && _subjects.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.sm,
                gutter,
                AppSpacing.sm,
              ),
              child: DropdownButtonFormField<String>(
                key: const ValueKey<String>('activity-subject-picker'),
                value: _selected,
                isExpanded: true,
                menuMaxHeight: MediaQuery.sizeOf(context).height * 0.6,
                decoration: InputDecoration(
                  labelText: context.l10n.subject,
                  prefixIcon: const Icon(Icons.menu_book_outlined),
                ),
                selectedItemBuilder: (BuildContext context) => <Widget>[
                  for (final ActivitySubject subject in _subjects)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _subjectLabel(subject),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                items: <DropdownMenuItem<String>>[
                  for (final ActivitySubject subject in _subjects)
                    DropdownMenuItem<String>(
                      value: subject.key,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(_subjectLabel(subject)),
                      ),
                    ),
                ],
                onChanged: _subjectsLoading ? null : _select,
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              gutter,
              _scoped || _owned || _subjects.isEmpty ? AppSpacing.sm : 0,
              gutter,
              AppSpacing.sm,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilterChip(
                key: const ValueKey<String>('activity-owned-filter'),
                selected: _owned,
                onSelected: _setOwned,
                avatar: const Icon(Icons.lock_open_rounded, size: 18),
                label: Text(context.l10n.activityMyUnlocked),
              ),
            ),
          ),
          if ((_loading || _subjectsLoading) && _items.isNotEmpty)
            LinearProgressIndicator(semanticsLabel: context.l10n.loading),
          Expanded(child: _body(gutter)),
        ],
      ),
    );
  }

  Widget _body(double gutter) {
    if ((_subjectsLoading && _subjects.isEmpty) ||
        (_loading && _items.isEmpty)) {
      return Semantics(
        label: context.l10n.loading,
        child: const SkeletonList(count: 4),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          if (_ownedFallback)
            const SliverToBoxAdapter(child: OfflineBanner()),
          if (_subjectsFailure != null)
            SliverToBoxAdapter(
              child: _items.isEmpty
                  ? ErrorView(
                      failure: _subjectsFailure!,
                      onRetry: () => _loadSubjects(refresh: true),
                    )
                  : _ActivityLoadError(
                      failure: _subjectsFailure!,
                      onRetry: () => _loadSubjects(refresh: true),
                    ),
            ),
          if (_failure != null)
            SliverToBoxAdapter(
              child: _items.isEmpty
                  ? ErrorView(
                      failure: _failure!,
                      onRetry: _retry,
                    )
                  : _ActivityLoadError(
                      failure: _failure!,
                      onRetry: _retry,
                    ),
            ),
          if (_items.isEmpty && _failure == null && _subjectsFailure == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                title: _owned
                    ? context.l10n.activityMyUnlocked
                    : context.l10n.activitiesEmpty,
                message: _owned
                    ? context.l10n.activityMyUnlockedEmpty
                    : (_scoped || _subjects.length > 1
                          ? context.l10n.activitiesSubjectEmptyHint
                          : context.l10n.activitiesEmptyHint),
                icon: _owned
                    ? Icons.lock_open_rounded
                    : Icons.widgets_outlined,
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            sliver: SliverList.builder(
              itemCount: _items.length,
              itemBuilder: (BuildContext context, int index) {
                final Activity activity = _items[index];
                final String state = _effectiveState(activity);
                return Padding(
                  key: ValueKey<String>(activity.id),
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _ActivityCard(
                    activity: activity,
                    state: state,
                    secondary: _accessNote(activity, state),
                    onTap: () =>
                        context.push<void>(Routes.activityOf(activity.id)),
                  ),
                );
              },
            ),
          ),
          if (_items.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.sm,
                  gutter,
                  AppSpacing.xl,
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      context.l10n.activitiesLoaded(
                        context.fmt.integer(_items.length),
                        context.fmt.integer(_total),
                      ),
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                    if (_moreFailure != null)
                      _ActivityLoadError(
                        failure: _moreFailure!,
                        onRetry: () => _load(more: true),
                      ),
                    if (_loadingMore)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(
                          semanticsLabel: context.l10n.loading,
                        ),
                      )
                    else if (_hasMore && _moreFailure == null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: OutlinedButton.icon(
                          onPressed:
                              _loading ||
                                  _subjectsLoading ||
                                  _failure != null ||
                                  _subjectsFailure != null
                              ? null
                              : () => _load(more: true),
                          icon: const Icon(Icons.expand_more_rounded),
                          label: Text(context.l10n.activitiesLoadMore),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityLoadError extends StatelessWidget {
  const _ActivityLoadError({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              failure.code == ErrorCodes.validationError
                  ? context.l10n.errorUnknown
                  : failureMessage(context.l10n, failure),
              style: context.text.bodyMedium?.copyWith(
                color: context.scheme.error,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          IconButton(
            tooltip: context.l10n.retry,
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    ),
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.state,
    required this.secondary,
    required this.onTap,
  });

  final Activity activity;
  final String state;
  final String secondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    final String meta = <String>[
      activityKindLabel(context, activity.kind),
      if (activity.minutes != null)
        context.l10n.activityMinutes(context.fmt.integer(activity.minutes!)),
      context.l10n.activitiesSize(
        activitySizeLabel(context, activity.htmlBytes),
      ),
    ].join(' · ');
    final String subject = activity.isGeneral
        ? context.l10n.activitiesGeneral
        : activity.subjectName!;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Icon(
                  activityKindIcon(activity.kind),
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      activity.title,
                      style: context.text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subject,
                      style: context.text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _AccessBadge(state: state),
                        Text(
                          meta,
                          style: context.text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (activity.isConnected)
                          Icon(
                            Icons.cloud_done_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                    if (secondary.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        secondary,
                        style: context.text.bodySmall?.copyWith(
                          color: state == ActivityAccessState.unlocked
                              ? scheme.primary
                              : scheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              DirectionalChevron(color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessBadge extends StatelessWidget {
  const _AccessBadge({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    final (String label, IconData icon, Color background, Color foreground) =
        switch (state) {
          ActivityAccessState.locked => (
            context.l10n.activityBadgeLocked,
            Icons.lock_outline_rounded,
            scheme.tertiaryContainer,
            scheme.onTertiaryContainer,
          ),
          ActivityAccessState.unlocked => (
            context.l10n.activityBadgeUnlocked,
            Icons.lock_open_rounded,
            scheme.secondaryContainer,
            scheme.onSecondaryContainer,
          ),
          ActivityAccessState.expired => (
            context.l10n.activityBadgeExpired,
            Icons.timer_off_outlined,
            scheme.errorContainer,
            scheme.onErrorContainer,
          ),
          ActivityAccessState.otherDevice => (
            context.l10n.activityBadgeOtherDevice,
            Icons.smartphone_outlined,
            scheme.errorContainer,
            scheme.onErrorContainer,
          ),
          ActivityAccessState.unavailable => (
            context.l10n.activityBadgeUnavailable,
            Icons.block_outlined,
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          ),
          _ => (
            context.l10n.activityBadgeFree,
            Icons.check_circle_outline,
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          ),
        };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
