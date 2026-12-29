/// A bound subject book: jewelled cover, gold frame and a Naskh title.
library;

import 'package:flutter/material.dart';

import '../../core/theme/manuscript.dart';
import '../../core/theme/tokens.dart';
import '../../features/subjects/presentation/study_ui.dart';
import 'gold_progress.dart';

class BookCover extends StatefulWidget {
  const BookCover({
    super.key,
    required this.family,
    required this.icon,
    this.title,
    this.status,
    this.progress,
    this.size = const Size(88, 124),
    this.onTap,
    this.semanticLabel,
  });

  final BookFamily family;
  final IconData icon;
  final String? title;

  /// One quiet line under the title (home shows cards due or lessons read).
  final String? status;

  /// 0–1 reading progress; hidden when null.
  final double? progress;
  final Size size;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<BookCover> createState() => _BookCoverState();
}

class _BookCoverState extends State<BookCover> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final TextDirection direction = rtl ? TextDirection.rtl : TextDirection.ltr;
    final BorderRadius radius = const BorderRadiusDirectional.only(
      topStart: Radius.circular(5),
      bottomStart: Radius.circular(5),
      topEnd: Radius.circular(12),
      bottomEnd: Radius.circular(12),
    ).resolve(direction);
    final BorderRadius frameRadius = const BorderRadiusDirectional.only(
      topStart: Radius.circular(3),
      bottomStart: Radius.circular(3),
      topEnd: Radius.circular(9),
      bottomEnd: Radius.circular(9),
    ).resolve(direction);
    final bool ochre = widget.family == BookFamily.ochre;
    final Duration press = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : AppDurations.fast;
    final bool interactive = widget.onTap != null;

    final Widget cover = AnimatedScale(
      scale: _pressed ? 0.97 : 1,
      duration: press,
      curve: AppDurations.curve,
      child: Container(
        width: widget.size.width,
        height: widget.size.height,
        decoration: BoxDecoration(
          color: widget.family.cover,
          borderRadius: radius,
          boxShadow: dark
              ? const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                    spreadRadius: -4,
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x802E1A24),
                    blurRadius: 16,
                    offset: Offset(0, 10),
                    spreadRadius: -6,
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: <Widget>[
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.22)),
            ),
            PositionedDirectional(
              start: 6,
              end: 6,
              top: 6,
              bottom: 6,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.gold.withValues(alpha: 0.75),
                    ),
                    borderRadius: frameRadius,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
              child: MediaQuery.withClampedTextScaling(
                // The cover is a fixed spine; the title stays readable to
                // screen readers through the semantics label below.
                maxScaleFactor: 1.1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      widget.icon,
                      size: 16,
                      color: ochre ? const Color(0xFFF3D9A0) : theme.gold,
                    ),
                    const Spacer(),
                    if (widget.title != null)
                      Text(
                        widget.title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bookTitle,
                      ),
                    if (widget.status != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        widget.status!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppType.uiFamily,
                          fontSize: 10.5,
                          height: 1.3,
                          color: widget.family.muted,
                        ),
                      ),
                    ],
                    if (widget.progress != null) ...<Widget>[
                      const SizedBox(height: 5),
                      GoldProgress(value: widget.progress!),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!interactive) return cover;
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.title ?? '',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (TapDownDetails _) => _setPressed(true),
        onTapUp: (TapUpDetails _) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: cover,
      ),
    );
  }
}
