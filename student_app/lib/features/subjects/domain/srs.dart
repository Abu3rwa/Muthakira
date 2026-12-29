/// The flashcard scheduler. Four buttons, interval-based, modelled on SM-2 but
/// deliberately not identical to it: it is described in the product as
/// "SM-2-inspired" so nobody assumes Anki-compatible scheduling.
///
/// Pure Dart: no Flutter, no database, and every entry point takes the clock so
/// tests can freeze time.
library;

enum SrsGrade { again, hard, good, easy }

enum SrsPhase { fresh, learning, review }

SrsPhase srsPhaseFromName(String value) => switch (value) {
  'learning' => SrsPhase.learning,
  'review' => SrsPhase.review,
  _ => SrsPhase.fresh,
};

String srsPhaseName(SrsPhase phase) => switch (phase) {
  SrsPhase.fresh => 'new',
  SrsPhase.learning => 'learning',
  SrsPhase.review => 'review',
};

SrsGrade? srsGradeFromName(String value) => switch (value) {
  'again' => SrsGrade.again,
  'hard' => SrsGrade.hard,
  'good' => SrsGrade.good,
  'easy' => SrsGrade.easy,
  _ => null,
};

String srsGradeName(SrsGrade grade) => grade.name;

/// One card's scheduling state. `intervalDays` is whole 24-hour steps measured
/// from the rating moment, not calendar days.
class SrsState {
  const SrsState({
    required this.ease,
    required this.intervalDays,
    required this.reps,
    required this.lapses,
    required this.phase,
    required this.dueAt,
    this.lastReviewedAt,
    this.revision = 0,
  });

  /// A brand-new card is studyable the moment it exists.
  factory SrsState.fresh(DateTime createdAt) => SrsState(
    ease: SrsScheduler.startingEase,
    intervalDays: 0,
    reps: 0,
    lapses: 0,
    phase: SrsPhase.fresh,
    dueAt: createdAt,
  );

  final double ease;
  final int intervalDays;
  final int reps;
  final int lapses;
  final SrsPhase phase;
  final DateTime dueAt;
  final DateTime? lastReviewedAt;

  /// Bumped by the repository on every applied rating. A rating carries the
  /// revision it was computed from, so a duplicated or stale transition is
  /// refused instead of rating the card twice.
  final int revision;

  bool get isNew => phase == SrsPhase.fresh;

  bool isDue(DateTime now) => !isNew && !dueAt.isAfter(now);

  SrsState copyWith({
    double? ease,
    int? intervalDays,
    int? reps,
    int? lapses,
    SrsPhase? phase,
    DateTime? dueAt,
    DateTime? lastReviewedAt,
    int? revision,
  }) => SrsState(
    ease: ease ?? this.ease,
    intervalDays: intervalDays ?? this.intervalDays,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    phase: phase ?? this.phase,
    dueAt: dueAt ?? this.dueAt,
    lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
    revision: revision ?? this.revision,
  );
}

class SrsScheduler {
  const SrsScheduler._();

  static const double startingEase = 2.5;
  static const double minEase = 1.3;
  static const double maxEase = 3.0;
  static const int maxIntervalDays = 3650;
  static const Duration learningStep = Duration(minutes: 10);

  static SrsState rate(SrsState current, SrsGrade grade, DateTime now) {
    final _Step step = _apply(current, grade);
    return SrsState(
      ease: step.ease,
      intervalDays: step.intervalDays,
      reps: step.reps,
      lapses: step.lapses,
      phase: step.phase,
      dueAt: now.add(step.delay),
      lastReviewedAt: now,
    );
  }

  /// The delay the rating buttons advertise. Shares [_apply] with [rate] so a
  /// label can never disagree with what actually gets stored.
  static Duration preview(SrsState current, SrsGrade grade) =>
      _apply(current, grade).delay;

  static int previewDays(SrsState current, SrsGrade grade) {
    final Duration delay = preview(current, grade);
    return delay.inMinutes < learningStep.inMinutes
        ? 0
        : (delay.inSeconds / 86400).round();
  }

  static _Step _apply(SrsState current, SrsGrade grade) => switch (grade) {
    SrsGrade.again => _again(current),
    SrsGrade.hard => _hard(current),
    SrsGrade.good => _good(current),
    SrsGrade.easy => _easy(current),
  };

  static _Step _again(SrsState current) => _Step(
    ease: _clampEase(current.ease - 0.20),
    intervalDays: 0,
    reps: 0,
    // A first exposure that goes badly was never a learned card, so it is not
    // counted as a lapse.
    lapses: current.phase == SrsPhase.review
        ? current.lapses + 1
        : current.lapses,
    phase: SrsPhase.learning,
    delay: learningStep,
  );

  static _Step _hard(SrsState current) {
    final int interval = _cap(
      current.intervalDays <= 0
          ? 1
          : _roundDays(current.intervalDays * 1.2).clamp(1, maxIntervalDays),
    );
    return _Step(
      ease: _clampEase(current.ease - 0.15),
      intervalDays: interval,
      reps: current.reps + 1,
      lapses: current.lapses,
      phase: SrsPhase.review,
      delay: Duration(days: interval),
    );
  }

  static _Step _good(SrsState current) {
    final int interval = _cap(
      current.reps == 0
          ? 1
          : current.reps == 1
          ? 6
          : _roundDays(
              current.intervalDays * current.ease,
            ).clamp(1, maxIntervalDays),
    );
    return _Step(
      ease: current.ease,
      intervalDays: interval,
      reps: current.reps + 1,
      lapses: current.lapses,
      phase: SrsPhase.review,
      delay: Duration(days: interval),
    );
  }

  static _Step _easy(SrsState current) {
    final double ease = _clampEase(current.ease + 0.15);
    final int interval = _cap(
      current.intervalDays <= 0
          ? 4
          : _roundDays(
              current.intervalDays * ease * 1.3,
            ).clamp(2, maxIntervalDays),
    );
    return _Step(
      ease: ease,
      intervalDays: interval,
      reps: current.reps + 1,
      lapses: current.lapses,
      phase: SrsPhase.review,
      delay: Duration(days: interval),
    );
  }

  static double _clampEase(double value) => value.clamp(minEase, maxEase);

  static int _roundDays(double value) => value.round();

  static int _cap(int days) => days > maxIntervalDays ? maxIntervalDays : days;
}

class _Step {
  const _Step({
    required this.ease,
    required this.intervalDays,
    required this.reps,
    required this.lapses,
    required this.phase,
    required this.delay,
  });

  final double ease;
  final int intervalDays;
  final int reps;
  final int lapses;
  final SrsPhase phase;
  final Duration delay;
}
