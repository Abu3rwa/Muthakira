/// Home's reading of the device database: an honest study streak and the one
/// open attempt worth resuming. No API lists attempts or returns stats, so
/// these numbers are per device until a `GET /practice/summary` exists.
library;

import 'dart:math' as math;

import '../../../core/storage/app_database.dart';
import '../../../core/storage/user_scope.dart';
import '../../exams/domain/exam_repository.dart';
import '../../practice/domain/practice_repository.dart';

class HomeResume {
  const HomeResume({
    required this.attemptId,
    required this.subject,
    required this.session,
    required this.year,
    required this.classLevel,
    required this.answered,
    required this.total,
    this.lastActivityAt,
  });

  final String attemptId;
  final String subject;
  final String session;
  final int year;
  final String classLevel;
  final int answered;
  final int total;
  final DateTime? lastActivityAt;

  /// At most twenty segments, so a long paper still fits one row.
  int get segments => total <= 0 ? 0 : math.min(total, 20);

  /// The segment that holds the next question, clamped into range.
  int get nextSegment {
    if (segments == 0) return 0;
    final int index = (answered / total * segments).floor();
    return index.clamp(0, segments - 1);
  }
}

class HomeProgress {
  const HomeProgress({this.streakDays = 0, this.resume});

  final int streakDays;
  final HomeResume? resume;

  static const HomeProgress empty = HomeProgress();
}

/// Consecutive local calendar days with at least one submitted answer, ending
/// today or yesterday. A gap ends the run; a future day is ignored.
int streakFromDates(Iterable<DateTime> times, {DateTime? now}) {
  final Set<int> days = <int>{
    for (final DateTime time in times) _dayNumber(time.toLocal()),
  };
  if (days.isEmpty) return 0;
  final int today = _dayNumber((now ?? DateTime.now()).toLocal());
  int? cursor;
  if (days.contains(today)) {
    cursor = today;
  } else if (days.contains(today - 1)) {
    cursor = today - 1;
  }
  if (cursor == null) return 0;
  int streak = 0;
  while (days.contains(cursor)) {
    streak += 1;
    cursor = cursor! - 1;
  }
  return streak;
}

int _dayNumber(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

class HomeProgressLoader {
  HomeProgressLoader({
    required AppDatabase database,
    required UserScope scope,
    required PracticeRepository practice,
    required ExamRepository exams,
  }) : _database = database,
       _scope = scope,
       _practice = practice,
       _exams = exams;

  final AppDatabase _database;
  final UserScope _scope;
  final PracticeRepository _practice;
  final ExamRepository _exams;

  Future<HomeProgress> load() async {
    final String? userId = _scope.userId;
    if (userId == null || userId.isEmpty) return HomeProgress.empty;

    final List<AnswerDraft> drafts = await (_database.select(
      _database.answerDrafts,
    )..where((AnswerDrafts row) => row.userId.equals(userId))).get();
    final List<SubmittedAnswer> submitted = await (_database.select(
      _database.submittedAnswers,
    )..where((SubmittedAnswers row) => row.userId.equals(userId))).get();

    final int streak = streakFromDates(<DateTime>[
      for (final SubmittedAnswer row in submitted)
        DateTime.fromMillisecondsSinceEpoch(row.answeredAt),
    ]);

    final Map<String, int> latest = <String, int>{};
    void remember(String attemptId, int at) {
      final int? current = latest[attemptId];
      if (current == null || at > current) latest[attemptId] = at;
    }

    for (final AnswerDraft row in drafts) {
      remember(row.attemptId, row.updatedAt);
    }
    for (final SubmittedAnswer row in submitted) {
      remember(row.attemptId, row.answeredAt);
    }
    if (latest.isEmpty) return HomeProgress(streakDays: streak);

    final List<String> candidates = latest.keys.toList(growable: false)
      ..sort((a, b) => latest[b]!.compareTo(latest[a]!));

    // A closed attempt is not resumable; try the next newest before giving up.
    for (final String attemptId in candidates.take(5)) {
      try {
        final view = await _practice.fetch(attemptId);
        if (!view.attempt.isOpen) continue;
        final detail = await _exams.detail(view.attempt.examId);
        final int total = detail.summary.leafQuestionCount > 0
            ? detail.summary.leafQuestionCount
            : detail.summary.questionCount;
        return HomeProgress(
          streakDays: streak,
          resume: HomeResume(
            attemptId: attemptId,
            subject: detail.summary.subject,
            session: detail.summary.session,
            year: detail.summary.examYear,
            classLevel: detail.summary.classLevel,
            answered: view.attempt.answersCount,
            total: total,
            lastActivityAt: view.attempt.lastActivityAt,
          ),
        );
      } on Object {
        continue;
      }
    }
    return HomeProgress(streakDays: streak);
  }
}
