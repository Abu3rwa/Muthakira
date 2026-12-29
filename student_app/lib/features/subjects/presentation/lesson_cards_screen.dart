/// One lesson's cards as a single round: every card of the lesson on the same
/// schedule engine, a card stack with flip and four-way swipe rating, a finish
/// screen with the missed set repeated as a practice pass, and the four rating
/// buttons always one tap away for anyone who cannot swipe.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../domain/srs.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import '../domain/study_taxonomy.dart';
import 'card_deck.dart';
import 'rating_grid.dart';
import 'study_backdrop.dart';
import 'study_round.dart';
import 'study_ui.dart';

class LessonCardsScreen extends StatefulWidget {
  const LessonCardsScreen({
    super.key,
    required this.subjectId,
    required this.lessonId,
  });

  final String subjectId;
  final String lessonId;

  @override
  State<LessonCardsScreen> createState() => _LessonCardsScreenState();
}

class _LessonCardsScreenState extends State<LessonCardsScreen> {
  late Future<void> _boot = _prepare();
  Lesson? _lesson;
  StudySession? _session;
  CardWithState? _current;
  bool _revealed = false;
  bool _buttonsOpen = false;
  bool _busy = false;

  /// The ratings of the finished round, and the lesson's cards as they stand
  /// after it: both feed the counters, the next-review line and the part links.
  List<SessionRating> _ratings = const <SessionRating>[];
  List<CardWithState> _lessonCards = const <CardWithState>[];
  Duration? _nextDelay;

  @override
  void dispose() {
    _boot.ignore();
    super.dispose();
  }

  Future<void> _prepare() async {
    final StudyCardRepository cards = context.studyCards;
    final StudyLibraryRepository library = context.studyLibrary;
    final Lesson? lesson = await library.findLesson(widget.lessonId);
    final LessonLocation? location = await library.locateLesson(
      widget.lessonId,
    );
    if (lesson == null ||
        location == null ||
        location.subjectId != widget.subjectId) {
      throw StudyNotFoundException('lesson', widget.lessonId);
    }
    StudySession? session = await cards.activeSession(
      subjectId: widget.subjectId,
      lessonId: widget.lessonId,
    );
    session ??= await cards.startSession(
      subjectId: widget.subjectId,
      lessonId: widget.lessonId,
    );
    final CardWithState? current = await nextExistingCard(cards, session);
    if (current == null && !session.isFinished) {
      await cards.endSession(session.id);
      session = (await cards.findSession(session.id)) ?? session;
    }
    // Returning to a round that already finished lands on its summary, so the
    // counters and part links are loaded the same way the last rating loads
    // them.
    List<SessionRating> ratings = const <SessionRating>[];
    List<CardWithState> lessonCards = const <CardWithState>[];
    Duration? nextDelay;
    if (current == null && session.reviewedCount > 0) {
      ratings = await cards.ratingsForSession(session.id);
      lessonCards = await cards.lessonCards(
        subjectId: widget.subjectId,
        lessonId: widget.lessonId,
      );
      nextDelay = _soonestDelay(lessonCards);
    }
    if (!mounted) return;
    setState(() {
      _lesson = lesson;
      _session = session;
      _current = current;
      _ratings = ratings;
      _lessonCards = lessonCards;
      _nextDelay = nextDelay;
      _revealed = false;
      _buttonsOpen = false;
      _busy = false;
    });
  }

  void _restart() {
    setState(() {
      _session = null;
      _current = null;
      _boot = _prepare();
    });
  }

  void _flip() {
    if (_revealed || _busy) return;
    setState(() => _revealed = true);
  }

  Future<void> _rate(SrsGrade grade) async {
    final StudySession? session = _session;
    final CardWithState? item = _current;
    if (session == null || item == null || _busy || !_revealed) return;
    final StudyCardRepository cards = context.studyCards;
    setState(() => _busy = true);
    try {
      final StudySession updated = await rateStudyCard(
        cards: cards,
        session: session,
        item: item,
        grade: grade,
      );
      final CardWithState? nextCard = updated.isFinished
          ? null
          : await nextExistingCard(cards, updated);
      List<SessionRating> ratings = _ratings;
      List<CardWithState> lessonCards = _lessonCards;
      Duration? nextDelay = _nextDelay;
      if (updated.isFinished) {
        ratings = await cards.ratingsForSession(updated.id);
        lessonCards = await cards.lessonCards(
          subjectId: widget.subjectId,
          lessonId: widget.lessonId,
        );
        nextDelay = _soonestDelay(lessonCards);
      }
      if (!mounted) return;
      setState(() {
        _session = updated;
        _current = nextCard;
        _ratings = ratings;
        _lessonCards = lessonCards;
        _nextDelay = nextDelay;
        _revealed = false;
        _buttonsOpen = false;
        _busy = false;
      });
    } on SrsConflictException {
      if (!mounted) return;
      final CardWithState? fresh = await cards.cardWithState(item.card.id);
      if (!mounted) return;
      setState(() {
        _current = fresh ?? _current;
        _revealed = false;
        _busy = false;
      });
      context.snack(context.l10n.studyCardChanged);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.snack(studyFailureMessage(context.l10n, error));
    }
  }

