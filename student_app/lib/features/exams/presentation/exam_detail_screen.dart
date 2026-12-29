/// The archive record for one paper: what it contains, whether it is unlocked
/// and how to start. Data and actions are unchanged from the previous screen.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/manuscript.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/screen_state.dart';
import '../../../shared/labels.dart';
import '../../../shared/manuscript/library_top_bar.dart';
import '../../../shared/manuscript/section_rule.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/motion.dart';
import '../../../shared/widgets/states.dart';
import '../../practice/domain/practice_models.dart';
import '../../subjects/presentation/study_ui.dart';
import '../../wallet/domain/entities.dart';
import '../../wallet/presentation/wallet_controller.dart';
import '../domain/exam_models.dart';

enum _UnlockChoice { confirm, topUp }

/// The paper plus the attempts this student already made on it. History is
/// allowed to fail empty: it must never hide the paper itself.
class _DetailData {
  const _DetailData(this.detail, this.attempts);

  final ExamDetail detail;
  final List<Attempt> attempts;
}

class ExamDetailScreen extends StatefulWidget {
  const ExamDetailScreen({super.key, required this.examId});

  final String examId;

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen> {
  late Future<_DetailData> _detail = _load();
  bool _busy = false;

  Future<_DetailData> _load() async {
    final services = context.services;
    final ExamDetail detail = await services.examRepository.detail(
      widget.examId,
    );
    List<Attempt> attempts = const <Attempt>[];
    try {
      attempts = await services.practiceRepository.attempts(widget.examId);
    } on AppFailure {
      // An API build without the history endpoint keeps the paper usable.
    }
    return _DetailData(detail, attempts);
  }

  void _reload() => setState(() {
    _detail = _load();
  });

  Future<void> _unlock(ExamDetail detail) async {
    final WalletController wallet = context.walletController;
    final ScreenState<WalletSnapshot> state = wallet.state;
    final int? balance = state is ScreenData<WalletSnapshot>
        ? wallet.available
        : null;
    final _UnlockChoice? choice = await showModalBottomSheet<_UnlockChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.manuscript.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
      ),
      builder: (BuildContext sheetContext) =>
          _UnlockSheet(detail: detail, balance: balance),
    );
    if (choice == null || !mounted) return;
    if (choice == _UnlockChoice.topUp) {
      await context.push<void>(Routes.packages);
      return;
    }
    setState(() => _busy = true);
    final services = context.services;
    try {
      await services.examRepository.unlock(widget.examId);
      await wallet.refresh();
      if (!mounted) return;
      context.snack(context.l10n.unlockSuccess);
      _reload();
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startPractice() async {
    setState(() => _busy = true);
    final services = context.services;
    try {
      final StartAttemptResult result = await services.practiceRepository.start(
        widget.examId,
      );
      if (!mounted) return;
      await services.prefs.setLastAttempt(widget.examId, result.attempt.id);
      if (!mounted) return;
      await context.push<void>(Routes.sessionSetupOf(result.attempt.id));
      if (mounted) _reload();
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A closed attempt opens its result; one still open returns to the session.
  Future<void> _openAttempt(Attempt attempt) async {
    await context.push<void>(
      attempt.isOpen ? Routes.sessionOf(attempt.id) : Routes.resultOf(attempt.id),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DetailData>(
      future: _detail,
      builder: (BuildContext context, AsyncSnapshot<_DetailData> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LibraryPage(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final Object error = snapshot.error!;
          return LibraryPage(
            child: ErrorView(
              failure: error is AppFailure ? error : const AppFailure.network(),
              onRetry: _reload,
            ),
          );
        }
        return _buildDetail(snapshot.data!);
      },
    );
  }

  Widget _buildDetail(_DetailData data) {
    final ExamDetail detail = data.detail;
    final ExamSummary exam = detail.summary;
    final ManuscriptTheme theme = context.manuscript;
    final bool unlocked = detail.canAnswerAll;
    final bool practiceAllowed = exam.practiceEnabled;
    final String? instructions = detail.instructions?.trim();
    int section = 0;
    Widget entering(Widget child) => EntranceFade(
      delay: Duration(milliseconds: 60 * section++),
      offset: 8,
      child: child,
    );

    return LibraryPage(
      child: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.gutterOf(context),
          AppSpacing.xs,
          AppSpacing.gutterOf(context),
          AppSpacing.xl,
        ),
        children: <Widget>[
          entering(_DocumentCover(exam: exam)),
          const SizedBox(height: 16),
          entering(
            unlocked
                ? _RecordButton(
                    label: context.l10n.startPractice,
                    icon: Icons.play_arrow_rounded,
                    enabled: practiceAllowed && !_busy,
                    isLoading: _busy,
                    focusableWhenDisabled: !practiceAllowed,
                    onPressed: _startPractice,
                  )
                : _RecordButton(
                    label: context.l10n.unlockFor(
                      context.fmt.integer(detail.unlockCost),
                    ),
                    icon: Icons.monetization_on_outlined,
                    iconColor: theme.gold,
                    enabled: !_busy,
                    isLoading: _busy,
                    onPressed: () => _unlock(detail),
                  ),
          ),
          if (!practiceAllowed) ...<Widget>[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 2),
              child: Text(
                context.l10n.practiceDisabledHint,
                style: theme.meta.copyWith(fontSize: 12, height: 1.6),
              ),
            ),
          ],
          const SizedBox(height: 10),
          entering(_secondaryActions(exam, unlocked)),
          if (data.attempts.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            entering(
              _AttemptHistory(
                attempts: data.attempts,
                totalMarks: exam.totalMarks,
                onOpen: _openAttempt,
              ),
            ),
          ],
          if (instructions != null && instructions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 24),
            entering(SectionRule(title: context.l10n.instructions)),
            const SizedBox(height: 10),
            entering(_ExpandableText(text: instructions)),
          ],
          if (!unlocked) ...<Widget>[
            const SizedBox(height: 24),
            entering(_LockedPanel(detail: detail)),
          ],
        ],
      ),
    );
  }

  Widget _secondaryActions(ExamSummary exam, bool unlocked) {
    return _OutlineAction(
      label: unlocked
          ? context.l10n.paperViewer
          : context.l10n.previewQuestions,
      icon: Icons.description_outlined,
      onPressed: () => context.push<void>(Routes.paperOf(exam.id)),
    );
  }
}

