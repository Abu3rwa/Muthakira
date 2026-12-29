/// All cards of one subject: local search, source and schedule at a glance,
/// plus add/edit/delete. Cards arrive from the admin library sync, manual
/// editing or AI generation — never from a student-side CSV import.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/study_ai_store.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import '../domain/study_taxonomy.dart';
import 'card_editor_sheet.dart';
import 'card_generation_sheet.dart';
import 'card_preview_sheet.dart';
import 'study_ui.dart';

enum _CardFilter { all, due, fresh }

enum _CardAction { edit, delete }

class _ManagerData {
  const _ManagerData({
    required this.subject,
    required this.cards,
    required this.trees,
  });

  final Subject subject;
  final List<CardWithState> cards;
  final List<BookTree> trees;
}

class CardManagerScreen extends StatefulWidget {
  const CardManagerScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  State<CardManagerScreen> createState() => _CardManagerScreenState();
}

class _CardManagerScreenState extends State<CardManagerScreen> {
  static const Duration _searchDebounce = Duration(milliseconds: 350);

  late Future<_ManagerData> _future = _load();
  final TextEditingController _search = TextEditingController();
  Timer? _pendingSearch;
  String _query = '';
  _CardFilter _filter = _CardFilter.all;
  bool _showClear = false;
  bool _busy = false;
  String? _lessonFilter;
  String? _formatFilter;
  String? _kindFilter;

  static const String _noLesson = '__none__';

  @override
  void dispose() {
    _pendingSearch?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<_ManagerData> _load() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final StudyAiStore store = context.studyAiStore;
    final Subject? subject = await library.findSubject(widget.subjectId);
    if (subject == null) {
      throw StudyNotFoundException('subject', widget.subjectId);
    }
    return _ManagerData(
      subject: subject,
      cards: await store.cardsWithState(subject.id),
      trees: await library.treesFor(subject.id),
    );
  }

  void _reload() => setState(() {
    _future = _load();
  });

  void _onSearchChanged(String value) {
    final bool showClear = value.isNotEmpty;
    if (showClear != _showClear) {
      setState(() => _showClear = showClear);
    }
    _pendingSearch?.cancel();
    _pendingSearch = Timer(_searchDebounce, () {
      if (mounted) setState(() => _query = value);
    });
  }

  void _clearSearch() {
    _pendingSearch?.cancel();
    _search.clear();
    setState(() {
      _query = '';
      _showClear = false;
    });
  }

  List<CardWithState> _visible(List<CardWithState> cards, DateTime now) {
    final String query = _query.trim().toLowerCase();
    return cards
        .where((CardWithState item) {
          if (_filter == _CardFilter.due && !item.state.isDue(now)) {
            return false;
          }
          if (_filter == _CardFilter.fresh && !item.state.isNew) return false;
          if (_lessonFilter != null) {
            if (_lessonFilter == _noLesson) {
              if (item.card.lessonId != null) return false;
            } else if (item.card.lessonId != _lessonFilter) {
              return false;
            }
          }
          if (_formatFilter != null && item.card.studyFormat != _formatFilter) {
            return false;
          }
          if (_kindFilter != null &&
              !item.card.knowledgeKinds.contains(_kindFilter)) {
            return false;
          }
          if (query.isEmpty) return true;
          return item.card.plainFront.toLowerCase().contains(query) ||
              item.card.plainBack.toLowerCase().contains(query) ||
              item.card.plainHint.toLowerCase().contains(query) ||
              item.card.tags.any(
                (String tag) => tag.toLowerCase().contains(query),
              );
        })
        .toList(growable: false);
  }

  bool get _hasFilters =>
      _filter != _CardFilter.all ||
      _lessonFilter != null ||
      _formatFilter != null ||
      _kindFilter != null ||
      _query.trim().isNotEmpty;

  void _resetFilters() {
    _pendingSearch?.cancel();
    _search.clear();
    setState(() {
      _query = '';
      _showClear = false;
      _filter = _CardFilter.all;
      _lessonFilter = null;
      _formatFilter = null;
      _kindFilter = null;
    });
  }

