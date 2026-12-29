import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/formatters.dart';

/// A stable pointer into a lesson. Section and block ids survive editing and
/// are never derived from array positions.
class ReadingAnchor {
  const ReadingAnchor({
    required this.partId,
    this.blockId,
    this.ratio = 0,
    this.revision = 0,
    this.label = '',
  });

  final String partId;
  final String? blockId;

  /// Relative progress inside the whole lesson, 0–1. Stored beside the ids so
  /// a block that was removed still resumes near the right place.
  final double ratio;
  final int revision;

  /// The section heading when the bookmark was saved, so a removed section can
  /// still be named in the reader.
  final String label;

  static ReadingAnchor? fromJson(Object? value) {
    if (value is! Map) return null;
    final String partId = value['part_id'] is String
        ? value['part_id'] as String
        : '';
    if (partId.isEmpty) return null;
    final Object? ratio = value['ratio'];
    return ReadingAnchor(
      partId: partId,
      blockId: value['block_id'] is String ? value['block_id'] as String : null,
      ratio: ratio is num ? ratio.toDouble().clamp(0.0, 1.0) : 0,
      revision: value['revision'] is num
          ? (value['revision'] as num).round()
          : 0,
      label: value['label'] is String ? value['label'] as String : '',
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'part_id': partId,
    if (blockId != null) 'block_id': blockId,
    'ratio': ratio,
    'revision': revision,
    if (label.isNotEmpty) 'label': label,
  };

  bool samePlace(ReadingAnchor other) =>
      partId == other.partId && blockId == other.blockId;
}

/// Where a student stopped and which sections they bookmarked in one lesson.
class ReadingState {
  const ReadingState({this.location, this.bookmarks = const <ReadingAnchor>[]});

  static const ReadingState empty = ReadingState();

  final ReadingAnchor? location;
  final List<ReadingAnchor> bookmarks;

  ReadingAnchor? bookmarkFor(String partId, {String? blockId}) {
    for (final ReadingAnchor anchor in bookmarks) {
      if (anchor.partId == partId && anchor.blockId == blockId) return anchor;
    }
    return null;
  }
}

/// Small, non-secret preferences. Tokens never go here.
class PrefsStore {
  PrefsStore(this._prefs);

  static const _kLocale = 'settings.locale';
  static const _kTheme = 'settings.theme';
  static const _kTextScale = 'settings.text_scale';
  static const _kDigits = 'settings.digits';
  static const _kDataSaver = 'settings.data_saver';
  static const _kSound = 'settings.sound_effects';
  static const _kOnboarding = 'onboarding.done';
  static const _kTerms = 'onboarding.terms_accepted';
  static const _kLastAttempts = 'practice.last_attempts';
  static const _kReaderState = 'reader.state';
  static const _kSession = 'auth.session';
  static const _kActivitiesSeen = 'home.activitiesSeen';
  static const _kActivitySubject = 'activities.subject';

  /// Reader state is small, but a device memory should not grow without bound.
  static const int _readerLessonsKept = 60;
  static const int _bookmarksPerLessonKept = 100;

  final SharedPreferences _prefs;

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  String get locale => _prefs.getString(_kLocale) ?? 'ar';
  Future<void> setLocale(String value) => _prefs.setString(_kLocale, value);

  String get themeMode => _prefs.getString(_kTheme) ?? 'system';
  Future<void> setThemeMode(String value) => _prefs.setString(_kTheme, value);

  double get textScale => _prefs.getDouble(_kTextScale) ?? 1;
  Future<void> setTextScale(double value) =>
      _prefs.setDouble(_kTextScale, value);

  DigitStyle get digitStyle => _prefs.getString(_kDigits) == 'western'
      ? DigitStyle.western
      : DigitStyle.arabicIndic;
  Future<void> setDigitStyle(DigitStyle value) => _prefs.setString(
    _kDigits,
    value == DigitStyle.western ? 'western' : 'arabic',
  );