/// The document cover: the paper's identity and the three facts a student
/// decides on, with the subject-colour tab on the binding edge.
class _DocumentCover extends StatelessWidget {
  const _DocumentCover({required this.exam});

  final ExamSummary exam;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final BookFamily family = bookFamilyForName(exam.subject);
    final String klass = _examClassLabel(context, exam.classLevel);
    final String session = exam.session.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 16, 14),
            decoration: BoxDecoration(
              color: theme.paperRaised,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.rule),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(exam.examYear.toString(), style: theme.yearNumeral),
                    if (session.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          session,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.meta,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                ContentText(
                  exam.subject,
                  style: theme.displayTitle,
                  maxLines: 2,
                ),
                if (klass.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(klass, style: theme.meta),
                ],
                ..._stats(context),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 6,
            child: ColoredBox(
              color: family.archiveTab(Theme.of(context).brightness),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _stats(BuildContext context) {
    final List<Widget> cells = <Widget>[
      if (exam.leafQuestionCount > 0)
        _Stat(
          value: exam.leafQuestionCount.toString(),
          label: context.l10n.statQuestions,
        ),
      if (exam.totalMarks > 0)
        _Stat(
          value: context.fmt.marks(exam.totalMarks),
          label: context.l10n.statMarks,
        ),
      if (exam.durationMinutes > 0)
        _Stat(
          value: archiveDurationLabel(context, exam.durationMinutes),
          label: context.l10n.statDuration,
        ),
    ];
    if (cells.isEmpty) return const <Widget>[];
    return <Widget>[
      const SizedBox(height: 14),
      Row(
        children: <Widget>[
          for (int i = 0; i < cells.length; i++) ...<Widget>[
            if (i > 0) const _StatDivider(),
            cells[i],
          ],
        ],
      ),
    ];
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.label.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: theme.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.meta,
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsetsDirectional.symmetric(horizontal: 8),
      color: context.manuscript.rule,
    );
  }
}

/// The record's one filled action. When disabled it stays reachable for
/// keyboard and screen-reader users while looking inert.
class _RecordButton extends StatelessWidget {
  const _RecordButton({
    required this.label,
    required this.icon,
    required this.enabled,
    this.isLoading = false,
    this.iconColor,
    this.focusableWhenDisabled = false,
    this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final bool isLoading;
  final Color? iconColor;
  final bool focusableWhenDisabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final Color background = enabled ? theme.maroon : theme.paperRaised;
    final Color foreground = enabled ? theme.cream : theme.inkMuted;
    final Widget button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: enabled ? Colors.transparent : theme.rule,
          ),
        ),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (isLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                else
                  Icon(
                    icon,
                    size: 19,
                    color: enabled ? (iconColor ?? foreground) : theme.inkMuted,
                  ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.label.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return focusableWhenDisabled && !enabled
        ? Focus(canRequestFocus: true, child: button)
        : button;
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: theme.paperRaised,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.rule),
        ),
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: 17, color: theme.inkSoft),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.label.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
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

