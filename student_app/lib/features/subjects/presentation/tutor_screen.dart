/// Source-grounded tutor: pick the exact lessons, see the price and the source
/// snapshot before confirming, then ask. History and open requests survive a
/// restart; answers cite the lesson (and page only when the source had pages).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/failure.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../wallet/presentation/wallet_controller.dart';
import '../application/ai_operation_runner.dart';
import '../domain/study_ai.dart';
import '../domain/study_ai_store.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import 'lesson_picker.dart';
import 'study_scope_sheet.dart';
import 'study_ui.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key, required this.subjectId, this.lessonId});

  final String subjectId;

  /// Set when the student arrived from a lesson ("Ask about this lesson").
  final String? lessonId;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  late Future<void> _boot;
  bool _ready = false;
  Object? _bootError;
  Subject? _subject;
  List<BookTree> _trees = const <BookTree>[];
  AiCapabilities? _capabilities;
  bool _offline = false;
  List<TutorMessage> _messages = const <TutorMessage>[];
  List<PendingAiOperation> _pending = const <PendingAiOperation>[];
  Set<String> _selected = <String>{};
  StudyScope _scope = StudyScope.empty;
  final TextEditingController _question = TextEditingController();
  bool _busy = false;
  String? _stage;
  String? _resumingKey;

  @override
  void initState() {
    super.initState();
    // The boot must start here: nothing in build reads [_boot], so a lazy
    // initialiser would leave the spinner up forever.
    _boot = _prepare();
  }

  @override
  void dispose() {
    _boot.ignore();
    _question.dispose();
    super.dispose();
  }

  StudyAiRepository get _ai => context.studyAi;
  StudyAiStore get _store => context.studyAiStore;
  AiOperationRunner get _runner => AiOperationRunner(ai: _ai, store: _store);

  Future<void> _prepare() async {
    final StudyLibraryRepository library = context.studyLibrary;
    final StudyAiStore store = context.studyAiStore;
    final StudyAiRepository ai = context.studyAi;
    try {
      final Subject? subject = await library.findSubject(widget.subjectId);
      if (subject == null) {
        throw StudyNotFoundException('subject', widget.subjectId);
      }
      final List<BookTree> trees = await library.treesFor(subject.id);
      AiCapabilities capabilities = AiCapabilities.offline;
      bool offline = false;
      try {
        capabilities = await ai.capabilities();
      } on AppFailure catch (error) {
        if (!error.isOffline) rethrow;
        offline = true;
      }
      final Set<String> lessonIds = <String>{
        for (final BookTree tree in trees)
          for (final UnitNode unit in tree.units)
            for (final ChapterNode chapter in unit.chapters)
              for (final Lesson lesson in chapter.lessons) lesson.id,
      };
      final List<TutorMessage> messages = await store.tutorMessages(subject.id);
      final List<PendingAiOperation> pending = <PendingAiOperation>[
        for (final PendingAiOperation operation
            in await store.pendingAiOperations())
          if (operation.feature == AiFeature.tutor && operation.status.isOpen)
            operation,
      ];
      if (!mounted) return;
      setState(() {
        _subject = subject;
        _trees = trees;
        _capabilities = capabilities;
        _offline = offline;
        _messages = messages;
        _pending = pending;
        _selected = <String>{
          if (widget.lessonId != null && lessonIds.contains(widget.lessonId))
            widget.lessonId!,
        };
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

  void _retry() {
    setState(() {
      _ready = false;
      _bootError = null;
      _boot = _prepare();
    });
  }

  Map<String, Lesson> _lessonMap() => <String, Lesson>{
    for (final BookTree tree in _trees)
      for (final UnitNode unit in tree.units)
        for (final ChapterNode chapter in unit.chapters)
          for (final Lesson lesson in chapter.lessons) lesson.id: lesson,
  };

  StudySourceLimits get _limits =>
      StudySourceLimits.forFeature(AiFeature.tutor, _capabilities);

  StudySourcePack get _pack => buildStudySourcePack(
    trees: _trees,
    lessonIds: _selected,
    limits: _limits,
    scope: _scope,
  );

  /// The tutor reads everything by default; this only reports whether there is
  /// a classified part the student could narrow down to.
  bool get _hasStructuredSelection {
    for (final BookTree tree in _trees) {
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
      trees: _trees,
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
      trees: _trees,
      lessonIds: _selected,
      current: _scope,
      limits: _limits,
    );
    if (scope != null && mounted) setState(() => _scope = scope);
  }

  Future<void> _reloadHistory() async {
    final Subject? subject = _subject;
    if (subject == null) return;
    final List<TutorMessage> messages = await _store.tutorMessages(subject.id);
    final List<PendingAiOperation> pending = <PendingAiOperation>[
      for (final PendingAiOperation operation
          in await _store.pendingAiOperations())
        if (operation.feature == AiFeature.tutor && operation.status.isOpen)
          operation,
    ];
    if (!mounted) return;
    setState(() {
      _messages = messages;
      _pending = pending;
    });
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

  Future<void> _send() async {
    final Subject? subject = _subject;
    final AiCapabilities? capabilities = _capabilities;
    final String text = _question.text.trim();
    if (subject == null || capabilities == null || _busy || text.isEmpty) {
      return;
    }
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
        AiFeature.tutor,
        tutorPayload(
          subject: subject,
          pack: pack,
          message: text,
          pinnedLessonId: widget.lessonId,
          history: _messages,
        ),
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
        AiFeature.tutor,
      );
      await runner.submit(
        feature: AiFeature.tutor,
        quote: quote,
        operationKey: operationKey,
        payload: tutorPayload(
          subject: subject,
          pack: pack,
          message: text,
          pinnedLessonId: widget.lessonId,
          history: _messages,
        ),
      );
      // Only an accepted request earns a history entry: a failed submit must
      // leave the typed question in place so the student can send it again.
      final TutorMessage userMessage = await _store.appendTutorMessage(
        subjectId: subject.id,
        role: 'user',
        text: text,
        delivery: TutorDelivery.sent,
        pinnedLessonId: widget.lessonId,
      );
      if (!mounted) return;
      setState(() {
        _messages = <TutorMessage>[..._messages, userMessage];
        _question.clear();
      });
      final AiOperation operation = await runner.wait(
        feature: AiFeature.tutor,
        operationKey: operationKey,
        onUpdate: (AiOperation update) {
          if (mounted) setState(() => _stage = update.stage);
        },
      );
      if (operation.status == AiOperationStatus.failed) {
        throw runner.failureOf(operation);
      }
      await _applyAnswer(operationKey, operation);
      if (!mounted) return;
      await _reloadHistory();
    } on Object catch (error) {
      if (mounted) context.snack(aiFailureMessage(context.l10n, error));
    } finally {
      // The server may have charged even when the answer never arrived.
      await wallet.refresh();
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
        });
      }
    }
  }

  Future<void> _applyAnswer(String operationKey, AiOperation operation) async {
    final Subject? subject = _subject;
    if (subject == null) return;
    final Map<String, Object?>? result = operation.result;
    if (result == null) throw const AiFlowException(AiFailureKind.failed);
    final TutorAnswer answer = TutorAnswer.fromResult(
      result,
      lessons: _lessonMap(),
    );
    if (answer.answer.trim().isEmpty) {
      throw const AiFlowException(AiFailureKind.failed);
    }
    final List<TutorMessage> history = await _store.tutorMessages(subject.id);
    if (!history.any(
      (TutorMessage message) => message.operationKey == operationKey,
    )) {
      await _store.appendTutorMessage(
        subjectId: subject.id,
        role: 'assistant',
        text: answer.answer,
        citations: answer.citations,
        operationKey: operationKey,
        pinnedLessonId: widget.lessonId,
        delivery: TutorDelivery.sent,
      );
    }
    await _store.updatePendingAiOperation(
      operationKey,
      status: PendingAiStatus.applied,
    );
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
        feature: AiFeature.tutor,
        operationKey: pending.operationKey,
        onUpdate: (AiOperation update) {
          if (mounted) setState(() => _stage = update.stage);
        },
      );
      if (operation.status == AiOperationStatus.failed) {
        throw runner.failureOf(operation);
      }
      await _applyAnswer(pending.operationKey, operation);
      if (!mounted) return;
      await _reloadHistory();
    } on Object catch (error) {
      if (mounted) context.snack(aiFailureMessage(context.l10n, error));
    } finally {
      await wallet.refresh();
      if (mounted) {
        setState(() {
          _resumingKey = null;
          _stage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: _subject?.name ?? context.l10n.tutorTitle,
      child: _body(),
    );
  }

  Widget _body() {
    final Object? error = _bootError;
    if (error != null) {
      return EmptyView(
        title: context.l10n.errorTitle,
        message: error is AppFailure
            ? aiFailureMessage(context.l10n, error)
            : studyFailureMessage(context.l10n, error),
        icon: Icons.error_outline,
        action: PrimaryButton(
          label: context.l10n.retry,
          onPressed: _retry,
          expanded: false,
        ),
      );
    }
    if (!_ready) return const Center(child: CircularProgressIndicator());
    final bool offered = _capabilities?.isOffered(AiFeature.tutor) ?? false;
    final StudySourcePack pack = _pack;
    final bool canSend =
        !_busy &&
        !_offline &&
        offered &&
        !pack.isEmpty &&
        _question.text.trim().isNotEmpty;
    final double gutter = AppSpacing.gutterOf(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.sm,
        gutter,
        AppSpacing.xl,
      ),
      children: <Widget>[
        Text(
          context.l10n.tutorIntro,
          style: context.text.bodySmall?.copyWith(
            color: context.scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        if (_offline || !offered) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _Notice(
            icon: _offline
                ? Icons.cloud_off_outlined
                : Icons.auto_awesome_outlined,
            text: _offline
                ? context.l10n.aiOfflineNotice
                : context.l10n.aiDisabledNotice,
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
        if (_hasStructuredSelection && pack.hasStructuredSources) ...<Widget>[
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
        for (final PendingAiOperation pending in _pending) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          _PendingCard(
            pending: pending,
            stage: _resumingKey == pending.operationKey ? _stage : null,
            busy: _resumingKey != null,
            onResume: () => _resume(pending),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (_messages.isEmpty)
          EmptyView(
            title: context.l10n.tutorEmpty,
            message: context.l10n.tutorEmptyHint,
            icon: Icons.forum_outlined,
          )
        else
          for (final TutorMessage message in _messages)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _MessageBubble(
                message: message,
                onOpenLesson: (String lessonId) => context.push<void>(
                  Routes.lessonOf(widget.subjectId, lessonId),
                ),
              ),
            ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: context.l10n.tutorQuestion,
          hint: context.l10n.tutorQuestionHint,
          controller: _question,
          maxLines: 3,
          maxLength: 2000,
          textInputAction: TextInputAction.newline,
          enabled: !_busy && !_offline && offered,
          onChanged: (_) => setState(() {}),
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
        const SizedBox(height: AppSpacing.xs),
        PrimaryButton(
          label: context.l10n.tutorSend,
          icon: Icons.send_rounded,
          isLoading: _busy,
          onPressed: canSend ? _send : null,
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: AppRadii.cardAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: context.scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.pending,
    required this.stage,
    required this.busy,
    required this.onResume,
  });

  final PendingAiOperation pending;
  final String? stage;
  final bool busy;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(context.l10n.aiPendingTitle, style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              stage == null
                  ? context.l10n.aiPendingHint
                  : aiStageMessage(context.l10n, stage!),
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: busy ? null : onResume,
                child: Text(context.l10n.aiResume),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.onOpenLesson});

  final TutorMessage message;
  final ValueChanged<String> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final bool user = message.isUser;
    final Color background = user
        ? context.scheme.primaryContainer
        : context.scheme.surfaceContainerHighest;
    final Color foreground = user
        ? context.scheme.onPrimaryContainer
        : context.scheme.onSurface;
    return Align(
      alignment: user
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadii.cardAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ContentText(
                message.text,
                style: context.text.bodyMedium?.copyWith(
                  color: foreground,
                  height: 1.6,
                ),
              ),
              if (!user && message.citations.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.tutorCitations,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                for (final TutorCitation citation in message.citations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadii.input),
                      onTap: citation.lessonId == null
                          ? null
                          : () => onOpenLesson(citation.lessonId!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.article_outlined,
                              size: 16,
                              color: context.scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Expanded(
                              child: Text(
                                _citationLabel(context, citation),
                                style: context.text.labelSmall?.copyWith(
                                  color: citation.lessonId == null
                                      ? context.scheme.onSurfaceVariant
                                      : context.scheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _citationLabel(BuildContext context, TutorCitation citation) {
    final String page = citation.pageStart == null
        ? ''
        : citation.exactPage
        ? context.l10n.subjectLessonPage(
            context.fmt.integer(citation.pageStart!),
          )
        : citation.pageEnd == null || citation.pageEnd == citation.pageStart
        ? context.l10n.subjectLessonPage(
            context.fmt.integer(citation.pageStart!),
          )
        : context.l10n.subjectLessonRange(
            context.fmt.integer(citation.pageStart!),
            context.fmt.integer(citation.pageEnd!),
          );
    return <String>[citation.title, if (page.isNotEmpty) page].join(' · ');
  }
}
