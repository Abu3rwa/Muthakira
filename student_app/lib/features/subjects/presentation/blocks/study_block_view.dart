/// One renderer for the shared content-block contract, used by lesson parts,
/// card previews, the editor and the study faces.
///
/// Blocks arrive in a saved order and are drawn in that order. Math and code
/// stay left-to-right inside an Arabic flow, and wide tables scroll locally
/// instead of making the page overflow.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_layout_grid/flutter_layout_grid.dart';

import '../../../../app/app_context.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/digits.dart';
import '../../../../core/utils/parse.dart';
import '../../../../shared/widgets/content_text.dart';
import '../../domain/study_blocks.dart';
import 'study_figures.dart';
import 'study_math.dart';
import 'study_media.dart';
import 'study_stored_figure.dart';

/// A contract rich-text value: either a plain string or `{text, runs}`.
///
/// Styling never changes the stored text, so a run that marks a word strong or
/// math still exposes the same plain sentence to the screen reader.
class RichContentText extends StatelessWidget {
  const RichContentText(
    this.value, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final Object? value;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final TextStyle? base = style;
    final String plain = richPlainText(value);
    final List<Object?> runs = value is Map
        ? (value as Map)['runs'] is List
              ? (value as Map)['runs'] as List
              : const <Object?>[]
        : const <Object?>[];
    if (runs.isEmpty) {
      return ContentText(
        plain,
        style: base,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }
    return Directionality(
      textDirection: contentDirection(plain),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            for (final Object? run in runs)
              if (run is Map) runSpan(context, run, base) else const TextSpan(),
          ],
        ),
        textAlign: textAlign,
        style: base,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }

  /// One stored run. The canonical contract uses `marks` and `kind`; the older
  /// development format used a single `style` key, so both are read.
  @visibleForTesting
  static InlineSpan runSpan(
    BuildContext context,
    Map run,
    TextStyle? base, {
    TextStyle? extra,
  }) {
    final String text = run['text'] is String ? run['text'] as String : '';
    if (run['tex'] is String) {
      final String tex = run['tex'] as String;
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: MathText(tex, plain: text, style: base),
      );
    }
    final List<String> marks = Parse.stringList(run['marks']);
    final String? legacy = run['style'] is String
        ? run['style'] as String
        : null;
    final String? kind = run['kind'] is String ? run['kind'] as String : null;
    TextStyle? style = base;
    if (marks.contains('strong') || legacy == 'strong') {
      style = style?.copyWith(fontWeight: FontWeight.w700);
    }
    if (marks.contains('em') || legacy == 'em') {
      style = style?.copyWith(fontStyle: FontStyle.italic);
    }
    if (marks.contains('underline')) {
      style = style?.copyWith(decoration: TextDecoration.underline);
    }
    if (marks.contains('highlight')) {
      style = style?.copyWith(
        backgroundColor: context.scheme.secondaryContainer,
      );
    }
    if (kind == 'reference' || kind == 'note' || kind == 'glossary') {
      style = style?.copyWith(
        color: context.scheme.primary,
        decoration: TextDecoration.underline,
        decorationStyle: TextDecorationStyle.dotted,
      );
    }
    final bool superscript = marks.contains('superscript');
    final bool subscript = marks.contains('subscript');
    if (superscript || subscript) {
      final TextStyle shifted = (style ?? const TextStyle()).copyWith(
        fontSize: (style?.fontSize ?? 16) * 0.72,
      );
      return WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Transform.translate(
          offset: Offset(0, superscript ? -5 : 3),
          child: Text(text, style: shifted),
        ),
      );
    }
    if (extra != null) {
      style = (style ?? const TextStyle()).merge(extra);
    }
    return TextSpan(text: text, style: style);
  }
}

/// One block in saved order. Unknown blocks show an explicit unsupported state
/// so essential meaning is never silently dropped.
class StudyBlockView extends StatelessWidget {
  const StudyBlockView(
    this.block, {
    super.key,
    this.compact = false,
    this.textAlign,
  });

  final StudyBlock block;
  final bool compact;

  /// Alignment for plain text blocks. The card faces centre a lone question;
  /// every other surface keeps the reading-direction start alignment.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final Map<String, Object?> data = block.data;
    return switch (block.type) {
      'text' => FigureRichText(
        data['text'],
        textAlign: textAlign,
        style: _bodyStyle(context, richPlainText(data['text'])),
      ),
      'heading' => _Heading(
        text: data['text'],
        level: Parse.integer(data['level'], fallback: 3),
      ),
      'quote' => _Quote(
        text: data['text'],
        attribution: quoteAttributionText(data['attribution']),
        pullQuote: data['presentation'] == 'pull_quote',
        style: _bodyStyle(context, richPlainText(data['text'])),
      ),
      'math' => _Formula(
        tex: data['tex'] is String ? data['tex'] as String : '',
        plainText: data['plain_text'] is String
            ? data['plain_text'] as String
            : null,
        style: _bodyStyle(context, ''),
      ),
      'list' => _BulletList(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, _listSample(data)),
      ),
      'callout' => _Callout(data: data, compact: compact),
      'glossary' => _Glossary(data: data, compact: compact),
      'dialogue' => _Dialogue(data: data, compact: compact),
      'footnotes' => _Footnotes(data: data),
      'source_link' => _SourceLink(data: data),
      'layout' => _Layout(data: data, compact: compact),
      'poetry' => _Poetry(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, _poetrySample(data)),
      ),
      'scripture' => _Scripture(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, _scriptureSample(data)),
      ),
      'annotated_text' => _AnnotatedText(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, richPlainText(data['text'])),
      ),
      'equation_steps' => _EquationSteps(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, _equationSample(data)),
      ),
      'chemistry' => _Chemistry(
        data: data,
        compact: compact,
        bodyStyle: _bodyStyle(context, Parse.string(data['plain_text'])),
      ),
      'worked_example' => _WorkedExample(data: data, compact: compact),
      'procedure' => _Procedure(data: data, compact: compact),
      'table' => _RichTable(data: data, compact: compact),
      'image' => FigureImage(
        assetId: Parse.string(data['asset_id']),
        alt: Parse.string(data['alt']),
        caption: richPlainText(data['caption']).trim().isEmpty
            ? null
            : richPlainText(data['caption']).trim(),
        credit: Parse.stringOrNull(data['credit']),
        purpose: Parse.string(data['purpose']),
        longDescription: data['long_description'],
        hotspots: Parse.mapList(data['hotspots']),
        compact: compact,
      ),
      'gallery' => GalleryBlockView(data: data, compact: compact),
      'diagram' => DiagramBlockView(data: data, compact: compact),
      'chart' => ChartBlockView(data: data, compact: compact),
      'map' => MapBlockView(data: data, compact: compact),
      'timeline' => TimelineBlockView(data: data, compact: compact),
      'document' => DocumentBlockView(data: data, compact: compact),
      'audio' => AudioBlockView(data: data, compact: compact),
      'video' => VideoBlockView(data: data, compact: compact),
      'code' => _CodeBlock(
        code: data['code'] is String ? data['code'] as String : '',
        language: data['language'] is String
            ? data['language'] as String
            : null,
        label: richPlainText(data['label']).trim().isEmpty
            ? null
            : richPlainText(data['label']).trim(),
      ),
      'exercise_ref' => _ExerciseRef(data: data, compact: compact),
      'figure' => StoredFigureView(
        figureKey: Parse.string(data['figure_key']),
        display: Parse.string(data['display'], fallback: 'full'),
      ),
      _ => _Unsupported(type: block.type),
    };
  }

  static String _poetrySample(Map<String, Object?> data) {
    final List<String> texts = <String>[richPlainText(data['title'])];
    for (final Map<String, Object?> stanza in Parse.mapList(data['stanzas'])) {
      for (final Map<String, Object?> line in Parse.mapList(stanza['lines'])) {
        texts.add(richPlainText(line['first']));
        texts.add(richPlainText(line['second']));
      }
    }
    return texts.where((String text) => text.trim().isNotEmpty).join(' ');
  }

  static String _scriptureSample(Map<String, Object?> data) {
    final Map<String, Object?> translation = Parse.map(data['translation']);
    return <String>[
      richPlainText(data['text']),
      richPlainText(translation['text']),
    ].where((String text) => text.trim().isNotEmpty).join(' ');
  }

  static String _equationSample(Map<String, Object?> data) =>
      Parse.mapList(data['steps'])
          .map((Map<String, Object?> step) => Parse.string(step['plain_text']))
          .join(' ');

  static String _listSample(Map<String, Object?> data) {
    final List<String> texts = <String>[];
    void walk(List<Object?> nodes) {
      for (final Object? node in nodes) {
        if (node is Map) {
          texts.add(richPlainText(node['text']));
          walk(Parse.list(node['children']));
        } else {
          texts.add(richPlainText(node));
        }
      }
    }

    walk(Parse.list(data['items']));
    return texts.where((String text) => text.trim().isNotEmpty).join(' ');
  }

  /// Arabic prose keeps the licensed reading face and generous leading; Latin
  /// prose keeps a comfortable Latin rhythm. Card previews stay compact.
  TextStyle? _bodyStyle(BuildContext context, String sample) {
    final TextStyle? base = context.text.bodyLarge;
    if (compact) {
      return base?.copyWith(height: 1.6, color: context.scheme.onSurface);
    }
    final bool arabic = containsArabic(sample);
    return (base ?? const TextStyle()).copyWith(
      fontFamily: arabic ? AppType.readingFamily : null,
      fontSize: arabic ? AppType.readingSize : AppType.latinReadingSize,
      height: arabic
          ? AppType.readingLineHeight
          : AppType.latinReadingLineHeight,
      color: context.scheme.onSurface,
    );
  }
}

