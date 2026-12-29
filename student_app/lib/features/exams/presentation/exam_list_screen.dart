/// The archive: the exam papers grouped by year, with a pinned search, subject
/// chips and the existing filters, catalogue and pagination.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/manuscript.dart';
import '../../../shared/manuscript/library_chip.dart';
import '../../../shared/manuscript/library_top_bar.dart';
import '../../../shared/widgets/preset_picker.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/exam_models.dart';
import '../domain/exam_repository.dart';
import 'exam_card.dart';

class ExamListScreen extends StatefulWidget {
  const ExamListScreen({super.key});

  @override
  State<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends State<ExamListScreen> {
  final TextEditingController _search = TextEditingController();
  ExamFilter _filter = const ExamFilter();
  CatalogueValues _catalogue = const CatalogueValues();
  List<ExamSummary> _items = const <ExamSummary>[];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    _load();
    _loadCatalogue();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogue() async {
    try {
      final CatalogueValues values = await context.services.examRepository
          .catalogue();
      if (mounted) setState(() => _catalogue = values);
    } on AppFailure {
      // Filters simply stay limited to "all" when the catalogue is unavailable.
    }
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loadingMore || _items.length >= _total)) return;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _failure = null;
      }
    });
    try {
      final ExamPage page = await context.services.examRepository.list(
        _filter,
        skip: more ? _items.length : 0,
      );
      if (!mounted) return;
      setState(() {
        _items = more ? <ExamSummary>[..._items, ...page.items] : page.items;
        _total = page.total;
        _loading = false;
        _loadingMore = false;
      });
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _openFilters() async {
    final ExamFilter? next = await showModalBottomSheet<ExamFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.manuscript.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) =>
          _FilterSheet(filter: _filter, catalogue: _catalogue),
    );
    if (next == null || !mounted) return;
    setState(() => _filter = next);
    await _load();
  }

  void _setSubject(String? subject) {
    if (subject == _filter.subject) return;
    setState(
      () => _filter = subject == null
          ? _filter.copyWith(clearSubject: true)
          : _filter.copyWith(subject: subject),
    );
    _load();
  }

  void _dropFilter(ExamFilter next) {
    setState(() => _filter = next);
    _load();
  }

  List<ExamSummary> get _visible {
    final String query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _items;
    return _items
        .where(
          (ExamSummary exam) =>
              exam.subject.toLowerCase().contains(query) ||
              exam.session.toLowerCase().contains(query) ||
              exam.classLevel.toLowerCase().contains(query) ||
              exam.examYear.toString() == query,
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return LibraryPage(
      menu: true,
      title: context.l10n.examsTitle,
      actions: <Widget>[
        TopBarAction(
          icon: Icons.tune_rounded,
          tooltip: context.l10n.filters,
          badge: !_filter.isEmpty,
          onPressed: _openFilters,
        ),
      ],
      child: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const _ArchiveSkeleton();
    if (_failure != null) {
      return ErrorView(failure: _failure!, onRetry: _load);
    }
    final List<ExamSummary> visible = _visible;
    if (visible.isEmpty) return _empty();
    final Map<int, List<ExamSummary>> groups = <int, List<ExamSummary>>{};
    for (final ExamSummary exam in visible) {
      groups.putIfAbsent(exam.examYear, () => <ExamSummary>[]).add(exam);
    }
    final List<int> years = groups.keys.toList()
      ..sort((int a, int b) => b.compareTo(a));
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchHeader(
              controller: _search,
              onChanged: (_) => setState(() {}),
              onClear: () {
                _search.clear();
                setState(() {});
              },
            ),
          ),
          SliverToBoxAdapter(child: _chipBar()),
          for (final int year in years) ...<Widget>[
            SliverToBoxAdapter(
              child: _YearHeader(
                year: year,
                count: groups[year]!.length,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 4),
              sliver: SliverList.separated(
                itemCount: groups[year]!.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int index) {
                  final ExamSummary exam = groups[year]![index];
                  return ExamArchiveCard(
                    exam: exam,
                    onTap: () => context.push(Routes.exam(exam.id)),
                  );
                },
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
              child: _items.length < _total
                  ? PrimaryButton(
                      label: context.l10n.seeAll,
                      isLoading: _loadingMore,
                      onPressed: _loadingMore ? null : () => _load(more: true),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipBar() {
    final List<String> subjects = _catalogue.subjects;
    final List<(String, ExamFilter)> others = <(String, ExamFilter)>[
      if (_filter.session != null)
        (_filter.session!, _filter.copyWith(clearSession: true)),
      if (_filter.examYear != null)
        ('${_filter.examYear}', _filter.copyWith(clearYear: true)),
    ];
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 4, bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
        child: Row(
          children: <Widget>[
            LibraryChip(
              label: context.l10n.allChip,
              selected: _filter.subject == null,
              onTap: () => _setSubject(null),
            ),
            for (final String subject in subjects) ...<Widget>[
              const SizedBox(width: 8),
              LibraryChip(
                label: subject,
                selected: _filter.subject == subject,
                onTap: () => _setSubject(subject),
              ),
            ],
            for (final (String label, ExamFilter next) in others) ...<Widget>[
              const SizedBox(width: 8),
              LibraryChip(
                label: label,
                icon: Icons.close_rounded,
                onTap: () => _dropFilter(next),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _empty() {
    final ManuscriptTheme theme = context.manuscript;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 32, 16, 32),
        children: <Widget>[
          Center(
            child: Icon(
              Icons.inventory_2_outlined,
              size: 44,
              color: theme.goldDeep,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.l10n.noExams,
            textAlign: TextAlign.center,
            style: theme.screenTitle.copyWith(color: theme.ink),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.noExamsHint,
            textAlign: TextAlign.center,
            style: theme.meta.copyWith(fontSize: 13, height: 1.6),
          ),
          if (!_filter.isEmpty) ...<Widget>[
            const SizedBox(height: 18),
            PrimaryButton(
              label: context.l10n.clearFilters,
              onPressed: () {
                setState(() => _filter = const ExamFilter());
                _load();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchHeader extends SliverPersistentHeaderDelegate {
  _SearchHeader({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final ManuscriptTheme theme = context.manuscript;
    return ColoredBox(
      color: theme.paper,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 10),
        child: SizedBox(
          height: 40,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: theme.itemTitle.copyWith(fontSize: 13.5, color: theme.ink),
            decoration: InputDecoration(
              isDense: true,
              hintText: context.l10n.searchExamsHint,
              hintStyle: theme.meta.copyWith(fontSize: 13),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 19,
                color: theme.inkMuted,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 38,
                minHeight: 38,
              ),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.l10n.clearSearch,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: theme.inkMuted,
                      ),
                      onPressed: onClear,
                    ),
              filled: true,
              fillColor: theme.paperRaised,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: _border(theme.rule),
              enabledBorder: _border(theme.rule),
              focusedBorder: _border(theme.goldDeep, 1.5),
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  bool shouldRebuild(covariant _SearchHeader oldDelegate) => true;
}

class _YearHeader extends StatelessWidget {
  const _YearHeader({required this.year, required this.count});

  final int year;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
      child: Row(
        children: <Widget>[
          Text(context.fmt.integer(year), style: theme.yearNumeral),
          const SizedBox(width: 10),
          Expanded(
            child: Container(height: 1, color: theme.rule),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              context.l10n.examsInYear(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.meta,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveSkeleton extends StatelessWidget {
  const _ArchiveSkeleton();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    Widget card() => Container(
      height: 100,
      margin: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
      decoration: BoxDecoration(
        color: theme.paperRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.rule),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(15, 9, 12, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(width: 120, height: 12, color: theme.rule),
          const SizedBox(height: 8),
          Container(width: 180, height: 9, color: theme.rule),
          const Spacer(),
          Container(width: 140, height: 9, color: theme.rule),
        ],
      ),
    );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.only(top: 14),
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
          child: Row(
            children: <Widget>[
              Container(width: 64, height: 18, color: theme.rule),
              const SizedBox(width: 10),
              Expanded(child: Container(height: 1, color: theme.rule)),
            ],
          ),
        ),
        card(),
        card(),
        card(),
        card(),
      ],
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.filter, required this.catalogue});

  final ExamFilter filter;
  final CatalogueValues catalogue;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ExamFilter _draft = widget.filter;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final List<ChoiceOption> sessions = <ChoiceOption>[
      for (final String session in widget.catalogue.sessions)
        ChoiceOption(value: session, label: session),
    ];
    final List<ChoiceOption> years = <ChoiceOption>[
      for (final int year in widget.catalogue.years)
        ChoiceOption(value: '$year', label: '$year'),
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                context.l10n.filterTitle,
                style: theme.sectionTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.ink,
                ),
              ),
              const SizedBox(height: 14),
              if (sessions.isNotEmpty) ...<Widget>[
                Text(context.l10n.session, style: theme.label),
                const SizedBox(height: 8),
                if (sessions.length <= 12)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final ChoiceOption option in sessions)
                        LibraryChip(
                          label: option.label,
                          selected: _draft.session == option.value,
                          onTap: () => setState(
                            () => _draft = _draft.session == option.value
                                ? _draft.copyWith(clearSession: true)
                                : _draft.copyWith(session: option.value),
                          ),
                        ),
                    ],
                  )
                else
                  PresetPicker(
                    label: context.l10n.session,
                    noneLabel: context.l10n.allSessions,
                    initialValue: _draft.session,
                    options: sessions,
                    onChanged: (String? value) => setState(
                      () => _draft = _draft.copyWith(
                        session: value,
                        clearSession: value == null,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
              ],
              if (years.isNotEmpty) ...<Widget>[
                Text(context.l10n.year, style: theme.label),
                const SizedBox(height: 8),
                if (years.length <= 12)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final ChoiceOption option in years)
                        LibraryChip(
                          label: option.label,
                          selected: _draft.examYear?.toString() == option.value,
                          onTap: () => setState(() {
                            _draft = _draft.examYear?.toString() == option.value
                                ? _draft.copyWith(clearYear: true)
                                : _draft.copyWith(
                                    examYear: int.tryParse(option.value),
                                  );
                          }),
                        ),
                    ],
                  )
                else
                  PresetPicker(
                    label: context.l10n.year,
                    noneLabel: context.l10n.allYears,
                    initialValue: _draft.examYear?.toString(),
                    options: years,
                    onChanged: (String? value) => setState(
                      () => _draft = _draft.copyWith(
                        examYear: value == null ? null : int.tryParse(value),
                        clearYear: value == null,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _draft = const ExamFilter()),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.accentInk,
                      ),
                      child: Text(context.l10n.clearFilters),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PrimaryButton(
                      label: context.l10n.apply,
                      onPressed: () => Navigator.of(context).pop(_draft),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
