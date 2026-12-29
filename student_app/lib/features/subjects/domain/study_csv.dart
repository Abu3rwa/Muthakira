/// CSV parsing layer: the column contract, record splitting with physical line
/// numbers, and typed rows. Nothing here touches the database or the UI.
///
/// A missing optional column and a present-but-empty one mean different things
/// (keep vs clear), so cells are kept as nullable values and never collapsed to
/// the empty string.
library;

import 'dart:convert';

import '../../../core/utils/digits.dart';

const int csvMaxFileBytes = 2 * 1024 * 1024;
const int csvMaxDataRows = 5000;
const int csvMaxSubjectName = 120;
const int csvMaxTitle = 300;
const int csvMaxExternalId = 160;
const int csvMaxContent = 100000;
const int csvMaxDescription = 5000;
const int csvMaxTagEntries = 30;
const int csvMaxTagLength = 100;
const int csvMaxPage = 100000;
const int csvSchemaVersion = 2;

/// The reversible spreadsheet-safety convention: canonical exports prefix every
/// escaped free-text cell with one apostrophe so a spreadsheet never evaluates
/// textbook prose as a formula, and the importer removes exactly one.
const String csvEscapeMarker = 'apostrophe_v1';

enum CsvIssueCode {
  emptyFile,
  headerOnly,
  missingHeader,
  duplicateHeader,
  unknownHeader,
  raggedRow,
  tooManyRows,
  missingValue,
  badNumber,
  badBoolean,
  badJson,
  pageOrder,
  pageBeyondBook,
  pageBeyondChapter,
  pageBeyondLesson,
  textTooLong,
  tooManyTags,
  duplicateRow,
  duplicateExternalId,
  conflictingMetadata,
  identityAmbiguous,
  unsupportedClassLevel,
  unsupportedLanguage,
  unknownSegmentPage,
  segmentTextConflict,
  defaultApplied,
  boundId,
  unknownParent,
}

class CsvIssue {
  const CsvIssue({
    required this.code,
    required this.field,
    required this.lineStart,
    this.lineEnd,
    this.value = '',
    this.note = '',
  });

  final CsvIssueCode code;
  final String field;
  final int lineStart;
  final int? lineEnd;
  final String value;
  final String note;

  int get lineCount => (lineEnd ?? lineStart) - lineStart + 1;
}

enum ImportKind { book, cards }

enum _FieldKind {
  text,
  longText,
  title,
  externalId,
  integer,
  boolean,
  list,
  segments,
}

class _Column {
  const _Column(
    this.canonical,
    this.aliases,
    this.kind, {
    this.escaped = false,
  });

  final String canonical;
  final List<String> aliases;
  final _FieldKind kind;

  /// Free-text columns receive the apostrophe escape on canonical exports.
  final bool escaped;
}

