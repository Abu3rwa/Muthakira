import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/storage/app_database.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/features/exams/domain/exam_models.dart';
import 'package:student_app/features/exams/domain/exam_repository.dart';
import 'package:student_app/features/home/data/home_progress.dart';
import 'package:student_app/features/practice/domain/practice_models.dart';
import 'package:student_app/features/practice/domain/practice_repository.dart';

class _MockPractice extends Mock implements PracticeRepository {}

class _MockExams extends Mock implements ExamRepository {}

ExamSummary _summary({int leaf = 12, int count = 12}) => ExamSummary(
  id: 'e1',
  examKey: 'k1',
  examYear: 2026,
  session: 'الدور الأول',
  classLevel: '3',
  subject: 'رياضيات',
  language: 'ar',
  totalMarks: 20,
  questionCount: count,
  leafQuestionCount: leaf,
);

ExamDetail _detail({int leaf = 12, int count = 12}) => ExamDetail(
  summary: _summary(leaf: leaf, count: count),
);

AttemptView _view({
  required String id,
  required bool open,
  int answered = 4,
  DateTime? lastActivityAt,
}) => AttemptView(
  attempt: Attempt(
    id: id,
    examId: 'e1',
    status: open ? AttemptStatus.open : AttemptStatus.closed,
    answersCount: answered,
    correctCount: 0,
    awardedMarks: 0,
    startedAt: null,
    lastActivityAt: lastActivityAt,
  ),
  answers: const <AnswerRecord>[],
);

HomeResume _resume({required int answered, required int total}) => HomeResume(
  attemptId: 'a1',
  subject: 'رياضيات',
  session: 'الدور الأول',
  year: 2026,
  classLevel: '3',
  answered: answered,
  total: total,
);

