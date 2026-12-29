/// The lesson reader: breadcrumb, page range, structured parts or plain text,
/// contents navigation, bookmarks, saved location, completion and
/// previous/next inside the same chapter.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/storage/prefs_store.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/digits.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/lesson_search.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import '../domain/study_taxonomy.dart';
import 'blocks/study_block_view.dart';
import 'blocks/study_stored_figure.dart';

/// A plain lesson has no sections, but its reading position still needs a
/// stable identity.
const String _plainTextAnchorId = '_text';

class _ReaderData {
  const _ReaderData({
    required this.subject,
    required this.lesson,
    required this.location,
    required this.exerciseCount,
  });

  final Subject subject;
  final Lesson lesson;
  final LessonLocation location;
  final int exerciseCount;
}

class LessonReaderScreen extends StatefulWidget {
  const LessonReaderScreen({
    super.key,
    required this.subjectId,
    required this.lessonId,
    this.initialPartId,
  });

  final String subjectId;
  final String lessonId;

  /// A card citation points at one ordered part of the lesson.
  final String? initialPartId;

  @override
  State<LessonReaderScreen> createState() => _LessonReaderScreenState();
}

class _LessonReaderScreenState extends State<LessonReaderScreen> {
  final Map<String, GlobalKey> _partKeys = <String, GlobalKey>{};
  final ScrollController _scroll = ScrollController();
  ReadingState _reading = ReadingState.empty;
  CardCounts _cardCounts = CardCounts.empty;
  Timer? _saveTimer;
  late Future<_ReaderData> _future = _load();
  bool _didInitialScroll = false;
  bool _resumeDismissed = false;
  bool _busy = false;
  bool? _completedOverride;

  @override
  void dispose() {
    _saveTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<_ReaderData> _load() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final StudyCardRepository cards = context.studyCards;
    final PrefsStore prefs = context.services.prefs;
    final Lesson? lesson = await library.findLesson(widget.lessonId);
    final LessonLocation? location = await library.locateLesson(
      widget.lessonId,
    );
    if (lesson == null ||
        location == null ||
        location.subjectId != widget.subjectId) {
      throw StudyNotFoundException('lesson', widget.lessonId);
    }
    final Subject? subject = await library.findSubject(widget.subjectId);
    if (subject == null) {
      throw StudyNotFoundException('subject', widget.subjectId);
    }
    final List<LessonExercise> exercises = await library.exercisesForLesson(
      widget.lessonId,
    );
    _cardCounts = await cards.cardCounts(
      widget.subjectId,
      lessonId: widget.lessonId,
    );
    _reading = prefs.stateFor(lesson.id) ?? ReadingState.empty;
    return _ReaderData(
      subject: subject,
      lesson: lesson,
      location: location,
      exerciseCount: exercises.length,
    );
  }

  void _reload() => setState(() {
    _future = _load();
    _completedOverride = null;
    _partKeys.clear();
    _didInitialScroll = false;
    _resumeDismissed = false;
    _reading = ReadingState.empty;
  });

