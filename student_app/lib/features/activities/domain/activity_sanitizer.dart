/// Isolation rules for pasted activity HTML: inject a restrictive CSP before
/// any page script runs, and parse the bounded messages the page may post.
library;

import 'dart:convert';

import '../../../core/utils/parse.dart';
import 'activity_models.dart';

/// Matches the dashboard's sandbox policy: inline activity code and styles may
/// run, but nothing may reach the network, frames, forms, workers or files.
const String activityCsp =
    "default-src 'none'; connect-src 'none'; script-src 'unsafe-inline'; "
    "style-src 'unsafe-inline'; img-src data: blob:; font-src data:; "
    "media-src data: blob:; object-src 'none'; frame-src 'none'; "
    "worker-src 'none'; base-uri 'none'; form-action 'none'";

/// A page may not post more than this in a single message (matches the plan's
/// initial 16 KiB cap).
const int activityMaxMessageBytes = 16 * 1024;

const String _cspMarker = 'bakir-activity-csp';

/// Inserts the CSP meta tag as early as possible so it applies to every script
/// and style below it. Idempotent: a second call leaves the document unchanged.
String prepareActivityHtml(String html) {
  if (html.contains('id="$_cspMarker"')) return html;
  final String meta =
      '<meta id="$_cspMarker" http-equiv="Content-Security-Policy" '
      'content="$activityCsp">';
  final RegExpMatch? head = RegExp(
    r'<head[^>]*>',
    caseSensitive: false,
  ).firstMatch(html);
  if (head != null) {
    final int at = head.end;
    return html.replaceRange(at, at, meta);
  }
  final RegExpMatch? htmlTag = RegExp(
    r'<html[^>]*>',
    caseSensitive: false,
  ).firstMatch(html);
  if (htmlTag != null) {
    final int at = htmlTag.end;
    return html.replaceRange(at, at, '<head>$meta</head>');
  }
  final RegExpMatch? doctype = RegExp(
    r'<!doctype[^>]*>',
    caseSensitive: false,
  ).firstMatch(html);
  final int at = doctype?.end ?? 0;
  return html.replaceRange(at, at, '<head>$meta</head>');
}

int activityHtmlBytes(String html) => utf8.encode(html).length;

sealed class ActivityMessage {
  const ActivityMessage();
}

class ActivityReadyMessage extends ActivityMessage {
  const ActivityReadyMessage();
}

class ActivityCompleteMessage extends ActivityMessage {
  const ActivityCompleteMessage();
}

class ActivityTaskMessage extends ActivityMessage {
  const ActivityTaskMessage(this.task);

  final ActivityTask task;
}

class ActivityCheckpointMessage extends ActivityMessage {
  const ActivityCheckpointMessage(this.state);

  final Map<String, Object?> state;
}

/// Parses a message posted on the native channel. Anything oversized,
/// malformed or of an unknown type returns null and is ignored.
ActivityMessage? parseActivityMessage(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  if (utf8.encode(raw).length > activityMaxMessageBytes) return null;
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    return null;
  }
  final Map<String, Object?> json = Parse.map(decoded);
  final String type = Parse.string(json['type']).trim();
  return switch (type) {
    'ready' => const ActivityReadyMessage(),
    'complete' => const ActivityCompleteMessage(),
    'task' || 'answer' => _taskMessage(json['task']),
    'checkpoint' => _checkpointMessage(json['state']),
    _ => null,
  };
}

ActivityMessage? _taskMessage(Object? raw) {
  final ActivityTask? task = ActivityTask.tryParse(raw);
  return task == null ? null : ActivityTaskMessage(task);
}

ActivityMessage? _checkpointMessage(Object? raw) {
  if (raw is! Map) return null;
  final Map<String, Object?> state = raw.cast<String, Object?>();
  if (utf8.encode(jsonEncode(state)).length > activityMaxStateBytes) {
    return null;
  }
  return ActivityCheckpointMessage(state);
}
