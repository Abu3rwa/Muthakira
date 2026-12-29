/// One lesson picker for every AI selection: grouped by book, unit and chapter,
/// with real content size and the server's caps shown before anything is sent.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../domain/study_ai.dart';
import '../domain/study_entities.dart';

Future<Set<String>?> showLessonPicker(
  BuildContext context, {
  required List<BookTree> trees,
  required Set<String> selected,
  required StudySourceLimits limits,
  StudyScope scope = StudyScope.empty,
}) => showModalBottomSheet<Set<String>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (BuildContext context) => FractionallySizedBox(
    heightFactor: 0.9,
    child: LessonPickerSheet(
      trees: trees,
      selected: selected,
      limits: limits,
      scope: scope,
    ),
  ),
);

const StudySourceLimits _unlimited = StudySourceLimits(
  maxChunks: 1000000,
  maxChars: 1000000000,
  maxSources: 1000000,
);

class LessonPickerSheet extends StatefulWidget {
  const LessonPickerSheet({
    super.key,
    required this.trees,
    required this.selected,
    required this.limits,
    this.scope = StudyScope.empty,
  });

  final List<BookTree> trees;
  final Set<String> selected;
  final StudySourceLimits limits;
  final StudyScope scope;

  @override
  State<LessonPickerSheet> createState() => _LessonPickerSheetState();
}

class _LessonPickerSheetState extends State<LessonPickerSheet> {
  late final Set<String> _selected = Set<String>.of(widget.selected);
  late final Map<String, StudySource> _sources = _measure();

  /// Role and kind filters plus the assessment default decide whether a lesson
  /// has anything to send; per-part choices are left to the scope sheet so a
  /// lesson excluded part-by-part can still be re-selected here.
  StudyScope get _filters => StudyScope(
    selection: widget.scope.selection,
    defaultExcludeAssessments: widget.scope.defaultExcludeAssessments,
  );

  Map<String, StudySource> _measure() {
    final Set<String> all = <String>{
      for (final BookTree tree in widget.trees)
        for (final UnitNode unit in tree.units)
          for (final ChapterNode chapter in unit.chapters)
            for (final Lesson lesson in chapter.lessons) lesson.id,
    };
    final StudySourcePack full = buildStudySourcePack(
      trees: widget.trees,
      lessonIds: all,
      limits: _unlimited,
      scope: _filters,
    );
    return <String, StudySource>{
      for (final StudySource source in full.sources) source.lessonId: source,
    };
  }

  void _toggle(String lessonId, bool selected) {
    setState(() {
      if (selected) {
        _selected.add(lessonId);
      } else {
        _selected.remove(lessonId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final StudySourcePack pack = buildStudySourcePack(
      trees: widget.trees,
      lessonIds: _selected,
      limits: widget.limits,
      scope: _filters,
    );
    final StudySourcePack full = buildStudySourcePack(
      trees: widget.trees,
      lessonIds: _selected,
      limits: _unlimited,
      scope: _filters,
    );
    final bool truncated =
        full.chars > pack.chars ||
        full.chunks > pack.chunks ||
        full.sourceCount > pack.sourceCount;
    final bool anyText = _sources.isNotEmpty;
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
                  context.l10n.lessonPickerTitle,
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  context.l10n.lessonPickerNote,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: anyText
                ? ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.gutterOf(context),
                    ),
                    children: _groups(),
                  )
                : Center(
                    child: Text(
                      context.l10n.lessonPickerEmpty,
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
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
                        context.l10n.lessonPickerSelected(_selected.length),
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
                if (truncated) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    context.l10n.lessonPickerTruncated,
                    style: context.text.labelSmall?.copyWith(
                      color: context.scheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                PrimaryButton(
                  label: context.l10n.lessonPickerApply,
                  icon: Icons.check_rounded,
                  onPressed: pack.isEmpty
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pop(Set<String>.of(_selected)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _groups() {
    final List<Widget> out = <Widget>[];
    for (final BookTree tree in widget.trees) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: AppSpacing.xxs,
          ),
          child: ContentText(tree.book.title, style: context.text.titleSmall),
        ),
      );
      for (final UnitNode unit in tree.units) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: ContentText(unit.unit.title, style: context.text.labelLarge),
          ),
        );
        final ChapterNode? implicit = unit.singleImplicitChapter;
        if (implicit != null) {
          for (final Lesson lesson in implicit.lessons) {
            out.add(_lessonTile(lesson, indent: false));
          }
        } else {
          for (final ChapterNode chapter in unit.chapters) {
            out.add(
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.xs,
                  top: AppSpacing.xxs,
                ),
                child: ContentText(
                  chapter.chapter.title,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
            for (final Lesson lesson in chapter.lessons) {
              out.add(_lessonTile(lesson, indent: true));
            }
          }
        }
      }
    }
    return out;
  }

  Widget _lessonTile(Lesson lesson, {required bool indent}) {
    final StudySource? source = _sources[lesson.id];
    final bool hasText = source != null;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent ? AppSpacing.xs : 0),
      child: CheckboxListTile(
        value: _selected.contains(lesson.id),
        onChanged: hasText
            ? (bool? value) => _toggle(lesson.id, value ?? false)
            : null,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: ContentText(
          lesson.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyMedium,
        ),
        subtitle: Text(
          hasText
              ? context.l10n.lessonPickerSize(
                  context.fmt.integer(source.chunks.length),
                  context.fmt.integer(source.chars),
                )
              : context.l10n.lessonPickerNoText,
          style: context.text.labelSmall?.copyWith(
            color: hasText
                ? context.scheme.onSurfaceVariant
                : context.scheme.error,
          ),
        ),
      ),
    );
  }
}