  /// The shortest interval this lesson's next learning step or review will
  /// take, measured from each card's own last rating so it needs no clock.
  Duration? _soonestDelay(List<CardWithState> cards) {
    Duration? best;
    for (final CardWithState item in cards) {
      final DateTime? from = item.state.lastReviewedAt;
      if (item.state.isNew || from == null) continue;
      final Duration delay = item.state.dueAt.difference(from);
      if (best == null || delay < best) best = delay;
    }
    return best;
  }

  Future<void> _repeatMissed() async {
    final StudySession? session = _session;
    if (session == null || _busy) return;
    final List<String> missed = <String>[
      for (final SessionRating rating in _ratings)
        if (rating.grade == SrsGrade.again || rating.grade == SrsGrade.hard)
          rating.cardId,
    ];
    if (missed.isEmpty) return;
    final StudyCardRepository cards = context.studyCards;
    setState(() => _busy = true);
    try {
      final StudySession repeat = await cards.startSession(
        subjectId: widget.subjectId,
        lessonId: widget.lessonId,
        cardIds: missed,
        practiceOnly: true,
      );
      final CardWithState? current = await nextExistingCard(cards, repeat);
      if (current == null) {
        // Every missed card was deleted since the round finished; do not leave
        // an empty practice pass behind.
        await cards.endSession(repeat.id);
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (!mounted) return;
      setState(() {
        _session = repeat;
        _current = current;
        _ratings = const <SessionRating>[];
        _revealed = false;
        _buttonsOpen = false;
        _busy = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      context.snack(studyFailureMessage(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: _lesson?.title ?? context.l10n.lessonCardsTitle,
      centerTitle: true,
      backdrop: const StudyBackdrop(),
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
          if (_current != null) return _roundView(_current!);
          return _session!.reviewedCount > 0 ? _finishView() : _emptyView();
        },
      ),
    );
  }

  Widget _roundView(CardWithState item) {
    final double gutter = AppSpacing.gutterOf(context);
    final StudySession session = _session!;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The rating controls can grow past the screen at large text scales.
        // They get at most half the page and scroll inside that slot, so the
        // deck never squeezes the page into an overflow.
        final double maxControls = constraints.maxHeight.isFinite
            ? constraints.maxHeight / 2
            : double.infinity;
        return Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                gutter,
                AppSpacing.sm,
                gutter,
                AppSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    flex: 2,
                    child: _TrackPill(
                      label: context.l10n.studyProgress(
                        context.fmt.integer(session.cursor + 1),
                        context.fmt.integer(session.total),
                      ),
                      icon: Icons.style_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: _TrackPill(
                      label: cardSourceLabel(context, item.card.source),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: LinearProgressIndicator(
                  value: session.total == 0
                      ? 0
                      : session.cursor / session.total,
                  minHeight: 8,
                  backgroundColor: context.scheme.surface.withValues(
                    alpha: 0.75,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.md,
                  gutter,
                  AppSpacing.sm,
                ),
                child: CardDeckView(
                  key: ValueKey<String>('lesson-deck-${item.card.id}'),
                  item: item,
                  revealed: _revealed,
                  busy: _busy,
                  onFlip: _flip,
                  onRate: _rate,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxControls),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    gutter,
                    0,
                    gutter,
                    AppSpacing.md,
                  ),
                  child: _controls(item),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _controls(CardWithState item) {
    if (!_revealed) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
              textStyle: context.text.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: _busy ? null : _flip,
            icon: const Icon(Icons.visibility_outlined, size: 22),
            label: Text(context.l10n.studyShowAnswer),
          ),
        ),
      );
    }
    final bool practice = _session!.practiceOnly;
    return _PaperPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (practice) ...<Widget>[
            Text(
              context.l10n.lessonCardsPracticeOnlyNote,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          Text(
            context.l10n.lessonCardsSwipeHint,
            style: context.text.labelSmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
          // Stacked instead of a Row: at 320dp and 1.6x the toggle label and
          // the hint cannot share one line without clipping.
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _buttonsOpen = !_buttonsOpen),
              child: Text(
                _buttonsOpen
                    ? context.l10n.lessonCardsHideButtons
                    : context.l10n.lessonCardsUseButtons,
              ),
            ),
          ),
          if (_buttonsOpen)
            StudyRatingGrid(state: item.state, disabled: _busy, onRate: _rate),
        ],
      ),
    );
  }

  Widget _emptyView() {
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterOf(context),
        vertical: AppSpacing.lg,
      ),
      children: <Widget>[
        EmptyView(
          title: context.l10n.lessonCardsEmpty,
          message: context.l10n.lessonCardsEmptyHint,
          icon: Icons.style_outlined,
        ),
      ],
    );
  }

  Widget _finishView() {
    final StudySession session = _session!;
    int good = 0;
    int missed = 0;
    for (final SessionRating rating in _ratings) {
      if (rating.grade == SrsGrade.again || rating.grade == SrsGrade.hard) {
        missed += 1;
      } else {
        good += 1;
      }
    }
    final List<_MissedPart> parts = _missedParts();
    final String? when = _nextDelay == null
        ? null
        : (_nextDelay! <= Duration.zero
              ? context.l10n.cardDueBadge
              : studyDelayLabel(context, _nextDelay!));
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutterOf(context),
        vertical: AppSpacing.xl,
      ),
      children: <Widget>[
        _PaperPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.task_alt_rounded,
                size: 56,
                color: context.scheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.lessonCardsFinishTitle,
                textAlign: TextAlign.center,
                style: context.text.headlineSmall,
              ),
              if (session.practiceOnly) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.lessonCardsPracticeOnlyNote,
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l10n.lessonCardsGoodLine(good),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.lessonCardsMissedLine(missed),
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
              if (when != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.lessonCardsNextReview(when),
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (missed > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                if (parts.isNotEmpty) ...<Widget>[
                  Text(
                    context.l10n.lessonCardsMissedSources,
                    style: context.text.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      for (final _MissedPart part in parts)
                        ActionChip(
                          label: Text(part.label, maxLines: 1),
                          onPressed: () => context.push<void>(
                            Routes.lessonPartOf(
                              widget.subjectId,
                              widget.lessonId,
                              part.id,
                            ),
                          ),
                        ),
                    ],
                  ),
                ] else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => context.push<void>(
                        Routes.lessonOf(widget.subjectId, widget.lessonId),
                      ),
                      icon: const Icon(Icons.article_outlined, size: 18),
                      label: Text(context.l10n.lessonCardsOpenLesson),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: context.l10n.lessonCardsRepeat,
                  icon: Icons.replay_rounded,
                  onPressed: _busy ? null : _repeatMissed,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: context.l10n.done,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The cited parts of the missed cards, in the order the cards were rated.
  List<_MissedPart> _missedParts() {
    final Lesson? lesson = _lesson;
    if (lesson == null || lesson.parts.isEmpty) return const <_MissedPart>[];
    final Map<String, CardWithState> byId = <String, CardWithState>{
      for (final CardWithState item in _lessonCards) item.card.id: item,
    };
    final Set<String> seen = <String>{};
    final List<_MissedPart> out = <_MissedPart>[];
    for (final SessionRating rating in _ratings) {
      if (rating.grade == SrsGrade.good || rating.grade == SrsGrade.easy) {
        continue;
      }
      final CardWithState? item = byId[rating.cardId];
      if (item == null) continue;
      for (final SourceRef ref in item.card.sourceRefs) {
        final String? partId = ref.partId;
        if (partId == null || !seen.add(partId)) continue;
        LessonPart? part;
        for (final LessonPart candidate in lesson.parts) {
          if (candidate.id == partId) {
            part = candidate;
            break;
          }
        }
        if (part == null) continue;
        out.add(_MissedPart(id: part.id, label: _partLabel(part)));
      }
    }
    return out;
  }

  String _partLabel(LessonPart part) {
    final String heading = part.heading?.trim() ?? '';
    if (heading.isNotEmpty) return heading;
    return taxonomyLabel(
      lessonRoles,
      part.role,
      arabic: Localizations.localeOf(context).languageCode == 'ar',
    );
  }
}

class _MissedPart {
  const _MissedPart({required this.id, required this.label});

  final String id;
  final String label;
}

/// A cream panel that keeps the round's text readable over the illustration.
class _PaperPanel extends StatelessWidget {
  const _PaperPanel({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.scheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: context.scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: child,
    );
  }
}

/// A small cream pill on the illustration carrying the round's counters.
class _TrackPill extends StatelessWidget {
  const _TrackPill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: context.scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: context.scheme.primary),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(
                color: context.scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
