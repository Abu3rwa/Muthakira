/// One practice attempt: navigate questions, save drafts, submit for marking.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/audio/sound_controller.dart';
import '../../../core/config/constants.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/semantic_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../exams/domain/exam_models.dart';
import '../../exams/domain/question_tree.dart';
import '../../exams/presentation/focus_question_card.dart';
import '../../subjects/presentation/blocks/study_stored_figure.dart';
import '../domain/practice_models.dart';
import '../domain/practice_repository.dart';
import 'ai_grade_panel.dart';
import 'answer_input.dart';
import 'practice_options.dart';
import 'practice_panels.dart';
import 'question_navigator_sheet.dart';

class _SessionData {
  const _SessionData({
    required this.view,
    required this.exam,
    required this.entries,
    required this.drafts,
  });

  final AttemptView view;
  final ExamDetail exam;
  final List<PracticeEntry> entries;
  final Map<String, Object?> drafts;

  _SessionData copyWith({AttemptView? view}) => _SessionData(
    view: view ?? this.view,
    exam: exam,
    entries: entries,
    drafts: drafts,
  );
}

class PracticeSessionScreen extends StatefulWidget {
  const PracticeSessionScreen({
    super.key,
    required this.attemptId,
    this.startIndex = 0,
  });

  final String attemptId;
  final int startIndex;

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

/// Report dialog: a stable reason code plus optional free text.
class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  String _code = 'wrong_key';
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> options = <(String, String)>[
      ('wrong_key', context.l10n.reportReason2),
      ('typo', context.l10n.reportReason3),
      ('unclear', context.l10n.reportReason1),
      ('other', context.l10n.reportReason4),
    ];
    final String selectedLabel = options
        .firstWhere(((String, String) option) => option.$1 == _code)
        .$2;
    return AlertDialog(
      title: Text(context.l10n.reportQuestion),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (String code, String label) in options)
              RadioListTile<String>(
                value: code,
                groupValue: _code,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(label, style: context.text.bodyMedium),
                onChanged: (String? value) =>
                    setState(() => _code = value ?? _code),
              ),
            TextField(
              controller: _text,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: context.l10n.reportTextHint,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            final String text = _text.text.trim();
            if (text.isNotEmpty && text.length < Limits.reportReasonMin) {
              context.snack(context.l10n.reportReasonHint);
              return;
            }
            Navigator.of(context).pop((
              code: _code,
              label: selectedLabel,
              text: text.isEmpty ? null : text,
            ));
          },
          child: Text(context.l10n.reportQuestion),
        ),
      ],
    );
  }
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  late Future<_SessionData> _future = _load();
  _SessionData? _data;
  final Map<String, Object?> _answers = <String, Object?>{};
  final Map<String, AnswerFeedback> _feedback = <String, AnswerFeedback>{};
  final Set<String> _queued = <String>{};
  final Set<String> _drafts = <String>{};
  Map<String, AnswerRecord> _records = <String, AnswerRecord>{};
  final Map<String, Timer> _draftTimers = <String, Timer>{};
  final Set<String> _draftSaveFailed = <String>{};
  int _index = 0;
  Timer? _pollTimer;
  bool _submitting = false;
  bool _aiMarkingBusy = false;
  bool _modelAnswerBusy = false;
  TextDirection? _direction;

  @override
  void dispose() {
    for (final Timer timer in _draftTimers.values) {
      timer.cancel();
    }
    _pollTimer?.cancel();
    super.dispose();
  }

  void _saveDraftDebounced(String questionId, Object value) {
    // The repository is captured now: a save that fires while the screen is
    // leaving must still reach storage instead of being dropped.
    final PracticeRepository repository = context.services.practiceRepository;
    _draftTimers[questionId]?.cancel();
    _draftTimers[questionId] = Timer(const Duration(milliseconds: 600), () {
      unawaited(_persistDraft(repository, questionId));
    });
  }

  Future<void> _persistDraft(
    PracticeRepository repository,
    String questionId,
  ) async {
    _draftTimers.remove(questionId);
    final Object? value = _answers[questionId];
    if (value == null) return;
    try {
      await repository.saveDraft(widget.attemptId, questionId, value);
      final bool wasFailed = _draftSaveFailed.remove(questionId);
      if (mounted && wasFailed) setState(() {});
    } on Object {
      if (mounted) setState(() => _draftSaveFailed.add(questionId));
    }
  }

  /// Writes every draft still waiting on its debounce timer, and reports
  /// whether they all made it to storage.
  Future<bool> _flushDrafts() async {
    if (_draftTimers.isEmpty) return true;
    final PracticeRepository repository = context.services.practiceRepository;
    final List<String> pending = _draftTimers.keys.toList(growable: false);
    for (final Timer timer in _draftTimers.values) {
      timer.cancel();
    }
    _draftTimers.clear();
    bool saved = true;
    for (final String questionId in pending) {
      final Object? value = _answers[questionId];
      if (value == null) continue;
      try {
        await repository.saveDraft(widget.attemptId, questionId, value);
        _draftSaveFailed.remove(questionId);
      } on Object {
        _draftSaveFailed.add(questionId);
        saved = false;
      }
    }
    return saved;
  }

  Future<_SessionData> _load() async {
    final services = context.services;
    final AttemptView view = await services.practiceRepository.fetch(
      widget.attemptId,
    );
    final ExamDetail exam = await services.examRepository.detail(
      view.attempt.examId,
    );
    final Map<String, Object?> drafts = await services.practiceRepository
        .drafts(widget.attemptId);
    return _SessionData(
      view: view,
      exam: exam,
      entries: QuestionTree.flatten(exam),
      drafts: drafts,
    );
  }

  void _adopt(_SessionData data) {
    _data = data;
    _records = data.view.byQuestion;
    _drafts.addAll(data.drafts.keys);
    _answers.addAll(data.drafts);
    _index = QuestionTree.resumeIndex(
      data.entries,
      _records.keys.toSet(),
      requested: widget.startIndex,
    );
    _syncPolling();
  }

  /// True while the server still owes an automatic mark for this attempt.
  bool get _hasPendingAuto => _records.values.any(
    (AnswerRecord record) =>
        record.aiInflight ||
        (record.aiAuto?.isQueued == true &&
            record.markingStatus == MarkingStatus.pendingAi),
  );

  /// Polls only while a mark is outstanding, so a finished attempt costs
  /// nothing.
  void _syncPolling() {
    if (_hasPendingAuto && _pollTimer == null) {
      _pollTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => unawaited(_refreshRecords()),
      );
    } else if (!_hasPendingAuto && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  /// Reads the attempt again so an automatic mark appears without the student
  /// doing anything.
  Future<void> _refreshRecords() async {
    try {
      final AttemptView view = await context.services.practiceRepository.fetch(
        widget.attemptId,
      );
      if (!mounted) return;
      setState(() {
        _records = view.byQuestion;
        _data = _data?.copyWith(view: view);
      });
    } on Object {
      // A failed poll is not fatal: the next tick tries again.
    }
    _syncPolling();
  }

  Future<void> _toggleAiMarking(bool enabled) async {
    final _SessionData? data = _data;
    final bool batch = data?.view.attempt.isBatch ?? false;
    final AiMarkingOffer offer =
        (batch ? data?.view.aiGradingBatch : data?.view.aiGrading) ??
        AiMarkingOffer.unknown;
    if (enabled) {
      final bool confirmed = await confirmAiMarkingConsent(
        context,
        offer.credits ?? 0,
        batch: batch,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _aiMarkingBusy = true);
    try {
      final AiMarkingToggleResult result = await context
          .services
          .practiceRepository
          .setAiMarking(widget.attemptId, enabled);
      if (!mounted) return;
      setState(() {
        _data = _data?.copyWith(
          view: _data!.view.replaceAttempt(result.attempt),
        );
        _aiMarkingBusy = false;
      });
      await _refreshRecords();
      if (!mounted) return;
      context.snack(
        enabled
            ? context.l10n.aiMarkingConsentOn
            : context.l10n.aiMarkingConsentOff,
      );
      if (enabled && result.queued > 0) {
        context.snack(context.l10n.aiMarkingQueued(result.queued));
      }
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _aiMarkingBusy = false);
      context.snack(failureMessage(context.l10n, failure));
    }
  }

  bool _valid(Object? answer) => hasAnswerContent(answer);

  /// The student's reveal choice. The server stores it and decides what may
  /// be shown; the next read carries the model answers.
  Future<void> _toggleModelAnswer(bool show) async {
    setState(() => _modelAnswerBusy = true);
    try {
      final Attempt attempt = await context.services.practiceRepository
          .setModelAnswer(widget.attemptId, show);
      if (!mounted) return;
      setState(() {
        _data = _data?.copyWith(view: _data!.view.replaceAttempt(attempt));
        _modelAnswerBusy = false;
      });
      await _refreshRecords();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _modelAnswerBusy = false);
      context.snack(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _submit(Question question) async {
    final Object? answer = _answers[question.id];
    if (!_valid(answer)) {
      context.snack(context.l10n.fieldAnswerRequired);
      return;
    }
    setState(() => _submitting = true);
    final SoundController sound = context.sound;
    try {
      final AnswerResult result = await context.services.practiceRepository
          .submit(widget.attemptId, question.id, answer!);
      sound.playAnswer(result.answer.correct);
      if (!mounted) return;
      setState(() {
        _records = <String, AnswerRecord>{
          ..._records,
          question.id: result.answer,
        };
        _feedback[question.id] = result.feedback;
        _queued.remove(question.id);
        _drafts.remove(question.id);
      });
      _draftTimers.remove(question.id)?.cancel();
      _syncPolling();
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isOffline) {
        setState(() => _queued.add(question.id));
        context.snack(context.l10n.offlineQueued);
      } else {
        context.snack(failureMessage(context.l10n, failure));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _finish() async {
    // Queued offline answers must reach the server before the attempt closes,
    // otherwise they are dropped with ATTEMPT_CLOSED.
    try {
      final int flushed = await context.services.practiceRepository
          .flushPending();
      if (!mounted) return;
      if (flushed > 0) {
        final AttemptView view = await context.services.practiceRepository
            .fetch(widget.attemptId);
        if (!mounted) return;
        setState(() {
          _records = view.byQuestion;
          _queued.clear();
        });
      }
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
    if (!mounted) return;
    final int answered = _records.length;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(context.l10n.finishConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(context.l10n.finishConfirmBody),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${context.l10n.answeredCount(answered)} · '
              '${context.l10n.questionCount(_data?.entries.length ?? 0)}',
              style: context.text.labelMedium,
            ),
            if (_queued.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.pendingUploadCount(_queued.length),
                style: context.text.labelMedium?.copyWith(
                  color: context.semantics.warning,
                ),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.backToQuestions),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.finishPractice),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final SoundController sound = context.sound;
    final _SessionData? data = _data;
    final bool openPending =
        data?.entries.any(
          (PracticeEntry entry) =>
              !entry.question.isObjective &&
              _records[entry.question.id] != null &&
              _records[entry.question.id]!.markingStatus !=
                  MarkingStatus.marked,
        ) ??
        false;
    try {
      final Attempt closed = await context.services.practiceRepository.close(
        widget.attemptId,
      );
      if (answered > 0) sound.playComplete();
      // One paid run for the whole attempt, started after the paper is shut
      // so no late answer can join it. The result screen follows it.
      if (closed.isBatch && closed.aiMarkingConsent && openPending) {
        try {
          await context.services.practiceRepository.gradeBatch(
            widget.attemptId,
          );
        } on AppFailure catch (failure) {
          if (mounted) context.snack(failureMessage(context.l10n, failure));
        }
      }
      if (mounted) context.pushReplacement(Routes.resultOf(widget.attemptId));
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }

  Future<void> _report(Question question) async {
    final ({String code, String label, String? text})? choice =
        await showDialog<({String code, String label, String? text})>(
          context: context,
          builder: (BuildContext dialogContext) => const _ReportDialog(),
        );
    if (choice == null || !mounted) return;
    try {
      await context.services.practiceRepository.report(
        question.id,
        choice.text ?? choice.label,
        code: choice.code,
      );
      if (mounted) context.snack(context.l10n.reportSent);
    } on AppFailure catch (failure) {
      if (mounted) context.snack(failureMessage(context.l10n, failure));
    }
  }

  void _tryAgain(Question question) {
    final AnswerRecord? record = _records[question.id];
    if (record == null) return;
    if (record.aiMarked && !(_data?.view.attempt.isBatch ?? false)) {
      context.snack(context.l10n.tryAgainAiWarning);
    }
    setState(() {
      _answers[question.id] = record.answer;
      _records = <String, AnswerRecord>{..._records}..remove(question.id);
      _feedback.remove(question.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_SessionData>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<_SessionData> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final Object error = snapshot.error!;
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(
              failure: error is AppFailure ? error : const AppFailure.network(),
              onRetry: () => setState(() {
                _future = _load();
              }),
            ),
          );
        }
        if (_data == null) _adopt(snapshot.data!);
        // The answer surface keeps the direction it opened with: a language
        // switch mid-session must not flip the reading order under the student.
        _direction ??= Directionality.of(context);
        return Directionality(
          textDirection: _direction!,
          child: FigureOverrideScope(
            figures: _data!.exam.figureMap,
            child: _buildSession(),
          ),
        );
      },
    );
  }

  Widget _buildSession() {
    final _SessionData data = _data!;
    final bool batch = data.view.attempt.isBatch;
    final AiMarkingOffer aiOffer = batch
        ? data.view.aiGradingBatch
        : data.view.aiGrading;
    if (data.entries.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyView(
          title: context.l10n.emptyPractice,
          message: context.l10n.emptyPracticeHint,
        ),
      );
    }
    final PracticeEntry entry = data.entries[_index];
    final Question question = entry.question;
    final List<String> letters = data.exam.summary.language == 'en'
        ? AppConstants.englishLetters
        : AppConstants.arabicLetters;
    final AnswerRecord? record = _records[question.id];
    final AnswerFeedback? feedback = _feedback[question.id];
    final Object? initial =
        record?.answer ?? _answers[question.id] ?? data.drafts[question.id];
    final bool isLast = _index == data.entries.length - 1;
    final double ratio = data.entries.isEmpty
        ? 0
        : _records.length / data.entries.length;
    final AnswerState? state = record != null
        ? AnswerState.submitted
        : _queued.contains(question.id)
        ? AnswerState.queued
        : _draftSaveFailed.contains(question.id)
        ? AnswerState.saveFailed
        : _drafts.contains(question.id)
        ? AnswerState.draft
        : null;
    final bool inlineBlanks =
        question.type == 'fill_blank' || question.type == 'language_analysis';
    final String? instruction = switch (question.type) {
      'fill_blank' || 'language_analysis' => context.l10n.fillBlankInstruction,
      'matching_item' => context.l10n.matchingInstruction,
      'multi_select' => context.l10n.multiInstruction,
      'ordering' => context.l10n.orderingInstruction,
      'table_fill' => context.l10n.tableInstruction,
      'matrix_input' => context.l10n.matrixInstruction,
      'truth_table' => context.l10n.truthTableInstruction,
      'diacritics' => context.l10n.diacriticsInstruction,
      _ => null,
    };
    final Widget answerInput = AnswerInput(
      key: ValueKey<String>(question.id),
      question: question,
      letters: letters,
      initial: initial,
      enabled: record == null,
      revealedKey: feedback?.key ?? record?.key,
      onChanged: (Object? value) {
        setState(() {
          _answers[question.id] = value;
          if (_valid(value)) {
            _drafts.add(question.id);
          }
        });
        if (_valid(value)) {
          _saveDraftDebounced(question.id, value!);
        }
      },
    );

    return PopScope(
      // Leaving must not cancel a draft that is still inside its debounce
      // window, so the back gesture waits for the write and stops on failure.
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool saved = await _flushDrafts();
        if (!mounted) return;
        if (!saved) {
          setState(() {});
          context.snack(context.l10n.draftSaveFailed);
          return;
        }
        Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            data.exam.summary.subject,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: <Widget>[
            IconButton(
              onPressed: () => _showOptions(),
              icon: const Icon(Icons.tune_rounded),
              tooltip: context.l10n.sessionOptionsTitle,
            ),
            IconButton(
              onPressed: () => _showNavigator(data),
              icon: const Icon(Icons.grid_view_rounded),
              tooltip: context.l10n.questionNavigator,
            ),
            PopupMenuButton<String>(
              onSelected: (String value) {
                if (value == 'report') _report(question);
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'report',
                  child: Text(context.l10n.reportQuestion),
                ),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.gutterOf(context),
            AppSpacing.sm,
            AppSpacing.gutterOf(context),
            AppSpacing.xl,
          ),
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  context.l10n.questionOf(
                    '${_index + 1}',
                    '${data.entries.length}',
                  ),
                  style: context.text.labelLarge,
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    context.l10n.answeredCount(_records.length),
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: LinearProgressIndicator(value: ratio, minHeight: 4),
            ),
            const SizedBox(height: AppSpacing.md),
            if (entry.stimulus != null) ...<Widget>[
              if (entry.stimulus!.kind == 'figure')
                QuestionContext(
                  sections: const <Question>[],
                  stimulus: entry.stimulus,
                )
              else
                SectionCard(
                  title: context.l10n.stimulusTitle,
                  child: QuestionContext(
                    sections: const <Question>[],
                    stimulus: entry.stimulus,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
            ],
            FocusQuestionCard(
              question: question,
              number: _index + 1,
              children: <Widget>[
                if (entry.figureStimulus != null)
                  FigureStimulusChip(stimulus: entry.figureStimulus!),
                if (entry.sections.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  QuestionContext(sections: entry.sections),
                ],
                if (!inlineBlanks) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  FigureContentText(
                    question.text,
                    style: context.text.titleMedium?.copyWith(
                      fontSize: 19,
                      height: 1.75,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (instruction != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    instruction,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (!inlineBlanks) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    context.l10n.yourAnswer,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                answerInput,
                const SizedBox(height: AppSpacing.md),
                if (record == null)
                  const SizedBox.shrink()
                else if (feedback != null)
                  FeedbackPanel(
                    feedback: feedback,
                    totalMarks: question.marks,
                    question: question,
                    letters: letters,
                  )
                // The AI panel owns the verdict and feedback for ai_rubric answers;
                // repeating them here showed the same text twice. With AI marking
                // off, a waiting open answer falls back to free self-marking —
                // except in a batch session, where the end-of-attempt run marks it.
                else if (!(batch &&
                        record.markingStatus != MarkingStatus.marked) &&
                    (!record.isAiRubric ||
                        (!aiOffer.enabled &&
                            record.markingStatus == MarkingStatus.pendingAi &&
                            !record.aiInflight)))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: MarkedOnlyPanel(
                      record: record,
                      totalMarks: question.marks,
                      attemptId: widget.attemptId,
                      onUpdated: (AnswerRecord updated) => setState(() {
                        _records = <String, AnswerRecord>{
                          ..._records,
                          question.id: updated,
                        };
                        _feedback.remove(question.id);
                      }),
                    ),
                  ),
                if (batch &&
                    record != null &&
                    record.markingStatus != MarkingStatus.marked)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: context.semantics.info,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            context.l10n.batchQueuedExam,
                            style: context.text.bodySmall?.copyWith(
                              color: context.scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (record != null && record.isAiRubric) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  AiGradePanel(
                    attemptId: widget.attemptId,
                    record: record,
                    totalMarks: question.marks,
                    offer: aiOffer,
                    criteria: question.criteria,
                    confirm: !batch,
                    allowManualCheck: !batch,
                    onUpdated: (AnswerRecord updated) => setState(() {
                      _records = <String, AnswerRecord>{
                        ..._records,
                        question.id: updated,
                      };
                      _feedback.remove(question.id);
                    }),
                  ),
                ],
                if (record != null &&
                    !record.aiInflight &&
                    (record.markingStatus != MarkingStatus.marked ||
                        (record.awardedMarks ?? 0) <
                            question.marks)) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => _tryAgain(question),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(context.l10n.tryAgain),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: context.scheme.surface,
              border: Border(
                top: BorderSide(color: context.scheme.outlineVariant),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.gutterOf(context),
              AppSpacing.xs,
              AppSpacing.gutterOf(context),
              AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The answer status stays pinned to the bottom bar: a draft that
                // could not be saved has to be visible without scrolling.
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 22),
                  child: state != null && feedback == null
                      ? AnswerStatusLine(state: state)
                      : null,
                ),
                Row(
                  children: <Widget>[
                    IconButton.filledTonal(
                      onPressed: _index == 0
                          ? null
                          : () => setState(() => _index -= 1),
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: context.l10n.previousQuestion,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: record == null
                          ? PrimaryButton(
                              label: context.l10n.checkAnswer,
                              isLoading: _submitting,
                              onPressed:
                                  _submitting || !_valid(_answers[question.id])
                                  ? null
                                  : () => _submit(question),
                            )
                          : isLast
                          ? PrimaryButton(
                              label: context.l10n.finishPractice,
                              onPressed: _finish,
                            )
                          : PrimaryButton(
                              label: context.l10n.nextQuestion,
                              icon: Icons.arrow_forward_rounded,
                              onPressed: () => setState(() => _index += 1),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filledTonal(
                      onPressed: isLast
                          ? null
                          : () => setState(() => _index += 1),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      tooltip: context.l10n.nextQuestion,
                    ),
                  ],
                ),
                if (record == null && !_valid(_answers[question.id]))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      context.l10n.checkDisabledHint,
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The settings live here instead of on every question page: the answer
  /// screen stays clean, and the sheet reads the attempt's live values so it
  /// reflects a change whatever surface made it.
  void _showOptions() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => StatefulBuilder(
        builder: (BuildContext inner, StateSetter setSheet) {
          final _SessionData data = _data!;
          final bool batch = data.view.attempt.isBatch;
          final AiMarkingOffer offer = batch
              ? data.view.aiGradingBatch
              : data.view.aiGrading;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.gutterOf(context),
                0,
                AppSpacing.gutterOf(context),
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    context.l10n.sessionOptionsTitle,
                    style: context.text.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    context.l10n.sessionOptionsHint,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PracticeOptionsPanel(
                    aiValue: data.view.attempt.aiMarkingConsent,
                    aiEnabled: offer.enabled && !_aiMarkingBusy,
                    aiNote: aiMarkingNote(context, offer, batch: batch),
                    modelValue: data.view.attempt.showModelAnswer,
                    modelEnabled: !_modelAnswerBusy,
                    onAiChanged: (bool value) async {
                      await _toggleAiMarking(value);
                      if (mounted) setSheet(() {});
                    },
                    onModelChanged: (bool value) async {
                      await _toggleModelAnswer(value);
                      if (mounted) setSheet(() {});
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SecondaryButton(
                    label: context.l10n.close,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showNavigator(_SessionData data) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => QuestionNavigatorSheet(
        entries: data.entries,
        records: _records,
        queued: _queued,
        currentIndex: _index,
        onSelect: (int index) {
          Navigator.of(sheetContext).pop();
          setState(() => _index = index);
        },
        onFinish: () {
          Navigator.of(sheetContext).pop();
          _finish();
        },
      ),
    );
  }
}
