/// Ordered rich-content blocks, lesson parts and source references as the
/// shared content contract defines them.
///
/// Storage keeps the server's JSON verbatim (`raw`) so a future field the app
/// does not understand survives a sync. Rendering reads the typed getters.
library;

import '../../../core/utils/parse.dart';
import 'canonical_content.dart';

/// Managed rows carry this prefix; the persisted row — never a caller-supplied
/// flag — decides whether content is the student's own.
const String managedPortablePrefix = 'srv:';

const Set<String> supportedBlockTypes = <String>{
  'text',
  'heading',
  'quote',
  'math',
  'list',
  'table',
  'image',
  'code',
  'callout',
  'glossary',
  'dialogue',
  'footnotes',
  'source_link',
  'layout',
  'poetry',
  'scripture',
  'annotated_text',
  'equation_steps',
  'chemistry',
  'worked_example',
  'procedure',
  'figure',
};

const Set<String> _richFaces = <String>{'front', 'hint', 'back'};

bool isRichFace(String face) => _richFaces.contains(face);

/// The plain text of a rich-text value: either a JSON string or the
/// `{text, runs}` object.
String richPlainText(Object? value) {
  if (value is String) return value;
  if (value is Map) return Parse.string(value['text']);
  return '';
}

String _tableRow(Object? value) {
  if (value is! List) return '';
  return value.map(richPlainText).join(' | ');
}

/// Canonical v2 list markers. Bullets and checklists are drawn by the reader;
/// the alpha sequences give the linear text the same wording a student reads.
const List<String> _arabicAlpha = <String>[
  'أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح', 'ط', 'ي',
  'ك', 'ل', 'م', 'ن', 'س', 'ع', 'ف', 'ص', 'ق', 'ر',
  'ش', 'ت', 'ث', 'خ', 'ذ', 'ض', 'ظ', 'غ',
];

String listMarker(String style, int index, {int start = 1}) {
  final int number = start + index;
  switch (style) {
    case 'decimal':
      return '$number.';
    case 'alpha':
      return '${String.fromCharCode(96 + ((number - 1) % 26) + 1)}.';
    case 'arabic_alpha':
      return '${_arabicAlpha[(number - 1) % _arabicAlpha.length]}.';
    default:
      return '';
  }
}

String _listPlainText(Map<String, Object?> data) {
  final List<Object?> items = Parse.list(data['items']);
  final bool legacyOrdered = Parse.boolean(data['ordered']);
  final String style = Parse.stringOrNull(data['style']) ?? (legacyOrdered ? 'decimal' : 'bullet');
  final int start = Parse.integerOrNull(data['start']) ?? 1;
  final List<String> lines = <String>[];
  void walk(List<Object?> nodes, String prefix) {
    for (int index = 0; index < nodes.length; index += 1) {
      final Object? node = nodes[index];
      final Object? text = node is Map ? node['text'] : node;
      final String marker = listMarker(style, index, start: start);
      final String head = marker.isEmpty ? '•' : marker;
      lines.add('$prefix$head ${richPlainText(text)}');
      if (node is Map) {
        walk(Parse.list(node['children']), '$prefix   ');
      }
    }
  }

  walk(items, '');
  return lines.join('\n');
}

String quoteAttributionText(Object? value) {
  if (value is String) return value.trim();
  if (value is! Map) return '';
  return <String>[
    for (final String key in <String>['author', 'work', 'locator'])
      if (Parse.stringOrNull(value[key])?.trim().isNotEmpty ?? false)
        Parse.stringOrNull(value[key])!.trim(),
  ].join(' · ');
}

/// The readable text of a nested block list, used by callouts and layouts.
String studyBlocksPlainText(Object? value) => StudyBlock.listFromJson(value)
    .map((StudyBlock block) => block.plainText)
    .where((String text) => text.trim().isNotEmpty)
    .join('\n\n');

