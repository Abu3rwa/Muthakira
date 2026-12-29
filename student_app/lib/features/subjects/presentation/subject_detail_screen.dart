/// One published subject as a table of contents: the ways in first, then the
/// books, units, chapters and lessons in study order.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/manuscript.dart';
import '../../../shared/manuscript/book_cover.dart';
import '../../../shared/manuscript/dotted_leader.dart';
import '../../../shared/manuscript/gold_progress.dart';
import '../../../shared/manuscript/library_chip.dart';
import '../../../shared/manuscript/library_top_bar.dart';
import '../../../shared/manuscript/section_rule.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import 'downloads_sheet.dart';
import 'study_ui.dart';

class _DetailData {
  const _DetailData({
    required this.subject,
    required this.trees,
    required this.stats,
    required this.exerciseCounts,
  });

  final Subject subject;
  final List<BookTree> trees;
  final SubjectStats stats;

  /// Lesson id to the number of textbook exercises behind it.
  final Map<String, int> exerciseCounts;
}

/// The newest lesson with reading progress is not stored locally, so the
/// table of contents resumes at the first incomplete lesson in study order.
Lesson? _firstIncomplete(List<BookTree> trees) {
  for (final BookTree tree in trees) {
    for (final UnitNode unit in tree.units) {
      for (final Lesson lesson in unit.lessons) {
        if (lesson.completedAt == null) return lesson;
      }
    }
  }
  return null;
}

bool _unitHolds(UnitNode unit, Lesson? lesson) =>
    lesson != null &&
    unit.lessons.any((Lesson candidate) => candidate.id == lesson.id);

class SubjectDetailScreen extends StatefulWidget {
  const SubjectDetailScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  late Future<_DetailData> _future = _load();

  Future<_DetailData> _load() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final Subject? subject = await library.findSubject(widget.subjectId);
    if (subject == null) {
      throw StudyNotFoundException('subject', widget.subjectId);
    }
    return _DetailData(
      subject: subject,
      trees: await library.treesFor(subject.id),
      stats: await library.statsFor(subject.id),
      exerciseCounts: await library.exerciseCountsFor(subject.id),
    );
  }

  void _reload() => setState(() {
    _future = _load();
  });

  /// Pull-to-refresh on a published subject picks up admin edits first; when
  /// the server cannot be reached the locally stored tree stays on screen.
  Future<void> _refresh() async {
    try {
      await context.studyLibrary.syncLibrary();
    } on AppFailure {
      // Offline or a failed check: the local tree is still what we show.
    }
    if (mounted) _reload();
  }

  Future<void> _openCards(Subject subject) async {
    await context.push<void>(Routes.cardsOf(subject.id));
    if (mounted) _reload();
  }

  Future<void> _openTutor(Subject subject) =>
      context.push<void>(Routes.tutorOf(subject.id));

  Future<void> _openStudy(Subject subject) async {
    await context.push<void>(Routes.studyOf(subject.id));
    if (mounted) _reload();
  }

  Future<void> _openLesson(Subject subject, Lesson lesson) async {
    await context.push<void>(Routes.lessonOf(subject.id, lesson.id));
    if (mounted) _reload();
  }

  /// The activities API filters by the platform subject id; the local row id
  /// fails its ObjectId check with a 422.
  Future<void> _openActivities(String librarySubjectId) =>
      context.push<void>(Routes.subjectActivitiesOf(librarySubjectId));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DetailData>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<_DetailData> snapshot) {
        final _DetailData? data = snapshot.data;
        return LibraryPage(
          title: data?.subject.name ?? '',
          fadeTitle: true,
          actions: <Widget>[
            if (data != null)
              TopBarAction(
                icon: Icons.download_for_offline_outlined,
                tooltip: context.l10n.downloadsTitle,
                onPressed: () =>
                    SubjectDownloadsSheet.show(context, data.subject.id),
              ),
          ],
          child: _body(snapshot),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<_DetailData> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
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
    final _DetailData data = snapshot.data!;
    final Subject subject = data.subject;
    final Lesson? current = _firstIncomplete(data.trees);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
        children: <Widget>[
          _SubjectHeader(subject: subject, stats: data.stats),
          const SizedBox(height: 14),
          _ContinueAction(
            subject: subject,
            current: current,
            onTap: () => current == null
                ? _openStudy(subject)
                : _openLesson(subject, current),
          ),
          const SizedBox(height: 8),
          _ActionChips(
            subject: subject,
            stats: data.stats,
            onCards: () => _openCards(subject),
            onActivities: subject.librarySubjectId == null
                ? null
                : () => _openActivities(subject.librarySubjectId!),
            onTutor: () => _openTutor(subject),
          ),
          const SizedBox(height: 14),
          SectionRule(title: context.l10n.contents),
          const SizedBox(height: 6),
          if (data.trees.isEmpty)
            const _NoBooks()
          else
            for (final BookTree tree in data.trees)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BookToc(
                  tree: tree,
                  index: data.trees.indexOf(tree) + 1,
                  current: current,
                  exerciseCounts: data.exerciseCounts,
                  onOpenLesson: (Lesson lesson) => _openLesson(subject, lesson),
                ),
              ),
        ],
      ),
    );
  }
}

