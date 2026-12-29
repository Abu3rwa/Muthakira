/// Canonical lesson content (`content_version` 2) shared with the Node and web
/// contracts. The server JSON is kept verbatim so forward-compatible fields
/// survive a sync; rendering and search read the projection and anchors here.
library;

import '../../../core/utils/parse.dart';

/// The one supported stored lesson format.
const int canonicalContentVersion = 2;

String _rich(Object? value) {
  if (value is String) return value;
  if (value is Map) return Parse.string(value['text']);
  return '';
}

String _join(Iterable<Object?> values) => values
    .where((value) => value != null && value.toString().trim().isNotEmpty)
    .map((value) => value.toString())
    .join('\n\n');

List<Map<String, Object?>> _blocks(Object? value) => Parse.mapList(value);

String _listItems(Object? value) {
  final List<Map<String, Object?>> items = Parse.mapList(value);
  return items
      .map((item) => <String>[
            _rich(item['text']),
            _listItems(item['children']),
          ].where((part) => part.trim().isNotEmpty).join('\n'))
      .join('\n');
}

String _tableText(Map<String, Object?> data) {
  final List<String> lines = <String>[];
  for (final Object? row in Parse.list(data['header_rows'])) {
    lines.add(Parse.list(row)
        .map((cell) => _rich(cell is Map ? cell['text'] : cell))
        .join(' | '));
  }
  for (final Map<String, Object?> row in Parse.mapList(data['rows'])) {
    lines.add(Parse.list(row['cells'])
        .map((cell) => _rich(cell is Map ? cell['text'] : cell))
        .join(' | '));
  }
  return lines
      .where((line) => line.replaceAll(RegExp(r'[|\s]'), '').isNotEmpty)
      .join('\n');
}

String _steps(Object? value) {
  return Parse.mapList(value)
      .map((step) => _join(<Object?>[
            _rich(step['label']),
            _rich(step['title']),
            step['source_number'],
            ..._blocks(step['blocks']).map(_blockText),
          ]))
      .where((text) => text.isNotEmpty)
      .join('\n\n');
}