String _numberRange(int? start, int? end, {String separator = '–'}) {
  if (start == null) return '';
  if (end == null || end <= start) return '$start';
  return '$start$separator$end';
}

/// The citation a scripture block carries: surah and ayah, collection and
/// locator, book and verses, or a named passage. It never invents a reference:
/// only the fields the source supplied are shown.
String scriptureAttributionText(Object? value) {
  if (value is! Map) return '';
  String field(String key) => Parse.string(value[key]).trim();
  final List<String> parts = <String>[];
  if (field('surah_name').isNotEmpty) {
    parts.add(<String>[
      field('surah_name'),
      _numberRange(
        Parse.integerOrNull(value['ayah_start']),
        Parse.integerOrNull(value['ayah_end']),
      ),
    ].where((String part) => part.isNotEmpty).join(' '));
  } else if (field('collection').isNotEmpty) {
    parts.addAll(<String>[
      field('narrator'),
      field('collection'),
      field('locator'),
      field('grading'),
    ].where((String part) => part.isNotEmpty));
  } else if (field('book').isNotEmpty) {
    final String chapter = Parse.string(value['chapter']).trim();
    final String verses = _numberRange(
      Parse.integerOrNull(value['verse_start']),
      Parse.integerOrNull(value['verse_end']),
      separator: '-',
    );
    parts.add(<String>[
      field('book'),
      chapter.isEmpty ? verses : '$chapter${verses.isEmpty ? '' : ':$verses'}',
    ].where((String part) => part.isNotEmpty).join(' '));
  } else {
    parts.addAll(<String>[
      field('source_label'),
      field('locator'),
    ].where((String part) => part.isNotEmpty));
  }
  return parts.join(' · ');
}

String _poetryPlainText(Map<String, Object?> data) {
  final List<String> out = <String>[];
  final String title = richPlainText(data['title']).trim();
  final String author = Parse.string(data['author']).trim();
  final String meter = Parse.string(data['meter']).trim();
  final String rhyme = Parse.string(data['rhyme']).trim();
  final String header = <String>[
    title,
    author,
    <String>[meter, rhyme].where((String part) => part.isNotEmpty).join(' · '),
  ].where((String part) => part.isNotEmpty).join(' — ');
  if (header.isNotEmpty) out.add(header);
  for (final Map<String, Object?> stanza in Parse.mapList(data['stanzas'])) {
    final List<String> lines = <String>[];
    for (final Map<String, Object?> line in Parse.mapList(stanza['lines'])) {
      final String first = richPlainText(line['first']);
      final String second = richPlainText(line['second']);
      final String text = second.isNotEmpty ? '$first — $second' : first;
      if (text.trim().isNotEmpty) lines.add(text);
    }
    if (lines.isNotEmpty) out.add(lines.join('\n'));
  }
  return out.join('\n\n');
}

String _equationStepsPlainText(Map<String, Object?> data) => Parse.mapList(
  data['steps'],
).map((Map<String, Object?> step) {
  final String label = Parse.string(step['reference_label']).trim();
  final String plain = Parse.string(step['plain_text']).trim();
  final String explanation = richPlainText(step['explanation']).trim();
  return <String>[
    label,
    plain,
    explanation,
  ].where((String value) => value.isNotEmpty).join(' — ');
}).join('\n');

String _chemistryPlainText(Map<String, Object?> data) => <String>[
  Parse.string(data['plain_text']).trim(),
  richPlainText(data['conditions_above']).trim(),
  richPlainText(data['conditions_below']).trim(),
].where((String value) => value.isNotEmpty).join(' ');

String _workedExamplePlainText(Map<String, Object?> data) => <String>[
  richPlainText(data['title']).trim(),
  studyBlocksPlainText(data['problem']),
  studyBlocksPlainText(data['givens']),
  Parse.mapList(data['steps'])
      .map((Map<String, Object?> step) => <String>[
            richPlainText(step['label']).trim(),
            studyBlocksPlainText(step['blocks']),
          ].where((String value) => value.isNotEmpty).join(': '))
      .where((String line) => line.isNotEmpty)
      .join('\n'),
  studyBlocksPlainText(data['conclusion']),
  studyBlocksPlainText(data['check']),
].where((String value) => value.isNotEmpty).join('\n\n');

