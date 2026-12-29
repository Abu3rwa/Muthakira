/// The one screen before the first question: choose how this attempt is
/// marked and whether model answers are revealed, then enter the session.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../exams/domain/exam_models.dart';
import '../domain/practice_models.dart';
import 'practice_options.dart';

class _SetupData {
  const _SetupData({required this.view, required this.exam});

  final AttemptView view;
  final ExamDetail exam;
}

class PracticeStartScreen extends StatefulWidget {
  const PracticeStartScreen({super.key, required this.attemptId});

  final String attemptId;

  @override
  State<PracticeStartScreen> createState() => _PracticeStartScreenState();
}

class _PracticeStartScreenState extends State<PracticeStartScreen> {
  late Future<_SetupData> _future = _load();
  _SetupData? _data;
  bool _aiMarkingBusy = false;
  bool _modelAnswerBusy = false;

  Future<_SetupData> _load() async {
    final services = context.services;
    final AttemptView view = await services.practiceRepository.fetch(
      widget.attemptId,
    );
    final ExamDetail exam = await services.examRepository.detail(
      view.attempt.examId,
    );
    return _SetupData(view: view, exam: exam);
  }

  Future<void> _toggleAiMarking(bool enabled) async {
    final AiMarkingOffer offer =
        _data?.view.aiGrading ?? AiMarkingOffer.unknown;
    if (enabled) {
      final bool confirmed = await confirmAiMarkingConsent(
        context,
        offer.credits ?? 0,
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
        _data = _SetupData(
          view: _data!.view.replaceAttempt(result.attempt),
          exam: _data!.exam,
        );
        _aiMarkingBusy = false;
      });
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

  Future<void> _toggleModelAnswer(bool show) async {
    setState(() => _modelAnswerBusy = true);
    try {
      final Attempt attempt = await context.services.practiceRepository
          .setModelAnswer(widget.attemptId, show);
      if (!mounted) return;
      setState(() {
        _data = _SetupData(
          view: _data!.view.replaceAttempt(attempt),
          exam: _data!.exam,
        );
        _modelAnswerBusy = false;
      });
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() => _modelAnswerBusy = false);
      context.snack(failureMessage(context.l10n, failure));
    }
  }

  void _start() {
    context.pushReplacement(Routes.sessionOf(widget.attemptId));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_SetupData>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<_SetupData> snapshot) {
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
        _data ??= snapshot.data!;
        return _buildSetup();
      },
    );
  }

  Widget _buildSetup() {
    final _SetupData data = _data!;
    final ExamSummary exam = data.exam.summary;
    final AiMarkingOffer offer = data.view.aiGrading;
    final String facts = <String>[
      context.l10n.questionCount(exam.leafQuestionCount),
      context.l10n.totalMarks(context.fmt.marks(exam.totalMarks)),
    ].join(' · ');
    return Scaffold(
      appBar: AppBar(
        title: Text(exam.subject, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutterOf(context),
          AppSpacing.sm,
          AppSpacing.gutterOf(context),
          AppSpacing.xl,
        ),
        children: <Widget>[
          SectionCard(
            title: context.l10n.practiceSetupTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  context.l10n.practiceSetupIntro,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  facts,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PracticeOptionsPanel(
            aiValue: data.view.attempt.aiMarkingConsent,
            aiEnabled: offer.enabled && !_aiMarkingBusy,
            aiNote: aiMarkingNote(context, offer),
            modelValue: data.view.attempt.showModelAnswer,
            modelEnabled: !_modelAnswerBusy,
            onAiChanged: (bool value) => _toggleAiMarking(value),
            onModelChanged: (bool value) => _toggleModelAnswer(value),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: context.l10n.startPractice,
            icon: Icons.play_arrow_rounded,
            onPressed: _start,
          ),
        ],
      ),
    );
  }
}