/// A stack of blocks with a consistent gap, used by every surface that renders
/// a face or a lesson part.
class StudyBlockList extends StatelessWidget {
  const StudyBlockList(
    this.blocks, {
    super.key,
    this.compact = false,
    this.textAlign,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final List<StudyBlock> blocks;
  final bool compact;
  final TextAlign? textAlign;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final double gap = compact ? AppSpacing.xs : AppSpacing.sm;
    // A safety callout referenced by a procedure is drawn inside that
    // procedure instead of in its own slot, so it reads once and stays next to
    // the steps it protects.
    final Set<String> safetyRefs = <String>{
      for (final StudyBlock block in blocks)
        if (block.type == 'procedure')
          ...Parse.stringList(block.data['safety_block_ids']),
    };
    final List<StudyBlock> visible = <StudyBlock>[
      for (final StudyBlock block in blocks)
        if (!(block.type == 'callout' && safetyRefs.contains(block.id))) block,
    ];
    return _BlockScope(
      blocks: blocks,
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int index = 0; index < visible.length; index += 1) ...<Widget>[
            if (index > 0) SizedBox(height: gap),
            StudyBlockView(
              visible[index],
              compact: compact,
              textAlign: textAlign,
            ),
          ],
        ],
      ),
    );
  }
}

/// The blocks beside the one being built, so a procedure can show the safety
/// callout its contract points at without repeating its text.
class _BlockScope extends InheritedWidget {
  const _BlockScope({required this.blocks, required super.child});

  final List<StudyBlock> blocks;

  static _BlockScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BlockScope>();

  @override
  bool updateShouldNotify(_BlockScope oldWidget) =>
      !identical(oldWidget.blocks, blocks);
}

class _Heading extends StatelessWidget {
  const _Heading({required this.text, required this.level});