String _procedurePlainText(Map<String, Object?> data) => <String>[
  richPlainText(data['title']).trim(),
  Parse.list(data['materials'])
      .map((Object? material) => richPlainText(material).trim())
      .where((String value) => value.isNotEmpty)
      .join('\n'),
  Parse.mapList(data['steps'])
      .map((Map<String, Object?> step) {
        final String number = Parse.string(step['source_number']).trim();
        return <String>[
          number.isEmpty ? '' : '$number.',
          richPlainText(step['title']).trim(),
          studyBlocksPlainText(step['blocks']),
        ].where((String value) => value.isNotEmpty).join(' ');
      })
      .where((String line) => line.isNotEmpty)
      .join('\n'),
  studyBlocksPlainText(data['observations']),
  studyBlocksPlainText(data['conclusion']),
].where((String value) => value.isNotEmpty).join('\n\n');

class StudyBlock {
  const StudyBlock({
    required this.id,
    required this.type,
    this.role,
    this.data = const <String, Object?>{},
    this.raw = const <String, Object?>{},
  });

  final String id;
  final String type;
  final String? role;
  final Map<String, Object?> data;

  /// The block exactly as it arrived, so unknown fields are not discarded.
  final Map<String, Object?> raw;

  static StudyBlock? fromJson(Object? value) {
    if (value is! Map) return null;
    final Map<String, Object?> json = Parse.map(value);
    final String type = Parse.string(json['type']);
    if (type.isEmpty) return null;
    return StudyBlock(
      id: Parse.string(json['id']),
      type: type,
      role: Parse.stringOrNull(json['role']),
      data: Parse.map(json['data']),
      raw: json,
    );
  }

  static List<StudyBlock> listFromJson(Object? value) {
    if (value is! List) return const <StudyBlock>[];
    return Parse.mapList(
      value,
    ).map(StudyBlock.fromJson).whereType<StudyBlock>().toList(growable: false);
  }

  Map<String, Object?> toJson() {
    if (raw.isNotEmpty) return raw;
    return <String, Object?>{
      'id': id,
      'type': type,
      if (role != null) 'role': role,
      'data': data,
    };
  }

  /// An unknown block may carry essential meaning, so the reader shows an
  /// explicit unsupported state rather than dropping it.
  bool get isSupported => supportedBlockTypes.contains(type);