String _blockText(Map<String, Object?> block) {
  final String type = Parse.string(block['type']);
  final Map<String, Object?> data = Parse.map(block['data']);
  switch (type) {
    case 'text':
    case 'heading':
      return _rich(data['text']);
    case 'list':
      return _listItems(data['items']);
    case 'quote':
      final Map<String, Object?> attribution = Parse.map(data['attribution']);
      return _join(<Object?>[
        _rich(data['text']),
        attribution['author'],
        attribution['work'],
        attribution['locator'],
      ]);
    case 'callout':
      return _join(<Object?>[
        _rich(data['title']),
        ..._blocks(data['blocks']).map(_blockText),
      ]);
    case 'glossary':
      return Parse.mapList(data['entries'])
          .map((entry) => _join(<Object?>[
                _rich(entry['term']),
                _rich(entry['meaning']),
                ...Parse.mapList(entry['forms'])
                    .expand((form) => <Object?>[_rich(form['label']), _rich(form['value'])]),
                _rich(entry['example']),
              ]))
          .join('\n\n');
    case 'poetry':
      return _join(<Object?>[
        _rich(data['title']),
        data['author'],
        data['meter'],
        data['rhyme'],
        ...Parse.mapList(data['stanzas']).map((stanza) => Parse.mapList(stanza['lines'])
            .map((line) => _join(<Object?>[
                  _rich(line['first']),
                  _rich(line['second']),
                  line['source_number'],
                ]))
            .join('\n')),
      ]);
    case 'scripture':
      final Map<String, Object?> attribution = Parse.map(data['attribution']);
      final Object? first = attribution['ayah_start'] ?? attribution['verse_start'];
      final Object? last = attribution['ayah_end'] ?? attribution['verse_end'];
      final String range = first == null ? '' : (first == last ? '$first' : '$first-$last');
      final List<Object?> labels;
      switch (Parse.string(data['kind'])) {
        case 'quran':
          labels = <Object?>[
            attribution['surah_name'],
            attribution['surah_number'],
            range,
            attribution['script_edition'],
          ];
          break;
        case 'hadith':
          labels = <Object?>[
            attribution['narrator'],
            attribution['collection'],
            attribution['locator'],
            attribution['grading'],
            attribution['grading_source'],
          ];
          break;
        case 'biblical_passage':
          labels = <Object?>[
            attribution['book'],
            attribution['chapter'],
            range,
            attribution['translation_edition'],
          ];
          break;
        default:
          labels = <Object?>[attribution['source_label'], attribution['locator']];
      }
      final Map<String, Object?> translation = Parse.map(data['translation']);
      return _join(<Object?>[
        _rich(data['text']),
        translation.isEmpty ? '' : _rich(translation['text']),
        ...labels,
      ]);
    case 'dialogue':
      final Map<String, Map<String, Object?>> speakers = <String, Map<String, Object?>>{
        for (final Map<String, Object?> speaker in Parse.mapList(data['speakers']))
          Parse.string(speaker['id']): speaker,
      };
      return Parse.mapList(data['turns'])
          .map((turn) => _join(<Object?>[
                _rich(speakers[Parse.string(turn['speaker_id'])]?['label']),
                _rich(turn['text']),
              ]))
          .join('\n\n');
    case 'annotated_text':
      return _join(<Object?>[
        _rich(data['text']),
        ...Parse.mapList(data['annotations']).map((annotation) => _join(<Object?>[
              _rich(annotation['label']),
              annotation['quote'],
              _rich(annotation['explanation']),
            ])),
      ]);
    case 'footnotes':
      return Parse.mapList(data['notes'])
          .map((note) => _join(<Object?>[note['label'], _rich(note['text'])]))
          .join('\n\n');
    case 'math':
      return _join(<Object?>[data['label'], data['plain_text']]);
    case 'equation_steps':
      return Parse.mapList(data['steps'])
          .map((step) => _join(<Object?>[
                step['reference_label'],
                step['plain_text'],
                _rich(step['explanation']),
              ]))
          .join('\n\n');
    case 'chemistry':
      return _join(<Object?>[
        data['plain_text'],
        _rich(data['conditions_above']),
        _rich(data['conditions_below']),
      ]);
    case 'worked_example':
      return _join(<Object?>[
        _rich(data['title']),
        ..._blocks(data['problem']).map(_blockText),
        ..._blocks(data['givens']).map(_blockText),
        _steps(data['steps']),
        ..._blocks(data['conclusion']).map(_blockText),
        ..._blocks(data['check']).map(_blockText),
      ]);
    case 'procedure':
      return _join(<Object?>[
        _rich(data['title']),
        ...Parse.list(data['materials']).map(_rich),
        _steps(data['steps']),
        ..._blocks(data['observations']).map(_blockText),
        ..._blocks(data['conclusion']).map(_blockText),
      ]);
    case 'table':
      return _join(<Object?>[
        _rich(data['caption']),
        _tableText(data),
        ...Parse.list(data['notes']).map(_rich),
      ]);
    case 'image':
      return _join(<Object?>[
        _rich(data['caption']),
        data['alt'],
        data['credit'],
        _rich(data['long_description']),
      ]);
    case 'gallery':
      return Parse.mapList(data['items'])
          .map((item) => _blockText(<String, Object?>{'type': 'image', 'data': item}))
          .join('\n\n');
    case 'diagram':
      return _join(<Object?>[
        _rich(data['caption']),
        data['alt'],
        _rich(data['long_description']),
        ...Parse.mapList(data['nodes']).map((node) => _rich(node['label'])),
        ...Parse.mapList(data['edges']).map((edge) => _join(<Object?>[
              edge['from'],
              _rich(edge['label']),
              edge['to'],
            ])),
      ]);
    case 'chart':
      return _join(<Object?>[
        _rich(data['title']),
        ...Parse.mapList(data['axes']).map((axis) => _join(<Object?>[
              _rich(axis['label']),
              axis['unit'],
              ...Parse.list(axis['categories']),
            ])),
        _rich(data['data_description']),
        ...Parse.mapList(data['series']).map((series) => _join(<Object?>[
              _rich(series['label']),
              ...Parse.mapList(series['points']).map((point) => _join(<Object?>[
                    point['label'],
                    point['x'],
                    point['y'],
                  ])),
            ])),
      ]);
    case 'map':
      final Map<String, Object?> scale = Parse.map(data['scale']);
      return _join(<Object?>[
        _rich(data['title']),
        data['alt'],
        _rich(data['long_description']),
        scale.isEmpty ? '' : _join(<Object?>[_rich(scale['label']), scale['unit']]),
        _rich(data['orientation_note']),
        ...Parse.mapList(data['legend']).map((item) => _rich(item['label'])),
        ...Parse.mapList(data['hotspots']).map((hotspot) => _join(<Object?>[
              _rich(hotspot['label']),
              _rich(hotspot['description']),
            ])),
      ]);
    case 'timeline':
      return Parse.mapList(data['entries'])
          .map((entry) => _join(<Object?>[
                entry['source_date_label'],
                _rich(entry['title']),
                _rich(entry['description']),
              ]))
          .join('\n\n');
    case 'audio':
    case 'video':
      return _join(<Object?>[
        _rich(data['title']),
        _rich(data['transcript']),
        ...Parse.mapList(data['cues']).map((cue) => _rich(cue['text'])),
      ]);
    case 'code':
      return _join(<Object?>[_rich(data['label']), data['code']]);
    case 'document':
      final Map<String, Object?> metadata = Parse.map(data['metadata']);
      return _join(<Object?>[
        _rich(metadata['title']),
        metadata['author'],
        metadata['date_label'],
        metadata['issuer'],
        ...Parse.mapList(data['pages']).map((page) => page['printed_label']),
        ..._blocks(data['transcription']).map(_blockText),
      ]);
    case 'source_link':
      final Map<String, Object?> target = Parse.map(data['target']);
      return _join(<Object?>[
        _rich(data['label']),
        _rich(data['description']),
        target['url'],
        target['printed_label'],
      ]);
    case 'exercise_ref':
      final Map<String, Object?> task = Parse.map(data['ungraded_task']);
      return _join(<Object?>[
        _rich(data['group_label']),
        _rich(data['instructions']),
        _rich(task['prompt']),
        ..._blocks(task['stimulus']).map(_blockText),
      ]);
    case 'layout':
      return _join(<Object?>[
        _rich(data['relationship_label']),
        ..._blocks(data['primary']).map(_blockText).where((text) => text.isNotEmpty),
        ..._blocks(data['secondary']).map(_blockText).where((text) => text.isNotEmpty),
      ]);
    case 'figure':
      // The drawing itself is not text; the token keeps the reference visible
      // to search and print while the viewer renders the stored figure.
      final String key = Parse.string(data['figure_key']).trim();
      return key.isEmpty ? '' : '[[fig:$key]]';
    default:
      return '';
  }
}

