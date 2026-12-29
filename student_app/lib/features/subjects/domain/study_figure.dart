/// A central drawing stored with the school library, addressed by subject and
/// figure key. Lesson text, exam questions, stimuli and card faces point at a
/// figure with the `[[fig:key]]` token; the figure itself is delivered twice:
/// once with the library (persisted for offline reading) and once with an exam
/// paper, so a token never renders without its drawing.
library;

import '../../../core/utils/parse.dart';

/// The only accepted token form. The closing `]]` is required, so a half-typed
/// token in a lesson draft is never mistaken for a figure reference.
final RegExp figureTokenPattern = RegExp(
  r'\[\[\s*fig\s*:\s*([^\]\n]{1,80}?)\s*\]\]',
  caseSensitive: false,
);

bool hasFigureToken(String text) => figureTokenPattern.hasMatch(text);

/// One token occurrence: either a figure key or a run of plain text.
class FigureTokenPart {
  const FigureTokenPart.text(this.text) : key = null;
  const FigureTokenPart.figure(this.key) : text = '';

  final String? key;
  final String text;

  bool get isFigure => key != null;
}

List<FigureTokenPart> splitFigureTokens(String text) {
  final List<FigureTokenPart> parts = <FigureTokenPart>[];
  int cursor = 0;
  for (final RegExpMatch match in figureTokenPattern.allMatches(text)) {
    if (match.start > cursor) {
      parts.add(FigureTokenPart.text(text.substring(cursor, match.start)));
    }
    final String key = (match.group(1) ?? '').trim();
    if (key.isNotEmpty) parts.add(FigureTokenPart.figure(key));
    cursor = match.end;
  }
  if (cursor < text.length) parts.add(FigureTokenPart.text(text.substring(cursor)));
  return parts;
}

Set<String> figureKeysInText(Iterable<String> texts) {
  final Set<String> keys = <String>{};
  for (final String text in texts) {
    for (final RegExpMatch match in figureTokenPattern.allMatches(text)) {
      final String key = (match.group(1) ?? '').trim();
      if (key.isNotEmpty) keys.add(key);
    }
  }
  return keys;
}

const Set<String> figureFormats = <String>{'svg', 'html', 'interactive'};
const Set<String> figureDisplays = <String>{'full', 'inline', 'zoomable'};

/// The stored half of one figure: sanitised markup plus its accessible labels.
/// A metadata-only or unknown shape parses to null rather than an empty figure.
class StudyFigure {
  const StudyFigure({
    required this.key,
    required this.format,
    required this.content,
    this.subject = '',
    this.title,
    this.altText,
    this.caption,
    this.display = 'full',
    this.contentVersion = 1,
    this.targets = const <String, Object?>{},
  });

  final String key;
  final String subject;
  final String format;
  final String content;
  final String? title;
  final String? altText;
  final String? caption;
  final String display;
  final int contentVersion;
  final Map<String, Object?> targets;

  bool get isInteractive => format == 'interactive';

  /// The label a screen reader reads instead of the drawing.
  String get accessibleLabel {
    final String alt = altText?.trim() ?? '';
    if (alt.isNotEmpty) return alt;
    final String heading = title?.trim() ?? '';
    return heading.isNotEmpty ? heading : key;
  }

  static StudyFigure? fromJson(Object? value) {
    if (value is! Map) return null;
    final Map<String, Object?> json = Parse.map(value);
    final String key = Parse.string(json['figure_key']).trim();
    final String content = Parse.string(json['content']);
    if (key.isEmpty || content.trim().isEmpty) return null;
    final String format = Parse.string(json['format'], fallback: 'svg');
    return StudyFigure(
      key: key,
      subject: Parse.string(json['subject']),
      format: figureFormats.contains(format) ? format : 'svg',
      content: content,
      title: Parse.stringOrNull(json['title']),
      altText: Parse.stringOrNull(json['alt_text']),
      caption: Parse.stringOrNull(json['caption']),
      display: Parse.string(json['display'], fallback: 'full'),
      contentVersion: Parse.integer(json['content_version'], fallback: 1),
      targets: Parse.map(json['targets']),
    );
  }

  static List<StudyFigure> listFromJson(Object? value) => Parse.mapList(
    value,
  ).map(StudyFigure.fromJson).whereType<StudyFigure>().toList(growable: false);

  static Map<String, StudyFigure> mapFromJson(Object? value) =>
      <String, StudyFigure>{
        for (final StudyFigure figure in listFromJson(value)) figure.key: figure,
      };

  bool sameContent(StudyFigure other) =>
      format == other.format &&
      content == other.content &&
      title == other.title &&
      altText == other.altText &&
      caption == other.caption &&
      display == other.display &&
      contentVersion == other.contentVersion;

  /// The wire shape, reused when a payload is written to the offline cache.
  Map<String, Object?> toJson() => <String, Object?>{
    'figure_key': key,
    'subject': subject,
    'format': format,
    'content': content,
    'title': title,
    'alt_text': altText,
    'caption': caption,
    'display': display,
    'content_version': contentVersion,
    'targets': targets,
  };
}
