/// One lesson card as a physical stack: the current card centred with the rest
/// of the deck peeking behind, a tap that flips it, and a drag that rates it in
/// four physical directions with the exact next interval shown at each edge.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/motion.dart';
import '../domain/srs.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import 'blocks/study_block_view.dart';
import 'blocks/study_stored_figure.dart';
import 'rating_grid.dart';

/// How far a card must travel before the drop becomes a rating: far enough to
/// be deliberate, short enough to feel light.
const double cardRateDistance = 96;

/// A nudge smaller than this leaves the rating unchanged.
const double _hintDistance = 18;

class CardDeckView extends StatefulWidget {
  const CardDeckView({
    super.key,
    required this.item,
    required this.revealed,
    required this.busy,
    required this.onFlip,
    required this.onRate,
  });

  final CardWithState item;

  /// Owned by the screen so the fallback buttons share the same gate: nothing
  /// can be rated before the answer is visible.
  final bool revealed;
  final bool busy;
  final VoidCallback onFlip;
  final ValueChanged<SrsGrade> onRate;

  @override
  State<CardDeckView> createState() => _CardDeckViewState();
}

class _CardDeckViewState extends State<CardDeckView> {
  Offset _drag = Offset.zero;
  bool _dragging = false;

  bool get _canSwipe => widget.revealed && !widget.busy;

  SrsGrade? get _dragGrade {
    if (_drag.distance < _hintDistance) return null;
    if (_drag.dx.abs() >= _drag.dy.abs()) {
      return _drag.dx > 0 ? SrsGrade.good : SrsGrade.again;
    }
    return _drag.dy < 0 ? SrsGrade.easy : SrsGrade.hard;
  }

  bool _pastThreshold(SrsGrade grade) => switch (grade) {
    SrsGrade.good => _drag.dx >= cardRateDistance,
    SrsGrade.again => _drag.dx <= -cardRateDistance,
    SrsGrade.easy => _drag.dy <= -cardRateDistance,
    SrsGrade.hard => _drag.dy >= cardRateDistance,
  };

