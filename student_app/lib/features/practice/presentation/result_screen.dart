/// Attempt result: score, section breakdown and a marked answer review.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/bidi.dart';
import '../../../shared/widgets/celebration.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/motion.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/result_review.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/states.dart';
import '../../exams/domain/exam_models.dart';
import '../../exams/domain/question_tree.dart';
import '../../subjects/presentation/blocks/study_stored_figure.dart';
import '../domain/practice_models.dart';

class _ResultData {
  const _ResultData({
    required this.view,
    required this.exam,
    required this.entries,
    required this.submitted,
  });

  final AttemptView view;
  final ExamDetail exam;
  final List<PracticeEntry> entries;
  final Map<String, Object?> submitted;

  _ResultData copyWith({AttemptView? view}) => _ResultData(
    view: view ?? this.view,
    exam: exam,
    entries: entries,
    submitted: submitted,
  );
}

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.attemptId});

  final String attemptId;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  _ResultData? _data;
  AppFailure? _failure;
  AppFailure? _pollFailure;
  bool _loading = true;
  final ScrollController _scroll = ScrollController();
  final GlobalKey _reviewKey = GlobalKey();
  bool _starting = false;
  bool _gradingBusy = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
      _pollFailure = null;
    });
    try {
      final _ResultData data = await _loadData();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      _afterLoad(data);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _failure = const AppFailure.network();
        _loading = false;
      });
    }
  }

  Future<_ResultData> _loadData() async {
    final services = context.services;
    final AttemptView view = await services.practiceRepository.fetch(
      widget.attemptId,
    );
    final ExamDetail exam = await services.examRepository.detail(
      view.attempt.examId,
    );
    final Map<String, Object?> submitted = await services.practiceRepository
        .submittedAnswers(widget.attemptId);
    return _ResultData(
      view: view,
      exam: exam,
      entries: QuestionTree.flatten(exam),
      submitted: submitted,
    );
  }

  /// A closed batch attempt whose run never started is started here; a run
  /// already under way is followed. Either way the mark endpoint is
  /// idempotent, so re-entering the result never charges twice.
  void _afterLoad(_ResultData data) {
    final Attempt attempt = data.view.attempt;
    if (!attempt.isBatch) return;
    if (attempt.aiBatch.isGrading) {
      _startPolling();
      return;
    }
    if (!attempt.aiMarkingConsent) return;
    if (attempt.aiBatch.isIdle && _openCount(data) > 0) {
      unawaited(_runGrading());
    }
  }

  int _openCount(_ResultData data) {
    final Map<String, AnswerRecord> records = data.view.byQuestion;
    return data.entries
        .where(
          (PracticeEntry entry) =>
              !entry.question.isObjective &&
              !_isBlank(
                entry.question,
                records[entry.question.id],
                data.submitted[entry.question.id],
              ),
        )
        .length;
  }

  Future<void> _runGrading() async {
    if (_gradingBusy) return;
    setState(() => _gradingBusy = true);
    try {
      await context.services.practiceRepository.gradeBatch(widget.attemptId);
      if (!mounted) return;
      final AttemptView view = await context.services.practiceRepository.fetch(
        widget.attemptId,
      );
      if (!mounted) return;
      setState(() {
        _gradingBusy = false;
        _pollFailure = null;
        _data = _data?.copyWith(view: view);
      });
      if (view.attempt.aiBatch.isGrading) _startPolling();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _gradingBusy = false);
      context.snack(failureMessage(context.l10n, failure));
    }
  }

  void _startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_poll()),
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll() async {
    try {
      final AttemptView view = await context.services.practiceRepository.fetch(
        widget.attemptId,
      );
      if (!mounted) return;
      setState(() {
        _pollFailure = null;
        _data = _data?.copyWith(view: view);
      });
      if (!view.attempt.aiBatch.isGrading) _stopPolling();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      _stopPolling();
      setState(() => _pollFailure = failure);
    } on Object {
      if (!mounted) return;
      _stopPolling();
      setState(() => _pollFailure = const AppFailure.network());
    }
  }

  void _resumePolling() {
    setState(() => _pollFailure = null);
    unawaited(_poll());
  }

  void _openReview() {
    final BuildContext? target = _reviewKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        alignment: 0.02,
      );
    }
  }

  Future<void> _startNew(_ResultData data) async {
    setState(() => _starting = true);
    try {
      final StartAttemptResult result = await context
          .services
          .practiceRepository
          .start(data.exam.summary.id);
      if (!mounted) return;
      context.pushReplacement(Routes.sessionSetupOf(result.attempt.id));
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final AppFailure? failure = _failure ?? _pollFailure;
    if (failure != null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          failure: failure,
          onRetry: _failure != null
              ? _load
              : () {
                  _resumePolling();
                },
        ),
      );
    }
    return FigureOverrideScope(
      figures: _data!.exam.figureMap,
      child: _buildResult(_data!),
    );
  }

  Widget _buildResult(_ResultData data) {
    if (data.view.attempt.isBatch) return _buildBatchResult(data);
    return _buildLegacyResult(data);
  }

  Widget _buildLegacyResult(_ResultData data) {
    final Map<String, AnswerRecord> records = data.view.byQuestion;
    final double awarded = records.values.fold<double>(
      0,
      (double sum, AnswerRecord record) => sum + (record.awardedMarks ?? 0),
    );
    final double total = data.exam.summary.totalMarks;
    final bool anyPending = records.values.any(
      (AnswerRecord record) => record.markingStatus != MarkingStatus.marked,
    );
    final ExamSummary summary = data.exam.summary;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.resultTitle),
        actions: <Widget>[
          IconButton(
            onPressed: () => context.go(Routes.exams),
            icon: const Icon(Icons.close_rounded),
            tooltip: context.l10n.close,
          ),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutterOf(context),
          AppSpacing.sm,
          AppSpacing.gutterOf(context),
          AppSpacing.xl,
        ),
        children: <Widget>[
          ContentText(
            '${summary.subject} — ${summary.session} ${summary.examYear}',
            style: context.text.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          ContentText(
            <String>[
              summary.classLevel,
              if (summary.stream != null) summary.stream!,
            ].join(' · '),
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ScorePanel(awarded: awarded, total: total, pending: anyPending),
          const SizedBox(height: AppSpacing.md),
          if (!anyPending) ...<Widget>[
            _ResultBanner(
              ratio: total <= 0 ? 0 : (awarded / total).clamp(0, 1),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          PrimaryButton(
            label: context.l10n.reviewAnswers,
            icon: Icons.rate_review_rounded,
            onPressed: _openReview,
          ),
          if (data.entries.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            SectionHeader(title: context.l10n.sectionBreakdown),
            _Breakdown(entries: data.entries, records: records),
          ],
          const SizedBox(height: AppSpacing.lg),
          Container(
            key: _reviewKey,
            child: SectionHeader(title: context.l10n.reviewAnswers),
          ),
          for (final PracticeEntry entry in data.entries)
            _ReviewTile(
              entry: entry,
              record: records[entry.question.id],
              submitted: data.submitted[entry.question.id],
            ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: context.l10n.newPractice,
            icon: Icons.replay_rounded,
            isLoading: _starting,
            onPressed: _starting ? null : () => _startNew(data),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: () => context.go(Routes.exams),
            child: Text(context.l10n.backToExams),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchResult(_ResultData data) {
    final Map<String, AnswerRecord> records = data.view.byQuestion;
    final Map<String, Question> questions = <String, Question>{
      for (final PracticeEntry entry in data.entries)
        entry.question.id: entry.question,
    };
    final List<ReviewItem> items = <ReviewItem>[];
    final Map<String, List<PracticeEntry>> groups =
        <String, List<PracticeEntry>>{};
    for (int index = 0; index < data.entries.length; index += 1) {
      final PracticeEntry entry = data.entries[index];
      final Question question = entry.question;
      final AnswerRecord? record = records[question.id];
      final Object? submitted = data.submitted[question.id] ?? record?.answer;
      final bool blank = _isBlank(question, record, submitted);
      final String? section = entry.sections.isEmpty
          ? null
          : entry.sections.last.text;
      if (section != null) {
        groups.putIfAbsent(section, () => <PracticeEntry>[]).add(entry);
      }
      final String? stimulus = entry.stimulus?.text.trim();
      items.add(
        ReviewItem(
          number: index + 1,
          text: question.text,
          maximumMarks: question.marks,
          status: _statusOf(question, record, blank),
          sectionTitle: section,
          stimulus: stimulus != null && stimulus.isNotEmpty ? stimulus : null,
          options: _optionsOf(question, record),
          answerText: blank ? null : _answerText(question, submitted),
          awardedMarks: record?.awardedMarks,
          criteria: _criteriaOf(question, record),
          feedback: record?.aiFeedback,
          modelAnswer: record?.modelAnswer ?? question.modelAnswer,
          resultExplanation: record?.explanation ?? question.explanation,
          markedByAi: record?.aiMarked ?? false,
          canReport: record?.aiMarked ?? false,
        ),
      );
    }

    final List<ReviewSectionLine> sections = <ReviewSectionLine>[
      for (final MapEntry<String, List<PracticeEntry>> group in groups.entries)
        ReviewSectionLine(
          title: group.key,
          awarded: group.value.fold<double>(
            0,
            (double total, PracticeEntry entry) =>
                total + (records[entry.question.id]?.awardedMarks ?? 0),
          ),
          maximum: group.value.fold<double>(
            0,
            (double total, PracticeEntry entry) => total + entry.question.marks,
          ),
        ),
    ];

    final int autoMarked = records.values.where((AnswerRecord record) {
      final Question? question = questions[record.questionId];
      return question != null &&
          question.isObjective &&
          record.markingStatus == MarkingStatus.marked;
    }).length;

    final Attempt attempt = data.view.attempt;
    final AiBatchState batch = attempt.aiBatch;
    final int totalOpen = batch.totalOpen > 0
        ? batch.totalOpen
        : _openCount(data);
    final int price =
        batch.priceCredits ??
        data.view.aiGradingBatch.credits ??
        attempt.aiMarkingCredits ??
        0;
    final String creditLine;
    if (totalOpen <= 0 || price <= 0) {
      creditLine = '';
    } else {
      final String credits = context.l10n.batchCreditsAmount(
        price,
        context.fmt.integer(price),
      );
      creditLine = batch.charged && batch.isSettled
          ? context.l10n.batchCreditFinal(totalOpen, credits)
          : batch.needsRetry
          ? context.l10n.batchCreditPending(credits)
          : context.l10n.batchCreditGrading(totalOpen, credits);
    }
    final bool provisional = items.any((ReviewItem item) => !item.isSettled);
    final bool canRetry =
        attempt.aiMarkingConsent &&
        !batch.isGrading &&
        (batch.needsRetry || (provisional && batch.isSettled));
    final ExamSummary summary = data.exam.summary;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.resultTitle),
        actions: <Widget>[
          IconButton(
            onPressed: () => context.go(Routes.exams),
            icon: const Icon(Icons.close_rounded),
            tooltip: context.l10n.close,
          ),
        ],
      ),
      body: ResultReview(
        title: '${summary.subject} — ${summary.session} ${summary.examYear}',
        subtitle: <String>[
          summary.classLevel,
          if (summary.stream != null) summary.stream!,
        ].join(' · '),
        items: items,
        provisional: provisional,
        grading: batch.isGrading,
        gradedOpen: batch.gradedCount,
        totalOpen: totalOpen,
        autoMarked: autoMarked,
        creditLine: creditLine.isEmpty ? null : creditLine,
        sections: sections,
        figures: data.exam.figureMap,
        onRetry: canRetry ? _runGrading : null,
        onReport: (ReviewItem item) => unawaited(_report(data, item)),
        primaryLabel: context.l10n.newPractice,
        onPrimary: _starting ? null : () => _startNew(data),
        primaryBusy: _starting,
        backLabel: context.l10n.backToExams,
        onBack: () => context.go(Routes.exams),
      ),
    );
  }

  bool _isBlank(Question question, AnswerRecord? record, Object? submitted) {
    if (record == null) return true;
    if (record.aiBatch?.isBlank == true) return true;
    final Object? value = submitted ?? record.answer;
    return !hasAnswerContent(value);
  }

  ReviewStatus _statusOf(Question question, AnswerRecord? record, bool blank) {
    if (blank || record == null) return ReviewStatus.blank;
    if (record.aiBatch?.isFailed == true) return ReviewStatus.failed;
    if (record.markingStatus != MarkingStatus.marked) {
      return ReviewStatus.pending;
    }
    final double maximum = question.marks;
    final double awarded = record.awardedMarks ?? 0;
    if (maximum <= 0 || awarded >= maximum - 1e-9) {
      return ReviewStatus.correct;
    }
    return awarded > 0 ? ReviewStatus.partial : ReviewStatus.wrong;
  }

  List<ReviewOption> _optionsOf(Question question, AnswerRecord? record) {
    if (question.type == 'true_false') {
      final bool? chosen = _boolOf(record?.answer);
      final bool? key = _boolOf(record?.key);
      return <ReviewOption>[
        ReviewOption(
          text: context.l10n.trueLabel,
          chosen: chosen == true,
          correct: key == true,
        ),
        ReviewOption(
          text: context.l10n.falseLabel,
          chosen: chosen == false,
          correct: key == false,
        ),
      ];
    }
    if ((question.type != 'mcq' && question.type != 'multi_select') ||
        question.options.isEmpty) {
      return const <ReviewOption>[];
    }
    final Set<int> chosen = _optionIndexes(record?.answer);
    final Set<int> key = _optionIndexes(record?.key);
    return <ReviewOption>[
      for (int index = 0; index < question.options.length; index += 1)
        ReviewOption(
          text: question.options[index],
          chosen: chosen.contains(index),
          correct: key.contains(index),
        ),
    ];
  }

  Set<int> _optionIndexes(Object? value) {
    final List<Object?> raw = value is List ? value : <Object?>[value];
    final Set<int> indexes = <int>{};
    for (final Object? item in raw) {
      if (item == null) continue;
      final int index = optionIndexForLetter(item.toString());
      if (index >= 0) indexes.add(index);
    }
    return indexes;
  }

  bool? _boolOf(Object? value) {
    if (value is bool) return value;
    final String text = value?.toString().toLowerCase() ?? '';
    if (text == 'true') return true;
    if (text == 'false') return false;
    return null;
  }

  String? _answerText(Question question, Object? value) {
    if (!hasAnswerContent(value)) return null;
    String optionText(Object? item) {
      final String token = item?.toString() ?? '';
      final int index = optionIndexForLetter(token);
      return question.isObjective &&
              index >= 0 &&
              index < question.options.length
          ? question.options[index]
          : token;
    }

    if (value is List) {
      final List<String> parts = value
          .map(optionText)
          .where((String part) => part.trim().isNotEmpty)
          .toList(growable: false);
      return parts.isEmpty ? null : parts.join(' · ');
    }
    if (value is bool) {
      return value ? context.l10n.trueLabel : context.l10n.falseLabel;
    }
    if (value is Map) {
      return <String>[
        for (final MapEntry<Object?, Object?> entry in value.entries)
          '${entry.key}: ${entry.value}',
      ].join(' · ');
    }
    return optionText(value);
  }

  List<ReviewCriterion> _criteriaOf(Question question, AnswerRecord? record) {
    if (record == null || record.criterionScores.isEmpty) {
      return const <ReviewCriterion>[];
    }
    final Map<String, AnswerCriterion> byId = <String, AnswerCriterion>{
      for (final AnswerCriterion criterion in question.criteria)
        if (criterion.id != null) criterion.id!: criterion,
    };
    return <ReviewCriterion>[
      for (final AiCriterionScore score in record.criterionScores)
        ReviewCriterion(
          text: score.text?.trim().isNotEmpty == true
              ? score.text!
              : byId[score.criterionId]?.text ?? score.criterionId,
          awarded: score.awardedMarks,
          maximum: score.maximumMarks ?? byId[score.criterionId]?.marks ?? 0,
        ),
    ];
  }

  Future<void> _report(_ResultData data, ReviewItem item) async {
    final int index = item.number - 1;
    if (index < 0 || index >= data.entries.length) return;
    final Question question = data.entries[index].question;
    final TextEditingController controller = TextEditingController();
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.exerciseReportGrade),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(dialogContext.l10n.exerciseReportHint),
            const SizedBox(height: AppSpacing.xs),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              autofocus: true,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.cancel),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (BuildContext _, TextEditingValue value, Widget? __) {
              final String text = value.text.trim();
              return FilledButton(
                onPressed: text.length >= 5
                    ? () => Navigator.of(dialogContext).pop(text)
                    : null,
                child: Text(dialogContext.l10n.confirm),
              );
            },
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;
    try {
      await context.services.practiceRepository.report(
        question.id,
        reason,
        code: 'other',
      );
      if (mounted) context.snack(context.l10n.reportSent);
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }
}

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({
    required this.awarded,
    required this.total,
    required this.pending,
  });

  final double awarded;
  final double total;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final double ratio = total <= 0 ? 0 : (awarded / total).clamp(0, 1);
    final TextStyle? scoreStyle = context.text.displaySmall?.copyWith(
      color: context.scheme.onPrimaryContainer,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            pending ? context.l10n.provisionalScore : context.l10n.finalScore,
            textAlign: TextAlign.center,
            style: context.text.labelLarge?.copyWith(
              color: context.scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              if (pending)
                Text(
                  context.l10n.scoreOf(
                    context.fmt.marks(awarded),
                    context.fmt.marks(total),
                  ),
                  style: scoreStyle,
                )
              else
                CountUp(
                  target: awarded,
                  builder: (BuildContext context, double value) {
                    final double shown = value >= awarded
                        ? awarded
                        : value.roundToDouble();
                    return Text(
                      context.l10n.scoreOf(
                        context.fmt.marks(shown),
                        context.fmt.marks(total),
                      ),
                      style: scoreStyle,
                    );
                  },
                ),
              if (!pending)
                const Positioned.fill(child: Center(child: SparkleBurst())),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(value: ratio, minHeight: 8),
          ),
          if (pending)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                context.l10n.resultPendingNote,
                style: context.text.bodySmall?.copyWith(
                  color: context.scheme.onPrimaryContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A warm, tiered banner for a finished result. The message follows the real
/// score; pending results never reach this widget. Pops in once.
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    final (String message, IconData icon) = ratio >= 0.8
        ? (context.l10n.resultBannerHigh, Icons.auto_awesome_rounded)
        : ratio >= 0.5
        ? (context.l10n.resultBannerMid, Icons.trending_up_rounded)
        : (context.l10n.resultBannerLow, Icons.eco_rounded);
    return BannerPop(
      delay: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: scheme.onPrimaryContainer, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: context.text.titleSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.entries, required this.records});

  final List<PracticeEntry> entries;
  final Map<String, AnswerRecord> records;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<PracticeEntry>> groups =
        <String, List<PracticeEntry>>{};
    for (final PracticeEntry entry in entries) {
      final String key = entry.sections.isEmpty
          ? context.l10n.practiceTitle
          : entry.sections.last.text;
      groups.putIfAbsent(key, () => <PracticeEntry>[]).add(entry);
    }
    return Card(
      child: Column(
        children: <Widget>[
          for (final MapEntry<String, List<PracticeEntry>> group
              in groups.entries)
            ListTile(
              title: ContentText(group.key),
              trailing: Text(
                context.l10n.scoreOf(
                  context.fmt.marks(
                    group.value.fold<double>(
                      0,
                      (double sum, PracticeEntry entry) =>
                          sum + (records[entry.question.id]?.awardedMarks ?? 0),
                    ),
                  ),
                  context.fmt.marks(
                    group.value.fold<double>(
                      0,
                      (double sum, PracticeEntry entry) =>
                          sum + entry.question.marks,
                    ),
                  ),
                ),
                style: context.text.labelMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.entry,
    required this.record,
    required this.submitted,
  });

  final PracticeEntry entry;
  final AnswerRecord? record;
  final Object? submitted;

  String? _submittedText() {
    final Object? value = submitted ?? record?.answer;
    if (value == null) return null;
    return switch (value) {
      final String text => text.trim().isEmpty ? null : text,
      final bool flag => flag ? '✓' : '✗',
      final num number => number.toString(),
      final List<Object?> list =>
        list.map((Object? item) => item?.toString() ?? '').join(' · '),
      _ => value.toString(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final SemanticColors colors = context.semantics;
    final AnswerRecord? answer = record;
    final (Color color, String label) = switch (answer) {
      null => (context.scheme.outline, context.l10n.noAnswer),
      final AnswerRecord value
          when value.markingStatus != MarkingStatus.marked =>
        (colors.info, context.l10n.pendingLabel),
      final AnswerRecord value when value.correct == true => (
        colors.success,
        context.l10n.correct,
      ),
      final AnswerRecord value when value.hasPartialCredit => (
        colors.warning,
        context.l10n.partlyCorrect(
          context.fmt.marks(value.awardedMarks ?? 0),
          context.fmt.marks(entry.question.marks),
        ),
      ),
      _ => (context.scheme.error, context.l10n.incorrect),
    };
    final String? given = _submittedText();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.scheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(entry.question.path, style: context.text.labelLarge),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(color: color),
                  textAlign: TextAlign.end,
                ),
              ),
              if (answer?.awardedMarks != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.xs,
                  ),
                  child: Text(
                    context.l10n.marksAwarded(
                      context.fmt.marks(answer!.awardedMarks!),
                    ),
                    style: context.text.labelMedium?.copyWith(color: color),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          FigureContentText(entry.question.text, style: context.text.bodyMedium),
          if (given != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.yourAnswer,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            ContentText(given, style: context.text.bodyMedium),
          ] else if (answer != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.yourAnswerUnavailable,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
