/// One review run: reveal-first, four SM-2-inspired ratings that advertise the
/// exact next interval, and progress that survives leaving the screen because
/// the queue lives in the durable session, not in widget memory.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/srs.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import 'blocks/study_block_view.dart';
import 'blocks/study_stored_figure.dart';
import 'rating_grid.dart';
import 'study_round.dart';
import 'study_ui.dart';

class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({super.key, this.subjectId});

  /// Null studies every subject; a subject id studies only that subject.
  final String? subjectId;

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  late Future<void> _boot = _prepare();
  StudySession? _session;
  CardWithState? _current;
  String? _subjectName;
  bool _revealed = false;
  bool _hintShown = false;
  bool _rating = false;

  @override
  void dispose() {
    _boot.ignore();
    super.dispose();
  }

  Future<void> _prepare() async {
    final StudyCardRepository cards = context.studyCards;
    final StudyLibraryRepository library = context.studyLibrary;
    StudySession? session = await cards.activeSession(
      subjectId: widget.subjectId,
    );
    session ??= await cards.startSession(subjectId: widget.subjectId);
    final CardWithState? current = await nextExistingCard(cards, session);
    final String? subjectId = session.subjectId ?? widget.subjectId;
    final String? name = subjectId == null
        ? null
        : (await library.findSubject(subjectId))?.name;
    if (current == null && !session.isFinished) {
      await cards.endSession(session.id);
      session = (await cards.findSession(session.id)) ?? session;
    }
    if (!mounted) return;
    setState(() {
      _session = session;
      _current = current;
      _subjectName = name;
      _revealed = false;
      _hintShown = false;
      _rating = false;
    });
  }

  /// A queued card can be deleted between sessions; [nextExistingCard] walks
  /// the session past it.
  void _restart() {
    setState(() {
      _session = null;
      _current = null;
      _boot = _prepare();
    });
  }

  Future<void> _rate(SrsGrade grade) async {
    final StudySession? session = _session;
    final CardWithState? item = _current;
    if (session == null || item == null || _rating) return;
    final StudyCardRepository cards = context.studyCards;
    setState(() => _rating = true);
    late final StudySession updated;
    try {
      updated = await rateStudyCard(
        cards: cards,
        session: session,
        item: item,
        grade: grade,
      );
    } on SrsConflictException {
      if (!mounted) return;
      final CardWithState? fresh = await cards.cardWithState(item.card.id);
      if (!mounted) return;
      setState(() {
        _current = fresh ?? _current;
        _revealed = false;
        _hintShown = false;
        _rating = false;
      });
      context.snack(context.l10n.studyCardChanged);
      return;
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _rating = false);
      context.snack(studyFailureMessage(context.l10n, error));
      return;
    }
    final StudySession next = updated;
    final CardWithState? nextCard = next.isFinished
        ? null
        : await nextExistingCard(cards, next);
    if (!mounted) return;
    setState(() {
      _session = next;
      _current = nextCard;
      _revealed = false;
      _hintShown = false;
      _rating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title:
          _subjectName ??
          (widget.subjectId == null
              ? context.l10n.studyAllTitle
              : context.l10n.studyTitle),
      child: FutureBuilder<void>(
        future: _boot,
        builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
          if (_session == null) {
            if (snapshot.hasError) {
              return EmptyView(
                title: context.l10n.errorTitle,
                message: studyFailureMessage(context.l10n, snapshot.error!),
                icon: Icons.error_outline,
                action: PrimaryButton(
                  label: context.l10n.retry,
                  onPressed: _restart,
                  expanded: false,
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          if (_current != null) return _cardView(_current!);
          return _session!.reviewedCount > 0 ? _summary() : _empty();
        },
      ),
    );
  }

  Widget _cardView(CardWithState item) {
    final double gutter = AppSpacing.gutterOf(context);
    final StudySession session = _session!;
    final bool hasLesson = item.card.lessonId != null;
    final List<StudyBlock> hintBlocks = item.card.displayHintBlocks;
    final bool hasHint = hintBlocks.isNotEmpty;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.sm,
        gutter,
        AppSpacing.xl,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.l10n.studyProgress(
                  context.fmt.integer(session.cursor + 1),
                  context.fmt.integer(session.total),
                ),
                style: context.text.labelMedium?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              cardSourceLabel(context, item.card.source),
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: LinearProgressIndicator(
            value: session.total == 0 ? 0 : session.cursor / session.total,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                StudySubjectScope(
                  subjectId: item.card.subjectId,
                  child: StudyBlockList(
                    item.card.displayFrontBlocks,
                    compact: true,
                  ),
                ),
                if (_hintShown && hasHint) ...<Widget>[
                  const Divider(height: AppSpacing.xl),
                  Text(
                    context.l10n.studyHintTitle,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  StudySubjectScope(
                    subjectId: item.card.subjectId,
                    child: StudyBlockList(hintBlocks, compact: true),
                  ),
                ],
                if (_revealed) ...<Widget>[
                  const Divider(height: AppSpacing.xl),
                  StudySubjectScope(
                    subjectId: item.card.subjectId,
                    child: StudyBlockList(
                      item.card.displayBackBlocks,
                      compact: true,
                    ),
                  ),
                  if (hasLesson) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => context.push<void>(
                          Routes.lessonOf(
                            item.card.subjectId,
                            item.card.lessonId!,
                          ),
                        ),
                        icon: const Icon(Icons.article_outlined, size: 18),
                        label: ContentText(
                          item.lessonTitle ?? context.l10n.studyLessonSource,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (!_revealed) ...<Widget>[
          if (hasHint) ...<Widget>[
            OutlinedButton.icon(
              onPressed: _rating
                  ? null
                  : () => setState(() => _hintShown = !_hintShown),
              icon: Icon(
                _hintShown
                    ? Icons.lightbulb_rounded
                    : Icons.lightbulb_outline_rounded,
                size: 18,
              ),
              label: Text(
                _hintShown
                    ? context.l10n.studyHideHint
                    : context.l10n.studyShowHint,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          PrimaryButton(
            label: context.l10n.studyShowAnswer,
            icon: Icons.visibility_outlined,
            onPressed: _rating ? null : () => setState(() => _revealed = true),
          ),
        ] else ...<Widget>[
          StudyRatingGrid(state: item.state, disabled: _rating, onRate: _rate),
          if (item.card.sourceRefs.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _SourcesCard(
              refs: item.card.sourceRefs,
              subjectId: item.card.subjectId,
            ),
          ],
        ],
      ],
    );
  }

  Widget _empty() {
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterOf(context),
        vertical: AppSpacing.lg,
      ),
      children: <Widget>[
        EmptyView(
          title: context.l10n.studyEmpty,
          message: context.l10n.studyEmptyHint,
          icon: Icons.task_alt_rounded,
        ),
        if (widget.subjectId != null)
          PrimaryButton(
            label: context.l10n.cardsManage,
            icon: Icons.style_outlined,
            onPressed: () async {
              await context.push<void>(Routes.cardsOf(widget.subjectId!));
              if (mounted) _restart();
            },
          ),
      ],
    );
  }

  Widget _summary() {
    final StudySession session = _session!;
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterOf(context),
        vertical: AppSpacing.xl,
      ),
      children: <Widget>[
        Icon(Icons.task_alt_rounded, size: 56, color: context.scheme.primary),
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l10n.studySummaryTitle,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          context.l10n.studyReviewedLine(session.reviewedCount),
          textAlign: TextAlign.center,
          style: context.text.titleMedium,
        ),
        if (session.againCount > 0) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.studyAgainLine(session.againCount),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: context.l10n.done,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class _SourcesCard extends StatefulWidget {
  const _SourcesCard({required this.refs, required this.subjectId});

  final List<SourceRef> refs;
  final String subjectId;

  @override
  State<_SourcesCard> createState() => _SourcesCardState();
}

class _SourcesCardState extends State<_SourcesCard> {
  late final Future<Map<String, Lesson?>> _lessons = _resolve();

  Future<Map<String, Lesson?>> _resolve() async {
    final Map<String, Lesson?> out = <String, Lesson?>{};
    for (final SourceRef ref in widget.refs) {
      final String? id = ref.lessonId;
      if (id == null || id.isEmpty || out.containsKey(id)) continue;
      out[id] = await context.studyLibrary.findLessonByPortableId(
        '$managedPortablePrefix$id',
      );
    }
    return out;
  }

  Future<void> _open(SourceRef ref, Lesson lesson) async {
    final String? part = ref.partId;
    final bool hasPart =
        part != null && lesson.parts.any((LessonPart p) => p.id == part);
    await context.push<void>(
      hasPart
          ? Routes.lessonPartOf(widget.subjectId, lesson.id, part)
          : Routes.lessonOf(widget.subjectId, lesson.id),
    );
  }

  String? _pages(SourceRef ref) {
    if (ref.pageStart == null) return null;
    if (ref.pageEnd == null || ref.pageEnd == ref.pageStart) {
      return context.l10n.subjectLessonPage(
        context.fmt.integer(ref.pageStart!),
      );
    }
    return context.l10n.subjectLessonRange(
      context.fmt.integer(ref.pageStart!),
      context.fmt.integer(ref.pageEnd!),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.menu_book_outlined,
                  size: 18,
                  color: context.scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(context.l10n.studySources, style: context.text.titleSmall),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            FutureBuilder<Map<String, Lesson?>>(
              future: _lessons,
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<Map<String, Lesson?>> snapshot,
                  ) {
                    final Map<String, Lesson?> lessons =
                        snapshot.data ?? const <String, Lesson?>{};
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (
                          int index = 0;
                          index < widget.refs.length;
                          index += 1
                        ) ...<Widget>[
                          if (index > 0) const SizedBox(height: AppSpacing.xs),
                          _SourceRow(
                            ref: widget.refs[index],
                            pages: _pages(widget.refs[index]),
                            lesson: widget.refs[index].lessonId == null
                                ? null
                                : lessons[widget.refs[index].lessonId],
                            resolved:
                                snapshot.connectionState ==
                                ConnectionState.done,
                            onOpen: (Lesson lesson) =>
                                _open(widget.refs[index], lesson),
                          ),
                        ],
                      ],
                    );
                  },
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.ref,
    required this.pages,
    required this.lesson,
    required this.resolved,
    required this.onOpen,
  });

  final SourceRef ref;
  final String? pages;
  final Lesson? lesson;
  final bool resolved;
  final ValueChanged<Lesson> onOpen;

  @override
  Widget build(BuildContext context) {
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.5,
    );
    final String quote = ref.quote?.trim() ?? '';
    final bool changed =
        lesson != null &&
        ref.lessonRevision > 0 &&
        lesson!.revision > 0 &&
        ref.lessonRevision != lesson!.revision;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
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
                color: context.scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Text(
                sourceOriginLabel(context, ref.origin),
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (pages != null)
              Text(
                pages!,
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        if (quote.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          ContentText(
            quote,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
        ],
        if (ref.lessonId != null) ...<Widget>[
          if (resolved && lesson == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(context.l10n.studySourceMissing, style: muted),
            )
          else if (lesson != null) ...<Widget>[
            if (changed)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Text(context.l10n.studySourceChanged, style: muted),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => onOpen(lesson!),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(context.l10n.studySourceOpen),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
