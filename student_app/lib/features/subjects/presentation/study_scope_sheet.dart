/// Choose which classified lesson parts are tested, which are only context, and
/// which roles or knowledge kinds the student wants. The preview shows exactly
/// what will be sent; an empty selection sends nothing instead of falling back
/// to the whole lesson.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../domain/study_ai.dart';
import '../domain/study_blocks.dart';
import '../domain/study_entities.dart';
import '../domain/study_taxonomy.dart';

Future<StudyScope?> showStudyScopeSheet(
  BuildContext context, {
  required List<BookTree> trees,
  required Set<String> lessonIds,
  required StudyScope current,
  required StudySourceLimits limits,
}) => showModalBottomSheet<StudyScope>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (BuildContext context) => FractionallySizedBox(
    heightFactor: 0.9,
    child: StudyScopeSheet(
      trees: trees,
      lessonIds: lessonIds,
      current: current,
      limits: limits,
    ),
  ),
);

class StudyScopeSheet extends StatefulWidget {
  const StudyScopeSheet({
    super.key,
    required this.trees,
    required this.lessonIds,
    required this.current,
    required this.limits,
  });

  final List<BookTree> trees;
  final Set<String> lessonIds;
  final StudyScope current;
  final StudySourceLimits limits;

  @override
  State<StudyScopeSheet> createState() => _StudyScopeSheetState();
}

class _StudyScopeSheetState extends State<StudyScopeSheet> {
  late StudySelection _selection = widget.current.selection;
  late final Map<String, Set<String>> _targets = _copy(
    widget.current.targetParts,
  );
  late final Map<String, Set<String>> _supports = _copy(
    widget.current.supportParts,
  );

  /// Flashcards exclude exercises and answer keys by default; the tutor reads
  /// everything unless the student narrows it.
  bool get _defaultExclude => widget.current.defaultExcludeAssessments;

  static Map<String, Set<String>> _copy(Map<String, Set<String>> source) =>
      <String, Set<String>>{
        for (final MapEntry<String, Set<String>> entry in source.entries)
          entry.key: Set<String>.of(entry.value),
      };

  List<Lesson> get _lessons {
    final List<Lesson> out = <Lesson>[];
    for (final BookTree tree in widget.trees) {
      for (final UnitNode unit in tree.units) {
        for (final ChapterNode chapter in unit.chapters) {
          for (final Lesson lesson in chapter.lessons) {
            if (widget.lessonIds.contains(lesson.id)) out.add(lesson);
          }
        }
      }
    }
    return out;
  }

  List<Lesson> get _structured => <Lesson>[
    for (final Lesson lesson in _lessons)
      if (lesson.parts.isNotEmpty) lesson,
  ];

  bool _eligible(LessonPart part) => studyPartEligible(
    part,
    _selection,
    defaultExcludeAssessments: _defaultExclude,
  );

  /// Materializes the implicit defaults so an explicit empty set stays empty.
  void _materialize(Lesson lesson) {
    if (_targets.containsKey(lesson.id) || _supports.containsKey(lesson.id)) {
      return;
    }
    _targets[lesson.id] = <String>{
      for (final LessonPart part in lesson.parts)
        if (_eligible(part)) part.id,
    };
  }

  /// target | support | null for display, honouring the active filters.
  String? _stateOf(Lesson lesson, LessonPart part) {
    if (!_eligible(part)) return null;
    final Set<String> support = _supports[lesson.id] ?? const <String>{};
    if (support.contains(part.id)) return 'support';
    final Set<String>? targets = _targets[lesson.id];
    if (targets != null) return targets.contains(part.id) ? 'target' : null;
    return 'target';
  }

  void _togglePart(Lesson lesson, LessonPart part, bool included) {
    _materialize(lesson);
    setState(() {
      final Set<String> targets = _targets[lesson.id] ?? <String>{};
      final Set<String> supports = _supports[lesson.id] ?? <String>{};
      if (included) {
        targets.add(part.id);
        supports.remove(part.id);
      } else {
        targets.remove(part.id);
        supports.remove(part.id);
      }
      _targets[lesson.id] = targets;
      _supports[lesson.id] = supports;
    });
  }

  void _toggleContext(Lesson lesson, LessonPart part) {
    _materialize(lesson);
    setState(() {
      final Set<String> targets = _targets[lesson.id] ?? <String>{};
      final Set<String> supports = _supports[lesson.id] ?? <String>{};
      if (supports.contains(part.id)) {
        supports.remove(part.id);
        targets.add(part.id);
      } else {
        targets.remove(part.id);
        supports.add(part.id);
      }
      _targets[lesson.id] = targets;
      _supports[lesson.id] = supports;
    });
  }

  StudyScope get _draft {
    final Map<String, Set<String>> targets = _copy(_targets);
    final Map<String, Set<String>> supports = _copy(_supports);
    for (final Lesson lesson in _structured) {
      if (!targets.containsKey(lesson.id)) {
        final Set<String> context = supports[lesson.id] ?? const <String>{};
        targets[lesson.id] = <String>{
          for (final LessonPart part in lesson.parts)
            if (_eligible(part) && !context.contains(part.id)) part.id,
        };
      }
      supports.putIfAbsent(lesson.id, () => <String>{});
    }
    return StudyScope(
      selection: _selection,
      targetParts: targets,
      supportParts: supports,
      defaultExcludeAssessments: _defaultExclude,
    );
  }

  void _setSelection(StudySelection next) {
    setState(() {
      _selection = next;
      _targets.clear();
      _supports.clear();
    });
  }

  String _roleLabel(BuildContext context, String role) => taxonomyLabel(
    lessonRoles,
    role,
    arabic: context.l10n.localeName.startsWith('ar'),
  );