  Future<void> _toggleComplete(_ReaderData data) async {
    final bool current = _completedOverride ?? data.lesson.completedAt != null;
    setState(() => _busy = true);
    try {
      await context.studyLibrary.setLessonCompleted(
        data.lesson.id,
        completed: !current,
      );
      if (!mounted) return;
      setState(() => _completedOverride = !current);
      context.snack(
        !current
            ? context.l10n.readerCompletedSnack
            : context.l10n.readerIncompleteSnack,
      );
    } on Object {
      if (mounted) context.snack(context.l10n.readerCompleteFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _go(String lessonId) {
    context.pushReplacement(Routes.lessonOf(widget.subjectId, lessonId));
  }

  /// Counts are local, so the tile refreshes after a round instead of reloading
  /// the reader — the reading position and scroll stay where the reader left
  /// them.
  Future<void> _openCardRound() async {
    await context.push<void>(
      Routes.lessonCardsOf(widget.subjectId, widget.lessonId),
    );
    if (!mounted) return;
    try {
      final CardCounts counts = await context.studyCards.cardCounts(
        widget.subjectId,
        lessonId: widget.lessonId,
      );
      if (mounted) setState(() => _cardCounts = counts);
    } on Object {
      // The last count stays; opening the round re-checks storage itself.
    }
  }

  GlobalKey _partKey(String id) =>
      _partKeys.putIfAbsent(id, () => GlobalKey(debugLabel: 'part-$id'));

  String _roleLabel(BuildContext context, String role) => taxonomyLabel(
    lessonRoles,
    role,
    arabic: Localizations.localeOf(context).languageCode == 'ar',
  );

  void _scrollToPart(String partId) {
    final BuildContext? target = _partKeys[partId]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  String _partTitle(LessonPart part) => part.heading?.trim().isNotEmpty == true
      ? part.heading!.trim()
      : _roleLabel(context, part.role);

  double _progress() {
    if (!_scroll.hasClients || _scroll.position.maxScrollExtent <= 0) return 0;
    return (_scroll.position.pixels / _scroll.position.maxScrollExtent).clamp(
      0.0,
      1.0,
    );
  }

  /// Which section is currently at the top of the viewport. The ratio is saved
  /// beside the ids, never used as the only identity.
  ReadingAnchor? _currentAnchor(_ReaderData data) {
    final List<LessonPart> parts = data.lesson.parts;
    if (parts.isEmpty) {
      return ReadingAnchor(
        partId: _plainTextAnchorId,
        ratio: _progress(),
        revision: data.lesson.revision,
      );
    }
    String? current;
    for (final LessonPart part in parts) {
      final RenderObject? render = _partKeys[part.id]?.currentContext
          ?.findRenderObject();
      if (render is! RenderBox || !render.hasSize) continue;
      final double top = render.localToGlobal(Offset.zero).dy;
      if (top <= 160) {
        current = part.id;
      } else {
        break;
      }
    }
    final LessonPart part = current == null
        ? parts.first
        : parts.firstWhere((LessonPart item) => item.id == current);
    return ReadingAnchor(
      partId: part.id,
      ratio: _progress(),
      revision: data.lesson.revision,
      label: _partTitle(part),
    );
  }

  void _scheduleSave(_ReaderData data) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      _saveLocation(data);
    });
  }

  Future<void> _saveLocation(_ReaderData data) async {
    final ReadingAnchor? anchor = _currentAnchor(data);
    if (anchor == null) return;
    try {
      await context.services.prefs.saveReadingLocation(data.lesson.id, anchor);
      _reading = ReadingState(location: anchor, bookmarks: _reading.bookmarks);
    } on Object {
      // A reading position is convenience, not a reason to interrupt reading.
    }
  }

  bool _isBookmarked(String partId) => _reading.bookmarkFor(partId) != null;

  Future<void> _toggleBookmark(_ReaderData data, LessonPart part) async {
    final bool marked = _isBookmarked(part.id);
    final ReadingAnchor anchor = ReadingAnchor(
      partId: part.id,
      ratio: _progress(),
      revision: data.lesson.revision,
      label: _partTitle(part),
    );
    try {
      if (marked) {
        await context.services.prefs.removeBookmark(
          data.lesson.id,
          partId: part.id,
        );
      } else {
        await context.services.prefs.addBookmark(data.lesson.id, anchor);
      }
    } on Object {
      if (mounted) context.snack(context.l10n.readerBookmarkFailed);
      return;
    }
    if (!mounted) return;
    setState(() {
      final List<ReadingAnchor> next = <ReadingAnchor>[
        for (final ReadingAnchor item in _reading.bookmarks)
          if (!item.samePlace(anchor)) item,
      ];
      if (!marked) next.insert(0, anchor);
      _reading = ReadingState(location: _reading.location, bookmarks: next);
    });
    context.snack(
      marked
          ? context.l10n.readerBookmarkRemoved
          : context.l10n.readerBookmarkAdded,
    );
  }

  Future<void> _removeBookmark(_ReaderData data, ReadingAnchor anchor) async {
    try {
      await context.services.prefs.removeBookmark(
        data.lesson.id,
        partId: anchor.partId,
        blockId: anchor.blockId,
      );
    } on Object {
      if (mounted) context.snack(context.l10n.readerBookmarkFailed);
      return;
    }
    if (!mounted) return;
    setState(() {
      _reading = ReadingState(
        location: _reading.location,
        bookmarks: <ReadingAnchor>[
          for (final ReadingAnchor item in _reading.bookmarks)
            if (!item.samePlace(anchor)) item,
        ],
      );
    });
    context.snack(context.l10n.readerBookmarkRemoved);
  }

  void _resume(_ReaderData data) {
    final ReadingAnchor? location = _reading.location;
    if (location == null) return;
    setState(() => _resumeDismissed = true);
    if (data.lesson.parts.isEmpty) {
      if (!_scroll.hasClients) return;
      final double target = location.ratio * _scroll.position.maxScrollExtent;
      _scroll.animateTo(
        target.clamp(0.0, _scroll.position.maxScrollExtent),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    if (_partKeys.containsKey(location.partId)) {
      _scrollToPart(location.partId);
    }
  }

  Future<void> _openSearch(_ReaderData data) async {
    final String? partId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _LessonSearchSheet(lesson: data.lesson),
    );
    if (!mounted || partId == null) return;
    if (partId.isEmpty) {
      if (!_scroll.hasClients) return;
      unawaited(
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
      );
      return;
    }
    if (_partKeys.containsKey(partId)) {
      _scrollToPart(partId);
    }
  }

  Future<void> _openBookmarks(_ReaderData data) async {
    final Map<String, String> labels = <String, String>{
      for (final LessonPart part in data.lesson.parts)
        part.id: _partTitle(part),
    };
    final _BookmarkRequest? request =
        await showModalBottomSheet<_BookmarkRequest>(
          context: context,
          showDragHandle: true,
          builder: (_) => _BookmarkSheet(
            bookmarks: _reading.bookmarks,
            labels: labels,
            title: context.l10n.readerBookmarks,
            emptyText: context.l10n.readerBookmarksEmpty,
            missingText: context.l10n.readerBookmarkMissingSection,
            removeTooltip: context.l10n.readerBookmarkRemove,
          ),
        );
    if (request == null || !mounted) return;
    if (request.continueAt != null &&
        _partKeys.containsKey(request.continueAt)) {
      _scrollToPart(request.continueAt!);
    }
    if (request.remove != null) {
      await _removeBookmark(data, request.remove!);
    }
  }

  String _pageRange(Lesson lesson) {
    if (lesson.pageStart == null) return '';
    if (lesson.pageEnd == null || lesson.pageEnd == lesson.pageStart) {
      return context.l10n.subjectLessonPage(
        context.fmt.integer(lesson.pageStart!),
      );
    }
    return context.l10n.subjectLessonRange(
      context.fmt.integer(lesson.pageStart!),
      context.fmt.integer(lesson.pageEnd!),
    );
  }

  String _partRange(LessonPart part) {
    if (part.pageStart == null) return '';
    if (part.pageEnd == null || part.pageEnd == part.pageStart) {
      return context.l10n.subjectLessonPage(
        context.fmt.integer(part.pageStart!),
      );
    }
    return context.l10n.subjectLessonRange(
      context.fmt.integer(part.pageStart!),
      context.fmt.integer(part.pageEnd!),
    );
  }

  /// The app bar names the chapter, not the lesson again: the lesson title is
  /// the body heading, and repeating it at equal prominence wastes the
  /// narrow-screen chrome.
  String _appBarTitle(_ReaderData data) {
    if (data.location.chapterTitle.trim().isNotEmpty) {
      return data.location.chapterTitle.trim();
    }
    if (data.location.unitTitle.trim().isNotEmpty) {
      return data.location.unitTitle.trim();
    }
    return data.subject.name;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ReaderData>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<_ReaderData> snapshot) {
        return AppPage(
          title: snapshot.data == null
              ? context.l10n.subjectsTitle
              : _appBarTitle(snapshot.data!),
          actions: <Widget>[
            if (snapshot.hasData &&
                (snapshot.data!.lesson.isStructured ||
                    snapshot.data!.lesson.hasContent))
              IconButton(
                onPressed: () => _openSearch(snapshot.data!),
                icon: const Icon(Icons.search_rounded),
                tooltip: context.l10n.readerSearchHint,
              ),
            if (snapshot.hasData)
              IconButton(
                onPressed: () => _openBookmarks(snapshot.data!),
                icon: const Icon(Icons.bookmarks_outlined),
                tooltip: context.l10n.readerBookmarks,
              ),
            if (snapshot.hasData)
              IconButton(
                onPressed: () => context.push<void>(
                  Routes.tutorOf(widget.subjectId, lessonId: widget.lessonId),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                tooltip: context.l10n.tutorAskTitle,
              ),
          ],
          child: StudySubjectScope(
            subjectId: widget.subjectId,
            child: _body(snapshot),
          ),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<_ReaderData> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return EmptyView(
        title: context.l10n.errorTitle,
        message: context.l10n.readerNotFound,
        icon: Icons.error_outline,
        action: PrimaryButton(
          label: context.l10n.retry,
          onPressed: _reload,
          expanded: false,
        ),
      );
    }
    final _ReaderData data = snapshot.data!;
    final Lesson lesson = data.lesson;
    final bool completed = _completedOverride ?? lesson.completedAt != null;
    final String range = _pageRange(lesson);
    final List<String> breadcrumb = <String>[
      data.location.bookTitle,
      data.location.unitTitle,
      if (data.location.chapterTitle.trim().isNotEmpty)
        data.location.chapterTitle,
    ];
    final bool arabicText = containsArabic(lesson.content);
    final TextStyle? readingStyle = context.text.bodyLarge?.copyWith(
      fontFamily: arabicText ? AppType.readingFamily : null,
      fontSize: arabicText ? AppType.readingSize : AppType.latinReadingSize,
      height: arabicText
          ? AppType.readingLineHeight
          : AppType.latinReadingLineHeight,
      color: context.scheme.onSurface,
    );
    final double gutter = AppSpacing.gutterOf(context);
    final bool structured = lesson.parts.any(
      (LessonPart part) => part.blocks.isNotEmpty,
    );
    // A plain Column inside one scroll view so a deep link to a late part can
    // always find its GlobalKey; a lazy ListView would not have built it yet.
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification is ScrollUpdateNotification) {
          _scheduleSave(data);
        }
        return false;
      },
      child: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(
          gutter,
          AppSpacing.sm,
          gutter,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              breadcrumb.join(' · '),
              style: context.text.labelMedium?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            ContentText(lesson.title, style: context.text.headlineSmall),
            if (range.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: context.scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    range,
                    style: context.text.labelMedium?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
            if (_resumeVisible(data)) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              _ResumeBanner(
                state: _reading.location!,
                partExists: lesson.parts.any(
                  (LessonPart part) => part.id == _reading.location!.partId,
                ),
                label: lesson.parts.isEmpty
                    ? context.l10n.readerResume
                    : _savedLabel(lesson) ?? context.l10n.readerResume,
                changed: _reading.location!.revision != lesson.revision,
                onResume: () => _resume(data),
                onDismiss: () => setState(() => _resumeDismissed = true),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            if (structured)
              ..._structuredBody(data)
            else if (!lesson.hasContent)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.l10n.readerMissingTitle,
                        style: context.text.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        context.l10n.readerMissingBody,
                        style: context.text.bodyMedium?.copyWith(
                          color: context.scheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (lesson.pageSegments.isNotEmpty)
              for (final PageSegment segment in lesson.pageSegments)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.l10n.subjectLessonPage(
                          context.fmt.integer(segment.page),
                        ),
                        style: context.text.labelSmall?.copyWith(
                          color: context.scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      ContentText(segment.text, style: readingStyle),
                    ],
                  ),
                )
            else
              ContentText(lesson.content, style: readingStyle),
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: completed
                  ? context.l10n.readerIncomplete
                  : context.l10n.readerComplete,
              icon: completed
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
              isLoading: _busy,
              onPressed: _busy ? null : () => _toggleComplete(data),
            ),
            if (data.exerciseCount > 0) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              _PracticeTile(
                count: data.exerciseCount,
                onOpen: () => context.push<void>(
                  Routes.exercisesOf(widget.subjectId, widget.lessonId),
                ),
              ),
            ],
            if (_cardCounts.total > 0) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              _LessonCardsTile(counts: _cardCounts, onOpen: _openCardRound),
            ],
            const SizedBox(height: AppSpacing.md),
            _LessonNav(
              previous: data.location.previousLessonId == null
                  ? null
                  : () => _go(data.location.previousLessonId!),
              next: data.location.nextLessonId == null
                  ? null
                  : () => _go(data.location.nextLessonId!),
            ),
          ],
        ),
      ),
    );
  }

  bool _resumeVisible(_ReaderData data) {
    final ReadingAnchor? location = _reading.location;
    if (location == null || _resumeDismissed) return false;
    if (widget.initialPartId != null) return false;
    if (data.lesson.parts.isEmpty) {
      return location.partId == _plainTextAnchorId && location.ratio > 0.02;
    }
    return true;
  }

  String? _savedLabel(Lesson lesson) {
    final ReadingAnchor? location = _reading.location;
    if (location == null) return null;
    for (final LessonPart part in lesson.parts) {
      if (part.id == location.partId) return _partTitle(part);
    }
    final String saved = location.label.trim();
    return saved.isEmpty ? null : saved;
  }

  List<Widget> _structuredBody(_ReaderData data) {
    final Lesson lesson = data.lesson;
    final List<LessonPart> parts = lesson.parts;
    final String? wanted = widget.initialPartId;
    final bool hasWanted = wanted == null
        ? true
        : parts.any((LessonPart part) => part.id == wanted);
    if (wanted != null && hasWanted && !_didInitialScroll) {
      _didInitialScroll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToPart(wanted);
      });
    }
    return <Widget>[
      if (wanted != null && !hasWanted) ...<Widget>[
        _PartMissingNotice(onContents: () => _scrollToPart(parts.first.id)),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (parts.length > 2) ...<Widget>[
        _ContentsCard(
          parts: parts,
          roleLabel: _roleLabel,
          range: _partRange,
          onSelected: _scrollToPart,
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      for (int index = 0; index < parts.length; index += 1) ...<Widget>[
        if (index > 0) const SizedBox(height: AppSpacing.lg),
        _PartSection(
          key: _partKey(parts[index].id),
          part: parts[index],
          roleLabel: _roleLabel(context, parts[index].role),
          range: _partRange(parts[index]),
          bookmarked: _isBookmarked(parts[index].id),
          onBookmark: () => _toggleBookmark(data, parts[index]),
        ),
      ],
    ];
  }
}

/// Previous/next stays usable when the label no longer fits beside its icon at
/// 200% text scale on a narrow phone.
class _LessonNav extends StatelessWidget {
  const _LessonNav({required this.previous, required this.next});

  final VoidCallback? previous;
  final VoidCallback? next;

  @override
  Widget build(BuildContext context) {
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stack = constraints.maxWidth < 340 || scale > 1.35;
        final Widget previousButton = OutlinedButton.icon(
          onPressed: previous,
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: Text(context.l10n.readerPrevious),
        );
        final Widget nextButton = OutlinedButton.icon(
          onPressed: next,
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: Text(context.l10n.readerNext),
        );
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              previousButton,
              const SizedBox(height: AppSpacing.xs),
              nextButton,
            ],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: previousButton),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: nextButton),
          ],
        );
      },
    );
  }
}

