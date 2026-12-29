/// Add or edit one personal card without leaving the subject. Each face is an
/// ordered list of rich blocks; editing the wording keeps the review schedule,
/// so a content fix never costs the student their progress.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/content_text.dart';
import '../../../shared/widgets/primary_button.dart';
import '../domain/study_blocks.dart';
import '../domain/study_csv.dart';
import '../domain/study_entities.dart';
import '../domain/study_taxonomy.dart';
import 'study_ui.dart';

const int _frontMaxBlocks = 12;
const int _frontMaxChars = 1200;
const int _hintMaxBlocks = 4;
const int _hintMaxChars = 600;
const int _backMaxBlocks = 20;
const int _backMaxChars = 5000;

enum _Face { front, hint, back }

enum _BlockAction { up, down, remove }

String _faceTitle(BuildContext context, _Face face) => switch (face) {
  _Face.front => context.l10n.cardFaceFront,
  _Face.hint => context.l10n.cardFaceHint,
  _Face.back => context.l10n.cardFaceBack,
};

List<String> _rolesFor(_Face face) => switch (face) {
  _Face.front => const <String>['prompt', 'stimulus', 'instruction'],
  _Face.hint => const <String>['hint'],
  _Face.back => const <String>[
    'answer',
    'explanation',
    'evidence',
    'worked_step',
  ],
};

String _defaultRole(_Face face) => switch (face) {
  _Face.front => 'prompt',
  _Face.hint => 'hint',
  _Face.back => 'answer',
};

String _roleLabel(BuildContext context, String role) => switch (role) {
  'prompt' => context.l10n.rolePrompt,
  'stimulus' => context.l10n.roleStimulus,
  'instruction' => context.l10n.roleInstruction,
  'hint' => context.l10n.roleHint,
  'answer' => context.l10n.roleAnswer,
  'explanation' => context.l10n.roleExplanation,
  'evidence' => context.l10n.roleEvidence,
  'worked_step' => context.l10n.roleWorkedStep,
  _ => role,
};

String blockTypeLabel(BuildContext context, String type) => switch (type) {
  'text' => context.l10n.blockTypeText,
  'quote' => context.l10n.blockTypeQuote,
  'math' => context.l10n.blockTypeMath,
  'list' => context.l10n.blockTypeList,
  'table' => context.l10n.blockTypeTable,
  'image' => context.l10n.blockTypeImage,
  'code' => context.l10n.blockTypeCode,
  _ => type,
};

class _LessonOption {
  const _LessonOption(this.id, this.label);

  final String id;
  final String label;
}

List<_LessonOption> _lessonOptions(List<BookTree> trees) {
  final List<_LessonOption> out = <_LessonOption>[];
  for (final BookTree tree in trees) {
    for (final UnitNode unit in tree.units) {
      for (final ChapterNode chapter in unit.chapters) {
        for (final Lesson lesson in chapter.lessons) {
          out.add(
            _LessonOption(
              lesson.id,
              <String>[
                tree.book.title,
                unit.unit.title,
                if (!chapter.chapter.isImplicit) chapter.chapter.title,
                lesson.title,
              ].join(' · '),
            ),
          );
        }
      }
    }
  }
  return out;
}

List<String> _parseTags(String raw) {
  final List<String> out = <String>[];
  for (final String part in raw.split(RegExp(r'[,،]'))) {
    final String tag = part.trim();
    if (tag.isEmpty || out.contains(tag)) continue;
    out.add(
      tag.length > csvMaxTagLength ? tag.substring(0, csvMaxTagLength) : tag,
    );
    if (out.length >= csvMaxTagEntries) break;
  }
  return out;
}

Future<bool?> showCardEditor(
  BuildContext context, {
  required Subject subject,
  required List<BookTree> trees,
  CardWithState? existing,
}) async {
  if (existing?.card.isManaged == true) return false;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) =>
        CardEditorSheet(subject: subject, trees: trees, existing: existing),
  );
}