/// Search/print text for one canonical block. Figures, maps, documents and
/// media transcripts all contribute their readable description.
String canonicalBlockPlainText(Map<String, Object?> block) => _blockText(block);

/// A navigation anchor exposed by the canonical contract.
class CanonicalAnchor {
  const CanonicalAnchor({
    required this.kind,
    required this.id,
    required this.label,
    this.blockId,
  });

  final String kind;
  final String id;
  final String label;
  final String? blockId;

  Map<String, Object?> toJson() => <String, Object?>{
        'kind': kind,
        'id': id,
        if (blockId != null) 'block_id': blockId,
        'label': label,
      };
}

/// One lesson section (`parts` entry).
class CanonicalSection {
  const CanonicalSection({
    required this.id,
    required this.role,
    required this.blocks,
    this.heading,
  });

  final String id;
  final String role;
  final String? heading;
  final List<Map<String, Object?>> blocks;

  String get plainText => _join(<Object?>[
        heading,
        ...blocks.map(_blockText),
      ]);

  static CanonicalSection fromJson(Map<String, Object?> json) => CanonicalSection(
        id: Parse.string(json['id']),
        role: Parse.string(json['role']),
        heading: Parse.stringOrNull(json['heading']),
        blocks: Parse.mapList(json['blocks']),
      );
}

/// A stored canonical lesson. Only `content_version` 2 is accepted so the old
/// development format cannot be misread as the new one.
class CanonicalLesson {
  const CanonicalLesson._(this.raw, this.sections, this.sourceRefs);

  final Map<String, Object?> raw;
  final List<CanonicalSection> sections;
  final List<Map<String, Object?>> sourceRefs;

  int get contentVersion => Parse.integer(raw['content_version']);

  String get plainText => sections.map((section) => section.plainText).join('\n\n');

  List<CanonicalAnchor> get anchors {
    final List<CanonicalAnchor> result = <CanonicalAnchor>[];
    for (final CanonicalSection section in sections) {
      result.add(CanonicalAnchor(
        kind: 'section',
        id: section.id,
        label: section.heading ?? section.role,
      ));
      for (final Map<String, Object?> block in section.blocks) {
        _collectAnchors(block, result);
      }
    }
    return result;
  }

  Map<String, Object?> toJson() => raw;

  static CanonicalLesson? fromJson(Object? value) {
    final Map<String, Object?> json = Parse.map(value);
    if (Parse.integer(json['content_version']) != canonicalContentVersion) {
      return null;
    }
    final List<CanonicalSection> sections =
        Parse.mapList(json['parts']).map(CanonicalSection.fromJson).toList(growable: false);
    if (sections.isEmpty) return null;
    return CanonicalLesson._(
      json,
      sections,
      Parse.mapList(json['source_refs']),
    );
  }
}