  bool get dataSaver => _prefs.getBool(_kDataSaver) ?? true;
  Future<void> setDataSaver(bool value) => _prefs.setBool(_kDataSaver, value);

  bool get soundEnabled => _prefs.getBool(_kSound) ?? true;
  Future<void> setSoundEnabled(bool value) => _prefs.setBool(_kSound, value);

  bool get onboardingDone => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboarding, true);

  /// True once the student has opened the activities screen, which hides the
  /// "new" dot on the home tile.
  bool get activitiesSeen => _prefs.getBool(_kActivitiesSeen) ?? false;
  Future<void> setActivitiesSeen() => _prefs.setBool(_kActivitiesSeen, true);

  String? get activitySubject => _prefs.getString(_kActivitySubject);
  Future<bool> setActivitySubject(String value) =>
      _prefs.setString(_kActivitySubject, value);

  /// The registered paid-activity phone id for one environment + account.
  String? activityDevice(String scopeKey) =>
      _prefs.getString('activities.device.$scopeKey');
  Future<bool> setActivityDevice(String scopeKey, String deviceId) =>
      _prefs.setString('activities.device.$scopeKey', deviceId);
  Future<bool> clearActivityDevice(String scopeKey) =>
      _prefs.remove('activities.device.$scopeKey');

  /// A purchase operation key kept until the charge is confirmed, so a
  /// timeout can be recovered without a second debit.
  String? activityOperationKey(String activityId) =>
      _prefs.getString('activities.op.$activityId');
  Future<bool> setActivityOperationKey(String activityId, String key) =>
      _prefs.setString('activities.op.$activityId', key);
  Future<bool> clearActivityOperationKey(String activityId) =>
      _prefs.remove('activities.op.$activityId');

  /// The last lease-signing key, kept so an offline phone can verify its own
  /// saved lease after a restart. Scoped by environment, never by account.
  String? activityLeaseKey(String scopeKey) =>
      _prefs.getString('activities.lease_key.$scopeKey');
  Future<bool> setActivityLeaseKey(String scopeKey, String value) =>
      _prefs.setString('activities.lease_key.$scopeKey', value);

  bool get termsAccepted => _prefs.getBool(_kTerms) ?? false;
  Future<void> setTermsAccepted(bool value) => _prefs.setBool(_kTerms, value);