  String get plainText {
    switch (type) {
      case 'text':
      case 'heading':
        return richPlainText(data['text']);
      case 'quote':
        {
          final String text = richPlainText(data['text']);
          final String attribution = quoteAttributionText(data['attribution']);
          if (attribution.isEmpty) return text;
          return '$text\n— $attribution';
        }
      case 'math':
        final String plain = Parse.string(data['plain_text']).trim();
        return plain.isNotEmpty ? plain : Parse.string(data['tex']);
      case 'list':
        return _listPlainText(data);
      case 'callout':
        {
          final String title = richPlainText(data['title']).trim();
          final String body = studyBlocksPlainText(data['blocks']);
          return <String>[title, body].where((String value) => value.isNotEmpty).join('\n');
        }
      case 'glossary':
        return Parse.mapList(data['entries'])
            .map((Map<String, Object?> entry) => <String>[
                  richPlainText(entry['term']),
                  richPlainText(entry['meaning']),
                ].where((String value) => value.trim().isNotEmpty).join(': '))
            .where((String line) => line.isNotEmpty)
            .join('\n');
      case 'dialogue':
        {
          final Map<String, String> speakers = <String, String>{
            for (final Map<String, Object?> speaker in Parse.mapList(data['speakers']))
              Parse.string(speaker['id']): richPlainText(speaker['label']),
          };
          return Parse.mapList(data['turns'])
              .map((Map<String, Object?> turn) => <String>[
                    speakers[Parse.string(turn['speaker_id'])] ?? '',
                    richPlainText(turn['text']),
                  ].where((String value) => value.trim().isNotEmpty).join(': '))
              .where((String line) => line.isNotEmpty)
              .join('\n');
        }
      case 'footnotes':
        return Parse.mapList(data['notes'])
            .map((Map<String, Object?> note) => <String>[
                  '[${Parse.string(note['label']).trim()}]',
                  richPlainText(note['text']),
                ].where((String value) => value.isNotEmpty).join(' '))
            .join('\n');
      case 'source_link':
        return <String>[
          richPlainText(data['label']),
          richPlainText(data['description']),
        ].where((String value) => value.trim().isNotEmpty).join(' — ');
      case 'layout':
        return <String>[
          richPlainText(data['relationship_label']),
          studyBlocksPlainText(data['primary']),
          studyBlocksPlainText(data['secondary']),
        ].where((String value) => value.trim().isNotEmpty).join('\n\n');
      case 'poetry':
        return _poetryPlainText(data);
      case 'scripture':
        {
          final Map<String, Object?> translation = Parse.map(
            data['translation'],
          );
          return <String>[
            richPlainText(data['text']),
            richPlainText(translation['text']),
            scriptureAttributionText(data['attribution']),
          ].where((String value) => value.trim().isNotEmpty).join('\n');
        }
      case 'annotated_text':
        return <String>[
          richPlainText(data['text']),
          for (final Map<String, Object?> annotation in Parse.mapList(
            data['annotations'],
          ))
            <String>[
              richPlainText(annotation['label']),
              richPlainText(annotation['explanation']),
            ].where((String value) => value.trim().isNotEmpty).join(': '),
        ].where((String value) => value.trim().isNotEmpty).join('\n\n');
      case 'equation_steps':
        return _equationStepsPlainText(data);
      case 'chemistry':
        return _chemistryPlainText(data);
      case 'worked_example':
        return _workedExamplePlainText(data);
      case 'procedure':
        return _procedurePlainText(data);
      case 'table':
        {
          final List<Object?> headers = Parse.list(data['headers']);
          if (headers.isNotEmpty) {
            final List<Object?> rows = Parse.list(data['rows']);
            return <String>[
              _tableRow(headers),
              for (final Object? row in rows) _tableRow(row),
            ].where((String line) => line.isNotEmpty).join('\n');
          }
          // Canonical v2: typed header rows and rows of rich cells.
          final List<String> lines = <String>[
            for (final Object? row in Parse.list(data['header_rows']))
              _tableRow(row is List ? row.map((Object? cell) => cell is Map ? cell['text'] : cell).toList() : row),
            for (final Object? row in Parse.list(data['rows']))
              _tableRow(row is Map ? Parse.list(row['cells']).map((Object? cell) => cell is Map ? cell['text'] : cell).toList() : row),
          ];
          return lines.where((String line) => line.isNotEmpty).join('\n');
        }
      case 'image':
        {
          final List<String> lines = <String>[
            richPlainText(data['caption']),
            Parse.string(data['alt']),
          ].where((String value) => value.trim().isNotEmpty).toList();
          return lines.join('\n');
        }
      case 'code':
        return Parse.string(data['code']);
      default:
        // Figures, charts, maps, timelines, media transcripts and documents
        // read through the shared canonical projection, so search and print
        // reach every supported form.
        return canonicalBlockPlainText(raw.isNotEmpty ? raw : toJson());
    }
  }
}