  Future<void> _openEditor(_ManagerData data, {CardWithState? existing}) async {
    final bool? changed = await showCardEditor(
      context,
      subject: data.subject,
      trees: data.trees,
      existing: existing,
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openItem(_ManagerData data, CardWithState item) async {
    if (item.card.isManaged) {
      await showCardPreview(context, item: item, lessonTitle: item.lessonTitle);
      return;
    }
    await _openEditor(data, existing: item);
  }

  Future<void> _confirmDelete(CardWithState item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(context.l10n.cardDeleteTitle),
        content: Text(context.l10n.cardDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.scheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.cardDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.studyCards.deleteCard(item.card.id);
      if (!mounted) return;
      context.snack(context.l10n.cardDeletedToast);
      _reload();
    } on Object catch (error) {
      if (mounted) context.snack(studyFailureMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openStudy() async {
    await context.push<void>(Routes.studyOf(widget.subjectId));
    if (mounted) _reload();
  }

  Future<void> _generateWithAi(_ManagerData data) async {
    final int? added = await showCardGeneration(
      context,
      subject: data.subject,
      trees: data.trees,
    );
    if (added == null || !mounted) return;
    context.snack(context.l10n.cardGenAdded(added));
    _reload();
    final bool? study = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(context.l10n.cardGenTitle),
        content: Text(context.l10n.cardGenAdded(added)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.close),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.cardGenStudyNow),
          ),
        ],
      ),
    );
    if (study == true && mounted) await _openStudy();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ManagerData>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<_ManagerData> snapshot) {
        final _ManagerData? data = snapshot.data;
        return AppPage(
          title: data?.subject.name ?? context.l10n.cardsTitle,
          actions: <Widget>[
            if (data != null) ...<Widget>[
              IconButton(
                onPressed: _busy ? null : () => _generateWithAi(data),
                icon: const Icon(Icons.auto_awesome_rounded),
                tooltip: context.l10n.cardsGenerateAi,
              ),
              IconButton(
                onPressed: _busy ? null : _openStudy,
                icon: const Icon(Icons.play_arrow_rounded),
                tooltip: context.l10n.studyStart,
              ),
            ],
          ],
          floatingActionButton: data == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: _busy ? null : () => _openEditor(data),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(context.l10n.cardAdd),
                ),
          child: _body(snapshot),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<_ManagerData> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return EmptyView(
        title: context.l10n.errorTitle,
        message: snapshot.error is StudyNotFoundException
            ? context.l10n.cardsLoadFailed
            : studyFailureMessage(context.l10n, snapshot.error!),
        icon: Icons.error_outline,
        action: PrimaryButton(
          label: context.l10n.retry,
          onPressed: _reload,
          expanded: false,
        ),
      );
    }
    final _ManagerData data = snapshot.data!;
    final DateTime now = DateTime.now().toUtc();
    final List<CardWithState> visible = _visible(data.cards, now);
    final double gutter = AppSpacing.gutterOf(context);
    final Map<String, String> lessonNames = <String, String>{};
    bool hasUnassigned = false;
    for (final CardWithState item in data.cards) {
      if (item.card.lessonId == null) {
        hasUnassigned = true;
      } else {
        lessonNames[item.card.lessonId!] =
            item.lessonTitle ?? item.card.lessonId!;
      }
    }
    final List<String> formats = <String>{
      for (final CardWithState item in data.cards) item.card.studyFormat,
    }.toList()..sort();
    final List<String> kinds = <String>{
      for (final CardWithState item in data.cards) ...item.card.knowledgeKinds,
    }.toList()..sort();
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              gutter,
              AppSpacing.sm,
              gutter,
              AppSpacing.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    context.l10n.cardsSubtitle,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _search,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: context.l10n.cardsSearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: !_showClear
                          ? null
                          : IconButton(
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.clear_rounded),
                              tooltip: context.l10n.clearSearch,
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: <Widget>[
                      _filterChip(_CardFilter.all, context.l10n.cardsFilterAll),
                      _filterChip(_CardFilter.due, context.l10n.cardsFilterDue),
                      _filterChip(
                        _CardFilter.fresh,
                        context.l10n.cardsFilterNew,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _filters(
                    lessonNames: lessonNames,
                    hasUnassigned: hasUnassigned,
                    formats: formats,
                    kinds: kinds,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.cardsCountLine(
                      _hasFilters ? visible.length : data.cards.length,
                    ),
                    style: context.text.labelMedium?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (data.cards.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _noCards())
          else if (visible.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyView(
                title: context.l10n.cardsNoMatch,
                message: context.l10n.cardsNoMatchHint,
                icon: Icons.search_off_rounded,
                action: PrimaryButton(
                  label: context.l10n.cardsFilterAll,
                  onPressed: () {
                    _clearSearch();
                    setState(() => _filter = _CardFilter.all);
                  },
                  expanded: false,
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.xs,
                gutter,
                AppSpacing.xl,
              ),
              sliver: SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (BuildContext context, int index) {
                  final CardWithState item = visible[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: _CardTile(
                      item: item,
                      now: now,
                      canEdit: !item.card.isManaged,
                      onEdit: () => _openItem(data, item),
                      onDelete: () => _confirmDelete(item),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _noCards() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterOf(context),
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          EmptyView(
            title: context.l10n.cardsEmpty,
            message: context.l10n.cardsEmptyHint,
            icon: Icons.style_outlined,
          ),
          PrimaryButton(
            label: context.l10n.cardAdd,
            icon: Icons.add_rounded,
            onPressed: _busy
                ? null
                : () async {
                    final _ManagerData data = await _future;
                    if (mounted) await _openEditor(data);
                  },
          ),
        ],
      ),
    );
  }

  Widget _filterChip(_CardFilter filter, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == filter,
      onSelected: _busy
          ? null
          : (bool selected) {
              if (!selected) return;
              setState(() => _filter = filter);
            },
    );
  }

  Widget _filters({
    required Map<String, String> lessonNames,
    required bool hasUnassigned,
    required List<String> formats,
    required List<String> kinds,
  }) {
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final String lessonValue =
        _lessonFilter == _noLesson ||
            (_lessonFilter != null && lessonNames.containsKey(_lessonFilter))
        ? _lessonFilter!
        : '';
    final String formatValue =
        _formatFilter != null && formats.contains(_formatFilter)
        ? _formatFilter!
        : '';
    final String kindValue = _kindFilter != null && kinds.contains(_kindFilter)
        ? _kindFilter!
        : '';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(context.l10n.cardsFiltersTitle),
        leading: const Icon(Icons.filter_list_rounded),
        shape: const Border(),
        collapsedShape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        children: <Widget>[
          DropdownButtonFormField<String>(
            value: lessonValue,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.l10n.cardsFilterLesson,
            ),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text(context.l10n.cardsFilterAny),
              ),
              if (hasUnassigned)
                DropdownMenuItem<String>(
                  value: _noLesson,
                  child: Text(context.l10n.cardsFilterNoLesson),
                ),
              for (final MapEntry<String, String> entry in lessonNames.entries)
                DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _busy
                ? null
                : (String? value) => setState(
                    () => _lessonFilter = value == null || value.isEmpty
                        ? null
                        : value,
                  ),
          ),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            value: formatValue,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.l10n.cardsFilterFormat,
            ),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text(context.l10n.cardsFilterAny),
              ),
              for (final String id in formats)
                DropdownMenuItem<String>(
                  value: id,
                  child: Text(taxonomyLabel(studyFormats, id, arabic: arabic)),
                ),
            ],
            onChanged: _busy
                ? null
                : (String? value) => setState(
                    () => _formatFilter = value == null || value.isEmpty
                        ? null
                        : value,
                  ),
          ),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            value: kindValue,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: context.l10n.cardsFilterKind,
            ),
            items: <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: '',
                child: Text(context.l10n.cardsFilterAny),
              ),
              for (final String id in kinds)
                DropdownMenuItem<String>(
                  value: id,
                  child: Text(
                    taxonomyLabel(knowledgeKinds, id, arabic: arabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _busy
                ? null
                : (String? value) => setState(
                    () => _kindFilter = value == null || value.isEmpty
                        ? null
                        : value,
                  ),
          ),
          if (_hasFilters)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(context.l10n.cardsFiltersReset),
              ),
            ),
        ],
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({
    required this.item,
    required this.now,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final CardWithState item;
  final DateTime now;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _sourceIcon => switch (item.card.source) {
    CardSource.manual => Icons.edit_note_rounded,
    CardSource.csv => Icons.file_upload_outlined,
    CardSource.ai => Icons.auto_awesome_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      _sourceIcon,
                      size: 20,
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: ContentText(
                      item.card.front,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                  ),
                  PopupMenuButton<_CardAction>(
                    tooltip: context.l10n.cardOpen,
                    enabled: canEdit,
                    onSelected: (_CardAction action) => switch (action) {
                      _CardAction.edit => onEdit(),
                      _CardAction.delete => onDelete(),
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<_CardAction>>[
                          PopupMenuItem<_CardAction>(
                            value: _CardAction.edit,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.edit_outlined),
                              title: Text(context.l10n.cardEditTitle),
                            ),
                          ),
                          PopupMenuItem<_CardAction>(
                            value: _CardAction.delete,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.delete_outline_rounded,
                                color: context.scheme.error,
                              ),
                              title: Text(
                                context.l10n.cardDeleteAction,
                                style: TextStyle(color: context.scheme.error),
                              ),
                            ),
                          ),
                        ],
                    icon: canEdit
                        ? null
                        : const Icon(Icons.lock_outline_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                child: ContentText(
                  item.card.back,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: <Widget>[
                  if (item.card.isManaged)
                    _Tag(label: context.l10n.cardManagedBadge),
                  _Tag(
                    label: cardScheduleLabel(context, item.state, now),
                    emphasized: item.state.isDue(now) || item.state.isNew,
                  ),
                  _Tag(label: cardSourceLabel(context, item.card.source)),
                  if (item.lessonTitle != null && item.lessonTitle!.isNotEmpty)
                    _Tag(label: item.lessonTitle!),
                  for (final String tag in item.card.tags.take(3))
                    _Tag(label: tag),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.emphasized = false});

  final String label;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: emphasized
            ? context.scheme.primaryContainer
            : context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: ContentText(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.text.labelSmall?.copyWith(
          color: emphasized
              ? context.scheme.onPrimaryContainer
              : context.scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