  Map<String, String> get _lastAttempts {
    final raw = _prefs.getString(_kLastAttempts);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }
    } on FormatException {
      return const {};
    }
    return const {};
  }

  String? lastAttemptFor(String examId) => _lastAttempts[examId];

  Map<String, Object?> get _readerState {
    final raw = _prefs.getString(_kReaderState);
    if (raw == null || raw.isEmpty) return <String, Object?>{};
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is Map
          ? decoded.cast<String, Object?>()
          : <String, Object?>{};
    } on FormatException {
      return <String, Object?>{};
    }
  }

  Map<String, Object?> _entry(Map<String, Object?> state, String lessonId) {
    final Object? entry = state[lessonId];
    return entry is Map ? entry.cast<String, Object?>() : <String, Object?>{};
  }

  /// The saved location and bookmarks for one lesson. Null when nothing has
  /// been saved yet; [ReadingState.empty] carries the same meaning for callers.
  ReadingState? stateFor(String lessonId) {
    final Map<String, Object?> entry = _entry(_readerState, lessonId);
    if (entry.isEmpty) return null;
    final Object? location = entry['location'];
    final Object? bookmarks = entry['bookmarks'];
    return ReadingState(
      location: ReadingAnchor.fromJson(location),
      bookmarks: bookmarks is List
          ? bookmarks
                .map(ReadingAnchor.fromJson)
                .whereType<ReadingAnchor>()
                .toList(growable: false)
          : const <ReadingAnchor>[],
    );
  }

  Future<void> _writeEntry(String lessonId, Map<String, Object?> entry) async {
    final Map<String, Object?> state = Map<String, Object?>.from(_readerState)
      ..[lessonId] = entry;
    if (state.length > _readerLessonsKept) {
      final List<String> keys = state.keys.toList(growable: false);
      for (final String key in keys.take(state.length - _readerLessonsKept)) {
        state.remove(key);
      }
    }
    await _prefs.setString(_kReaderState, jsonEncode(state));
  }

  /// Saves where the reader stopped. Revisions are stored so a changed lesson
  /// is never silently presented as the same text.
  Future<void> saveReadingLocation(
    String lessonId,
    ReadingAnchor anchor,
  ) async {
    final Map<String, Object?> entry = Map<String, Object?>.from(
      _entry(_readerState, lessonId),
    )..['location'] = anchor.toJson();
    await _writeEntry(lessonId, entry);
  }

  /// Adds a bookmark once. The section (and optional block) id is the identity,
  /// so reordering blocks never moves a bookmark to another section.
  Future<void> addBookmark(String lessonId, ReadingAnchor anchor) async {
    final Map<String, Object?> entry = Map<String, Object?>.from(
      _entry(_readerState, lessonId),
    );
    final List<ReadingAnchor> bookmarks = <ReadingAnchor>[
      for (final Object? value
          in (entry['bookmarks'] is List
              ? entry['bookmarks'] as List
              : const <Object?>[]))
        if (ReadingAnchor.fromJson(value) case final ReadingAnchor anchor)
          anchor,
    ];
    if (bookmarks.any((ReadingAnchor item) => item.samePlace(anchor))) return;
    bookmarks.insert(0, anchor);
    entry['bookmarks'] = <Map<String, Object?>>[
      for (final ReadingAnchor item in bookmarks.take(_bookmarksPerLessonKept))
        item.toJson(),
    ];
    await _writeEntry(lessonId, entry);
  }

  Future<void> removeBookmark(
    String lessonId, {
    required String partId,
    String? blockId,
  }) async {
    final Map<String, Object?> entry = Map<String, Object?>.from(
      _entry(_readerState, lessonId),
    );
    final List<ReadingAnchor> kept = <ReadingAnchor>[
      for (final Object? value
          in (entry['bookmarks'] is List
              ? entry['bookmarks'] as List
              : const <Object?>[]))
        if (ReadingAnchor.fromJson(value) case final ReadingAnchor anchor)
          if (!(anchor.partId == partId && anchor.blockId == blockId)) anchor,
    ];
    if (kept.isEmpty) {
      entry.remove('bookmarks');
    } else {
      entry['bookmarks'] = <Map<String, Object?>>[
        for (final ReadingAnchor item in kept) item.toJson(),
      ];
    }
    await _writeEntry(lessonId, entry);
  }

  /// Every attempt the student has not closed yet by paper id, newest map
  /// entries last so hubs can offer to resume them.
  Map<String, String> get lastAttempts =>
      Map<String, String>.unmodifiable(_lastAttempts);

  Future<void> setLastAttempt(String examId, String attemptId) async {
    final map = Map<String, String>.from(_lastAttempts)..[examId] = attemptId;
    await _prefs.setString(_kLastAttempts, jsonEncode(map));
  }

  /// Last confirmed identity, kept so a launch without a network opens the app
  /// as the same student instead of throwing them back to the sign-in screen.
  Map<String, Object?>? get session {
    final raw = _prefs.getString(_kSession);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded.cast<String, Object?>() : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> setSession(Map<String, Object?> value) =>
      _prefs.setString(_kSession, jsonEncode(value));

  Future<void> clearUserData() async {
    await _prefs.remove(_kLastAttempts);
    await _prefs.remove(_kReaderState);
    await _prefs.remove(_kActivitySubject);
    await _prefs.remove(_kSession);
  }
}