  void _onPanStart(DragStartDetails details) {
    setState(() => _dragging = true);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() => _drag += details.delta);
  }

  void _onPanEnd(DragEndDetails details) {
    final SrsGrade? grade = _dragGrade;
    final bool rate = grade != null && _pastThreshold(grade);
    setState(() {
      _dragging = false;
      _drag = Offset.zero;
    });
    if (rate) widget.onRate(grade);
  }

  void _onPanCancel() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _drag = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = reduceMotionOf(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // A card is a physical object, not a column of text: it keeps a
        // comfortable measure and stays centred on wide screens.
        final double width = math.min(constraints.maxWidth, 560);
        final double tilt = reduce || !_dragging
            ? 0
            : (_drag.dx / width).clamp(-1.0, 1.0) * 0.045;
        final Offset shift = reduce || !_dragging
            ? Offset.zero
            : Offset(
                _drag.dx.clamp(-64.0, 64.0) * 0.35,
                _drag.dy.clamp(-64.0, 64.0) * 0.35,
              );
        return Center(
          child: SizedBox(
            width: width,
            height: constraints.maxHeight,
            child: Stack(
              children: <Widget>[
                const Positioned(
                  top: AppSpacing.md + AppSpacing.xxs,
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  bottom: 0,
                  child: _DeckSheet(opacity: 0.28),
                ),
                const Positioned(
                  top: AppSpacing.xs,
                  left: AppSpacing.xxs,
                  right: AppSpacing.xxs,
                  bottom: AppSpacing.sm,
                  child: _DeckSheet(opacity: 0.55),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  bottom: AppSpacing.md,
                  child: Semantics(
                    container: true,
                    button: !widget.revealed && !widget.busy,
                    label: widget.revealed
                        ? null
                        : context.l10n.lessonCardsFlip,
                    child: GestureDetector(
                      key: const ValueKey<String>('lesson-card-deck'),
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.revealed || widget.busy
                          ? null
                          : widget.onFlip,
                      onPanStart: _canSwipe ? _onPanStart : null,
                      onPanUpdate: _canSwipe ? _onPanUpdate : null,
                      onPanEnd: _canSwipe ? _onPanEnd : null,
                      onPanCancel: _canSwipe ? _onPanCancel : null,
                      child: AnimatedContainer(
                        duration: reduce || _dragging
                            ? Duration.zero
                            : AppDurations.normal,
                        curve: AppDurations.curve,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateZ(tilt)
                          ..setTranslationRaw(shift.dx, shift.dy, 0),
                        child: _FlipCard(
                          revealed: widget.revealed,
                          front: _CardFace(
                            card: widget.item.card,
                            front: true,
                            revealed: false,
                          ),
                          back: _CardFace(
                            card: widget.item.card,
                            front: false,
                            revealed: widget.revealed,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_dragging)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Stack(
                        children: <Widget>[
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: AppSpacing.xs,
                              ),
                              child: _hint(context, SrsGrade.good),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: AppSpacing.xs,
                              ),
                              child: _hint(context, SrsGrade.again),
                            ),
                          ),
                          Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.xs,
                              ),
                              child: _hint(context, SrsGrade.easy),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: _hint(context, SrsGrade.hard),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _hint(BuildContext context, SrsGrade grade) {
    final bool active = _dragGrade == grade;
    final Color color = studyGradeColor(context.scheme, grade);
    return IgnorePointer(
      child: Container(
        key: ValueKey<String>('lesson-card-hint-${grade.name}'),
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: color.withValues(alpha: active ? 1 : 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // A compass arrow, not a reading-direction arrow: the swipe is the
            // same physical direction in every language.
            Icon(
              _hintArrow(grade),
              size: 14,
              color: active ? color : color.withValues(alpha: 0.7),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(
              child: Text(
                '${studyGradeLabel(context, grade)} · '
                '${studyIntervalLabel(context, widget.item.state, grade)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(
                  color: active ? color : context.scheme.onSurfaceVariant,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _hintArrow(SrsGrade grade) => switch (grade) {
    SrsGrade.good => Icons.east,
    SrsGrade.again => Icons.west,
    SrsGrade.easy => Icons.arrow_upward,
    SrsGrade.hard => Icons.arrow_downward,
  };
}

class _DeckSheet extends StatelessWidget {
  const _DeckSheet({required this.opacity});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          color: context.scheme.surface.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(AppRadii.sheet),
          border: Border.all(
            color: context.scheme.outlineVariant.withValues(alpha: opacity),
          ),
        ),
      ),
    );
  }
}

/// One face of the card. A lone question is centred like a physical flashcard
/// and set in the reading face at full size; complex content, like poetry or a
/// table, keeps the reading-direction alignment and scrolls when it does not
/// fit. Once the answer is showing, the card itself must own vertical drags or
/// the Easy/Hard swipes would scroll the text instead, so the scroll gesture is
/// kept only while the content truly overflows.
class _CardFace extends StatefulWidget {
  const _CardFace({
    required this.card,
    required this.front,
    required this.revealed,
  });

  final Flashcard card;
  final bool front;
  final bool revealed;

  @override
  State<_CardFace> createState() => _CardFaceState();
}

class _CardFaceState extends State<_CardFace> {
  /// Space above the card for the half of the badge that sits on the border.
  static const double _badgeSpace = 22;

  final ScrollController _scroll = ScrollController();
  bool _overflows = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _measure() {
    if (!mounted || !_scroll.hasClients) return;
    _note(_scroll.position.maxScrollExtent > 0);
  }

  void _note(bool overflows) {
    if (overflows == _overflows) return;
    // Extents are known during layout; rebuild after the frame instead.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && overflows != _overflows) {
        setState(() => _overflows = overflows);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<StudyBlock> blocks = widget.front
        ? widget.card.displayFrontBlocks
        : widget.card.displayBackBlocks;
    final bool scrollable = !widget.revealed || _overflows;
    // A single plain sentence is the usual grammar or vocabulary question;
    // centring it reads like a card. Structured content keeps its own shape.
    final bool centred = blocks.length == 1 && blocks.first.type == 'text';
    final Color faceColor = widget.front
        ? context.scheme.primary
        : context.scheme.tertiary;
    final Color faceInk = widget.front
        ? context.scheme.onPrimary
        : context.scheme.onTertiary;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(
          top: _badgeSpace,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.sheet),
              border: Border.all(
                color: context.scheme.primary.withValues(alpha: 0.42),
                width: 2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: context.scheme.shadow.withValues(alpha: 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.sheet - 2),
              child: Stack(
                children: <Widget>[
                  PositionedDirectional(
                    top: AppSpacing.sm,
                    end: AppSpacing.sm,
                    child: _FaceAccent(front: widget.front, color: faceColor),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg + AppSpacing.xxs,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (ScrollMetricsNotification notification) {
                        _note(notification.metrics.maxScrollExtent > 0);
                        return false;
                      },
                      child: LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              return SingleChildScrollView(
                                controller: _scroll,
                                physics: scrollable
                                    ? const ClampingScrollPhysics()
                                    : const NeverScrollableScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Center(
                                    child: StudySubjectScope(
                                      subjectId: widget.card.subjectId,
                                      child: StudyBlockList(
                                        blocks,
                                        textAlign: centred
                                            ? TextAlign.center
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: _badgeSpace,
          left: 0,
          right: 0,
          child: Center(
            child: FractionalTranslation(
              translation: const Offset(0, -0.5),
              child: _FaceBadge(
                front: widget.front,
                color: faceColor,
                ink: faceInk,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The pill on the card's top border: rose for the question, green for the
/// answer, so the face is readable at a glance without reading the text first.
class _FaceBadge extends StatelessWidget {
  const _FaceBadge({
    required this.front,
    required this.color,
    required this.ink,
  });

  final bool front;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            front
                ? Icons.help_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 19,
            color: ink,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            front
                ? context.l10n.lessonCardsQuestion
                : context.l10n.lessonCardsAnswer,
            style: context.text.titleSmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small, quiet marker in the card's corner: a bulb while the question is
/// hidden, a tick once the answer is showing.
class _FaceAccent extends StatelessWidget {
  const _FaceAccent({required this.front, required this.color});

  final bool front;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(
          front ? Icons.lightbulb_rounded : Icons.task_alt_rounded,
          size: 20,
          color: color.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}

/// The two visible faces, joined by a short Y rotation. Reduce-motion gets a
/// cross-fade instead of the flip.
class _FlipCard extends StatefulWidget {
  const _FlipCard({
    required this.revealed,
    required this.front,
    required this.back,
  });

  final bool revealed;
  final Widget front;
  final Widget back;

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard>
    with SingleTickerProviderStateMixin {
  // Created up front: the reduce-motion path never reads the animation, and a
  // lazy controller would otherwise be born inside dispose(), which is too
  // late to look up a ticker.
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.revealed ? 1 : 0,
    );
    _curve = CurvedAnimation(parent: _controller, curve: AppDurations.curve);
  }

  @override
  void didUpdateWidget(covariant _FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealed == widget.revealed) return;
    if (reduceMotionOf(context)) {
      _controller.value = widget.revealed ? 1 : 0;
    } else if (widget.revealed) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotionOf(context)) {
      return AnimatedSwitcher(
        duration: AppDurations.fast,
        child: KeyedSubtree(
          key: ValueKey<bool>(widget.revealed),
          child: widget.revealed ? widget.back : widget.front,
        ),
      );
    }
    return AnimatedBuilder(
      animation: _curve,
      builder: (BuildContext context, Widget? _) {
        final double angle = _curve.value * math.pi;
        final bool showBack = angle >= math.pi / 2;
        final Widget face = showBack ? widget.back : widget.front;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(angle),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: face,
                )
              : face,
        );
      },
    );
  }
}
