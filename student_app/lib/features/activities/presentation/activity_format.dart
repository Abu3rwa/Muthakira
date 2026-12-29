/// Small shared formatters for the activity list and player.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';

String activityKindLabel(BuildContext context, String kind) => switch (kind) {
  'map' => context.l10n.activityKindMap,
  'experiment' => context.l10n.activityKindExperiment,
  'matching' => context.l10n.activityKindMatching,
  'fill_in' => context.l10n.activityKindFillIn,
  _ => context.l10n.activityKindOther,
};

String activitySizeLabel(BuildContext context, int bytes) {
  if (bytes <= 0) return '—';
  final fmt = context.fmt;
  if (bytes < 1024) return '${fmt.integer(bytes)} B';
  if (bytes < 1024 * 1024) {
    return '${fmt.integer((bytes / 1024).ceil())} KB';
  }
  return '${fmt.decimal(bytes / (1024 * 1024), maxFraction: 1)} MB';
}

IconData activityKindIcon(String kind) => switch (kind) {
  'map' => Icons.public_outlined,
  'experiment' => Icons.science_outlined,
  'matching' => Icons.extension_outlined,
  'fill_in' => Icons.edit_note_outlined,
  _ => Icons.widgets_outlined,
};
