/// AI flashcard generation for one subject: choose lessons and a count, confirm
/// the server quote, watch the real stages, then insert the batch once.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../wallet/presentation/wallet_controller.dart';
import '../application/ai_operation_runner.dart';
import '../domain/study_ai.dart';
import '../domain/study_ai_store.dart';
import '../domain/study_entities.dart';
import 'lesson_picker.dart';
import 'study_scope_sheet.dart';

Future<int?> showCardGeneration(
  BuildContext context, {
  required Subject subject,
  required List<BookTree> trees,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (BuildContext context) => FractionallySizedBox(
    heightFactor: 0.9,
    child: CardGenerationSheet(subject: subject, trees: trees),
  ),
);

class CardGenerationSheet extends StatefulWidget {
  const CardGenerationSheet({
    super.key,
    required this.subject,
    required this.trees,
  });

  final Subject subject;
  final List<BookTree> trees;

  @override
  State<CardGenerationSheet> createState() => _CardGenerationSheetState();
}

class _CardGenerationSheetState extends State<CardGenerationSheet> {
  late final Future<void> _boot = _prepare();
  bool _ready = false;
  Object? _bootError;
  AiCapabilities? _capabilities;
  bool _offline = false;
  List<PendingAiOperation> _pending = const <PendingAiOperation>[];
  Set<String> _selected = <String>{};
  StudyScope _scope = const StudyScope(defaultExcludeAssessments: true);
  late int _count = 10;
  bool _busy = false;
  String? _stage;
  String? _resumingKey;

  @override
  void dispose() {
    _boot.ignore();
    super.dispose();
  }

  StudyAiStore get _store => context.studyAiStore;
  AiOperationRunner get _runner =>
      AiOperationRunner(ai: context.studyAi, store: context.studyAiStore);

  Future<void> _prepare() async {
    final StudyAiRepository ai = context.studyAi;
    final StudyAiStore store = context.studyAiStore;
    try {
      AiCapabilities capabilities = AiCapabilities.offline;
      bool offline = false;
      try {
        capabilities = await ai.capabilities();
      } on AppFailure catch (error) {
        if (!error.isOffline) rethrow;
        offline = true;
      }
      final List<int> counts = capabilities.countsFor(
        AiFeature.flashcards,
        const <int>[5, 10, 20],
      );
      final List<PendingAiOperation> pending = <PendingAiOperation>[
        for (final PendingAiOperation operation
            in await store.pendingAiOperations())
          if (operation.feature == AiFeature.flashcards &&
              operation.status.isOpen)
            operation,
      ];
      if (!mounted) return;
      setState(() {
        _capabilities = capabilities;
        _offline = offline;
        _pending = pending;
        _count = counts.contains(10) ? 10 : counts.first;
        _ready = true;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _bootError = error;
        _ready = true;
      });
    }
  }

  StudySourceLimits get _limits =>
      StudySourceLimits.forFeature(AiFeature.flashcards, _capabilities);

  StudySourcePack get _pack => buildStudySourcePack(
    trees: widget.trees,
    lessonIds: _selected,
    limits: _limits,
    scope: _scope,
  );

  /// Whether any selected lesson declares classified parts, so the part picker
  /// has something real to show.
  bool get _hasStructuredSelection {
    for (final BookTree tree in widget.trees) {
      for (final UnitNode unit in tree.units) {
        for (final ChapterNode chapter in unit.chapters) {
          for (final Lesson lesson in chapter.lessons) {
            if (_selected.contains(lesson.id) && lesson.parts.isNotEmpty) {
              return true;
            }
          }
        }
      }
    }
    return false;
  }

  Future<void> _pickScope() async {
    final Set<String>? selection = await showLessonPicker(
      context,
      trees: widget.trees,
      selected: _selected,
      limits: _limits,
      scope: _scope,
    );
    if (selection == null || !mounted) return;
    setState(() {
      _selected = selection;
      _scope = _scope.copyWith(
        targetParts: <String, Set<String>>{
          for (final MapEntry<String, Set<String>> entry
              in _scope.targetParts.entries)
            if (selection.contains(entry.key)) entry.key: entry.value,
        },
        supportParts: <String, Set<String>>{
          for (final MapEntry<String, Set<String>> entry
              in _scope.supportParts.entries)
            if (selection.contains(entry.key)) entry.key: entry.value,
        },
      );
    });
  }

  Future<void> _pickParts() async {
    final StudyScope? scope = await showStudyScopeSheet(
      context,
      trees: widget.trees,
      lessonIds: _selected,
      current: _scope,
      limits: _limits,
    );
    if (scope != null && mounted) setState(() => _scope = scope);
  }

  Future<bool> _confirm(AiQuote quote, StudySourcePack pack) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(context.l10n.aiQuoteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.l10n.aiQuoteCredits(context.fmt.integer(quote.credits)),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.aiQuoteSources(
                context.fmt.integer(pack.sourceCount),
                context.fmt.integer(pack.chars),
              ),
            ),
            if (pack.hasStructuredSources) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.studyScopeSummary(
                  pack.targetChunks,
                  pack.supportChunks,
                ),
              ),
            ],
            if (pack.hasUnclassifiedSources) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.studyScopeUnclassifiedNote,
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.aiConfirmSend),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _generate() async {
    final AiCapabilities? capabilities = _capabilities;
    if (_busy || capabilities == null) return;
    final StudySourcePack pack = _pack;
    if (pack.isEmpty) {
      context.snack(context.l10n.aiErrorSource);
      return;
    }
    if (pack.scope.selection.hasRoleOrKindFilter &&
        pack.hasUnclassifiedSources) {
      context.snack(context.l10n.studyScopeUnclassified);
      return;
    }
    final AiOperationRunner runner = _runner;
    final WalletController wallet = context.walletController;
    setState(() {
      _busy = true;
      _stage = 'accepted';
    });
    try {
      final AiQuote quote = await runner.quote(
        AiFeature.flashcards,
        flashcardsPayload(subject: widget.subject, pack: pack, count: _count),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      final bool confirmed = await _confirm(quote, pack);
      if (!confirmed || !mounted) return;
      setState(() {
        _busy = true;
        _stage = 'accepted';
      });
      final String operationKey = AiOperationRunner.newOperationKey(
        AiFeature.flashcards,
      );
      await runner.submit(
        feature: AiFeature.flashcards,
        quote: quote,
        operationKey: operationKey,
        payload: flashcardsPayload(
          subject: widget.subject,
          pack: pack,
          count: _count,
        ),
      );
      final AiOperation operation = await runner.wait(
        feature: AiFeature.flashcards,
        operationKey: operationKey,
        onUpdate: (AiOperation update) {
          if (mounted) setState(() => _stage = update.stage);
        },
      );
      if (operation.status == AiOperationStatus.failed) {
        throw runner.failureOf(operation);
      }
      final int added = await _apply(
        operationKey,
        operation,
        pack.lessonByChunk,
      );
      if (!mounted) return;
      if (added == 0) {
        setState(() => _busy = false);
        context.snack(context.l10n.cardGenNone);
        return;
      }
      Navigator.of(context).pop(added);
    } on Object catch (error) {
      if (mounted) context.snack(aiFailureMessage(context.l10n, error));
    } finally {
      // Cards may have been paid for even if the sheet closes on success.
      await wallet.refresh();
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
        });
      }
    }
  }

  Future<int> _apply(
    String operationKey,
    AiOperation operation,
    Map<String, String> lessonByChunk,
  ) async {
    final Map<String, Object?>? result = operation.result;
    if (result == null) throw const AiFlowException(AiFailureKind.failed);
    final GeneratedCardsBatch batch = GeneratedCardsBatch.fromResult(
      result,
      lessonByChunk,
    );
    if (batch.cards.isEmpty) {
      await _store.updatePendingAiOperation(
        operationKey,
        status: PendingAiStatus.applied,
      );
      return 0;
    }
    final String batchId = batch.batchId.isNotEmpty
        ? batch.batchId
        : (operation.resultId ?? operation.id);
    final List<Flashcard> inserted = await _store.applyGeneratedCards(
      subjectId: widget.subject.id,
      batchId: batchId,
      cards: batch.cards,
      lessonByChunk: lessonByChunk,
    );
    await _store.updatePendingAiOperation(
      operationKey,
      status: PendingAiStatus.applied,
    );
    return inserted.length;
  }

  Future<void> _resume(PendingAiOperation pending) async {
    if (_resumingKey != null) return;
    final AiOperationRunner runner = _runner;
    final WalletController wallet = context.walletController;
    setState(() {
      _resumingKey = pending.operationKey;
      _stage = null;
    });
    try {
      final AiOperation operation = await runner.wait(
        feature: AiFeature.flashcards,
        operationKey: pending.operationKey,
        onUpdate: (AiOperation update) {
          if (mounted) setState(() => _stage = update.stage);
        },
      );
      if (operation.status == AiOperationStatus.failed) {
        throw runner.failureOf(operation);
      }
      final int added = await _apply(
        pending.operationKey,
        operation,
        _lessonByChunkFromRequest(pending.request),
      );
      if (!mounted) return;
      if (added == 0) {
        context.snack(context.l10n.cardGenNone);
        return;
      }
      Navigator.of(context).pop(added);
    } on Object catch (error) {
      if (mounted) context.snack(aiFailureMessage(context.l10n, error));
    } finally {
      await wallet.refresh();
      if (mounted) setState(() => _resumingKey = null);
    }
  }

  /// The stored request is the exact snapshot that was sent, so a resumed batch
  /// keeps the same chunk-to-lesson links even if the library changed since.
  Map<String, String> _lessonByChunkFromRequest(Map<String, Object?> request) {
    final Object? sources = request['sources'];
    final Map<String, String> out = <String, String>{};
    if (sources is! List) return out;
    for (final Object? source in sources) {
      if (source is! Map) continue;
      final Object? lessonId = source['lessonId'];
      final Object? chunks = source['chunks'];
      if (lessonId is! String || chunks is! List) continue;
      for (final Object? chunk in chunks) {
        if (chunk is Map && chunk['chunkId'] is String) {
          out[chunk['chunkId'] as String] = lessonId;
        }
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final Object? error = _bootError;
    if (error != null) {
      return SafeArea(
        child: Center(
          child: Text(
            error is AppFailure
                ? aiFailureMessage(context.l10n, error)
                : context.l10n.aiErrorFailed(''),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!_ready) return const Center(child: CircularProgressIndicator());
    final bool offered =
        _capabilities?.isOffered(AiFeature.flashcards) ?? false;
    final StudySourcePack pack = _pack;
    final List<int> counts =
        _capabilities?.countsFor(AiFeature.flashcards, const <int>[
          5,
          10,
          20,
        ]) ??
        const <int>[5, 10, 20];
    final bool canGenerate = !_busy && !_offline && offered && !pack.isEmpty;
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutterOf(context),
          AppSpacing.xs,
          AppSpacing.gutterOf(context),
          AppSpacing.md,
        ),
        children: <Widget>[
          Text(context.l10n.cardGenTitle, style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            context.l10n.cardGenIntro,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          if (_offline || !offered) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _offline
                  ? context.l10n.aiOfflineNotice
                  : context.l10n.aiDisabledNotice,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _busy || _offline ? null : _pickScope,
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: Text(
              _selected.isEmpty
                  ? context.l10n.tutorChooseLessons
                  : context.l10n.lessonPickerSelected(_selected.length),
            ),
          ),
          if (!pack.isEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.lessonPickerSize(
                context.fmt.integer(pack.chunks),
                context.fmt.integer(pack.chars),
              ),
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            onPressed: _busy || _offline || !_hasStructuredSelection
                ? null
                : _pickParts,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(context.l10n.studyScopeOpen),
          ),
          if (!_hasStructuredSelection) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.studyScopeNoParts,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ] else if (pack.hasStructuredSources) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.studyScopeSummary(
                pack.targetChunks,
                pack.supportChunks,
              ),
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(context.l10n.cardGenCount, style: context.text.labelLarge),
          const SizedBox(height: AppSpacing.xxs),
          Wrap(
            spacing: AppSpacing.xs,
            children: <Widget>[
              for (final int count in counts)
                ChoiceChip(
                  label: Text(context.fmt.integer(count)),
                  selected: _count == count,
                  onSelected: _busy
                      ? null
                      : (bool selected) {
                          if (!selected) return;
                          setState(() => _count = count);
                        },
                ),
            ],
          ),
          for (final PendingAiOperation pending in _pending) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      context.l10n.aiPendingTitle,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _resumingKey == pending.operationKey && _stage != null
                          ? aiStageMessage(context.l10n, _stage!)
                          : context.l10n.aiPendingHint,
                      style: context.text.bodySmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: _resumingKey != null
                            ? null
                            : () => _resume(pending),
                        child: Text(context.l10n.aiResume),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (_busy) ...<Widget>[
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
            const SizedBox(height: AppSpacing.xs),
          ],
          PrimaryButton(
            label: context.l10n.cardGenGenerate,
            icon: Icons.auto_awesome_rounded,
            isLoading: _busy,
            onPressed: canGenerate ? _generate : null,
          ),
        ],
      ),
    );
  }
}