  String _kindLabel(BuildContext context, String kind) => taxonomyLabel(
    knowledgeKinds,
    kind,
    arabic: context.l10n.localeName.startsWith('ar'),
  );

  @override
  Widget build(BuildContext context) {
    final StudySourcePack pack = buildStudySourcePack(
      trees: widget.trees,
      lessonIds: widget.lessonIds,
      limits: widget.limits,
      scope: _draft,
    );
    final List<Lesson> structured = _structured;
    final Set<String> roles = <String>{
      for (final Lesson lesson in structured)
        for (final LessonPart part in lesson.parts) part.role,
    };
    final Set<String> kinds = <String>{
      for (final Lesson lesson in structured)
        for (final LessonPart part in lesson.parts) ...part.kinds,
    };
    final List<String> sortedRoles = roles.toList()..sort();
    final List<String> sortedKinds = kinds.toList()..sort();
    final bool filtersBlockUnclassified =
        _selection.hasRoleOrKindFilter && pack.hasUnclassifiedSources;
    final bool canApply =
        !filtersBlockUnclassified && pack.targetChunks > 0;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.gutterOf(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.l10n.studyScopeTitle,
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  _defaultExclude
                      ? context.l10n.studyScopeIntro
                      : context.l10n.studyScopeIntroAll,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.gutterOf(context),
              ),
              children: <Widget>[
                if (structured.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      context.l10n.studyScopeNoParts,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (sortedRoles.isNotEmpty || sortedKinds.isNotEmpty) ...<Widget>[
                  Text(
                    context.l10n.studyScopeFilters,
                    style: context.text.titleSmall,
                  ),
                  if (sortedRoles.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      context.l10n.studyScopeRoles,
                      style: context.text.labelLarge,
                    ),
                    Wrap(
                      spacing: AppSpacing.xxs,
                      runSpacing: AppSpacing.xxs,
                      children: <Widget>[
                        for (final String role in sortedRoles)
                          FilterChip(
                            label: Text(_roleLabel(context, role)),
                            selected: _selection.roles.contains(role),
                            onSelected: (bool selected) => _setSelection(
                              _selection.copyWith(
                                roles: selected
                                    ? <String>[..._selection.roles, role]
                                    : <String>[
                                        for (final String value
                                            in _selection.roles)
                                          if (value != role) value,
                                      ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (sortedKinds.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      context.l10n.studyScopeKinds,
                      style: context.text.labelLarge,
                    ),
                    Wrap(
                      spacing: AppSpacing.xxs,
                      runSpacing: AppSpacing.xxs,
                      children: <Widget>[
                        for (final String kind in sortedKinds)
                          FilterChip(
                            label: Text(
                              _kindLabel(context, kind),
                              style: context.text.labelSmall,
                            ),
                            selected: _selection.kinds.contains(kind),
                            onSelected: (bool selected) => _setSelection(
                              _selection.copyWith(
                                kinds: selected
                                    ? <String>[..._selection.kinds, kind]
                                    : <String>[
                                        for (final String value
                                            in _selection.kinds)
                                          if (value != kind) value,
                                      ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (_defaultExclude && _selection.roles.isEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      context.l10n.studyScopeAssessmentsNote,
                      style: context.text.labelSmall?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
                for (final Lesson lesson in _lessons) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  ContentText(
                    lesson.title,
                    style: context.text.titleSmall,
                  ),
                  if (lesson.parts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Text(
                        context.l10n.studyScopeUnclassified,
                        style: context.text.bodySmall?.copyWith(
                          color: context.scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    for (final LessonPart part in lesson.parts)
                      _partTile(lesson, part),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.gutterOf(context),
              AppSpacing.sm,
              AppSpacing.gutterOf(context),
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.l10n.studyScopeSummary(
                          pack.targetChunks,
                          pack.supportChunks,
                        ),
                        style: context.text.titleSmall,
                      ),
                    ),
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
                ),
                if (filtersBlockUnclassified) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    context.l10n.studyScopeUnclassified,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.error,
                    ),
                  ),
                ] else if (!canApply) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    context.l10n.studyScopeEmpty,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                PrimaryButton(
                  label: context.l10n.studyScopeApply,
                  icon: Icons.check_rounded,
                  onPressed: canApply
                      ? () => Navigator.of(context).pop(_draft)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _partTile(Lesson lesson, LessonPart part) {
    final String? state = _stateOf(lesson, part);
    final bool eligible = _eligible(part);
    final bool included = state != null;
    final String issue = eligible
        ? ''
        : ' · ${context.l10n.studyScopeExcluded}';
    final String contextLabel = state == 'support'
        ? context.l10n.studyScopeSupport
        : context.l10n.studyScopeTarget;
    return CheckboxListTile(
      value: included,
      onChanged: eligible
          ? (bool? value) => _togglePart(lesson, part, value ?? false)
          : null,
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      title: ContentText(
        part.heading == null || part.heading!.trim().isEmpty
            ? context.l10n.studyScopeUntitledPart
            : part.heading!,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.text.bodyMedium,
      ),
      subtitle: Text(
        '${_roleLabel(context, part.role)}'
        '${part.kinds.isEmpty ? '' : ' · ${part.kinds.map((String kind) => _kindLabel(context, kind)).join(', ')}'}'
        '$issue',
        style: context.text.labelSmall?.copyWith(
          color: eligible
              ? context.scheme.onSurfaceVariant
              : context.scheme.error,
        ),
      ),
      secondary: included
          ? TextButton(
              onPressed: () => _toggleContext(lesson, part),
              child: Text(contextLabel, style: context.text.labelSmall),
            )
          : null,
    );
  }
}