/// Retakes are worth showing: the score of each finished attempt, newest
/// first, plus the way back into one that is still open.
class _AttemptHistory extends StatelessWidget {
  const _AttemptHistory({
    required this.attempts,
    required this.totalMarks,
    required this.onOpen,
  });

  final List<Attempt> attempts;
  final double totalMarks;
  final ValueChanged<Attempt> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionRule(title: context.l10n.attemptHistory),
        const SizedBox(height: 10),
        for (int i = 0; i < attempts.length; i++) ...<Widget>[
          _AttemptRow(
            attempt: attempts[i],
            totalMarks: totalMarks,
            onTap: () => onOpen(attempts[i]),
          ),
          if (i < attempts.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({
    required this.attempt,
    required this.totalMarks,
    required this.onTap,
  });

  final Attempt attempt;
  final double totalMarks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final bool open = attempt.isOpen;
    final String awarded = context.fmt.marks(attempt.awardedMarks);
    final String title = open
        ? context.l10n.attemptInProgress
        : totalMarks > 0
        ? context.l10n.attemptScore(awarded, context.fmt.marks(totalMarks))
        : awarded;
    final String date = context.fmt.date(
      attempt.closedAt ?? attempt.startedAt,
    );
    final IconData arrow = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded;
    return Semantics(
      button: true,
      label: '$title, $date',
      excludeSemantics: true,
      child: Material(
        color: theme.paperRaised,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.rule),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 8, 9),
            child: Row(
              children: <Widget>[
                Icon(
                  open
                      ? Icons.play_circle_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 18,
                  color: open ? theme.goldInk : theme.accentInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.label.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.meta,
                      ),
                    ],
                  ),
                ),
                Icon(arrow, size: 18, color: theme.inkSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedPanel extends StatelessWidget {
  const _LockedPanel({required this.detail});

  final ExamDetail detail;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.selected,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: theme.accentInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.l10n.locked,
                  style: theme.itemTitle.copyWith(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                context.l10n.creditsCount(detail.unlockCost),
                style: theme.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: theme.goldInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.lockedQuestionHint,
            style: theme.meta.copyWith(fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _UnlockSheet extends StatelessWidget {
  const _UnlockSheet({required this.detail, required this.balance});

  final ExamDetail detail;
  final int? balance;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final ExamSummary exam = detail.summary;
    final bool insufficient = balance != null && balance! < detail.unlockCost;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              context.l10n.unlockConfirmTitle,
              style: theme.sectionTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 2),
            ContentText(
              '${exam.subject} · ${exam.session} ${exam.examYear}',
              style: theme.meta.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 18),
            Semantics(
              label: context.l10n.creditsCount(detail.unlockCost),
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.monetization_on_outlined,
                    size: 26,
                    color: theme.gold,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.fmt.integer(detail.unlockCost),
                    style: theme.yearNumeral.copyWith(
                      fontSize: 32,
                      color: theme.goldInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.locked,
              textAlign: TextAlign.center,
              style: theme.meta.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    context.l10n.availableCredits,
                    style: theme.label.copyWith(fontSize: 14),
                  ),
                ),
                Text(
                  balance == null ? '—' : context.fmt.integer(balance!),
                  style: theme.label.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _RecordButton(
              label: insufficient
                  ? context.l10n.topUpBalance
                  : context.l10n.unlock,
              icon: insufficient
                  ? Icons.add_card_rounded
                  : Icons.lock_open_rounded,
              enabled: true,
              onPressed: () => Navigator.of(
                context,
              ).pop(insufficient ? _UnlockChoice.topUp : _UnlockChoice.confirm),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: theme.accentInk,
                minimumSize: const Size.fromHeight(44),
              ),
              child: Text(context.l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  const _ExpandableText({required this.text});

  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final ManuscriptTheme theme = context.manuscript;
    final TextStyle style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      height: 1.8,
      color: theme.inkSoft,
    );
    final TextDirection direction = contentDirection(widget.text);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: 4,
          textDirection: direction,
        )..layout(maxWidth: constraints.maxWidth);
        final bool overflows = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ContentText(
              widget.text,
              style: style,
              maxLines: _expanded ? null : 4,
              overflow: _expanded ? TextOverflow.visible : TextOverflow.clip,
            ),
            if (overflows)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: theme.accentInk,
                  alignment: AlignmentDirectional.centerStart,
                ),
                child: Text(
                  _expanded ? context.l10n.showLess : context.l10n.showMore,
                ),
              ),
          ],
        );
      },
    );
  }
}

String _examClassLabel(BuildContext context, String level) {
  final String trimmed = level.trim();
  if (trimmed.isEmpty) return '';
  return classLabel(context, trimmed) ?? subjectClassLabel(context, trimmed);
}