  final Object? text;
  final int level;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xxs),
        child: RichContentText(
          text,
          style: level >= 4
              ? context.text.titleMedium
              : context.text.titleLarge,
        ),
      ),
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote({
    required this.text,
    required this.attribution,
    required this.pullQuote,
    required this.style,
  });

  final Object? text;
  final String attribution;
  final bool pullQuote;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        border: BorderDirectional(
          start: BorderSide(
            color: context.scheme.primary.withValues(alpha: 0.5),
            width: 3,
          ),
        ),
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SelectionArea(
            child: RichContentText(
              text,
              style: style?.copyWith(
                fontStyle: FontStyle.italic,
                fontSize: pullQuote ? (style?.fontSize ?? 22) + 2 : null,
                height: pullQuote ? 1.9 : null,
              ),
            ),
          ),
          if (attribution.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ContentText(
                '— $attribution',
                style: context.text.labelSmall?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Formula extends StatelessWidget {
  const _Formula({
    required this.tex,
    required this.plainText,
    required this.style,
  });

  final String tex;
  final String? plainText;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final String plain = plainText?.trim().isNotEmpty == true
        ? plainText!.trim()
        : tex;
    if (tex.trim().isEmpty) {
      return ContentText(plain, style: style);
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectionArea(
          child: MathText(
            tex,
            plain: plain,
            style: style?.copyWith(
              fontSize: (style?.fontSize ?? 16) + 2,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _BulletList extends StatelessWidget {
  const _BulletList({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    final List<Object?> items = Parse.list(data['items']);
    if (items.isEmpty) return const SizedBox.shrink();
    final bool legacyOrdered = Parse.boolean(data['ordered']);
    final String style =
        Parse.stringOrNull(data['style']) ??
        (legacyOrdered ? 'decimal' : 'bullet');
    final int start = Parse.integerOrNull(data['start']) ?? 1;
    final TextStyle? markerStyle = context.text.bodyLarge?.copyWith(
      height: compact ? 1.6 : AppType.readingLineHeight,
      color: context.scheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int index = 0; index < items.length; index += 1)
          _ListItem(
            node: items[index],
            index: index,
            start: start,
            style: style,
            bodyStyle: bodyStyle,
            markerStyle: markerStyle,
            compact: compact,
          ),
      ],
    );
  }
}

class _ListItem extends StatelessWidget {
  const _ListItem({
    required this.node,
    required this.index,
    required this.start,
    required this.style,
    required this.bodyStyle,
    required this.markerStyle,
    required this.compact,
    this.depth = 0,
  });

  final Object? node;
  final int index;
  final int start;
  final String style;
  final TextStyle? bodyStyle;
  final TextStyle? markerStyle;
  final bool compact;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final bool canonical = node is Map;
    final Object? text = canonical ? (node as Map)['text'] : node;
    final List<Object?> children = canonical
        ? Parse.list((node as Map)['children'])
        : const <Object?>[];
    final String marker = listMarker(
      style,
      index,
      start: depth == 0 ? start : 1,
    );
    final bool checklist = style == 'checklist';
    final double gap = compact ? AppSpacing.xxs : AppSpacing.xs;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 2 : AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: checklist ? 26 : 24,
            child: checklist
                ? Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_box_outline_blank_rounded,
                      size: 18,
                      color: context.scheme.onSurfaceVariant,
                    ),
                  )
                : Text(marker.isEmpty ? '\u2022' : marker, style: markerStyle),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                RichContentText(text, style: bodyStyle),
                if (children.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.sm,
                      top: 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (int child = 0; child < children.length; child += 1)
                          _ListItem(
                            node: children[child],
                            index: child,
                            start: 1,
                            style: style,
                            bodyStyle: bodyStyle,
                            markerStyle: markerStyle,
                            compact: compact,
                            depth: depth + 1,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Callout extends StatelessWidget {
  const _Callout({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String tone = Parse.string(data['tone'], fallback: 'note');
    final (IconData icon, String label, Color color) = switch (tone) {
      'tip' => (
        Icons.lightbulb_outline_rounded,
        context.l10n.calloutTip,
        context.scheme.tertiary,
      ),
      'remember' => (
        Icons.push_pin_outlined,
        context.l10n.calloutRemember,
        context.scheme.primary,
      ),
      'definition' => (
        Icons.menu_book_outlined,
        context.l10n.calloutDefinition,
        context.scheme.primary,
      ),
      'rule' => (
        Icons.rule_rounded,
        context.l10n.calloutRule,
        context.scheme.primary,
      ),
      'warning' => (
        Icons.warning_amber_rounded,
        context.l10n.calloutWarning,
        context.scheme.error,
      ),
      'safety' => (
        Icons.health_and_safety_outlined,
        context.l10n.calloutSafety,
        context.scheme.error,
      ),
      'misconception' => (
        Icons.report_problem_outlined,
        context.l10n.calloutMisconception,
        context.scheme.error,
      ),
      _ => (
        Icons.info_outline_rounded,
        context.l10n.calloutNote,
        context.scheme.primary,
      ),
    };
    final Object? title = data['title'];
    final List<StudyBlock> blocks = StudyBlock.listFromJson(data['blocks']);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        border: BorderDirectional(
          start: BorderSide(color: color.withValues(alpha: 0.55), width: 3),
        ),
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (richPlainText(title).trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            RichContentText(title, style: context.text.titleSmall),
          ],
          if (blocks.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            StudyBlockList(blocks, compact: compact),
          ],
        ],
      ),
    );
  }
}

class _Glossary extends StatelessWidget {
  const _Glossary({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> entries = Parse.mapList(data['entries']);
    if (entries.isEmpty) return const SizedBox.shrink();
    final TextStyle? metaStyle = context.text.labelSmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
      height: 1.4,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int index = 0; index < entries.length; index += 1) ...<Widget>[
          if (index > 0) const Divider(height: AppSpacing.md),
          _GlossaryEntry(
            entry: entries[index],
            compact: compact,
            metaStyle: metaStyle,
          ),
        ],
      ],
    );
  }
}

class _GlossaryEntry extends StatelessWidget {
  const _GlossaryEntry({
    required this.entry,
    required this.compact,
    required this.metaStyle,
  });

  final Map<String, Object?> entry;
  final bool compact;
  final TextStyle? metaStyle;

  @override
  Widget build(BuildContext context) {
    final String pronunciation = Parse.string(entry['pronunciation']).trim();
    final String ipa = Parse.string(entry['ipa']).trim();
    final String root = Parse.string(entry['root']).trim();
    final String pattern = Parse.string(entry['pattern']).trim();
    final String partOfSpeech = Parse.string(entry['part_of_speech']).trim();
    final List<Map<String, Object?>> forms = Parse.mapList(entry['forms']);
    final List<String> meta = <String>[
      if (partOfSpeech.isNotEmpty) partOfSpeech,
      if (pronunciation.isNotEmpty) pronunciation,
      if (ipa.isNotEmpty) ipa,
      if (root.isNotEmpty) '${context.l10n.blockGlossaryRoot}: $root',
      if (pattern.isNotEmpty) '${context.l10n.blockGlossaryPattern}: $pattern',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        RichContentText(
          entry['term'],
          style: context.text.titleSmall?.copyWith(
            color: context.scheme.primary,
          ),
        ),
        if (meta.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(meta.join(' · '), style: metaStyle),
        ],
        const SizedBox(height: AppSpacing.xxs),
        RichContentText(
          entry['meaning'],
          style: context.text.bodyMedium?.copyWith(
            height: compact ? 1.5 : 1.7,
            color: context.scheme.onSurface,
          ),
        ),
        if (forms.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: <Widget>[
              for (final Map<String, Object?> form in forms)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: RichContentText(
                    form['value'],
                    style: context.text.labelSmall,
                  ),
                ),
            ],
          ),
        ],
        if (richPlainText(entry['example']).trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          RichContentText(
            entry['example'],
            style: context.text.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
              color: context.scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}

class _Dialogue extends StatelessWidget {
  const _Dialogue({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Map<String, String> speakers = <String, String>{
      for (final Map<String, Object?> speaker in Parse.mapList(
        data['speakers'],
      ))
        Parse.string(speaker['id']): richPlainText(speaker['label']),
    };
    final List<Map<String, Object?>> turns = Parse.mapList(data['turns']);
    if (turns.isEmpty) return const SizedBox.shrink();
    final TextStyle? bodyStyle = context.text.bodyMedium?.copyWith(
      height: compact ? 1.5 : 1.7,
      color: context.scheme.onSurface,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final Map<String, Object?> turn in turns)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.sm,
              AppSpacing.xxs,
              AppSpacing.xs,
              AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(
                  color: context.scheme.outlineVariant,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  speakers[Parse.string(turn['speaker_id'])] ?? '',
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                RichContentText(turn['text'], style: bodyStyle),
              ],
            ),
          ),
      ],
    );
  }
}

class _Footnotes extends StatelessWidget {
  const _Footnotes({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> notes = Parse.mapList(data['notes']);
    if (notes.isEmpty) return const SizedBox.shrink();
    final TextStyle? labelStyle = context.text.labelSmall?.copyWith(
      color: context.scheme.primary,
      fontWeight: FontWeight.w700,
    );
    final TextStyle? bodyStyle = context.text.bodySmall?.copyWith(
      height: 1.6,
      color: context.scheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Divider(color: context.scheme.outlineVariant),
        Text(
          context.l10n.blockFootnotesTitle,
          style: context.text.labelMedium?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        for (final Map<String, Object?> note in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 22,
                  child: Text(Parse.string(note['label']), style: labelStyle),
                ),
                Expanded(
                  child: RichContentText(note['text'], style: bodyStyle),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final Map<String, Object?> target = Parse.map(data['target']);
    final String kind = Parse.string(target['kind']);
    final String destination = switch (kind) {
      'external' =>
        Parse.string(target['domain']).trim().isEmpty
            ? context.l10n.blockSourceLinkExternal
            : Parse.string(target['domain']).trim(),
      'source_page' =>
        Parse.string(target['printed_label']).trim().isNotEmpty
            ? Parse.string(target['printed_label']).trim()
            : target['pdf_index'] is num
            ? context.l10n.subjectLessonPage(
                context.fmt.integer((target['pdf_index'] as num).round()),
              )
            : context.l10n.blockSourceLinkPage,
      _ => context.l10n.blockSourceLinkInternal,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            kind == 'external' ? Icons.open_in_new_rounded : Icons.link_rounded,
            size: 18,
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              RichContentText(
                data['label'],
                style: context.text.bodyMedium?.copyWith(
                  color: context.scheme.primary,
                  height: 1.5,
                ),
              ),
              if (richPlainText(data['description']).trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: RichContentText(
                    data['description'],
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  destination,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Layout extends StatelessWidget {
  const _Layout({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<StudyBlock> primary = StudyBlock.listFromJson(data['primary']);
    final List<StudyBlock> secondary = StudyBlock.listFromJson(
      data['secondary'],
    );
    final String label = richPlainText(data['relationship_label']).trim();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 720;
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: StudyBlockList(primary, compact: compact)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: StudyBlockList(secondary, compact: compact)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            StudyBlockList(primary, compact: compact),
            if (label.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                style: context.text.labelMedium?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (secondary.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Divider(color: context.scheme.outlineVariant),
              const SizedBox(height: AppSpacing.xs),
              StudyBlockList(secondary, compact: compact),
            ],
          ],
        );
      },
    );
  }
}

class _Poetry extends StatelessWidget {
  const _Poetry({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  /// Below this size a bayt is stacked as two lines instead of shrinking the
  /// halves onto one line, so the verse never becomes fine print.
  static const double _minPairFontSize = 15;

  static double _textWidth(String text, TextStyle? style) {
    if (text.trim().isEmpty) return 0;
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  /// Widest hemistich in the poem. Stops early once the poem is already too
  /// long to shrink legibly, because that settles the layout either way.
  static double _widestPair(
    List<List<Map<String, Object?>>> stanzaLines,
    TextStyle? style,
    double column,
    double baseSize,
  ) {
    double widest = 0;
    for (final List<Map<String, Object?>> lines in stanzaLines) {
      for (final Map<String, Object?> line in lines) {
        final String second = richPlainText(line['second']).trim();
        if (second.isEmpty) continue;
        final double firstWidth = _textWidth(
          richPlainText(line['first']).trim(),
          style,
        );
        if (firstWidth > widest) widest = firstWidth;
        final double secondWidth = _textWidth(second, style);
        if (secondWidth > widest) widest = secondWidth;
        if (widest > 0 &&
            baseSize * (column * 0.96) / widest < _minPairFontSize) {
          return widest;
        }
      }
    }
    return widest;
  }

  @override
  Widget build(BuildContext context) {
    final String author = Parse.string(data['author']).trim();
    final String meter = Parse.string(data['meter']).trim();
    final String rhyme = Parse.string(data['rhyme']).trim();
    final List<String> meta = <String>[
      if (author.isNotEmpty) author,
      if (meter.isNotEmpty) '${context.l10n.blockPoetryMeter}: $meter',
      if (rhyme.isNotEmpty) '${context.l10n.blockPoetryRhyme}: $rhyme',
    ];
    final List<Map<String, Object?>> stanzas = Parse.mapList(data['stanzas']);
    final List<List<Map<String, Object?>>> stanzaLines =
        <List<Map<String, Object?>>>[
          for (final Map<String, Object?> stanza in stanzas)
            Parse.mapList(stanza['lines']),
        ];
    // One measure for the whole poem: every bayt is drawn at the same size,
    // the way the book prints them, instead of each line shrinking on its own.
    final double baseSize = bodyStyle?.fontSize ?? 22;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        border: BorderDirectional(
          start: BorderSide(
            color: context.scheme.primary.withValues(alpha: 0.5),
            width: 3,
          ),
        ),
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double gutter = constraints.maxWidth >= 480
              ? AppSpacing.md
              : AppSpacing.sm;
          final double column = (constraints.maxWidth - gutter) / 2;
          final double widest = _widestPair(
            stanzaLines,
            bodyStyle,
            column,
            baseSize,
          );
          double scale = 1;
          if (widest > column) scale = (column * 0.96) / widest;
          final bool pairOnOneLine =
              widest == 0 || baseSize * scale >= _minPairFontSize;
          if (!pairOnOneLine) scale = 1;
          final TextStyle? pairStyle = scale == 1
              ? bodyStyle
              : (bodyStyle ?? const TextStyle()).copyWith(
                  fontSize: baseSize * scale,
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (richPlainText(data['title']).trim().isNotEmpty)
                RichContentText(
                  data['title'],
                  textAlign: TextAlign.center,
                  style: context.text.titleSmall?.copyWith(
                    color: context.scheme.onSurface,
                  ),
                ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  meta.join(' · '),
                  textAlign: TextAlign.center,
                  style: context.text.labelSmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
              for (
                int index = 0;
                index < stanzaLines.length;
                index += 1
              ) ...<Widget>[
                SizedBox(height: index == 0 ? AppSpacing.xs : AppSpacing.sm),
                for (final Map<String, Object?> line in stanzaLines[index])
                  _PoetryLine(
                    line: line,
                    style: bodyStyle,
                    pairStyle: pairStyle,
                    gutter: gutter,
                    pairOnOneLine: pairOnOneLine,
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PoetryLine extends StatelessWidget {
  const _PoetryLine({
    required this.line,
    required this.style,
    required this.pairStyle,
    required this.gutter,
    required this.pairOnOneLine,
  });

  final Map<String, Object?> line;
  final TextStyle? style;
  final TextStyle? pairStyle;
  final double gutter;
  final bool pairOnOneLine;

  @override
  Widget build(BuildContext context) {
    final Object? first = line['first'];
    final Object? second = line['second'];
    final String number = Parse.string(line['source_number']).trim();
    final bool paired = richPlainText(second).trim().isNotEmpty;
    final TextStyle? numberStyle = context.text.labelSmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
    );
    final Widget bayt;
    final double baytGap;
    if (paired && pairOnOneLine) {
      bayt = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: RichContentText(first, style: pairStyle),
            ),
          ),
          SizedBox(width: gutter),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: RichContentText(second, style: pairStyle),
            ),
          ),
        ],
      );
      baytGap = 8;
    } else if (paired) {
      // Two halves of one bayt sit close together, with a clearly wider gap
      // before the next bayt.
      bayt = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          RichContentText(first, style: style),
          const SizedBox(height: 2),
          RichContentText(second, style: style),
        ],
      );
      baytGap = 14;
    } else {
      bayt = RichContentText(first, style: style);
      baytGap = 8;
    }
    return Padding(
      padding: EdgeInsets.only(bottom: baytGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(child: bayt),
          if (number.isNotEmpty) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            Text(number, style: numberStyle),
          ],
        ],
      ),
    );
  }
}

class _Scripture extends StatelessWidget {
  const _Scripture({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    final String kind = Parse.string(data['kind']);
    final String label = switch (kind) {
      'quran' => context.l10n.blockScriptureQuran,
      'hadith' => context.l10n.blockScriptureHadith,
      'biblical_passage' => context.l10n.blockScriptureBiblical,
      'prayer' => context.l10n.blockScripturePrayer,
      _ => context.l10n.blockScriptureOther,
    };
    final String attribution = scriptureAttributionText(data['attribution']);
    final Map<String, Object?> translation = Parse.map(data['translation']);
    final String translationText = richPlainText(translation['text']);
    final String language = Parse.string(translation['language']);
    final String languageLabel = switch (language) {
      'ar' => context.l10n.languageArabic,
      'en' => context.l10n.languageEnglish,
      _ => '',
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.menu_book_rounded,
                size: 18,
                color: context.scheme.primary,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (attribution.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              attribution,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          SelectionArea(child: RichContentText(data['text'], style: bodyStyle)),
          if (translationText.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Divider(color: context.scheme.outlineVariant),
            Text(
              <String>[
                context.l10n.blockScriptureTranslation,
                languageLabel,
              ].where((String value) => value.isNotEmpty).join(' · '),
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            RichContentText(
              translation['text'],
              style: context.text.bodyMedium?.copyWith(
                height: compact ? 1.6 : 1.7,
                color: context.scheme.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnnotatedText extends StatelessWidget {
  const _AnnotatedText({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> annotations = Parse.mapList(
      data['annotations'],
    ).toList();
    final bool inline = data['presentation'] != 'linked_notes';
    final String plain = richPlainText(data['text']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (inline && annotations.isNotEmpty && plain.isNotEmpty)
          SelectionArea(
            child: Text.rich(
              TextSpan(
                children: _annotatedSpans(
                  context,
                  data['text'],
                  annotations,
                  bodyStyle,
                ),
              ),
              style: bodyStyle,
            ),
          )
        else
          SelectionArea(child: RichContentText(data['text'], style: bodyStyle)),
        if (annotations.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Divider(color: context.scheme.outlineVariant),
          Text(
            context.l10n.blockAnnotationsTitle,
            style: context.text.labelMedium?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          for (int index = 0; index < annotations.length; index += 1)
            _AnnotationNote(
              index: index + 1,
              annotation: annotations[index],
              compact: compact,
            ),
        ],
      ],
    );
  }

  static List<InlineSpan> _annotatedSpans(
    BuildContext context,
    Object? value,
    List<Map<String, Object?>> annotations,
    TextStyle? base,
  ) {
    final String plain = richPlainText(value);
    final List<_RichSegment> segments = _segments(value, plain);
    final List<Map<String, Object?>> ordered =
        <Map<String, Object?>>[
          for (final Map<String, Object?> annotation in annotations)
            if (_end(annotation) > _start(annotation)) annotation,
        ]..sort(
          (Map<String, Object?> left, Map<String, Object?> right) =>
              _start(left).compareTo(_start(right)),
        );
    final List<InlineSpan> spans = <InlineSpan>[];

    void addRange(int from, int to, {int? marker}) {
      if (to <= from) return;
      int offset = 0;
      for (final _RichSegment segment in segments) {
        final int segStart = offset;
        final int segEnd = offset + segment.text.length;
        offset = segEnd;
        final int start = from > segStart ? from : segStart;
        final int end = to < segEnd ? to : segEnd;
        if (end <= start) continue;
        final String piece = segment.text.substring(
          start - segStart,
          end - segStart,
        );
        final TextStyle? extra = marker == null
            ? null
            : _annotationStyle(context, base);
        if (segment.run == null) {
          spans.add(
            TextSpan(
              text: piece,
              style: extra == null
                  ? base
                  : (base ?? const TextStyle()).merge(extra),
            ),
          );
        } else {
          final Map<String, Object?> run = Map<String, Object?>.from(
            segment.run!,
          )..['text'] = piece;
          spans.add(RichContentText.runSpan(context, run, base, extra: extra));
        }
      }
      if (marker != null) spans.add(_marker(context, marker, base));
    }

    int cursor = 0;
    for (int index = 0; index < ordered.length; index += 1) {
      final int start = _clamp(_start(ordered[index]), plain.length);
      final int end = _clamp(_end(ordered[index]), plain.length);
      if (start < cursor || end <= start) continue;
      addRange(cursor, start);
      addRange(start, end, marker: index + 1);
      cursor = end;
    }
    addRange(cursor, plain.length);
    return spans;
  }

  static List<_RichSegment> _segments(Object? value, String plain) {
    if (value is Map && value['runs'] is List) {
      final List<_RichSegment> segments = <_RichSegment>[
        for (final Object? run in value['runs'] as List)
          if (run is Map)
            _RichSegment(
              run['text'] is String ? run['text'] as String : '',
              run,
            ),
      ];
      if (segments.map((_RichSegment segment) => segment.text).join() ==
          plain) {
        return segments;
      }
    }
    return <_RichSegment>[_RichSegment(plain, null)];
  }

  static int _start(Map<String, Object?> annotation) =>
      Parse.integer(annotation['start']);

  static int _end(Map<String, Object?> annotation) =>
      Parse.integer(annotation['end']);

  static int _clamp(int value, int max) =>
      value < 0 ? 0 : (value > max ? max : value);

  static TextStyle _annotationStyle(BuildContext context, TextStyle? base) =>
      (base ?? context.text.bodyLarge ?? const TextStyle()).copyWith(
        backgroundColor: context.scheme.secondaryContainer,
        decoration: TextDecoration.underline,
        decorationColor: context.scheme.primary,
        decorationStyle: TextDecorationStyle.dotted,
      );

  static InlineSpan _marker(
    BuildContext context,
    int number,
    TextStyle? base,
  ) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: 1, end: 2),
      child: Transform.translate(
        offset: const Offset(0, -5),
        child: Text(
          '$number',
          style: (base ?? const TextStyle()).copyWith(
            fontSize: (base?.fontSize ?? 16) * 0.66,
            fontWeight: FontWeight.w700,
            color: context.scheme.primary,
          ),
        ),
      ),
    ),
  );
}

class _RichSegment {
  const _RichSegment(this.text, this.run);

  final String text;
  final Map<dynamic, dynamic>? run;
}

class _AnnotationNote extends StatelessWidget {
  const _AnnotationNote({
    required this.index,
    required this.annotation,
    required this.compact,
  });

  final int index;
  final Map<String, Object?> annotation;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 22,
            child: Text(
              '$index',
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                RichContentText(
                  annotation['label'],
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                RichContentText(
                  annotation['explanation'],
                  style: context.text.bodySmall?.copyWith(
                    height: compact ? 1.5 : 1.7,
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RichTable extends StatelessWidget {
  const _RichTable({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<List<_TableCell>> rows = _readRows(data);
    if (rows.isEmpty) return const SizedBox.shrink();
    final _TableGrid grid = _TableGrid.build(rows);
    if (grid.cells.isEmpty) return const SizedBox.shrink();
    final List<Map<String, Object?>> typedColumns = Parse.mapList(
      data['columns'],
    );
    final TextStyle? headStyle = context.text.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: context.scheme.onSurface,
    );
    final TextStyle? cellStyle = context.text.bodyMedium?.copyWith(
      height: 1.5,
      color: context.scheme.onSurface,
    );
    final BorderSide line = BorderSide(
      color: context.scheme.outlineVariant.withValues(alpha: 0.7),
    );
    final double minimum = grid.columnCount * (compact ? 84 : 108);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double available = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : minimum;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: math.max(available, minimum),
                child: SelectionArea(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.fromBorderSide(line),
                    ),
                    child: LayoutGrid(
                      columnSizes: <TrackSize>[
                        for (
                          int index = 0;
                          index < grid.columnCount;
                          index += 1
                        )
                          const FlexibleTrackSize(1),
                      ],
                      rowSizes: <TrackSize>[
                        for (int index = 0; index < grid.rowCount; index += 1)
                          const IntrinsicContentTrackSize(),
                      ],
                      textDirection: Directionality.of(context),
                      gridFit: GridFit.loose,
                      children: <Widget>[
                        for (final _PlacedCell cell in grid.cells)
                          GridPlacement(
                            columnStart: cell.column,
                            columnSpan: cell.columnSpan,
                            rowStart: cell.row,
                            rowSpan: cell.rowSpan,
                            child: _TableGridCell(
                              cell: cell,
                              rowCount: grid.rowCount,
                              columnCount: grid.columnCount,
                              headStyle: headStyle,
                              cellStyle: cellStyle,
                              line: line,
                              align: _columnAlign(typedColumns, cell.column),
                              compact: compact,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (richPlainText(data['caption']).trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          ContentText(
            richPlainText(data['caption']).trim(),
            style: context.text.labelSmall?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        ],
        for (final Object? note in Parse.list(data['notes']))
          if (richPlainText(note).trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            ContentText(
              richPlainText(note).trim(),
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
      ],
    );
  }

  static TextAlign? _columnAlign(
    List<Map<String, Object?>> columns,
    int index,
  ) {
    if (index >= columns.length) return null;
    return switch (Parse.string(columns[index]['align'])) {
      'center' => TextAlign.center,
      'end' => TextAlign.end,
      _ => null,
    };
  }

  /// Reads both shapes: the older `headers`/`rows` arrays and the canonical
  /// typed `header_rows`/`rows[].cells`.
  static List<List<_TableCell>> _readRows(Map<String, Object?> data) {
    final Object? headerRows = data['header_rows'];
    final List<Object?> bodyRows = Parse.list(data['rows']);
    if (headerRows is List && headerRows.isNotEmpty) {
      return <List<_TableCell>>[
        for (final Object? row in headerRows)
          if (row is List)
            <_TableCell>[
              for (final Object? cell in row)
                _TableCell.read(cell, headerRow: true),
            ],
        for (final Object? row in bodyRows)
          if (row is Map && row['cells'] is List)
            <_TableCell>[
              for (final Object? cell in row['cells'] as List)
                _TableCell.read(cell),
            ],
      ];
    }
    final List<Object?> legacyHeaders = Parse.list(data['headers']);
    if (legacyHeaders.isNotEmpty) {
      return <List<_TableCell>>[
        <_TableCell>[
          for (final Object? cell in legacyHeaders)
            _TableCell.read(cell, headerRow: true),
        ],
        for (final Object? row in bodyRows)
          if (row is List)
            <_TableCell>[for (final Object? cell in row) _TableCell.read(cell)],
      ];
    }
    final List<Map<String, Object?>> typedColumns = Parse.mapList(
      data['columns'],
    );
    if (typedColumns.isEmpty) return const <List<_TableCell>>[];
    return <List<_TableCell>>[
      <_TableCell>[
        for (final Map<String, Object?> column in typedColumns)
          _TableCell.read(column['label'], headerRow: true),
      ],
      for (final Object? row in bodyRows)
        if (row is Map && row['cells'] is List)
          <_TableCell>[
            for (final Object? cell in row['cells'] as List)
              _TableCell.read(cell),
          ]
        else if (row is List)
          <_TableCell>[for (final Object? cell in row) _TableCell.read(cell)],
    ];
  }
}

class _TableCell {
  const _TableCell({
    required this.value,
    required this.header,
    required this.headerRow,
    this.columnSpan = 1,
    this.rowSpan = 1,
  });

  final Object? value;
  final bool header;
  final bool headerRow;
  final int columnSpan;
  final int rowSpan;

  factory _TableCell.read(Object? value, {bool headerRow = false}) {
    final Map<String, Object?> map = value is Map
        ? Parse.map(value)
        : const <String, Object?>{};
    final bool canonical = value is Map && map.containsKey('text');
    return _TableCell(
      value: canonical ? map['text'] : value,
      header: headerRow || Parse.boolean(map['header']),
      headerRow: headerRow,
      columnSpan: (Parse.integerOrNull(map['colspan']) ?? 1).clamp(1, 12),
      rowSpan: (Parse.integerOrNull(map['rowspan']) ?? 1).clamp(1, 200),
    );
  }
}

class _PlacedCell {
  const _PlacedCell({
    required this.cell,
    required this.row,
    required this.column,
    required this.rowSpan,
    required this.columnSpan,
  });

  final _TableCell cell;
  final int row;
  final int column;
  final int rowSpan;
  final int columnSpan;
}

class _TableGrid {
  const _TableGrid({
    required this.cells,
    required this.rowCount,
    required this.columnCount,
  });

  final List<_PlacedCell> cells;
  final int rowCount;
  final int columnCount;

  /// Places cells in reading order, skipping slots already taken by a row span.
  factory _TableGrid.build(List<List<_TableCell>> rows) {
    final Map<int, Set<int>> taken = <int, Set<int>>{};
    final List<_PlacedCell> cells = <_PlacedCell>[];
    final int rowCount = rows.length;
    int columnCount = 0;
    for (int row = 0; row < rowCount; row += 1) {
      int column = 0;
      for (final _TableCell cell in rows[row]) {
        while (taken[row]?.contains(column) ?? false) {
          column += 1;
        }
        final int columnSpan = cell.columnSpan.clamp(1, 12);
        final int rowSpan = cell.rowSpan.clamp(1, math.max(1, rowCount - row));
        for (int line = row; line < row + rowSpan; line += 1) {
          final Set<int> used = taken.putIfAbsent(line, () => <int>{});
          for (int span = column; span < column + columnSpan; span += 1) {
            used.add(span);
          }
        }
        cells.add(
          _PlacedCell(
            cell: cell,
            row: row,
            column: column,
            rowSpan: rowSpan,
            columnSpan: columnSpan,
          ),
        );
        column += columnSpan;
        if (column > columnCount) columnCount = column;
      }
    }
    return _TableGrid(
      cells: cells,
      rowCount: rowCount,
      columnCount: math.max(columnCount, 1),
    );
  }
}

class _TableGridCell extends StatelessWidget {
  const _TableGridCell({
    required this.cell,
    required this.rowCount,
    required this.columnCount,
    required this.headStyle,
    required this.cellStyle,
    required this.line,
    required this.align,
    required this.compact,
  });

  final _PlacedCell cell;
  final int rowCount;
  final int columnCount;
  final TextStyle? headStyle;
  final TextStyle? cellStyle;
  final BorderSide line;
  final TextAlign? align;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool endInside = cell.column + cell.columnSpan < columnCount;
    final bool bottomInside = cell.row + cell.rowSpan < rowCount;
    return Container(
      decoration: BoxDecoration(
        color: cell.cell.headerRow
            ? context.scheme.surfaceContainerHighest
            : null,
        border: BorderDirectional(
          end: endInside ? line : BorderSide.none,
          bottom: bottomInside ? line : BorderSide.none,
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
        vertical: compact ? AppSpacing.xxs : AppSpacing.sm,
      ),
      child: RichContentText(
        cell.cell.value,
        style: cell.cell.header ? headStyle : cellStyle,
        textAlign: align,
      ),
    );
  }
}

class _EquationSteps extends StatelessWidget {
  const _EquationSteps({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    final List<Map<String, Object?>> steps = Parse.mapList(data['steps']);
    if (steps.isEmpty) return const SizedBox.shrink();
    final TextStyle? numberStyle = context.text.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: context.scheme.primary,
    );
    final TextStyle? referenceStyle = context.text.labelSmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
    );
    return Semantics(
      container: true,
      label: context.l10n.blockEquationStepsTitle,
      child: Container(
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.input),
          border: Border.all(color: context.scheme.outlineVariant),
        ),
        padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int index = 0; index < steps.length; index += 1) ...<Widget>[
              if (index > 0) const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    child: Text('${index + 1}', style: numberStyle),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (Parse.string(
                          steps[index]['reference_label'],
                        ).trim().isNotEmpty) ...<Widget>[
                          Text(
                            Parse.string(steps[index]['reference_label']),
                            style: referenceStyle,
                          ),
                          const SizedBox(height: 2),
                        ],
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SelectionArea(
                              child: MathText(
                                Parse.string(steps[index]['tex']),
                                plain: Parse.string(steps[index]['plain_text']),
                                style: bodyStyle?.copyWith(
                                  fontSize: (bodyStyle?.fontSize ?? 16) + 1,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (richPlainText(
                          steps[index]['explanation'],
                        ).trim().isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.xxs),
                          RichContentText(
                            steps[index]['explanation'],
                            style: bodyStyle?.copyWith(
                              fontSize: (bodyStyle?.fontSize ?? 16) * 0.92,
                              color: context.scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chemistry extends StatelessWidget {
  const _Chemistry({
    required this.data,
    required this.compact,
    required this.bodyStyle,
  });

  final Map<String, Object?> data;
  final bool compact;
  final TextStyle? bodyStyle;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = bodyStyle ?? const TextStyle();
    final bool reaction =
        Parse.list(data['reactants']).isNotEmpty ||
        Parse.list(data['products']).isNotEmpty;
    return Semantics(
      container: true,
      label: Parse.string(data['plain_text']).trim(),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.input),
          border: Border.all(color: context.scheme.outlineVariant),
        ),
        padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SelectionArea(
            child: reaction ? _reaction(context, base) : _formula(base),
          ),
        ),
      ),
    );
  }

  Widget _formula(TextStyle base) {
    final List<InlineSpan> spans = _chemicalSpans(
      Parse.list(data['tokens']),
      base,
    );
    if (spans.isEmpty) {
      return Text(Parse.string(data['plain_text']), style: base);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Text.rich(TextSpan(children: spans, style: base)),
    );
  }

  Widget _reaction(BuildContext context, TextStyle base) {
    final TextStyle small = base.copyWith(
      fontSize: (base.fontSize ?? 16) * 0.78,
      height: 1.4,
    );
    final bool equilibrium = Parse.string(data['arrow']) != 'forward';
    final Widget arrow = Text(
      equilibrium ? '⇌' : '→',
      style: base.copyWith(fontSize: (base.fontSize ?? 16) + 4),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text.rich(
            TextSpan(
              children: _compoundListSpans(Parse.list(data['reactants']), base),
              style: base,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (richPlainText(
                  data['conditions_above'],
                ).trim().isNotEmpty) ...<Widget>[
                  RichContentText(data['conditions_above'], style: small),
                  const SizedBox(height: 2),
                ],
                arrow,
                if (richPlainText(
                  data['conditions_below'],
                ).trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  RichContentText(data['conditions_below'], style: small),
                ],
              ],
            ),
          ),
          Text.rich(
            TextSpan(
              children: _compoundListSpans(Parse.list(data['products']), base),
              style: base,
            ),
          ),
        ],
      ),
    );
  }
}

List<InlineSpan> _compoundListSpans(List<Object?> compounds, TextStyle base) {
  final List<InlineSpan> spans = <InlineSpan>[];
  for (int index = 0; index < compounds.length; index += 1) {
    if (index > 0) spans.add(const TextSpan(text: ' + '));
    final Object? compound = compounds[index];
    if (compound is Map) {
      spans.addAll(_compoundSpans(Parse.map(compound), base));
    }
  }
  return spans;
}

List<InlineSpan> _compoundSpans(Map<String, Object?> compound, TextStyle base) {
  final List<InlineSpan> spans = <InlineSpan>[];
  final int? coefficient = Parse.integerOrNull(compound['coefficient']);
  if (coefficient != null) spans.add(TextSpan(text: '$coefficient'));
  spans.addAll(_chemicalSpans(Parse.list(compound['tokens']), base));
  final String state = Parse.string(compound['state']);
  if (state.isNotEmpty) {
    spans.add(_chemicalScript('($state)', base, 3));
  }
  return spans;
}

List<InlineSpan> _chemicalSpans(List<Object?> tokens, TextStyle base) {
  final List<InlineSpan> spans = <InlineSpan>[];
  for (final Object? value in tokens) {
    if (value is! Map) continue;
    final Map<String, Object?> token = Parse.map(value);
    if (Parse.string(token['kind']) == 'group') {
      spans.add(const TextSpan(text: '('));
      spans.addAll(_chemicalSpans(Parse.list(token['tokens']), base));
      spans.add(const TextSpan(text: ')'));
    } else {
      final int? isotope = Parse.integerOrNull(token['isotope']);
      if (isotope != null) spans.add(_chemicalScript('$isotope', base, -4));
      final String symbol = Parse.string(token['symbol']);
      if (symbol.isNotEmpty) spans.add(TextSpan(text: symbol));
    }
    final int? count = Parse.integerOrNull(token['count']);
    if (count != null) spans.add(_chemicalScript('$count', base, 3));
    final Map<String, Object?> charge = Parse.map(token['charge']);
    final int? magnitude = Parse.integerOrNull(charge['magnitude']);
    if (magnitude != null && magnitude > 0) {
      final String sign = Parse.string(charge['sign']) == 'negative'
          ? '−'
          : '+';
      spans.add(
        _chemicalScript(magnitude == 1 ? sign : '$magnitude$sign', base, -4),
      );
    }
  }
  return spans;
}

/// Isotopes, counts and charges are drawn small and shifted like print
/// notation, while the full formula stays a single readable sentence.
InlineSpan _chemicalScript(String text, TextStyle base, double offset) =>
    WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Transform.translate(
        offset: Offset(0, offset),
        child: Text(
          text,
          style: base.copyWith(
            fontSize: (base.fontSize ?? 16) * 0.7,
            height: 1,
          ),
        ),
      ),
    );

class _WorkedExample extends StatelessWidget {
  const _WorkedExample({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String variant = Parse.string(data['variant']);
    final String label = switch (variant) {
      'proof' => context.l10n.blockWorkedProof,
      'case' => context.l10n.blockWorkedCase,
      _ => context.l10n.blockWorkedSolution,
    };
    final List<StudyBlock> problem = StudyBlock.listFromJson(data['problem']);
    final List<StudyBlock> givens = StudyBlock.listFromJson(data['givens']);
    final List<Map<String, Object?>> steps = Parse.mapList(data['steps']);
    final List<StudyBlock> conclusion = StudyBlock.listFromJson(
      data['conclusion'],
    );
    final List<StudyBlock> check = StudyBlock.listFromJson(data['check']);
    return _CompositeCard(
      icon: Icons.edit_note_rounded,
      label: label,
      title: data['title'],
      compact: compact,
      children: <Widget>[
        if (problem.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockWorkedProblem),
          StudyBlockList(problem, compact: compact),
        ],
        if (givens.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockWorkedGivens),
          StudyBlockList(givens, compact: compact),
        ],
        if (steps.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockWorkedSteps),
          for (int index = 0; index < steps.length; index += 1)
            _NumberedStep(
              number: index + 1,
              title: steps[index]['label'],
              blocks: StudyBlock.listFromJson(steps[index]['blocks']),
              compact: compact,
            ),
        ],
        if (conclusion.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockWorkedConclusion),
          StudyBlockList(conclusion, compact: compact),
        ],
        if (check.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockWorkedCheck),
          StudyBlockList(check, compact: compact),
        ],
      ],
    );
  }
}

class _Procedure extends StatelessWidget {
  const _Procedure({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final List<Object?> materials = Parse.list(data['materials']);
    final List<Map<String, Object?>> steps = Parse.mapList(data['steps']);
    final List<StudyBlock> observations = StudyBlock.listFromJson(
      data['observations'],
    );
    final List<StudyBlock> conclusion = StudyBlock.listFromJson(
      data['conclusion'],
    );
    // A referenced safety block that already sits beside the procedure is not
    // repeated; one that is missing from this surface is shown so it is never
    // silently lost.
    final List<String> safetyIds = Parse.stringList(data['safety_block_ids']);
    final List<StudyBlock> beside =
        _BlockScope.maybeOf(context)?.blocks ?? const <StudyBlock>[];
    final List<StudyBlock> safety = <StudyBlock>[
      for (final String id in safetyIds)
        for (final StudyBlock block in beside)
          if (block.id == id && block.type != 'procedure') block,
    ];
    return _CompositeCard(
      icon: Icons.science_outlined,
      label: context.l10n.blockProcedureSteps,
      title: data['title'],
      compact: compact,
      children: <Widget>[
        if (materials.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockProcedureMaterials),
          for (final Object? material in materials)
            if (richPlainText(material).trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      width: 20,
                      child: Text(
                        '\u2022',
                        style: context.text.bodyMedium?.copyWith(
                          color: context.scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(child: RichContentText(material)),
                  ],
                ),
              ),
        ],
        if (safety.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockProcedureSafety),
          StudyBlockList(safety, compact: compact),
        ],
        if (steps.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockProcedureSteps),
          for (int index = 0; index < steps.length; index += 1)
            _NumberedStep(
              number: index + 1,
              numberLabel: Parse.string(steps[index]['source_number']),
              title: steps[index]['title'],
              blocks: StudyBlock.listFromJson(steps[index]['blocks']),
              compact: compact,
            ),
        ],
        if (observations.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockProcedureObservations),
          StudyBlockList(observations, compact: compact),
        ],
        if (conclusion.isNotEmpty) ...<Widget>[
          _SectionLabel(context.l10n.blockProcedureConclusion),
          StudyBlockList(conclusion, compact: compact),
        ],
      ],
    );
  }
}

class _CompositeCard extends StatelessWidget {
  const _CompositeCard({
    required this.icon,
    required this.label,
    required this.title,
    required this.compact,
    required this.children,
  });

  final IconData icon;
  final String label;
  final Object? title;
  final bool compact;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final BorderSide line = BorderSide(color: context.scheme.outlineVariant);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: line.color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              compact ? AppSpacing.xs : AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            decoration: BoxDecoration(border: BorderDirectional(bottom: line)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 18, color: context.scheme.primary),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          label,
                          style: context.text.labelMedium?.copyWith(
                            color: context.scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (richPlainText(title).trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        RichContentText(title, style: context.text.titleSmall),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xxs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: context.text.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({
    required this.number,
    required this.title,
    required this.blocks,
    required this.compact,
    this.numberLabel,
  });

  final int number;
  final String? numberLabel;
  final Object? title;
  final List<StudyBlock> blocks;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String label = (numberLabel ?? '').trim().isEmpty
        ? '$number'
        : numberLabel!.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            label: context.l10n.blockStepNumber(number),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: context.scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: context.text.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.scheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (richPlainText(title).trim().isNotEmpty) ...<Widget>[
                  RichContentText(title, style: context.text.titleSmall),
                  const SizedBox(height: 2),
                ],
                if (blocks.isNotEmpty) StudyBlockList(blocks, compact: compact),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({
    required this.code,
    required this.language,
    required this.label,
  });

  final String code;
  final String? language;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final String caption = <String?>[label, language]
        .whereType<String>()
        .where((String value) => value.trim().isNotEmpty)
        .join(' · ');
    return Container(
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.input),
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (caption.isNotEmpty) ...<Widget>[
            Text(
              caption,
              textDirection: TextDirection.ltr,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
          ],
          Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                code,
                style: context.text.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  height: 1.5,
                  color: context.scheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRef extends StatelessWidget {
  const _ExerciseRef({required this.data, required this.compact});

  final Map<String, Object?> data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final String label = richPlainText(data['group_label']).trim();
    final String instructions = richPlainText(data['instructions']).trim();
    final Map<String, Object?> task = Parse.map(data['ungraded_task']);
    final String prompt = richPlainText(task['prompt']).trim();
    final List<StudyBlock> stimulus = StudyBlock.listFromJson(task['stimulus']);
    final int referenced = Parse.list(data['exercise_ids']).length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.edit_note_rounded,
                size: 18,
                color: context.scheme.primary,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(
                  label.isEmpty ? context.l10n.practice : label,
                  style: context.text.labelMedium?.copyWith(
                    color: context.scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (instructions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            RichContentText(instructions, style: context.text.bodySmall),
          ],
          if (prompt.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            RichContentText(prompt, style: context.text.bodyMedium),
          ],
          if (stimulus.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            StudyBlockList(stimulus, compact: compact),
          ],
          if (referenced > 0) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              context.l10n.readerExerciseRefNote,
              style: context.text.labelSmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Unsupported extends StatelessWidget {
  const _Unsupported({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.errorContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: context.scheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.help_outline_rounded, color: context.scheme.error),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.l10n.blockUnsupportedTitle,
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  context.l10n.blockUnsupportedBody(type),
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