class _SubjectHeader extends StatelessWidget {
  const _SubjectHeader({required this.subject, required this.stats});

  final Subject subject;
  final SubjectStats stats;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final String stream = subjectStreamLabel(context, subject.stream);
    final String classMeta = <String>[
      subjectClassLabel(context, subject.classLevel),
      if (stream.isNotEmpty) stream,
    ].where((String part) => part.isNotEmpty).join(' · ');
    final String countMeta = <String>[
      context.l10n.bookMeta(stats.books, stats.lessons),
      context.l10n.lessonsCompleted(stats.completedLessons),
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BookCover(
          family: bookFamilyFor(subject),
          icon: subjectIcon(subject.iconKey),
          size: const Size(62, 86),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                subject.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.displayTitle.copyWith(color: theme.ink),
              ),
              if (classMeta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(classMeta, style: theme.meta),
              ],
              const SizedBox(height: 2),
              Text(countMeta, style: theme.meta),
              if (stats.lessons > 0) ...<Widget>[
                const SizedBox(height: 6),
                GoldProgress(value: stats.progress, showLabel: true),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ContinueAction extends StatelessWidget {
  const _ContinueAction({
    required this.subject,
    required this.current,
    required this.onTap,
  });

  final Subject subject;
  final Lesson? current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final String label = current == null
        ? context.l10n.startStudy
        : context.l10n.continueLesson(current!.title);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: theme.maroon,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.play_arrow_rounded,
                    size: 20,
                    color: theme.gold,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.cream,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionChips extends StatelessWidget {
  const _ActionChips({
    required this.subject,
    required this.stats,
    required this.onCards,
    required this.onActivities,
    required this.onTutor,
  });

  final Subject subject;
  final SubjectStats stats;
  final VoidCallback onCards;
  final VoidCallback? onActivities;
  final VoidCallback onTutor;

  @override
  Widget build(BuildContext context) {
    final String cardsLabel = stats.dueCards > 0
        ? '${context.l10n.cardsShort} · ${context.fmt.integer(stats.dueCards)}'
        : context.l10n.cardsShort;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          LibraryChip(
            label: cardsLabel,
            icon: Icons.style_outlined,
            onTap: onCards,
          ),
          if (onActivities != null) ...<Widget>[
            const SizedBox(width: 8),
            LibraryChip(
              label: context.l10n.activitiesShort,
              icon: Icons.widgets_outlined,
              onTap: onActivities,
            ),
          ],
          const SizedBox(width: 8),
          LibraryChip(
            label: context.l10n.tutorShort,
            icon: Icons.chat_bubble_outline_rounded,
            onTap: onTutor,
          ),
        ],
      ),
    );
  }
}

class _BookToc extends StatelessWidget {
  const _BookToc({
    required this.tree,
    required this.index,
    required this.current,
    required this.exerciseCounts,
    required this.onOpenLesson,
  });

  final BookTree tree;
  final int index;
  final Lesson? current;
  final Map<String, int> exerciseCounts;
  final ValueChanged<Lesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final Book book = tree.book;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 30,
                child: Text(
                  context.fmt.integer(index),
                  style: theme.tocNumeral,
                ),
              ),
              Expanded(
                child: Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.itemTitle.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: theme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${context.fmt.integer(tree.completedCount)} / '
                '${context.fmt.integer(tree.lessonCount)}',
                style: theme.meta,
              ),
            ],
          ),
        ),
        if (tree.units.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              context.l10n.bookNoUnits,
              style: theme.meta.copyWith(fontSize: 12),
            ),
          )
        else
          for (int i = 0; i < tree.units.length; i++)
            _UnitToc(
              unit: tree.units[i],
              current: current,
              expandWhenIdle: i == 0 && current == null,
              exerciseCounts: exerciseCounts,
              onOpenLesson: onOpenLesson,
            ),
      ],
    );
  }
}

class _UnitToc extends StatelessWidget {
  const _UnitToc({
    required this.unit,
    required this.current,
    required this.expandWhenIdle,
    required this.exerciseCounts,
    required this.onOpenLesson,
  });

  final UnitNode unit;
  final Lesson? current;
  final bool expandWhenIdle;
  final Map<String, int> exerciseCounts;
  final ValueChanged<Lesson> onOpenLesson;