/// Old cards stored three strings. They adapt into one plain block per face on
/// read; nothing in the database is rewritten.
List<StudyBlock> legacyBlocks(
  String? text, {
  required String face,
  required String cardId,
}) {
  final String value = text ?? '';
  if (value.trim().isEmpty) return const <StudyBlock>[];
  return <StudyBlock>[
    StudyBlock(
      id: '$cardId-$face-legacy',
      type: 'text',
      role: face == 'front'
          ? 'prompt'
          : face == 'hint'
          ? 'hint'
          : 'answer',
      data: <String, Object?>{'text': value},
    ),
  ];
}

List<StudyBlock> displayBlocks(
  List<StudyBlock> blocks,
  String? legacyText, {
  required String face,
  required String cardId,
}) => blocks.isNotEmpty
    ? blocks
    : legacyBlocks(legacyText, face: face, cardId: cardId);

class LessonPart {
  const LessonPart({
    required this.id,
    required this.role,
    this.heading,
    this.kinds = const <String>[],
    this.pageStart,
    this.pageEnd,
    this.blocks = const <StudyBlock>[],
    this.raw = const <String, Object?>{},
  });

  final String id;
  final String role;
  final String? heading;
  final List<String> kinds;
  final int? pageStart;
  final int? pageEnd;
  final List<StudyBlock> blocks;
  final Map<String, Object?> raw;

  static LessonPart? fromJson(Object? value) {
    if (value is! Map) return null;
    final Map<String, Object?> json = Parse.map(value);
    final String id = Parse.string(json['id']);
    if (id.isEmpty) return null;
    return LessonPart(
      id: id,
      role: Parse.string(json['role']),
      heading: Parse.stringOrNull(json['heading']),
      kinds: Parse.stringList(json['kinds']),
      pageStart: Parse.integerOrNull(json['page_start']),
      pageEnd: Parse.integerOrNull(json['page_end']),
      blocks: StudyBlock.listFromJson(json['blocks']),
      raw: json,
    );
  }

  static List<LessonPart> listFromJson(Object? value) {
    if (value is! List) return const <LessonPart>[];
    return Parse.mapList(
      value,
    ).map(LessonPart.fromJson).whereType<LessonPart>().toList(growable: false);
  }

  Map<String, Object?> toJson() {
    if (raw.isNotEmpty) return raw;
    return <String, Object?>{
      'id': id,
      'role': role,
      if (heading != null) 'heading': heading,
      if (kinds.isNotEmpty) 'kinds': kinds,
      if (pageStart != null) 'page_start': pageStart,
      if (pageEnd != null) 'page_end': pageEnd,
      'blocks': <Map<String, Object?>>[
        for (final StudyBlock block in blocks) block.toJson(),
      ],
    };
  }
}

/// A card's citation of a lesson, part, asset or manual quote. Unknown fields
/// stay in [raw].
class SourceRef {
  const SourceRef(this.raw);

  final Map<String, Object?> raw;

  static SourceRef? fromJson(Object? value) {
    if (value is! Map) return null;
    return SourceRef(Parse.map(value));
  }

  static List<SourceRef> listFromJson(Object? value) {
    if (value is! List) return const <SourceRef>[];
    return Parse.mapList(value).map(SourceRef.new).toList(growable: false);
  }

  String get id => Parse.string(raw['id']);
  String get origin => Parse.string(raw['origin']);
  String? get subjectId => Parse.stringOrNull(raw['subject_id']);
  String? get lessonId => Parse.stringOrNull(raw['lesson_id']);
  String? get partId => Parse.stringOrNull(raw['part_id']);
  List<String> get blockIds => Parse.stringList(raw['block_ids']);
  String? get chunkId => Parse.stringOrNull(raw['chunk_id']);
  String? get relation => Parse.stringOrNull(raw['relation']);
  String? get quote => Parse.stringOrNull(raw['quote']);
  String? get assetId => Parse.stringOrNull(raw['asset_id']);
  int? get pageStart => Parse.integerOrNull(raw['page_start']);
  int? get pageEnd => Parse.integerOrNull(raw['page_end']);
  int get lessonRevision => Parse.integer(raw['lesson_revision']);

  Map<String, Object?> toJson() => raw;
}
