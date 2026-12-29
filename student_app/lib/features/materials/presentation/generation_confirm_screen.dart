/// S32: confirm a paid question-generation job for one material.
///
/// The fee is set and charged by the server when confirmed; this screen never
/// quotes a client-side price.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../app/app_services.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/grade_labels.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../subjects/application/ai_operation_runner.dart';
import '../../subjects/domain/study_ai.dart';
import '../domain/material_models.dart';
import '../domain/materials_repository.dart';

class GenerationConfirmScreen extends StatefulWidget {
  const GenerationConfirmScreen({
    super.key,
    required this.materialId,
    this.material,
  });

  final String materialId;
  final MaterialItem? material;

  @override
  State<GenerationConfirmScreen> createState() =>
      _GenerationConfirmScreenState();
}

class _GenerationConfirmScreenState extends State<GenerationConfirmScreen> {
  static const Duration _pollInterval = Duration(seconds: 2);
  static const int _pollAttempts = 60;

  late Future<MaterialItem> _material = widget.material != null
      ? Future<MaterialItem>.value(widget.material!)
      : _fetch();
  int _count = generationMinQuestions;
  bool _acknowledged = false;
  bool _busy = false;
  AiCapabilities? _capabilities;
  bool _offline = false;
  AppFailure? _failure;
  String? _operationKey;
  String? _stage;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCapabilities());
  }

  /// The server price and switch state; a failure never blocks the submit on
  /// its own because the server still refuses work it will not price.
  Future<void> _loadCapabilities() async {
    try {
      final AiCapabilities capabilities = await context.studyAi.capabilities();
      if (mounted) setState(() => _capabilities = capabilities);
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _offline = failure.isOffline);
    }
  }

  Future<MaterialItem> _fetch() async {
    final List<MaterialItem> items = await context.services.materialsRepository
        .listMaterials();
    for (final MaterialItem item in items) {
      if (item.id == widget.materialId) return item;
    }
    throw AppFailure.api(code: ErrorCodes.materialNotFound, status: 404);
  }

  /// One stable key per attempt: retrying after a timeout resumes the run
  /// instead of paying for a second one, and polling never starts new work.
  String get _key => _operationKey ??=
      'generation-${DateTime.now().toUtc().microsecondsSinceEpoch}';

  Future<void> _submit(MaterialItem material) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
      _stage = 'accepted';
    });
    final AppServices services = context.services;
    try {
      GenerationRun run = await services.materialsRepository.startGeneration(
        material.id,
        count: _count,
        operationKey: _key,
      );
      run = await _wait(services.materialsRepository, run);
      if (mounted) await context.refreshWalletAfterAi();
      final String? jobId = run.jobId;
      if (!mounted) return;
      if (jobId == null) {
        setState(
          () => _failure = AppFailure.api(
            code: ErrorCodes.aiUpstreamError,
            status: 502,
          ),
        );
        return;
      }
      context.pop(jobId);
    } on AppFailure catch (failure) {
      // A lost response may still have reserved credits server-side.
      if (mounted) await context.refreshWalletAfterAi();
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
        });
      }
    }
  }

  Future<GenerationRun> _wait(
    MaterialsRepository repository,
    GenerationRun run,
  ) async {
    int attempts = 0;
    while (run.isPending) {
      if (attempts >= _pollAttempts) throw const AppFailure.timeout();
      await Future<void>.delayed(_pollInterval);
      attempts += 1;
      run = await repository.generationRun(run.operationKey);
      if (mounted && run.stage != null) setState(() => _stage = run.stage);
    }
    if (!run.isSucceeded) {
      // The run is terminal, so a retry must start a fresh one; only the
      // timeout/pending path keeps the key for a resumable retry.
      _operationKey = null;
      throw AppFailure.api(
        code: run.errorCode ?? ErrorCodes.aiUpstreamError,
        status: 502,
      );
    }
    return run;
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: context.l10n.generationConfirmTitle,
      child: FutureBuilder<MaterialItem>(
        future: _material,
        builder: (BuildContext context, AsyncSnapshot<MaterialItem> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final Object error = snapshot.error!;
            return ErrorView(
              failure: error is AppFailure ? error : const AppFailure.network(),
              onRetry: () => setState(() {
                _material = _fetch();
              }),
            );
          }
          final MaterialItem material = snapshot.data!;
          return _body(material);
        },
      ),
    );
  }

  Widget _body(MaterialItem material) {
    final double gutter = AppSpacing.gutterOf(context);
    final AiFeatureOffer? offer = _capabilities?.toolOffer('generation');
    final String? blocked = _offline
        ? context.l10n.aiOfflineNotice
        : offer != null && !offer.enabled
        ? (offer.reason == 'AI_PRICE_NOT_CONFIGURED'
              ? context.l10n.aiPriceNotConfigured
              : context.l10n.aiDisabledNotice)
        : null;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.sm,
        gutter,
        AppSpacing.xl,
      ),
      children: <Widget>[
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(material.displayName, style: context.text.titleMedium),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${material.subject} · ${gradeLabel(context.l10n, material.classLevel)}',
                style: context.text.bodySmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.generationFrom(material.displayName),
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SectionCard(
          title: context.l10n.generationCount,
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (
                int count = generationMinQuestions;
                count <= generationMaxQuestions;
                count += 1
              )
                ChoiceChip(
                  label: Text(context.fmt.integer(count)),
                  selected: _count == count,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _count = count),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Note(
                icon: Icons.category_outlined,
                text: context.l10n.generationTypes,
              ),
              const SizedBox(height: AppSpacing.xs),
              _Note(
                icon: Icons.rocket_launch_outlined,
                text: context.l10n.generationNoReviewNote,
              ),
              const SizedBox(height: AppSpacing.xs),
              _Note(
                icon: Icons.payments_outlined,
                text: offer?.credits != null
                    ? context.l10n.aiQuoteCredits(
                        context.fmt.integer(offer!.credits!),
                      )
                    : context.l10n.generationPriceServer,
                strong: true,
              ),
              const SizedBox(height: AppSpacing.xxs),
              _Note(
                icon: Icons.info_outline_rounded,
                text: context.l10n.generationCostNote,
              ),
              if (blocked != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                _Note(
                  icon: _offline
                      ? Icons.cloud_off_outlined
                      : Icons.auto_awesome_outlined,
                  text: blocked,
                  strong: true,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        CheckboxListTile(
          value: _acknowledged,
          onChanged: _busy
              ? null
              : (bool? value) => setState(() => _acknowledged = value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text(
            context.l10n.generationAck,
            style: context.text.bodyMedium,
          ),
        ),
        if (_busy) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  aiStageMessage(context.l10n, _stage ?? 'accepted'),
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (_failure != null) ...<Widget>[
          Text(
            _message(_failure!),
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.error,
            ),
          ),
          if (_failure!.code == ErrorCodes.insufficientCredits)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => context.push<void>(Routes.packages),
                child: Text(context.l10n.addCredit),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.xs),
        PrimaryButton(
          label: context.l10n.generationConfirm,
          icon: Icons.auto_awesome_outlined,
          isLoading: _busy,
          onPressed: _busy || !_acknowledged || blocked != null
              ? null
              : () => _submit(material),
        ),
      ],
    );
  }

  String _message(AppFailure failure) => switch (failure.code) {
    ErrorCodes.insufficientCredits => context.l10n.errorInsufficientCredits,
    ErrorCodes.aiContentUnsafe => context.l10n.generationUnsafe,
    ErrorCodes.materialNotFound => context.l10n.errorMaterialNotFound,
    _ => failureMessage(context.l10n, failure),
  };
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.strong = false});

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: context.scheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: (strong ? context.text.titleSmall : context.text.bodySmall)
                ?.copyWith(
                  color: strong
                      ? context.scheme.onSurface
                      : context.scheme.onSurfaceVariant,
                  height: 1.5,
                ),
          ),
        ),
      ],
    );
  }
}
