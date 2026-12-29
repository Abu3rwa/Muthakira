/// Shared presentation helpers for the study library: stable colours and icons
/// plus localized labels.
library;

import 'package:flutter/material.dart';

import '../../../app/app_context.dart';
import '../../../core/errors/failure.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/tokens.dart';
import '../domain/srs.dart';
import '../domain/study_entities.dart';
import '../domain/study_repository.dart';
import '../domain/study_session.dart';

/// Fixed palette, assigned by the row's stored colour. Nothing here depends on
/// Dart's per-process string hash, so a subject keeps its colour across runs.
const List<Color> subjectPalette = <Color>[
  Color(0xFF8E3B52),
  Color(0xFF356C54),
  Color(0xFF8A5A20),
  Color(0xFF2F5D78),
  Color(0xFF5C4B8A),
  AppColors.accent,
];

Color subjectColorValue(int stored) =>
    stored == 0 ? subjectPalette.first : Color(stored);

/// The pastel cover family for a subject. Keyed on the platform's curriculum
/// family so every book in the same subject shares one tint; a student's own
/// 'general' subject falls back to a stable index of its portable id, never a
/// per-process hash, so the cover colour survives restarts and re-syncs.
SubjectTint subjectTintFor(Subject subject) {
  final SubjectTint? byFamily = switch (subject.subjectFamily) {
    'arabic' || 'islamic_education' || 'christian_education' => SubjectTint.rose,
    'english' || 'computer_studies' || 'engineering_sciences' =>
      SubjectTint.lavender,
    'biology' || 'chemistry' || 'agricultural_sciences' => SubjectTint.sage,
    'history' || 'geography' || 'commercial_studies' || 'family_sciences' =>
      SubjectTint.honey,
    'mathematics' || 'physics' => SubjectTint.sky,
    _ => null,
  };
  if (byFamily != null) return byFamily;
  return subjectTintForName(subject.portableId);
}

/// A stable pastel for a bare subject name (paper rows have no family field).
/// Deterministic across runs and devices; decorative only, never a data claim.
SubjectTint subjectTintForName(String name) {
  int sum = 0;
  for (final int unit in name.codeUnits) {
    sum += unit;
  }
  return SubjectTint.all[sum % SubjectTint.all.length];
}

IconData subjectIcon(String iconKey) => switch (iconKey) {
  'science' => Icons.science_outlined,
  'math' => Icons.calculate_outlined,
  'language' => Icons.translate_rounded,
  'history' => Icons.history_edu_outlined,
  'geography' => Icons.public_outlined,
  'islamic' => Icons.mosque_outlined,
  _ => Icons.menu_book_outlined,
};

/// A subject as a jewel-toned book: the fixed cover palette plus the lighter
/// tab colour its exam cards use in the archive.
enum BookFamily {
  maroon(
    BookPalette.maroon,
    Color(0xFFB0476A),
    Color(0xFFC9668A),
  ),
  teal(BookPalette.teal, Color(0xFF2E8A80), Color(0xFF3E9A8F)),
  indigo(BookPalette.indigo, Color(0xFF3F5E9E), Color(0xFF4C6BAA)),
  ochre(BookPalette.ochre, Color(0xFFB7791F), Color(0xFFC98A2E)),
  plum(BookPalette.plum, Color(0xFF6B57B0), Color(0xFF8C78C8));

  const BookFamily(this.palette, this._tabLight, this._tabDark);

  final BookPalette palette;
  final Color _tabLight;
  final Color _tabDark;

  Color get cover => palette.background;
  Color get muted => palette.muted;

  Color archiveTab(Brightness brightness) =>
      brightness == Brightness.dark ? _tabDark : _tabLight;
}

BookFamily bookFamilyFor(Subject subject) =>
    _bookFamilyForTint(subjectTintFor(subject));

BookFamily bookFamilyForName(String name) =>
    _bookFamilyForTint(subjectTintForName(name));

BookFamily _bookFamilyForTint(SubjectTint tint) {
  if (identical(tint, SubjectTint.rose)) return BookFamily.maroon;
  if (identical(tint, SubjectTint.sage)) return BookFamily.teal;
  if (identical(tint, SubjectTint.sky)) return BookFamily.indigo;
  if (identical(tint, SubjectTint.honey)) return BookFamily.ochre;
  return BookFamily.plum;
}