const List<_Column> _bookColumns = <_Column>[
  _Column('schema_version', <String>['schema_version'], _FieldKind.integer),
  _Column('row_kind', <String>['row_kind', 'kind'], _FieldKind.text),
  _Column('text_escape', <String>['text_escape'], _FieldKind.text),
  _Column(
    'subject',
    <String>['subject', 'material', 'المادة'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('subject_external_id', <String>[
    'subject_external_id',
  ], _FieldKind.externalId),
  _Column('class_level', <String>[
    'class_level',
    'class',
    'grade',
    'الصف',
    'المستوى',
  ], _FieldKind.text),
  _Column(
    'stream',
    <String>['stream', 'المسار', 'الشعبة'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column('language', <String>['language', 'اللغة'], _FieldKind.text),
  _Column(
    'book_title',
    <String>['book_title', 'book', 'الكتاب', 'عنوان_الكتاب'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('book_external_id', <String>[
    'book_external_id',
  ], _FieldKind.externalId),
  _Column(
    'book_author',
    <String>['book_author', 'author', 'المؤلف'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column(
    'book_edition',
    <String>['book_edition', 'edition', 'الطبعة'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column(
    'book_publisher',
    <String>['book_publisher', 'publisher', 'الناشر'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column('book_year', <String>[
    'book_year',
    'year',
    'السنة',
    'عام_النشر',
  ], _FieldKind.integer),
  _Column('book_total_pages', <String>[
    'book_total_pages',
    'total_pages',
    'عدد_الصفحات',
    'صفحات_الكتاب',
  ], _FieldKind.integer),
  _Column('unit', <String>['unit', 'الوحدة'], _FieldKind.title, escaped: true),
  _Column('unit_external_id', <String>[
    'unit_external_id',
  ], _FieldKind.externalId),
  _Column('unit_order', <String>[
    'unit_order',
    'unit_no',
    'ترتيب_الوحدة',
  ], _FieldKind.integer),
  _Column(
    'unit_description',
    <String>['unit_description', 'وصف_الوحدة'],
    _FieldKind.longText,
    escaped: true,
  ),
  _Column(
    'chapter',
    <String>['chapter', 'الفصل'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('chapter_external_id', <String>[
    'chapter_external_id',
  ], _FieldKind.externalId),
  _Column('chapter_order', <String>[
    'chapter_order',
    'chapter_no',
    'ترتيب_الفصل',
  ], _FieldKind.integer),
  _Column('chapter_implicit', <String>['chapter_implicit'], _FieldKind.boolean),
  _Column('chapter_page_start', <String>[
    'chapter_page_start',
    'chapter_from',
  ], _FieldKind.integer),
  _Column('chapter_page_end', <String>[
    'chapter_page_end',
    'chapter_to',
  ], _FieldKind.integer),
  _Column(
    'lesson',
    <String>['lesson', 'title', 'الدرس', 'عنوان_الدرس'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('lesson_external_id', <String>[
    'lesson_external_id',
    'external_id',
    'id',
    'المعرف',
  ], _FieldKind.externalId),
  _Column('lesson_order', <String>[
    'lesson_order',
    'lesson_no',
    'ترتيب_الدرس',
  ], _FieldKind.integer),
  _Column('page_start', <String>[
    'page_start',
    'page_from',
    'pages_from',
    'من_صفحة',
    'الصفحة_من',
    'page',
  ], _FieldKind.integer),
  _Column('page_end', <String>[
    'page_end',
    'page_to',
    'pages_to',
    'إلى_صفحة',
    'الصفحة_إلى',
  ], _FieldKind.integer),
  _Column(
    'content',
    <String>['content', 'text', 'المحتوى', 'النص'],
    _FieldKind.longText,
    escaped: true,
  ),
  _Column(
    'topic_keys',
    <String>['topic_keys', 'topics', 'الوسوم', 'مفاتيح_الموضوعات'],
    _FieldKind.list,
    escaped: true,
  ),
  _Column(
    'page_segments_json',
    <String>['page_segments_json'],
    _FieldKind.segments,
    escaped: true,
  ),
];

const List<_Column> _cardColumns = <_Column>[
  _Column('schema_version', <String>['schema_version'], _FieldKind.integer),
  _Column('text_escape', <String>['text_escape'], _FieldKind.text),
  _Column(
    'subject',
    <String>['subject', 'المادة'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('subject_external_id', <String>[
    'subject_external_id',
  ], _FieldKind.externalId),
  _Column('class_level', <String>[
    'class_level',
    'class',
    'grade',
    'الصف',
    'المستوى',
  ], _FieldKind.text),
  _Column(
    'stream',
    <String>['stream', 'المسار', 'الشعبة'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column('language', <String>['language', 'اللغة'], _FieldKind.text),
  _Column(
    'book_title',
    <String>['book_title', 'book', 'الكتاب'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('book_external_id', <String>[
    'book_external_id',
  ], _FieldKind.externalId),
  _Column(
    'book_edition',
    <String>['book_edition', 'edition', 'الطبعة'],
    _FieldKind.text,
    escaped: true,
  ),
  _Column('unit', <String>['unit', 'الوحدة'], _FieldKind.title, escaped: true),
  _Column('unit_external_id', <String>[
    'unit_external_id',
  ], _FieldKind.externalId),
  _Column(
    'chapter',
    <String>['chapter', 'الفصل'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('chapter_external_id', <String>[
    'chapter_external_id',
  ], _FieldKind.externalId),
  _Column(
    'lesson',
    <String>['lesson', 'title', 'الدرس'],
    _FieldKind.title,
    escaped: true,
  ),
  _Column('lesson_external_id', <String>[
    'lesson_external_id',
    'external_id',
    'id',
    'المعرف',
  ], _FieldKind.externalId),
  _Column(
    'front',
    <String>['front', 'question', 'السؤال', 'الوجه', 'الأمام'],
    _FieldKind.longText,
    escaped: true,
  ),
  _Column(
    'back',
    <String>['back', 'answer', 'الجواب', 'الإجابة', 'الخلف'],
    _FieldKind.longText,
    escaped: true,
  ),
  _Column(
    'hint',
    <String>['hint', 'تلميح'],
    _FieldKind.longText,
    escaped: true,
  ),
  _Column('tags', <String>['tags', 'الوسوم'], _FieldKind.list, escaped: true),
  _Column('card_external_id', <String>[
    'card_external_id',
    'external_id',
    'id',
    'المعرف',
  ], _FieldKind.externalId),
  _Column('source', <String>['source'], _FieldKind.text),
];

List<_Column> _columnsFor(ImportKind kind) =>
    kind == ImportKind.book ? _bookColumns : _cardColumns;

_Column? _findColumn(ImportKind kind, String label) {
  for (final _Column column in _columnsFor(kind)) {
    if (column.aliases.contains(label)) return column;
  }
  return null;
}

List<String> _requiredFor(ImportKind kind) => kind == ImportKind.book
    ? <String>['subject', 'book_title', 'unit', 'lesson']
    : <String>['subject', 'front', 'back'];

/// Lower-cases Latin text, trims and folds spaces/hyphens into underscores so
/// `Page Start`, `page-start` and `page_start` all resolve to one column.
String normaliseHeader(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[\s\-]+'), '_')
    .replaceAll(RegExp('_+'), '_');

class CsvCell {
  const CsvCell({required this.present, required this.raw});

  /// `false` means the file had no such column at all: an update keeps the
  /// stored value. `true` with an empty `raw` means the student cleared it.
  final bool present;
  final String raw;

  bool get isBlank => raw.trim().isEmpty;
  String? get trimmedOrNull => isBlank ? null : raw.trim();
}

const CsvCell _absent = CsvCell(present: false, raw: '');

class CsvRow {
  CsvRow({required this.lineStart, required this.lineEnd, required this.cells});

  final int lineStart;
  final int lineEnd;
  final Map<String, CsvCell> cells;

  CsvCell cell(String canonical) => cells[canonical] ?? _absent;

  String? text(String canonical) => cell(canonical).trimmedOrNull;

  bool isPresent(String canonical) => cell(canonical).present;

  bool get isCompletelyBlank =>
      cells.values.every((CsvCell value) => !value.present || value.isBlank);
}

class CsvDocument {
  const CsvDocument({
    required this.kind,
    required this.headerLine,
    required this.rows,
    required this.canonicalHeaders,
    required this.unknownHeaders,
    required this.duplicateHeaders,
    required this.escapeMarker,
    required this.declaredSchemaVersion,
  });

  final ImportKind kind;
  final int headerLine;
  final List<CsvRow> rows;

  /// canonical name -> the header label actually used, for error messages.
  final Map<String, String> canonicalHeaders;
  final List<String> unknownHeaders;
  final List<String> duplicateHeaders;
  final String? escapeMarker;
  final int? declaredSchemaVersion;

  bool get usesTextEscape => escapeMarker == csvEscapeMarker;

  String? headerLabel(String canonical) => canonicalHeaders[canonical];
}

class CsvParseException implements Exception {
  const CsvParseException(this.issues);

  final List<CsvIssue> issues;
}

/// Splits a CSV document into typed rows and reports structural problems.
///
/// Line numbers come out of the scanner itself rather than being guessed from
/// the parsed values afterwards, so a lesson body that spans six physical
/// lines reports the span it really occupies instead of being blamed on one.
CsvDocument parseCsvDocument({required String text, required ImportKind kind}) {
  // Spreadsheets write a byte order mark; comparing the code unit keeps the
  // source free of an invisible character.
  final bool hasBom = text.isNotEmpty && text.codeUnitAt(0) == 0xFEFF;
  String body = hasBom ? text.substring(1) : text;
  // Normalised once, up front: the scanner below treats LF as the record
  // separator and the original endings are not meaningful for study content.
  body = body.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  if (body.trim().isEmpty) {
    throw const CsvParseException(<CsvIssue>[
      CsvIssue(code: CsvIssueCode.emptyFile, field: '', lineStart: 1),
    ]);
  }

  final List<_Record> records = _scanRecords(body);
  int headerIndex = -1;
  for (int index = 0; index < records.length; index += 1) {
    if (records[index].fields.any((String field) => field.trim().isNotEmpty)) {
      headerIndex = index;
      break;
    }
  }
  if (headerIndex < 0) {
    throw const CsvParseException(<CsvIssue>[
      CsvIssue(code: CsvIssueCode.emptyFile, field: '', lineStart: 1),
    ]);
  }

  final _Record headerRecord = records[headerIndex];
  final List<String> headers = headerRecord.fields;
  final List<String> headerLabels = headers
      .map(normaliseHeader)
      .toList(growable: false);
  if (headerLabels.every((String label) => label.isEmpty)) {
    throw CsvParseException(<CsvIssue>[
      CsvIssue(
        code: CsvIssueCode.emptyFile,
        field: '',
        lineStart: headerRecord.lineStart,
      ),
    ]);
  }

  final Map<String, String> canonical = <String, String>{};
  final Map<int, String> indexToCanonical = <int, String>{};
  final List<String> unknown = <String>[];
  final List<String> duplicates = <String>[];
  for (int index = 0; index < headerLabels.length; index += 1) {
    final String label = headerLabels[index];
    final _Column? match = _findColumn(kind, label);
    if (match == null) {
      if (label.isNotEmpty) unknown.add(headers[index].trim());
      continue;
    }
    if (canonical.containsKey(match.canonical)) {
      duplicates.add(headers[index].trim());
      continue;
    }
    canonical[match.canonical] = headers[index].trim();
    indexToCanonical[index] = match.canonical;
  }

  final List<CsvIssue> issues = <CsvIssue>[];
  if (duplicates.isNotEmpty) {
    issues.add(
      CsvIssue(
        code: CsvIssueCode.duplicateHeader,
        field: duplicates.join(','),
        lineStart: headerRecord.lineStart,
        lineEnd: headerRecord.lineEnd,
      ),
    );
  }
  for (final String name in _requiredFor(kind)) {
    if (!canonical.containsKey(name)) {
      issues.add(
        CsvIssue(
          code: CsvIssueCode.missingHeader,
          field: name,
          lineStart: headerRecord.lineStart,
        ),
      );
    }
  }

  final List<CsvRow> rows = <CsvRow>[];
  for (int index = headerIndex + 1; index < records.length; index += 1) {
    final _Record record = records[index];
    if (record.fields.every((String field) => field.trim().isEmpty)) continue;
    final Map<String, CsvCell> cells = <String, CsvCell>{};
    for (int column = 0; column < record.fields.length; column += 1) {
      final String? name = indexToCanonical[column];
      if (name == null) continue;
      cells[name] = CsvCell(present: true, raw: record.fields[column]);
    }
    if (record.fields.length != headers.length) {
      issues.add(
        CsvIssue(
          code: CsvIssueCode.raggedRow,
          field: '',
          lineStart: record.lineStart,
          lineEnd: record.lineEnd,
          value: '${record.fields.length}',
          note: '${headers.length}',
        ),
      );
    }
    rows.add(
      CsvRow(
        lineStart: record.lineStart,
        lineEnd: record.lineEnd,
        cells: cells,
      ),
    );
  }

  if (rows.isEmpty) {
    throw const CsvParseException(<CsvIssue>[
      CsvIssue(code: CsvIssueCode.headerOnly, field: '', lineStart: 1),
    ]);
  }
  if (rows.length > csvMaxDataRows) {
    issues.add(
      CsvIssue(
        code: CsvIssueCode.tooManyRows,
        field: '',
        lineStart: rows.first.lineStart,
        lineEnd: rows.last.lineEnd,
        value: '${rows.length}',
        note: '$csvMaxDataRows',
      ),
    );
  }

  if (issues.isNotEmpty) throw CsvParseException(issues);

  final String? marker = canonical.containsKey('text_escape')
      ? rows.first.text('text_escape')
      : null;
  final String? version = canonical.containsKey('schema_version')
      ? rows.first.text('schema_version')
      : null;

  return CsvDocument(
    kind: kind,
    headerLine: headerRecord.lineStart,
    rows: rows,
    canonicalHeaders: canonical,
    unknownHeaders: unknown,
    duplicateHeaders: duplicates,
    escapeMarker: marker,
    declaredSchemaVersion: int.tryParse(version ?? ''),
  );
}

class _Record {
  const _Record({
    required this.fields,
    required this.lineStart,
    required this.lineEnd,
  });

  final List<String> fields;
  final int lineStart;
  final int lineEnd;
}

const int _quote = 0x22;
const int _comma = 0x2C;
const int _lf = 0x0A;

/// RFC-4180 scanning with one deliberate leniency: a bare quote inside an
/// unquoted field is kept as text instead of failing the whole file.
///
/// A quote that is never closed is fatal — continuing would silently swallow
/// the rest of the file into one giant cell.
List<_Record> _scanRecords(String body) {
  final List<_Record> records = <_Record>[];
  final List<String> fields = <String>[];
  final StringBuffer field = StringBuffer();
  int physical = 1;
  int recordStart = 1;
  bool inQuotes = false;
  bool sawContent = false;

  void endField() {
    fields.add(field.toString());
    field.clear();
  }

  void endRecord(int lineEnd) {
    endField();
    records.add(
      _Record(
        fields: List<String>.from(fields),
        lineStart: recordStart,
        lineEnd: lineEnd,
      ),
    );
    fields.clear();
    sawContent = false;
    recordStart = lineEnd + 1;
  }

  for (int index = 0; index < body.length; index += 1) {
    final int unit = body.codeUnitAt(index);
    if (inQuotes) {
      if (unit == _quote) {
        if (index + 1 < body.length && body.codeUnitAt(index + 1) == _quote) {
          field.write('"');
          index += 1;
          continue;
        }
        inQuotes = false;
        continue;
      }
      if (unit == _lf) physical += 1;
      field.writeCharCode(unit);
      continue;
    }
    switch (unit) {
      case _quote:
        if (field.isEmpty) {
          inQuotes = true;
          sawContent = true;
        } else {
          field.write('"');
        }
      case _comma:
        endField();
        sawContent = true;
      case _lf:
        endRecord(physical);
        physical += 1;
      default:
        field.writeCharCode(unit);
        sawContent = true;
    }
  }

  if (inQuotes) {
    throw CsvParseException(<CsvIssue>[
      CsvIssue(
        code: CsvIssueCode.raggedRow,
        field: '',
        lineStart: recordStart,
        lineEnd: physical,
        note: 'unterminated quote',
      ),
    ]);
  }
  if (sawContent || field.isNotEmpty || fields.isNotEmpty) endRecord(physical);
  return records;
}

/// Removes the export escape marker from free-text values.
String unescapeCell(CsvDocument document, String canonical, String raw) {
  if (!document.usesTextEscape) return raw;
  final _Column? column = _findColumn(document.kind, canonical);
  if (column == null || !column.escaped) return raw;
  return raw.startsWith("'") ? raw.substring(1) : raw;
}

String? readText(
  CsvDocument document,
  CsvRow row,
  String canonical, {
  List<CsvIssue>? issues,
  int? maxLength,
}) {
  final CsvCell cell = row.cell(canonical);
  if (!cell.present) return null;
  final String trimmed = unescapeCell(document, canonical, cell.raw).trim();
  if (trimmed.isEmpty) return null;
  if (maxLength != null && trimmed.runes.length > maxLength) {
    issues?.add(
      CsvIssue(
        code: CsvIssueCode.textTooLong,
        field: document.headerLabel(canonical) ?? canonical,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
        value: '${trimmed.runes.length}',
        note: '$maxLength',
      ),
    );
    // Reported, not truncated: cutting a lesson body in half would keep the
    // import "successful" while quietly losing what the student typed.
    return trimmed;
  }
  return trimmed;
}

bool _isBlankCell(CsvRow row, String canonical) =>
    !row.cell(canonical).present || row.cell(canonical).isBlank;

int? readInteger(
  CsvDocument document,
  CsvRow row,
  String canonical, {
  List<CsvIssue>? issues,
  int minimum = 0,
  int maximum = csvMaxPage,
}) {
  final CsvCell cell = row.cell(canonical);
  if (!cell.present || cell.isBlank) return null;
  final String raw = toWesternDigits(
    cell.raw.trim(),
  ).replaceAll(RegExp(r'[\s,٬]'), '');
  final int? value = int.tryParse(raw);
  if (value == null || value < minimum || value > maximum) {
    issues?.add(
      CsvIssue(
        code: CsvIssueCode.badNumber,
        field: document.headerLabel(canonical) ?? canonical,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
        value: cell.raw.trim(),
        note: '$minimum..$maximum',
      ),
    );
    return null;
  }
  return value;
}

/// Distinguishes "absent" (null) from "cleared" (false) from "true".
bool? readBoolean(
  CsvDocument document,
  CsvRow row,
  String canonical, {
  List<CsvIssue>? issues,
}) {
  final CsvCell cell = row.cell(canonical);
  if (!cell.present) return null;
  final String raw = cell.raw.trim().toLowerCase();
  if (raw.isEmpty) return false;
  switch (raw) {
    case '1':
    case 'true':
    case 'yes':
      return true;
    case '0':
    case 'false':
    case 'no':
      return false;
    default:
      issues?.add(
        CsvIssue(
          code: CsvIssueCode.badBoolean,
          field: document.headerLabel(canonical) ?? canonical,
          lineStart: row.lineStart,
          lineEnd: row.lineEnd,
          value: raw,
        ),
      );
      return null;
  }
}

String readRequiredText(
  CsvDocument document,
  CsvRow row,
  String canonical,
  List<CsvIssue> issues, {
  int maxLength = csvMaxTitle,
}) {
  if (_isBlankCell(row, canonical)) {
    issues.add(
      CsvIssue(
        code: CsvIssueCode.missingValue,
        field: document.headerLabel(canonical) ?? canonical,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
      ),
    );
    return '';
  }
  return readText(
        document,
        row,
        canonical,
        issues: issues,
        maxLength: maxLength,
      ) ??
      '';
}

/// JSON arrays are the canonical encoding; the legacy separators stay readable
/// so hand-built files keep working.
List<String> readList(
  CsvDocument document,
  CsvRow row,
  String canonical, {
  List<CsvIssue>? issues,
}) {
  final CsvCell cell = row.cell(canonical);
  if (!cell.present || cell.isBlank) return const <String>[];
  final String raw = unescapeCell(document, canonical, cell.raw).trim();
  List<String> items;
  if (raw.startsWith('[')) {
    final Object? decoded = _decodeJson(raw);
    if (decoded is List) {
      items = decoded
          .map((Object? item) => item.toString())
          .toList(growable: false);
    } else {
      issues?.add(
        CsvIssue(
          code: CsvIssueCode.badJson,
          field: document.headerLabel(canonical) ?? canonical,
          lineStart: row.lineStart,
          lineEnd: row.lineEnd,
        ),
      );
      return const <String>[];
    }
  } else {
    items = raw.split(RegExp(r'\|\||;;|\|'));
  }
  final List<String> cleaned = items
      .map((String item) => item.trim())
      .where((String item) => item.isNotEmpty)
      .toList(growable: false);
  for (final String item in cleaned) {
    if (item.runes.length > csvMaxTagLength) {
      issues?.add(
        CsvIssue(
          code: CsvIssueCode.textTooLong,
          field: document.headerLabel(canonical) ?? canonical,
          lineStart: row.lineStart,
          lineEnd: row.lineEnd,
          value: '${item.runes.length}',
          note: '$csvMaxTagLength',
        ),
      );
    }
  }
  if (cleaned.length > csvMaxTagEntries) {
    issues?.add(
      CsvIssue(
        code: CsvIssueCode.tooManyTags,
        field: document.headerLabel(canonical) ?? canonical,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
        value: '${cleaned.length}',
        note: '$csvMaxTagEntries',
      ),
    );
  }
  return cleaned;
}

Object? _decodeJson(String raw) {
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}

/// Optional page-by-page transcription. Pages must be unique, ordered and each
/// carry text, otherwise a citation could not honestly name one page.
List<ImportedPageSegment> readSegments(
  CsvDocument document,
  CsvRow row,
  String canonical, {
  List<CsvIssue>? issues,
}) {
  final CsvCell cell = row.cell(canonical);
  if (!cell.present || cell.isBlank) return const <ImportedPageSegment>[];
  final Object? decoded = _decodeJson(
    unescapeCell(document, canonical, cell.raw).trim(),
  );
  if (decoded is! List) {
    issues?.add(
      CsvIssue(
        code: CsvIssueCode.badJson,
        field: document.headerLabel(canonical) ?? canonical,
        lineStart: row.lineStart,
        lineEnd: row.lineEnd,
      ),
    );
    return const <ImportedPageSegment>[];
  }
  final List<ImportedPageSegment> segments = <ImportedPageSegment>[];
  for (final Object? entry in decoded) {
    if (entry is! Map) {
      issues?.add(
        CsvIssue(
          code: CsvIssueCode.badJson,
          field: document.headerLabel(canonical) ?? canonical,
          lineStart: row.lineStart,
          lineEnd: row.lineEnd,
        ),
      );
      continue;
    }
    final Object? page = entry['page'];
    final Object? text = entry['text'];
    final int? pageNumber = page is num
        ? page.round()
        : int.tryParse(toWesternDigits('${page ?? ''}').trim());
    if (pageNumber == null ||
        pageNumber < 1 ||
        text is! String ||
        text.trim().isEmpty) {
      issues?.add(
        CsvIssue(
          code: CsvIssueCode.unknownSegmentPage,
          field: document.headerLabel(canonical) ?? canonical,
          lineStart: row.lineStart,
          lineEnd: row.lineEnd,
          value: '$page',
        ),
      );
      continue;
    }
    segments.add(ImportedPageSegment(page: pageNumber, text: text.trim()));
  }
  segments.sort(
    (ImportedPageSegment a, ImportedPageSegment b) => a.page.compareTo(b.page),
  );
  return segments;
}

class ImportedPageSegment {
  const ImportedPageSegment({required this.page, required this.text});

  final int page;
  final String text;
}

/// Every column a canonical export writes, in canonical order.
List<String> exportColumns(ImportKind kind) => _columnsFor(
  kind,
).map((_Column column) => column.canonical).toList(growable: false);

bool _columnIsEscaped(ImportKind kind, String canonical) => _columnsFor(
  kind,
).any((_Column column) => column.canonical == canonical && column.escaped);

/// Writes spreadsheet-safe CSV from canonical column names.
///
/// A null value and an absent key both become a blank cell; the importer's
/// keep/clear distinction is a property of the *column set*, so an export
/// always writes the full column list and never relies on omitted headers.
String encodeCsv(
  ImportKind kind,
  List<Map<String, String?>> rows, {
  String? escapeMarker = csvEscapeMarker,
}) {
  final List<String> columns = exportColumns(kind);
  final Set<String> known = columns.toSet();
  for (final Map<String, String?> row in rows) {
    final List<String> extra = row.keys
        .where((String key) => !known.contains(key))
        .toList(growable: false);
    if (extra.isNotEmpty) {
      throw ArgumentError.value(extra.join(','), 'rows', 'unknown CSV columns');
    }
  }

  final StringBuffer out = StringBuffer();
  out.writeln(columns.map(quoteField).join(','));
  for (final Map<String, String?> row in rows) {
    final List<String> cells = <String>[];
    for (final String column in columns) {
      // The escape convention has to be written down, or a re-import would read
      // the apostrophes back as part of the text.
      final String? supplied = row[column];
      final String? value =
          (column == 'text_escape' && (supplied == null || supplied.isEmpty))
          ? escapeMarker
          : supplied;
      final bool escaped =
          escapeMarker != null &&
          value != null &&
          value.isNotEmpty &&
          _columnIsEscaped(kind, column);
      cells.add(
        quoteField(escaped ? '$escapeMarkerPrefix$value' : value ?? ''),
      );
    }
    out.writeln(cells.join(','));
  }
  return out.toString();
}

const String escapeMarkerPrefix = "'";

/// Quotes only when the value would otherwise change meaning, and doubles the
/// embedded quotes that RFC-style parsing requires.
String quoteField(String value) {
  final bool needsQuotes =
      value.contains('"') ||
      value.contains(',') ||
      value.contains('\n') ||
      value.contains('\r') ||
      value.startsWith(' ') ||
      value.endsWith(' ');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// Header plus two synthetic Arabic lesson rows, written with the same
/// encoder as real exports so a template can never drift from the contract.
String bookTemplateCsv() {
  const List<Map<String, String?>> rows = <Map<String, String?>>[
    <String, String?>{
      'schema_version': '2',
      'row_kind': 'lesson',
      'text_escape': csvEscapeMarker,
      'subject': 'الأحياء',
      'class_level': '3',
      'stream': 'علمي',
      'language': 'ar',
      'book_title': 'كتاب الطالب — مثال',
      'unit': 'الوحدة الأولى: الخلية',
      'unit_order': '1',
      'chapter': '',
      'lesson': 'الدرس ١: مكونات الخلية',
      'lesson_order': '1',
      'page_start': '8',
      'page_end': '10',
      'content':
          'مثال صناعي توضيحي، وليس نصاً منسوخاً من كتاب دراسي.\n'
          'تتكون الخلية من غشاء وسيتوبلازم ونواة. اكتب في خانة المحتوى نص درسك الحقيقي هنا.',
      'topic_keys': '["الخلية","الغشاء البلازمي"]',
    },
    <String, String?>{
      'schema_version': '2',
      'row_kind': 'lesson',
      'text_escape': csvEscapeMarker,
      'subject': 'الأحياء',
      'class_level': '3',
      'stream': 'علمي',
      'language': 'ar',
      'book_title': 'كتاب الطالب — مثال',
      'unit': 'الوحدة الأولى: الخلية',
      'unit_order': '1',
      'lesson': 'الدرس ٢: الانقسام الخلوي',
      'page_start': '11',
      'page_end': '14',
      'content':
          'مثال صناعي توضيحي آخر. احذف هذه الصفوف قبل الاستيراد أو اكتب محتواك الحقيقي.',
    },
  ];
  return encodeCsv(ImportKind.book, rows);
}

/// Header plus one synthetic flashcard row.
String cardTemplateCsv() {
  const Map<String, String?> row = <String, String?>{
    'schema_version': '2',
    'text_escape': csvEscapeMarker,
    'subject': 'الأحياء',
    'class_level': '3',
    'stream': 'علمي',
    'language': 'ar',
    'book_title': 'كتاب الطالب — مثال',
    'unit': 'الوحدة الأولى: الخلية',
    'lesson': 'الدرس ١: مكونات الخلية',
    'front': 'مثال صناعي: ما الوظيفة الرئيسية للغشاء البلازمي؟',
    'back': 'تنظيم مرور المواد بين الخلية ومحيطها.',
    'hint': 'انظر صفحة ٨.',
    'tags': '["الخلية","الغشاء"]',
    'source': 'csv',
  };
  return encodeCsv(ImportKind.cards, <Map<String, String?>>[row]);
}