class _BlockDraft {
  _BlockDraft._({
    required this.type,
    required this.role,
    required Map<String, String> fields,
    required this.ordered,
    this.source,
  }) : orderedInitial = ordered,
       initial = <String, String>{
         for (final MapEntry<String, String> entry in fields.entries)
           entry.key: entry.value,
       } {
    for (final MapEntry<String, String> entry in fields.entries) {
      controllers[entry.key] = TextEditingController(text: entry.value);
    }
  }

  factory _BlockDraft.newBlock(String type, String? role) {
    final Map<String, String> fields = switch (type) {
      'text' => <String, String>{'text': ''},
      'quote' => <String, String>{'text': '', 'attribution': ''},
      'math' => <String, String>{'tex': '', 'plain_text': ''},
      'list' => <String, String>{'items': ''},
      'table' => <String, String>{'headers': '', 'rows': '', 'caption': ''},
      'image' => <String, String>{'asset_id': '', 'alt': '', 'caption': ''},
      _ => <String, String>{'code': '', 'language': '', 'label': ''},
    };
    return _BlockDraft._(
      type: type,
      role: role,
      fields: fields,
      ordered: false,
    );
  }

  factory _BlockDraft.from(StudyBlock block) {
    final Map<String, Object?> data = block.data;
    final Map<String, String> fields = switch (block.type) {
      'text' => <String, String>{'text': richPlainText(data['text'])},
      'quote' => <String, String>{
        'text': richPlainText(data['text']),
        'attribution': data['attribution'] is String
            ? data['attribution'] as String
            : '',
      },
      'math' => <String, String>{
        'tex': data['tex'] is String ? data['tex'] as String : '',
        'plain_text': data['plain_text'] is String
            ? data['plain_text'] as String
            : '',
      },
      'list' => <String, String>{'items': _richLines(data['items'])},
      'table' => <String, String>{
        'headers': _richLines(data['headers']),
        'rows': _tableLines(data['rows']),
        'caption': data['caption'] is String ? data['caption'] as String : '',
      },
      'image' => <String, String>{
        'asset_id': data['asset_id'] is String
            ? data['asset_id'] as String
            : '',
        'alt': data['alt'] is String ? data['alt'] as String : '',
        'caption': data['caption'] is String ? data['caption'] as String : '',
      },
      _ => <String, String>{
        'code': data['code'] is String ? data['code'] as String : '',
        'language': data['language'] is String
            ? data['language'] as String
            : '',
        'label': data['label'] is String ? data['label'] as String : '',
      },
    };
    return _BlockDraft._(
      type: block.type,
      role: block.role,
      fields: fields,
      ordered: data['ordered'] == true,
      source: block,
    );
  }

  static List<_BlockDraft> fromBlocks(List<StudyBlock> blocks) => blocks
      .where((StudyBlock block) => block.isSupported)
      .map(_BlockDraft.from)
      .toList(growable: true);

  final String type;
  String? role;
  final StudyBlock? source;
  final Map<String, String> initial;
  final Map<String, TextEditingController> controllers =
      <String, TextEditingController>{};
  final bool orderedInitial;
  bool ordered;

  String text(String key) => controllers[key]?.text ?? '';

  bool get dirty {
    if (ordered != orderedInitial) return true;
    for (final MapEntry<String, String> entry in initial.entries) {
      if (controllers[entry.key]?.text != entry.value) return true;
    }
    return false;
  }

  void dispose() {
    for (final TextEditingController controller in controllers.values) {
      controller.dispose();
    }
  }

  List<String> _lines(String key) => text(key)
      .split('\n')
      .map((String line) => line.trim())
      .where((String line) => line.isNotEmpty)
      .toList(growable: false);

  List<String> _cells(String line) =>
      line.split('|').map((String cell) => cell.trim()).toList(growable: false);