/// A saved reading position with the nearest surviving section. A changed or
/// removed section is named rather than pretending the old text is still here.
class _ResumeBanner extends StatelessWidget {
  const _ResumeBanner({
    required this.state,
    required this.partExists,
    required this.label,
    required this.changed,
    required this.onResume,
    required this.onDismiss,
  });

  final ReadingAnchor state;
  final bool partExists;
  final String label;
  final bool changed;
  final VoidCallback onResume;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final bool canResume = partExists || state.partId == _plainTextAnchorId;
    final String message = !canResume
        ? context.l10n.readerResumeMissing
        : changed
        ? context.l10n.readerResumeChanged
        : label;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xxs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.bookmark_outline_rounded,
              size: 18,
              color: context.scheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  context.l10n.readerResume,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          if (canResume)
            TextButton(
              onPressed: onResume,
              child: Text(context.l10n.readerResumeAction),
            ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            tooltip: context.l10n.readerLocationDismiss,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _BookmarkRequest {
  const _BookmarkRequest.continueAt(String partId)
    : continueAt = partId,
      remove = null;

  const _BookmarkRequest.removeAnchor(ReadingAnchor anchor)
    : continueAt = null,
      remove = anchor;

  final String? continueAt;
  final ReadingAnchor? remove;
}

/// Bookmarked sections are listed by their saved identity. A section removed
/// from the current lesson stays visible with an explanation, not silently.
class _BookmarkSheet extends StatelessWidget {
  const _BookmarkSheet({
    required this.bookmarks,
    required this.labels,
    required this.title,
    required this.emptyText,
    required this.missingText,
    required this.removeTooltip,
  });

  final List<ReadingAnchor> bookmarks;
  final Map<String, String> labels;
  final String title;
  final String emptyText;
  final String missingText;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.55,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(title, style: context.text.titleMedium),
            ),
            if (bookmarks.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md + bottom,
                ),
                child: Text(
                  emptyText,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.only(bottom: bottom),
                  children: <Widget>[
                    for (final ReadingAnchor anchor in bookmarks)
                      _BookmarkTile(
                        anchor: anchor,
                        label:
                            labels[anchor.partId] ??
                            (anchor.label.trim().isEmpty
                                ? anchor.partId
                                : anchor.label),
                        exists: labels.containsKey(anchor.partId),
                        missingText: missingText,
                        removeTooltip: removeTooltip,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkTile extends StatelessWidget {
  const _BookmarkTile({
    required this.anchor,
    required this.label,
    required this.exists,
    required this.missingText,
    required this.removeTooltip,
  });

  final ReadingAnchor anchor;
  final String label;
  final bool exists;
  final String missingText;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        exists ? Icons.bookmark_rounded : Icons.bookmark_remove_outlined,
        color: exists
            ? context.scheme.primary
            : context.scheme.onSurfaceVariant,
      ),
      title: ContentText(label, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: exists
          ? null
          : Text(
              missingText,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.error,
              ),
            ),
      onTap: exists
          ? () => Navigator.of(
              context,
            ).pop(_BookmarkRequest.continueAt(anchor.partId))
          : null,
      trailing: IconButton(
        onPressed: () =>
            Navigator.of(context).pop(_BookmarkRequest.removeAnchor(anchor)),
        icon: const Icon(Icons.delete_outline_rounded),
        tooltip: removeTooltip,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _ContentsCard extends StatelessWidget {
  const _ContentsCard({
    required this.parts,
    required this.roleLabel,
    required this.range,
    required this.onSelected,
  });

  final List<LessonPart> parts;
  final String Function(BuildContext, String) roleLabel;
  final String Function(LessonPart) range;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(context.l10n.lessonContents),
        leading: const Icon(Icons.toc_rounded),
        shape: const Border(),
        collapsedShape: const Border(),
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
        children: <Widget>[
          for (int index = 0; index < parts.length; index += 1)
            ListTile(
              dense: true,
              leading: Text(
                context.fmt.integer(index + 1),
                style: context.text.labelMedium?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
              title: ContentText(
                parts[index].heading?.trim().isNotEmpty == true
                    ? parts[index].heading!.trim()
                    : roleLabel(context, parts[index].role),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: range(parts[index]).isEmpty
                  ? null
                  : Text(
                      range(parts[index]),
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
              onTap: () => onSelected(parts[index].id),
            ),
        ],
      ),
    );
  }
}

class _PartSection extends StatelessWidget {
  const _PartSection({
    super.key,
    required this.part,
    required this.roleLabel,
    required this.range,
    required this.bookmarked,
    required this.onBookmark,
  });

  final LessonPart part;
  final String roleLabel;
  final String range;
  final bool bookmarked;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final String heading = part.heading?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      roleLabel,
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  if (range.isNotEmpty)
                    Text(
                      range,
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              onPressed: onBookmark,
              icon: Icon(
                bookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                size: 20,
              ),
              color: bookmarked
                  ? context.scheme.primary
                  : context.scheme.onSurfaceVariant,
              tooltip: bookmarked
                  ? context.l10n.readerBookmarkRemove
                  : context.l10n.readerBookmarkAdd,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        if (heading.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          ContentText(heading, style: context.text.titleMedium),
        ],
        const SizedBox(height: AppSpacing.xs),
        StudyBlockList(part.blocks),
      ],
    );
  }
}

class _PartMissingNotice extends StatelessWidget {
  const _PartMissingNotice({required this.onContents});

  final VoidCallback onContents;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.scheme.errorContainer.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: <Widget>[
            Icon(Icons.info_outline_rounded, color: context.scheme.error),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                context.l10n.lessonPartMissing,
                style: context.text.bodySmall,
              ),
            ),
            TextButton(
              onPressed: onContents,
              child: Text(context.l10n.lessonContents),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bridge from reading to the textbook's own exercises. The session itself
/// is server-backed, so the tile is disabled — with the reason in plain words —
/// rather than silently failing when the device has no connection.
class _PracticeTile extends StatelessWidget {
  const _PracticeTile({required this.count, required this.onOpen});

  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: context.services.connectivity,
      builder: (BuildContext context, Widget? _) {
        final bool offline = context.services.connectivity.isOffline;
        final ColorScheme scheme = context.scheme;
        final Color foreground = offline
            ? scheme.onSurfaceVariant
            : scheme.onSecondaryContainer;
        return Card(
          color: offline
              ? scheme.surfaceContainerHighest
              : scheme.secondaryContainer,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: offline ? null : onOpen,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: <Widget>[
                  Icon(Icons.edit_note_rounded, color: foreground),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          context.l10n.lessonPracticeOpen,
                          style: context.text.titleSmall?.copyWith(
                            color: foreground,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          offline
                              ? context.l10n.lessonPracticeOffline
                              : '${context.l10n.lessonPracticeCount(count)} · '
                                    '${context.l10n.lessonPracticeHint}',
                          style: context.text.bodySmall?.copyWith(
                            color: foreground.withValues(alpha: 0.85),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: foreground,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The bridge from reading to this lesson's cards. Cards live on the device,
/// so unlike the exercise tile this one stays live without a connection.
class _LessonCardsTile extends StatelessWidget {
  const _LessonCardsTile({required this.counts, required this.onOpen});

  final CardCounts counts;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    final Color foreground = scheme.onPrimaryContainer;
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: <Widget>[
              Icon(Icons.style_outlined, color: foreground),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      context.l10n.lessonCardsPractice(counts.total),
                      style: context.text.titleSmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      counts.due > 0
                          ? context.l10n.lessonCardsDue(counts.due)
                          : context.l10n.lessonCardsAllNote,
                      style: context.text.bodySmall?.copyWith(
                        color: foreground.withValues(alpha: 0.85),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In-lesson search over the downloaded content only. Typing is debounced and
/// filtered locally, so a long lesson never requests per keystroke.
class _LessonSearchSheet extends StatefulWidget {
  const _LessonSearchSheet({required this.lesson});

  final Lesson lesson;

  @override
  State<_LessonSearchSheet> createState() => _LessonSearchSheetState();
}

class _LessonSearchSheetState extends State<_LessonSearchSheet> {
  static const Duration _debounce = Duration(milliseconds: 350);
  final TextEditingController _controller = TextEditingController();
  Timer? _timer;
  String _query = '';
  List<LessonSearchHit> _hits = const <LessonSearchHit>[];

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      if (!mounted) return;
      setState(() {
        _query = value;
        _hits = searchLesson(widget.lesson, value);
      });
    });
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    setState(() {
      _query = '';
      _hits = const <LessonSearchHit>[];
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool searching = _query.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  labelText: context.l10n.readerSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: !searching
                      ? null
                      : IconButton(
                          onPressed: _clear,
                          icon: const Icon(Icons.clear_rounded),
                          tooltip: context.l10n.clearSearch,
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: !searching
                    ? const SizedBox.shrink()
                    : _hits.isEmpty
                    ? Center(
                        child: Text(
                          context.l10n.readerSearchEmpty,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        itemCount: _hits.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (BuildContext context, int index) {
                          final LessonSearchHit hit = _hits[index];
                          return ListTile(
                            leading: const Icon(Icons.short_text_rounded),
                            title: Text(
                              hit.partTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              hit.snippet,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.of(context).pop(hit.partId),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
