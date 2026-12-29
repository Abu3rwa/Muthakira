/// The one loud element of the home tab: the resume card. A solid maroon
/// block with a star watermark, segmented progress and a gold continue
/// button. Without an open attempt it offers today's practice instead.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/manuscript/star_pattern.dart';
import '../../../shared/widgets/motion.dart';
import '../../home/data/home_progress.dart';
import '../../subjects/presentation/study_ui.dart';
import 'manuscript_style.dart';

class ResumeCard extends StatelessWidget {
  const ResumeCard({
    super.key,
    required this.resume,
    required this.motto,
    required this.onResume,
    required this.onStart,
  });

  /// Null shows the "start here" empty state.
  final HomeResume? resume;
  final String motto;
  final VoidCallback onResume;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    final HomeResume? data = resume;
    final bool hasResume = data != null;
    final DateTime? lastActivityAt = data?.lastActivityAt;
    final String subject = data?.subject ?? context.l10n.homeStartTitle;
    final String meta = hasResume ? _metaLine(context, data) : motto;
    final VoidCallback onTap = hasResume ? onResume : onStart;
    final String action = hasResume
        ? context.l10n.homeResumeCta
        : context.l10n.homeStartCta;
    final String progressLabel = hasResume
        ? context.l10n.homeResumeProgress(
            context.fmt.integer(data.answered),
            context.fmt.integer(data.total),
          )
        : '';
    return Semantics(
      button: true,
      label: hasResume ? '$subject، $progressLabel' : '$subject، $action',
      child: Container(
        decoration: BoxDecoration(
          color: colors.resumeBg,
          borderRadius: BorderRadius.circular(22),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.resumeShadow,
              blurRadius: 24,
              offset: const Offset(0, 14),
              spreadRadius: -10,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: <Widget>[
                PositionedDirectional(
                  top: -30,
                  end: -40,
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: ClipOval(
                        child: CustomPaint(
                          size: const Size(170, 170),
                          painter: StarPatternPainter(
                            color: colors.resumePattern,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              hasResume
                                  ? context.l10n.homeResumeLabel
                                  : context.l10n.homeStartLabel,
                              style: context.text.labelSmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colors.gold,
                              ),
                            ),
                          ),
                          if (hasResume && lastActivityAt != null)
                            Text(
                              _relativeTime(context, lastActivityAt),
                              style: context.text.labelSmall?.copyWith(
                                fontSize: 11,
                                color: colors.resumeMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subject,
                        style: manuscriptTitleStyle(
                          context,
                          size: 22,
                          color: colors.cream,
                          height: 1.6,
                        ),
                      ),
                      Text(
                        meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          fontSize: 12,
                          color: colors.resumeMuted,
                        ),
                      ),
                      if (hasResume && data.segments > 0) ...<Widget>[
                        const SizedBox(height: 12),
                        _ProgressSegments(
                          segments: data.segments,
                          next: data.nextSegment,
                          colors: colors,
                          semanticsLabel: progressLabel,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: hasResume
                                ? _AnsweredLine(
                                    answered: context.fmt.integer(
                                      data.answered,
                                    ),
                                    total: context.fmt.integer(data.total),
                                    colors: colors,
                                  )
                                : const SizedBox.shrink(),
                          ),
                          _GoldButton(label: action, onTap: onTap),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _metaLine(BuildContext context, HomeResume data) {
    final String classText = subjectClassLabel(context, data.classLevel);
    final String year = context.fmt.integer(data.year);
    return <String>[
      '${data.session} $year',
      if (classText.isNotEmpty) classText,
    ].join(' · ');
  }
}

/// The card's skeleton while the local progress is being read: the maroon
/// block and watermark only, no spinner.
class ResumeCardPlaceholder extends StatelessWidget {
  const ResumeCardPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    return Container(
      height: 172,
      decoration: BoxDecoration(
        color: colors.resumeBg,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.resumeShadow,
            blurRadius: 24,
            offset: const Offset(0, 14),
            spreadRadius: -10,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            top: -30,
            end: -40,
            child: RepaintBoundary(
              child: ClipOval(
                child: CustomPaint(
                  size: const Size(170, 170),
                  painter: StarPatternPainter(color: colors.resumePattern),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressSegments extends StatefulWidget {
  const _ProgressSegments({
    required this.segments,
    required this.next,
    required this.colors,
    required this.semanticsLabel,
  });

  final int segments;
  final int next;
  final ManuscriptColors colors;
  final String semanticsLabel;

  @override
  State<_ProgressSegments> createState() => _ProgressSegmentsState();
}

class _ProgressSegmentsState extends State<_ProgressSegments>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.countUp,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotionOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = widget.colors;
    return Semantics(
      label: widget.semanticsLabel,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? _) {
            final double t = AppDurations.curve.transform(_controller.value);
            final int filled = (widget.next * t).round();
            return SizedBox(
              height: 6,
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < widget.segments; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < filled
                              ? colors.gold
                              : i == widget.next
                              ? colors.cream
                              : colors.resumeTrack,
                          borderRadius: BorderRadius.circular(3),
                          border: i == widget.next
                              ? Border.all(color: colors.gold, width: 2)
                              : null,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "{answered} من {total} سؤال" with only the answered number emphasised. The
/// full localized sentence is produced once, then split at the known number.
class _AnsweredLine extends StatelessWidget {
  const _AnsweredLine({
    required this.answered,
    required this.total,
    required this.colors,
  });

  final String answered;
  final String total;
  final ManuscriptColors colors;

  @override
  Widget build(BuildContext context) {
    final String full = context.l10n.homeResumeProgress(answered, total);
    final String rest = full.startsWith(answered)
        ? full.substring(answered.length)
        : full;
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: answered,
            style: context.text.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.cream,
            ),
          ),
          TextSpan(
            text: rest,
            style: context.text.bodySmall?.copyWith(
              fontSize: 12,
              color: colors.resumeMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptColors colors = ManuscriptColors.of(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: colors.gold,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: AppSpacing.minTapTarget,
          child: Center(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    style: context.text.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.resumeOnGold,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    rtl
                        ? Icons.arrow_back_rounded
                        : Icons.arrow_forward_rounded,
                    size: 18,
                    color: colors.resumeOnGold,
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

String _relativeTime(BuildContext context, DateTime time) {
  final Duration diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return context.l10n.homeTimeNow;
  if (diff.inMinutes < 60) {
    return localizedCount(
      context,
      context.l10n.homeTimeMinutes(diff.inMinutes),
    );
  }
  if (diff.inHours < 24) {
    return localizedCount(context, context.l10n.homeTimeHours(diff.inHours));
  }
  return localizedCount(context, context.l10n.homeTimeDays(diff.inDays));
}