  String? validate(AppLocalizations l10n) {
    switch (type) {
      case 'text':
      case 'quote':
        if (text('text').trim().isEmpty) return l10n.blockTextRequired;
      case 'math':
        if (text('tex').trim().isEmpty) return l10n.blockFormulaRequired;
      case 'list':
        if (_lines('items').isEmpty) return l10n.blockListRequired;
      case 'table':
        final List<String> headers = _lines('headers');
        final List<String> rows = _lines('rows');
        if (headers.isEmpty || rows.isEmpty) return l10n.blockTableRequired;
        for (int index = 0; index < rows.length; index += 1) {
          final List<String> cells = _cells(rows[index]);
          if (cells.length != headers.length ||
              cells.any((String cell) => cell.isEmpty)) {
            return l10n.blockTableRowMismatch(
              index + 1,
              cells.length,
              headers.length,
            );
          }
        }
      case 'image':
        if (text('asset_id').trim().isEmpty || text('alt').trim().isEmpty) {
          return l10n.blockImageRequired;
        }
      case 'code':
        if (text('code').trim().isEmpty) return l10n.blockCodeRequired;
    }
    return null;
  }

  Map<String, Object?> _data() {
    switch (type) {
      case 'text':
        return <String, Object?>{'text': text('text').trim()};
      case 'quote':
        final String attribution = text('attribution').trim();
        return <String, Object?>{
          'text': text('text').trim(),
          if (attribution.isNotEmpty) 'attribution': attribution,
        };
      case 'math':
        final String plain = text('plain_text').trim();
        return <String, Object?>{
          'tex': text('tex').trim(),
          if (plain.isNotEmpty) 'plain_text': plain,
        };
      case 'list':
        return <String, Object?>{'ordered': ordered, 'items': _lines('items')};
      case 'table':
        final String caption = text('caption').trim();
        return <String, Object?>{
          'headers': _lines('headers'),
          'rows': <List<String>>[
            for (final String row in _lines('rows')) _cells(row),
          ],
          if (caption.isNotEmpty) 'caption': caption,
        };
      case 'image':
        final String caption = text('caption').trim();
        return <String, Object?>{
          'asset_id': text('asset_id').trim(),
          'alt': text('alt').trim(),
          if (caption.isNotEmpty) 'caption': caption,
        };
      default:
        final String language = text('language').trim();
        final String label = text('label').trim();
        return <String, Object?>{
          'code': text('code'),
          if (language.isNotEmpty) 'language': language,
          if (label.isNotEmpty) 'label': label,
        };
    }
  }

  StudyBlock toBlock({
    required String face,
    required int index,
    required Set<String> used,
  }) {
    final String id = source != null && source!.id.isNotEmpty
        ? source!.id
        : _uniqueId('$face-block-${index + 1}', used);
    used.add(id);
    if (source != null && !dirty) {
      if (role == source!.role) return source!;
      final Map<String, Object?> raw = Map<String, Object?>.from(source!.raw);
      if (role == null) {
        raw.remove('role');
      } else {
        raw['role'] = role;
      }
      return StudyBlock(
        id: id,
        type: source!.type,
        role: role,
        data: source!.data,
        raw: raw,
      );
    }
    return StudyBlock(id: id, type: type, role: role, data: _data());
  }

  static String _uniqueId(String seed, Set<String> used) {
    String id = seed;
    int suffix = 2;
    while (used.contains(id)) {
      id = '$seed-$suffix';
      suffix += 1;
    }
    return id;
  }
}

String _richLines(Object? value) {
  if (value is! List) return '';
  return value.map(richPlainText).join('\n');
}

String _tableLines(Object? value) {
  if (value is! List) return '';
  return value
      .whereType<List<Object?>>()
      .map((List<Object?> row) => row.map(richPlainText).join(' | '))
      .join('\n');
}

class CardEditorSheet extends StatefulWidget {
  const CardEditorSheet({
    super.key,
    required this.subject,
    required this.trees,
    this.existing,
  });

  final Subject subject;
  final List<BookTree> trees;
  final CardWithState? existing;

  @override
  State<CardEditorSheet> createState() => _CardEditorSheetState();
}

class _CardEditorSheetState extends State<CardEditorSheet> {
  late final TextEditingController _tags = TextEditingController(
    text: widget.existing?.card.tags.join(', ') ?? '',
  );
  late String? _lessonId = widget.existing?.card.lessonId;
  late final List<_LessonOption> _lessons = _lessonOptions(widget.trees);
  late final Map<_Face, List<_BlockDraft>> _drafts = _initialDrafts();
  final Map<_Face, String?> _faceError = <_Face, String?>{};