void _collectAnchors(Map<String, Object?> block, List<CanonicalAnchor> anchors) {
  final String id = Parse.string(block['id']);
  final String type = Parse.string(block['type']);
  if (id.isEmpty || type.isEmpty) return;
  final Map<String, Object?> data = Parse.map(block['data']);
  anchors.add(CanonicalAnchor(kind: 'block', id: id, label: type));
  if (type == 'list') _listAnchors(Parse.list(data['items']), id, anchors);
  _nestedAnchors(type, data, id, anchors);
  for (final List<Map<String, Object?>> group in _childGroups(type, data)) {
    for (final Map<String, Object?> child in group) {
      _collectAnchors(child, anchors);
    }
  }
}

void _listAnchors(List<Object?> items, String blockId, List<CanonicalAnchor> anchors) {
  for (final Object? value in items) {
    final Map<String, Object?> item = Parse.map(value);
    final String id = Parse.string(item['id']);
    if (id.isEmpty) continue;
    anchors.add(CanonicalAnchor(
      kind: 'list_item',
      id: id,
      blockId: blockId,
      label: _rich(item['text']),
    ));
    _listAnchors(Parse.list(item['children']), blockId, anchors);
  }
}

void _nestedAnchors(
  String type,
  Map<String, Object?> data,
  String blockId,
  List<CanonicalAnchor> anchors,
) {
  void add(String kind, Object? records, String Function(Map<String, Object?>) label) {
    for (final Map<String, Object?> record in Parse.mapList(records)) {
      final String id = Parse.string(record['id']);
      if (id.isEmpty) continue;
      anchors.add(CanonicalAnchor(
        kind: kind,
        id: id,
        blockId: blockId,
        label: label(record),
      ));
    }
  }

  switch (type) {
    case 'glossary':
      add('glossary_entry', data['entries'], (entry) => _rich(entry['term']));
      break;
    case 'footnotes':
      add('footnote', data['notes'], (note) => _rich(note['text']));
      break;
    case 'dialogue':
      add('dialogue_turn', data['turns'], (turn) => _rich(turn['text']));
      break;
    case 'poetry':
      add('poetry_stanza', data['stanzas'], (stanza) {
        final List<Map<String, Object?>> lines = Parse.mapList(stanza['lines']);
        return lines.isEmpty ? '' : _rich(lines.first['first']);
      });
      for (final Map<String, Object?> stanza in Parse.mapList(data['stanzas'])) {
        add('poetry_line', stanza['lines'], (line) =>
            _join(<Object?>[_rich(line['first']), _rich(line['second'])]));
      }
      break;
    case 'annotated_text':
      add('annotation', data['annotations'], (annotation) => _rich(annotation['label']));
      break;
    case 'equation_steps':
      add('equation_step', data['steps'],
          (step) => Parse.stringOrNull(step['reference_label']) ?? Parse.string(step['plain_text']));
      break;
    case 'worked_example':
      add('step', data['steps'], (step) => _rich(step['label']));
      break;
    case 'procedure':
      add('step', data['steps'],
          (step) => _join(<Object?>[step['source_number'], _rich(step['title'])]));
      break;
    case 'table':
      add('table_row', data['rows'], (row) => Parse.list(row['cells'])
          .map((cell) => _rich(cell is Map ? cell['text'] : cell))
          .join(' | '));
      break;
    case 'timeline':
      add('timeline_entry', data['entries'],
          (entry) => _join(<Object?>[entry['source_date_label'], _rich(entry['title'])]));
      break;
    case 'audio':
      add('media_cue', data['cues'], (cue) => _rich(cue['text']));
      break;
    case 'diagram':
      add('diagram_node', data['nodes'], (node) => _rich(node['label']));
      break;
    case 'map':
      add('map_hotspot', data['hotspots'], (hotspot) => _rich(hotspot['label']));
      break;
    case 'chart':
      add('chart_series', data['series'], (series) => _rich(series['label']));
      break;
  }
}

Iterable<List<Map<String, Object?>>> _childGroups(
  String type,
  Map<String, Object?> data,
) sync* {
  if (type == 'callout') yield _blocks(data['blocks']);
  if (type == 'worked_example' || type == 'procedure') {
    for (final String key in <String>[
      'problem',
      'givens',
      'conclusion',
      'check',
      'observations',
    ]) {
      if (data[key] is List) yield _blocks(data[key]);
    }
    for (final Map<String, Object?> step in Parse.mapList(data['steps'])) {
      yield _blocks(step['blocks']);
    }
  }
  if (type == 'layout') {
    yield _blocks(data['primary']);
    yield _blocks(data['secondary']);
  }
  if (type == 'document') yield _blocks(data['transcription']);
  if (type == 'exercise_ref') {
    final Map<String, Object?> task = Parse.map(data['ungraded_task']);
    if (task.isNotEmpty) yield _blocks(task['stimulus']);
  }
}