/// Exam duration in the archive shorthand: whole hours as "{h} h", otherwise
/// minutes.
String archiveDurationLabel(BuildContext context, int minutes) =>
    minutes % 60 == 0
    ? context.l10n.hoursShort(minutes ~/ 60)
    : context.l10n.minutesShort(minutes);

String subjectClassLabel(BuildContext context, String? level) =>
    switch (level) {
      '1' => context.l10n.secondary1,
      '2' => context.l10n.secondary2,
      '3' => context.l10n.secondary3,
      _ => level ?? '',
    };

/// The profile stores `secondary_2`; a subject stores `2`.
String classLevelFromProfile(String? profileLevel) => switch (profileLevel) {
  'secondary_1' => '1',
  'secondary_2' => '2',
  'secondary_3' => '3',
  _ => '1',
};

String subjectStreamLabel(BuildContext context, String? stream) {
  if (stream == null || stream.trim().isEmpty) return '';
  return switch (stream) {
    'science' => context.l10n.streamScience,
    'literary' => context.l10n.streamLiterary,
    _ => stream,
  };
}

String subjectLanguageLabel(BuildContext context, String code) =>
    code == 'en' ? context.l10n.languageEnglish : context.l10n.languageArabic;

String? canonicalStreamFor(String raw, AppLocalizations l10n) {
  final String value = raw.trim();
  if (value.isEmpty) return null;
  if (value == l10n.streamScience || value == 'science') return 'science';
  if (value == l10n.streamLiterary || value == 'literary') return 'literary';
  return value;
}

String studyFailureMessage(AppLocalizations l10n, Object error) =>
    switch (error) {
      StudyNotFoundException() => l10n.errorStudyNotFound,
      StudyAccessException() => l10n.errorStudyAccess,
      StudyCorruptRowException() => l10n.errorStudyCorrupt,
      StaleImportPlanException() => l10n.importStale,
      _ => l10n.errorStudyStorage,
    };

/// The plain reason a library refresh failed, with a short technical tag in
/// brackets so the exact cause survives a screenshot without a console.
String studySyncCause(AppLocalizations l10n, Object error) {
  if (error is! AppFailure) {
    return l10n.subjectsSyncCauseOther(error.runtimeType.toString());
  }
  final String text = switch (error.kind) {
    FailureKind.timeout => l10n.subjectsSyncCauseTimeout,
    FailureKind.network => l10n.subjectsSyncCauseNetwork,
    FailureKind.server => l10n.subjectsSyncCauseServer(error.status ?? 0),
    _ when error.isAuthExpired => l10n.subjectsSyncCauseAuth,
    _ => l10n.subjectsSyncCauseOther(error.code),
  };
  final String tag = <String>[
    error.kind.name.toUpperCase(),
    if (error.status != null) '${error.status}',
    if (error.code.isNotEmpty &&
        error.code != 'UNKNOWN_ERROR' &&
        error.code != error.kind.name.toUpperCase())
      error.code,
  ].join(' ');
  return tag.isEmpty ? text : '$text [$tag]';
}

String cardSourceLabel(BuildContext context, CardSource source) =>
    switch (source) {
      CardSource.manual => context.l10n.cardSourceManual,
      CardSource.csv => context.l10n.cardSourceCsv,
      CardSource.ai => context.l10n.cardSourceAi,
    };

String sourceOriginLabel(BuildContext context, String origin) =>
    switch (origin) {
      'admin_library' => context.l10n.sourceOriginAdmin,
      'private_material' => context.l10n.sourceOriginPrivate,
      'manual_attribution' => context.l10n.sourceOriginManual,
      _ => origin,
    };

/// What the student sees about a card's schedule: bare "new", "due now", or
/// the next interval. Whole days are used because the schedule itself counts
/// whole 24-hour steps.
String cardScheduleLabel(BuildContext context, SrsState state, DateTime now) {
  if (state.isNew) return context.l10n.cardNewBadge;
  if (state.isDue(now)) return context.l10n.cardDueBadge;
  final int hours = state.dueAt.difference(now).inHours;
  final int days = hours <= 0 ? 1 : (hours / 24).ceil();
  return context.l10n.cardNextIn(days);
}