void main() {
  group('streakFromDates', () {
    test('counts consecutive days across midnight', () {
      final DateTime now = DateTime(2026, 5, 10, 0, 5);
      final int streak = streakFromDates(<DateTime>[
        DateTime(2026, 5, 9, 23, 55),
        DateTime(2026, 5, 10, 0, 1),
      ], now: now);
      expect(streak, 2);
    });

    test('a gap ends the run', () {
      final DateTime now = DateTime(2026, 5, 10, 12);
      expect(
        streakFromDates(<DateTime>[
          DateTime(2026, 5, 10, 8),
          DateTime(2026, 5, 8, 9),
        ], now: now),
        1,
      );
    });

    test('accepts a run that ended yesterday', () {
      final DateTime now = DateTime(2026, 5, 10, 12);
      expect(
        streakFromDates(<DateTime>[
          DateTime(2026, 5, 9, 20),
          DateTime(2026, 5, 8, 7),
        ], now: now),
        2,
      );
    });

    test('ignores a future day and an empty history', () {
      final DateTime now = DateTime(2026, 5, 10, 12);
      expect(streakFromDates(<DateTime>[DateTime(2026, 5, 12)], now: now), 0);
      expect(streakFromDates(const <DateTime>[], now: now), 0);
    });
  });

  group('HomeResume segments', () {
    test('caps the segment count at twenty', () {
      expect(_resume(answered: 1, total: 3).segments, 3);
      expect(_resume(answered: 1, total: 20).segments, 20);
      expect(_resume(answered: 1, total: 45).segments, 20);
      expect(_resume(answered: 1, total: 0).segments, 0);
    });

    test('points at the segment holding the next question', () {
      expect(_resume(answered: 0, total: 10).nextSegment, 0);
      expect(_resume(answered: 3, total: 10).nextSegment, 3);
      expect(_resume(answered: 25, total: 50).nextSegment, 10);
      expect(_resume(answered: 9, total: 10).nextSegment, 9);
      expect(_resume(answered: 10, total: 10).nextSegment, 9);
    });
  });

  group('HomeProgressLoader', () {
    late AppDatabase db;
    late UserScope scope;
    late _MockPractice practice;
    late _MockExams exams;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      scope = UserScope();
      practice = _MockPractice();
      exams = _MockExams();
    });

    tearDown(() => db.close());

    HomeProgressLoader loader() => HomeProgressLoader(
      database: db,
      scope: scope,
      practice: practice,
      exams: exams,
    );

    Future<void> draft(String attemptId, int at) => db
        .into(db.answerDrafts)
        .insert(
          AnswerDraftsCompanion.insert(
            userId: 'u1',
            attemptId: attemptId,
            questionId: 'q-$attemptId',
            payload: '{}',
            updatedAt: at,
          ),
        );

    Future<void> submitted(String attemptId, int at) => db
        .into(db.submittedAnswers)
        .insert(
          SubmittedAnswersCompanion.insert(
            userId: 'u1',
            attemptId: attemptId,
            questionId: 'q-$attemptId',
            payload: '{}',
            markingStatus: 'marked',
            answeredAt: at,
          ),
        );

    test('stays empty while signed out', () async {
      final HomeProgress progress = await loader().load();
      expect(progress.streakDays, 0);
      expect(progress.resume, isNull);
      verifyNever(() => practice.fetch(any()));
    });

    test('reports the streak without inventing a resume', () async {
      scope.set('u1');
      final DateTime now = DateTime.now();
      await submitted('old', now.millisecondsSinceEpoch);
      await submitted(
        'older',
        now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
      );
      when(
        () => practice.fetch(any()),
      ).thenAnswer((_) async => _view(id: 'closed', open: false));

      final HomeProgress progress = await loader().load();
      expect(progress.streakDays, 2);
      expect(progress.resume, isNull);
      verifyNever(() => exams.detail(any()));
    });

    test('resumes the newest open attempt', () async {
      scope.set('u1');
      final DateTime now = DateTime.now();
      await draft('a1', 1000);
      await draft('a2', 2000);
      when(() => practice.fetch('a2')).thenAnswer(
        (_) async => _view(id: 'a2', open: true, lastActivityAt: now),
      );
      when(() => exams.detail('e1')).thenAnswer((_) async => _detail());

      final HomeProgress progress = await loader().load();
      final HomeResume? resume = progress.resume;
      expect(resume, isNotNull);
      expect(resume!.attemptId, 'a2');
      expect(resume.answered, 4);
      expect(resume.total, 12);
      expect(resume.nextSegment, 4);
      expect(resume.subject, 'رياضيات');
      expect(resume.lastActivityAt, now);
      verify(() => practice.fetch('a2')).called(1);
      verifyNever(() => practice.fetch('a1'));
    });

    test('skips a closed newest attempt', () async {
      scope.set('u1');
      await draft('a1', 2000);
      await draft('a2', 1000);
      when(
        () => practice.fetch('a1'),
      ).thenAnswer((_) async => _view(id: 'a1', open: false));
      when(
        () => practice.fetch('a2'),
      ).thenAnswer((_) async => _view(id: 'a2', open: true));
      when(() => exams.detail('e1')).thenAnswer((_) async => _detail());

      final HomeProgress progress = await loader().load();
      expect(progress.resume?.attemptId, 'a2');
      verify(() => practice.fetch('a1')).called(1);
      verify(() => practice.fetch('a2')).called(1);
    });

    test(
      'falls back to the leaf question count when totals are missing',
      () async {
        scope.set('u1');
        await draft('a1', 1000);
        when(
          () => practice.fetch('a1'),
        ).thenAnswer((_) async => _view(id: 'a1', open: true));
        when(
          () => exams.detail('e1'),
        ).thenAnswer((_) async => _detail(leaf: 0, count: 7));

        final HomeProgress progress = await loader().load();
        expect(progress.resume?.total, 7);
      },
    );

    test('a failed resume read leaves only the streak', () async {
      scope.set('u1');
      await draft('a1', 1000);
      when(() => practice.fetch('a1')).thenThrow(const AppFailure.network());

      final HomeProgress progress = await loader().load();
      expect(progress.resume, isNull);
      expect(progress.streakDays, 0);
    });
  });
}