  /// Units carry no page of their own; the first chapter's opening page is the
  /// honest anchor, and it is omitted when the book has none.
  int? get _pageStart {
    for (final ChapterNode chapter in unit.chapters) {
      final int? page = chapter.chapter.pageStart;
      if (page != null) return page;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final ChapterNode? implicit = unit.singleImplicitChapter;
    final int? page = _pageStart;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: _unitHolds(unit, current) || expandWhenIdle,
        tilePadding: const EdgeInsetsDirectional.only(start: 26, end: 8),
        childrenPadding: EdgeInsets.zero,
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        iconColor: theme.inkSoft,
        collapsedIconColor: theme.inkMuted,
        title: _TocLine(
          title: unit.unit.title,
          titleStyle: TextStyle(
            fontFamily: theme.naskh ? theme.itemTitle.fontFamily : null,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: theme.inkSoft,
          ),
          trailing: page == null
              ? null
              : context.l10n.pageShort(context.fmt.integer(page)),
        ),
        children: <Widget>[
          if (implicit != null)
            for (final Lesson lesson in implicit.lessons)
              _LessonTocRow(
                lesson: lesson,
                current: current,
                indent: 26,
                hasNotes: (exerciseCounts[lesson.id] ?? 0) > 0,
                onTap: () => onOpenLesson(lesson),
              )
          else
            for (final ChapterNode chapter in unit.chapters)
              _ChapterToc(
                chapter: chapter,
                current: current,
                exerciseCounts: exerciseCounts,
                onOpenLesson: onOpenLesson,
              ),
        ],
      ),
    );
  }
}

class _ChapterToc extends StatelessWidget {
  const _ChapterToc({
    required this.chapter,
    required this.current,
    required this.exerciseCounts,
    required this.onOpenLesson,
  });

  final ChapterNode chapter;
  final Lesson? current;
  final Map<String, int> exerciseCounts;
  final ValueChanged<Lesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final int? page = chapter.chapter.pageStart;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(34, 6, 8, 2),
          child: _TocLine(
            title: chapter.chapter.title,
            titleStyle: TextStyle(
              fontFamily: theme.naskh ? theme.itemTitle.fontFamily : null,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.inkMuted,
            ),
            trailing: page == null
                ? null
                : context.l10n.pageShort(context.fmt.integer(page)),
          ),
        ),
        for (final Lesson lesson in chapter.lessons)
          _LessonTocRow(
            lesson: lesson,
            current: current,
            indent: 34,
            hasNotes: (exerciseCounts[lesson.id] ?? 0) > 0,
            onTap: () => onOpenLesson(lesson),
          ),
      ],
    );
  }
}

/// A title, a dotted leader that fills the gap, and an optional page number.
class _TocLine extends StatelessWidget {
  const _TocLine({
    required this.title,
    required this.titleStyle,
    this.trailing,
  });

  final String title;
  final TextStyle titleStyle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        ),
        const SizedBox(width: 4),
        const Expanded(child: DottedLeader()),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 4),
          Text(trailing!, style: context.manuscript.meta),
        ],
      ],
    );
  }
}

class _LessonTocRow extends StatelessWidget {
  const _LessonTocRow({
    required this.lesson,
    required this.current,
    required this.indent,
    required this.hasNotes,
    required this.onTap,
  });

  final Lesson lesson;
  final Lesson? current;
  final double indent;
  final bool hasNotes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final l10n = context.l10n;
    final bool done = lesson.completedAt != null;
    final bool isCurrent = current != null && current!.id == lesson.id;
    final IconData icon = done
        ? Icons.check_circle_rounded
        : isCurrent
        ? Icons.bookmark_rounded
        : Icons.circle_outlined;
    final Color iconColor = done
        ? theme.success
        : isCurrent
        ? theme.accentInk
        : theme.leader;
    final String status = done
        ? l10n.subjectLessonComplete
        : isCurrent
        ? l10n.lessonStatusCurrent
        : l10n.lessonNotStarted;
    final int? pageStart = lesson.pageStart;
    final List<String> parts = <String>[
      lesson.title,
      if (pageStart != null) l10n.subjectLessonPage(context.fmt.integer(pageStart)),
      status,
    ];
    return Semantics(
      button: true,
      label: parts.join('، '),
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: indent),
        child: Material(
          color: isCurrent ? theme.selected : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(icon, size: 16, color: iconColor),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        lesson.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.itemTitle.copyWith(
                          fontSize: 12.5,
                          fontWeight: isCurrent
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: theme.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(child: DottedLeader()),
                    if (hasNotes) ...<Widget>[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_note_rounded,
                        size: 14,
                        color: theme.inkMuted,
                      ),
                    ],
                    if (isCurrent) ...<Widget>[
                      const SizedBox(width: 4),
                      Text(
                        l10n.lessonCurrent,
                        style: theme.label.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: theme.accentInk,
                        ),
                      ),
                    ] else if (pageStart != null) ...<Widget>[
                      const SizedBox(width: 4),
                      Text(
                        l10n.pageShort(context.fmt.integer(pageStart)),
                        style: theme.meta,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoBooks extends StatelessWidget {
  const _NoBooks();

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.auto_stories_outlined,
            size: 40,
            color: theme.goldDeep,
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.subjectNoBooks,
            textAlign: TextAlign.center,
            style: theme.sectionTitle.copyWith(color: theme.ink),
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.subjectNoBooksHint,
            textAlign: TextAlign.center,
            style: theme.meta.copyWith(fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}
