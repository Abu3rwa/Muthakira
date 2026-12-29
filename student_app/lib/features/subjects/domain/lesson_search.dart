/// Local search inside one downloaded lesson.
///
/// The index is built from the lesson's own canonical blocks, so search never
/// calls the API per keystroke and only sees the release the reader displays.
/// Matching is diacritic-insensitive; the displayed text is never rewritten.
library;

import 'study_blocks.dart';
import 'study_entities.dart';

const int lessonSearchMaxHits = 60;

/// One rune folded for matching; empty when it is a mark that carries no
/// letter of its own.
String _foldRune(int rune) {
  if ((rune >= 0x064B && rune <= 0x065F) || rune == 0x0670 || rune == 0x0640) {
    return '';
  }
  switch (rune) {
    case 0x0622: // alef with madda
    case 0x0623: // alef with hamza above
    case 0x0625: // alef with hamza below
      return String.fromCharCode(0x0627);
    case 0x0649: // alef maksura
    case 0x06CC: // farsi yeh
      return String.fromCharCode(0x064A);
    case 0x0629: // ta marbuta
      return String.fromCharCode(0x0647);
    case 0x06A9: // keheh
      return String.fromCharCode(0x0643);
    default:
      return String.fromCharCode(rune);
  }
}

/// Folds Arabic orthography for matching only: harakat, tatweel and the
/// alef/ya/ta-marbuta variants all compare equal.
String normalizeLessonSearchText(String value) {
  if (value.isEmpty) return value;
  final StringBuffer buffer = StringBuffer();
  for (final int rune in value.toLowerCase().runes) {
    buffer.write(_foldRune(rune));
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

class LessonSearchHit {
  const LessonSearchHit({
    required this.partId,
    required this.partTitle,
    required this.blockId,
    required this.snippet,
  });

  /// Empty for a lesson without sections; the reader then jumps to the top.
  final String partId;
  final String partTitle;
  final String blockId;
  final String snippet;
}

class _Match {
  const _Match(this.snippet);
  final String snippet;
}

/// Finds [needle] in one block of text and returns a short original-wording
/// snippet around the first match, or null when there is no match.
///
/// Folding one character at a time keeps a map back to the source, so the
/// snippet is the student's own wording with its diacritics intact.
_Match? _matchSnippet(String text, String needle) {
  if (text.trim().isEmpty) return null;
  final StringBuffer normalized = StringBuffer();
  final List<int> sourceIndex = <int>[];
  bool lastWasSpace = false;
  for (int index = 0; index < text.length; index += 1) {
    String folded = _foldRune(text.codeUnitAt(index)).toLowerCase();
    if (folded.isEmpty) continue;
    final bool isSpace = folded.trim().isEmpty;
    if (isSpace) {
      if (lastWasSpace) continue;
      folded = ' ';
    }
    lastWasSpace = isSpace;
    normalized.write(folded);
    for (int offset = 0; offset < folded.length; offset += 1) {
      sourceIndex.add(index);
    }
  }
  final String haystack = normalized.toString();
  final int at = haystack.indexOf(needle);
  if (at < 0) return null;
  final int endAt = at + needle.length - 1;
  final int matchStart = sourceIndex[at];
  final int matchEnd = endAt < sourceIndex.length ? sourceIndex[endAt] + 1 : text.length;
  final int from = (matchStart - 40).clamp(0, text.length);
  final int to = (matchEnd + 40).clamp(0, text.length);
  final String snippet = text.substring(from, to).replaceAll(RegExp(r'\s+'), ' ').trim();
  return _Match(snippet);
}

String _partTitle(LessonPart part) {
  final String heading = part.heading?.trim() ?? '';
  return heading.isEmpty ? part.role : heading;
}

/// Searches every section heading and block (including figure descriptions,
/// table cells, math plain text and media transcripts).
List<LessonSearchHit> searchLesson(Lesson lesson, String query) {
  final String needle = normalizeLessonSearchText(query);
  if (needle.isEmpty) return const <LessonSearchHit>[];
  final List<LessonSearchHit> hits = <LessonSearchHit>[];

  final List<LessonPart> parts = lesson.parts
      .where((LessonPart part) => part.blocks.isNotEmpty || (part.heading ?? '').trim().isNotEmpty)
      .toList(growable: false);

  if (parts.isEmpty) {
    final _Match? match = _matchSnippet(lesson.content, needle);
    if (match != null) {
      hits.add(LessonSearchHit(
        partId: '',
        partTitle: lesson.title,
        blockId: '',
        snippet: match.snippet,
      ));
    }
    return hits;
  }

  for (final LessonPart part in parts) {
    final String title = _partTitle(part);
    if (normalizeLessonSearchText(title).contains(needle)) {
      hits.add(LessonSearchHit(
        partId: part.id,
        partTitle: title,
        blockId: '',
        snippet: title,
      ));
    }
    for (final StudyBlock block in part.blocks) {
      final _Match? match = _matchSnippet(block.plainText, needle);
      if (match == null) continue;
      hits.add(LessonSearchHit(
        partId: part.id,
        partTitle: title,
        blockId: block.id,
        snippet: match.snippet,
      ));
      if (hits.length >= lessonSearchMaxHits) return hits;
    }
  }
  return hits;
}