  late String _format = widget.existing?.card.studyFormat ?? 'recall';
  late List<String> _kinds = List<String>.of(
    widget.existing?.card.knowledgeKinds ?? const <String>[],
  );
  late String? _action = widget.existing?.card.assessmentAction;

  bool _saving = false;

  Map<_Face, List<_BlockDraft>> _initialDrafts() {
    final Flashcard? card = widget.existing?.card;
    final List<_BlockDraft> front = card == null
        ? <_BlockDraft>[_BlockDraft.newBlock('text', _defaultRole(_Face.front))]
        : _BlockDraft.fromBlocks(card.displayFrontBlocks);
    final List<_BlockDraft> hint = card == null
        ? <_BlockDraft>[]
        : _BlockDraft.fromBlocks(card.displayHintBlocks);
    final List<_BlockDraft> back = card == null
        ? <_BlockDraft>[_BlockDraft.newBlock('text', _defaultRole(_Face.back))]
        : _BlockDraft.fromBlocks(card.displayBackBlocks);
    return <_Face, List<_BlockDraft>>{
      _Face.front: front,
      _Face.hint: hint,
      _Face.back: back,
    };
  }

  @override
  void dispose() {
    _tags.dispose();
    for (final List<_BlockDraft> drafts in _drafts.values) {
      for (final _BlockDraft draft in drafts) {
        draft.dispose();
      }
    }
    super.dispose();
  }

  bool get _arabic => Localizations.localeOf(context).languageCode == 'ar';

  String _taxonomy(List<TaxonomyEntry> entries, String id) =>
      taxonomyLabel(entries, id, arabic: _arabic);

  void _addBlock(_Face face, String type) {
    setState(() {
      _drafts[face]!.add(_BlockDraft.newBlock(type, _defaultRole(face)));
      _faceError[face] = null;
    });
  }

  void _moveBlock(_Face face, int index, _BlockAction action) {
    setState(() {
      final List<_BlockDraft> drafts = _drafts[face]!;
      if (action == _BlockAction.remove) {
        drafts.removeAt(index).dispose();
        return;
      }
      final int target = action == _BlockAction.up ? index - 1 : index + 1;
      if (target < 0 || target >= drafts.length) return;
      final _BlockDraft moved = drafts.removeAt(index);
      drafts.insert(target, moved);
    });
  }

  List<StudyBlock> _buildBlocks(_Face face) {
    final Set<String> used = <String>{};
    final List<_BlockDraft> drafts = _drafts[face]!;
    return <StudyBlock>[
      for (int index = 0; index < drafts.length; index += 1)
        drafts[index].toBlock(face: face.name, index: index, used: used),
    ];
  }

  String _plain(List<StudyBlock> blocks) => blocks
      .map((StudyBlock block) => block.plainText.trim())
      .where((String text) => text.isNotEmpty)
      .join('\n\n');

  String? _faceProblem(_Face face, List<StudyBlock> blocks) {
    final bool optional = face == _Face.hint;
    if (blocks.isEmpty) return optional ? null : context.l10n.blockFaceEmpty;
    final int maxBlocks = switch (face) {
      _Face.front => _frontMaxBlocks,
      _Face.hint => _hintMaxBlocks,
      _Face.back => _backMaxBlocks,
    };
    final int maxChars = switch (face) {
      _Face.front => _frontMaxChars,
      _Face.hint => _hintMaxChars,
      _Face.back => _backMaxChars,
    };
    if (blocks.length > maxBlocks) {
      return context.l10n.blockFaceTooMany(maxBlocks);
    }
    final int chars = blocks.fold<int>(
      0,
      (int sum, StudyBlock block) => sum + block.plainText.length,
    );
    if (chars > maxChars) return context.l10n.blockFaceTooLarge(maxChars);
    return null;
  }

  Future<void> _pickKinds() async {
    final Set<String> selected = _kinds.toSet();
    final bool? done = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder:
            (BuildContext context, void Function(void Function()) setLocal) =>
                AlertDialog(
                  title: Text(context.l10n.cardKnowledgeKindsLabel),
                  content: SizedBox(
                    width: 420,
                    height: 420,
                    child: ListView.builder(
                      itemCount: knowledgeKinds.length,
                      itemBuilder: (BuildContext context, int index) {
                        final TaxonomyEntry entry = knowledgeKinds[index];
                        final bool checked = selected.contains(entry.id);
                        return CheckboxListTile(
                          dense: true,
                          value: checked,
                          title: Text(entry.label(arabic: _arabic)),
                          onChanged: (bool? value) => setLocal(() {
                            if (value == true) {
                              selected.add(entry.id);
                            } else {
                              selected.remove(entry.id);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(context.l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(context.l10n.save),
                    ),
                  ],
                ),
      ),
    );
    if (done == true && mounted) setState(() => _kinds = selected.toList());
  }

  Future<void> _save() async {
    final AppLocalizations l10n = context.l10n;
    final Map<_Face, String?> problems = <_Face, String?>{};
    for (final MapEntry<_Face, List<_BlockDraft>> entry in _drafts.entries) {
      String? error;
      for (final _BlockDraft draft in entry.value) {
        error = draft.validate(l10n);
        if (error != null) break;
      }
      problems[entry.key] = error;
    }
    setState(() => _faceError.addAll(problems));
    if (problems.values.any((String? error) => error != null)) return;

    final List<StudyBlock> frontBlocks = _buildBlocks(_Face.front);
    final List<StudyBlock> hintBlocks = _buildBlocks(_Face.hint);
    final List<StudyBlock> backBlocks = _buildBlocks(_Face.back);
    final Map<_Face, String?> sizes = <_Face, String?>{
      _Face.front: _faceProblem(_Face.front, frontBlocks),
      _Face.hint: _faceProblem(_Face.hint, hintBlocks),
      _Face.back: _faceProblem(_Face.back, backBlocks),
    };
    setState(() => _faceError.addAll(sizes));
    if (sizes.values.any((String? error) => error != null)) return;

    final String front = _plain(frontBlocks);
    final String back = _plain(backBlocks);
    final String hint = _plain(hintBlocks);
    final List<String> tags = _parseTags(_tags.text);
    final CardWithState? existing = widget.existing;
    final DateTime now = DateTime.now().toUtc();
    setState(() => _saving = true);
    try {
      if (existing == null) {
        await context.studyCards.createCard(
          subjectId: widget.subject.id,
          front: front,
          back: back,
          lessonId: _lessonId,
          hint: hint.isEmpty ? null : hint,
          tags: tags,
          frontBlocks: frontBlocks,
          hintBlocks: hintBlocks,
          backBlocks: backBlocks,
          studyFormat: _format,
          knowledgeKinds: _kinds,
          assessmentAction: _action,
          contentVersion: 1,
        );
      } else {
        await context.studyCards.updateCard(
          Flashcard(
            id: existing.card.id,
            portableId: existing.card.portableId,
            subjectId: existing.card.subjectId,
            lessonId: _lessonId,
            front: front,
            back: back,
            hint: hint.isEmpty ? null : hint,
            tags: tags,
            source: existing.card.source,
            sourceBatchId: existing.card.sourceBatchId,
            frontBlocks: frontBlocks,
            hintBlocks: hintBlocks,
            backBlocks: backBlocks,
            sourceRefs: existing.card.sourceRefs,
            studyFormat: _format,
            knowledgeKinds: _kinds,
            assessmentAction: _action,
            contentVersion: existing.card.contentVersion,
            contentRevision: existing.card.contentRevision + 1,
            createdAt: existing.card.createdAt,
            updatedAt: now,
          ),
        );
      }
      if (!mounted) return;
      context.snack(
        existing == null
            ? context.l10n.cardCreatedToast
            : context.l10n.cardSavedToast,
      );
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (mounted) context.snack(studyFailureMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _faceSection(_Face face) {
    final List<_BlockDraft> drafts = _drafts[face]!;
    final String? error = _faceError[face];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _faceTitle(context, face),
                style: context.text.titleMedium,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: context.l10n.cardAddBlock,
              onSelected: (String type) => _addBlock(face, type),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                for (final String type in const <String>[
                  'text',
                  'quote',
                  'math',
                  'list',
                  'table',
                  'image',
                  'code',
                ])
                  PopupMenuItem<String>(
                    value: type,
                    child: Text(blockTypeLabel(context, type)),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.add_rounded, size: 18),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(context.l10n.cardAddBlock),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (drafts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Text(
              context.l10n.blockFaceEmpty,
              style: context.text.bodySmall?.copyWith(
                color: context.scheme.onSurfaceVariant,
              ),
            ),
          ),
        for (int index = 0; index < drafts.length; index += 1) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          _blockCard(face, index, drafts[index]),
        ],
        if (error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            error,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Widget _blockCard(_Face face, int index, _BlockDraft draft) {
    final TextStyle? muted = context.text.bodySmall?.copyWith(
      color: context.scheme.onSurfaceVariant,
    );
    return Container(
      key: ObjectKey(draft),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: context.scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  blockTypeLabel(context, draft.type),
                  style: context.text.titleSmall,
                ),
              ),
              PopupMenuButton<_BlockAction>(
                tooltip: context.l10n.blockRemove,
                onSelected: (_BlockAction action) =>
                    _moveBlock(face, index, action),
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<_BlockAction>>[
                      if (index > 0)
                        PopupMenuItem<_BlockAction>(
                          value: _BlockAction.up,
                          child: Text(context.l10n.blockMoveUp),
                        ),
                      if (index < _drafts[face]!.length - 1)
                        PopupMenuItem<_BlockAction>(
                          value: _BlockAction.down,
                          child: Text(context.l10n.blockMoveDown),
                        ),
                      PopupMenuItem<_BlockAction>(
                        value: _BlockAction.remove,
                        child: Text(context.l10n.blockRemove),
                      ),
                    ],
              ),
            ],
          ),
          if (face != _Face.hint) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            DropdownButtonFormField<String>(
              value: draft.role,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.l10n.blockRoleLabel,
              ),
              items: <DropdownMenuItem<String>>[
                for (final String role in _rolesFor(face))
                  DropdownMenuItem<String>(
                    value: role,
                    child: Text(_roleLabel(context, role)),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (String? value) => setState(() => draft.role = value),
            ),
          ],
          const FieldGap(),
          ..._fields(draft),
          if (draft.type == 'math')
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(context.l10n.blockFormulaPlainLabel, style: muted),
            ),
        ],
      ),
    );
  }

  List<Widget> _fields(_BlockDraft draft) {
    Widget field(
      String key,
      String label, {
      int lines = 1,
      bool ltr = false,
      bool refreshDirection = false,
    }) {
      final TextEditingController controller = draft.controllers[key]!;
      return AppTextField(
        label: label,
        controller: controller,
        maxLines: lines,
        textDirection: ltr
            ? TextDirection.ltr
            : contentDirection(controller.text),
        onChanged: refreshDirection ? (_) => setState(() {}) : null,
      );
    }

    return switch (draft.type) {
      'text' => <Widget>[
        field(
          'text',
          context.l10n.blockTextFieldLabel,
          lines: 4,
          refreshDirection: true,
        ),
      ],
      'quote' => <Widget>[
        field(
          'text',
          context.l10n.blockQuoteTextLabel,
          lines: 4,
          refreshDirection: true,
        ),
        const FieldGap(),
        field(
          'attribution',
          context.l10n.blockQuoteAttributionLabel,
          refreshDirection: true,
        ),
      ],
      'math' => <Widget>[
        field('tex', context.l10n.blockFormulaTexLabel, ltr: true),
        const FieldGap(),
        field(
          'plain_text',
          context.l10n.blockFormulaPlainLabel,
          refreshDirection: true,
        ),
      ],
      'list' => <Widget>[
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(context.l10n.blockListOrderedLabel),
          value: draft.ordered,
          onChanged: _saving
              ? null
              : (bool value) => setState(() => draft.ordered = value),
        ),
        field(
          'items',
          context.l10n.blockListItemsLabel,
          lines: 4,
          refreshDirection: true,
        ),
      ],
      'table' => <Widget>[
        field(
          'headers',
          context.l10n.blockTableHeadersLabel,
          lines: 2,
          refreshDirection: true,
        ),
        const FieldGap(),
        field(
          'rows',
          context.l10n.blockTableRowsLabel,
          lines: 4,
          refreshDirection: true,
        ),
        const FieldGap(),
        field(
          'caption',
          context.l10n.blockTableCaptionLabel,
          refreshDirection: true,
        ),
      ],
      'image' => <Widget>[
        field('asset_id', context.l10n.blockImageAssetLabel, ltr: true),
        const FieldGap(),
        field('alt', context.l10n.blockImageAltLabel, refreshDirection: true),
        const FieldGap(),
        field(
          'caption',
          context.l10n.blockImageCaptionLabel,
          refreshDirection: true,
        ),
      ],
      _ => <Widget>[
        field('code', context.l10n.blockCodeBodyLabel, lines: 5, ltr: true),
        const FieldGap(),
        field('language', context.l10n.blockCodeLanguageLabel, ltr: true),
        const FieldGap(),
        field('label', context.l10n.blockCodeLabelField, ltr: true),
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final CardWithState? existing = widget.existing;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.gutterOf(context),
            AppSpacing.xs,
            AppSpacing.gutterOf(context),
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                existing == null
                    ? context.l10n.cardAdd
                    : context.l10n.cardEditTitle,
                style: context.text.titleMedium,
              ),
              if (existing != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: <Widget>[
                    _Chip(
                      label: cardSourceLabel(context, existing.card.source),
                    ),
                    _Chip(
                      label: cardScheduleLabel(
                        context,
                        existing.state,
                        DateTime.now().toUtc(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  context.l10n.cardEditKeepsSchedule,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _faceSection(_Face.front),
              _faceSection(_Face.hint),
              _faceSection(_Face.back),
              const SizedBox(height: AppSpacing.xs),
              DropdownButtonFormField<String>(
                value: _lessonId ?? '',
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.l10n.cardLessonLabel,
                ),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(
                    value: '',
                    child: Text(context.l10n.cardNoLesson),
                  ),
                  for (final _LessonOption option in _lessons)
                    DropdownMenuItem<String>(
                      value: option.id,
                      child: Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (String? value) => setState(
                        () => _lessonId = value == null || value.isEmpty
                            ? null
                            : value,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  title: Text(context.l10n.cardClassification),
                  leading: const Icon(Icons.sell_outlined),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xxs,
                    AppSpacing.sm,
                    AppSpacing.sm,
                  ),
                  children: <Widget>[
                    DropdownButtonFormField<String>(
                      value: _format,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: context.l10n.cardStudyFormatLabel,
                      ),
                      items: <DropdownMenuItem<String>>[
                        for (final TaxonomyEntry entry in studyFormats)
                          DropdownMenuItem<String>(
                            value: entry.id,
                            child: Text(entry.label(arabic: _arabic)),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (String? value) =>
                                setState(() => _format = value ?? 'recall'),
                    ),
                    const FieldGap(),
                    DropdownButtonFormField<String>(
                      value: _action ?? '',
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: context.l10n.cardAssessmentActionLabel,
                      ),
                      items: <DropdownMenuItem<String>>[
                        DropdownMenuItem<String>(
                          value: '',
                          child: Text(context.l10n.cardNoneOption),
                        ),
                        for (final TaxonomyEntry entry in assessmentActions)
                          DropdownMenuItem<String>(
                            value: entry.id,
                            child: Text(entry.label(arabic: _arabic)),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (String? value) => setState(
                              () => _action = value == null || value.isEmpty
                                  ? null
                                  : value,
                            ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        context.l10n.cardKnowledgeKindsLabel,
                        style: context.text.labelMedium?.copyWith(
                          color: context.scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: <Widget>[
                        for (final String kind in _kinds)
                          InputChip(
                            label: Text(_taxonomy(knowledgeKinds, kind)),
                            onDeleted: _saving
                                ? null
                                : () => setState(() => _kinds.remove(kind)),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 18),
                          label: Text(context.l10n.blockAdd),
                          onPressed: _saving ? null : _pickKinds,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const FieldGap(),
              AppTextField(
                label: context.l10n.cardTagsLabel,
                controller: _tags,
                helper: context.l10n.cardTagsHint,
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: context.l10n.save,
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: context.scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: context.text.labelSmall?.copyWith(
          color: context.scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
