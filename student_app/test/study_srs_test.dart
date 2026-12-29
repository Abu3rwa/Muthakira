import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/subjects/domain/srs.dart';

final DateTime t0 = DateTime.utc(2026, 1, 1, 12);

DateTime day(int offset) => t0.add(Duration(days: offset));

SrsState fresh() => SrsState.fresh(t0);

void main() {
  group('SrsState', () {
    test('a new card is studyable immediately but is never "due"', () {
      final SrsState state = fresh();
      expect(state.isNew, isTrue);
      expect(state.isDue(t0), isFalse);
      expect(state.isDue(day(30)), isFalse);
      expect(state.dueAt, t0);
    });

    test('phase names round-trip through the database spelling', () {
      for (final SrsPhase phase in SrsPhase.values) {
        expect(srsPhaseFromName(srsPhaseName(phase)), phase);
      }
      expect(srsPhaseFromName('bogus'), SrsPhase.fresh);
      expect(srsGradeFromName('good'), SrsGrade.good);
      expect(srsGradeFromName('nope'), isNull);
    });
  });

  group('rating a brand-new card', () {
    test('again keeps it in learning without counting a lapse', () {
      final SrsState state = SrsScheduler.rate(fresh(), SrsGrade.again, t0);
      expect(state.phase, SrsPhase.learning);
      expect(state.lapses, 0);
      expect(state.reps, 0);
      expect(state.dueAt, t0.add(SrsScheduler.learningStep));
      expect(state.ease, lessThan(SrsScheduler.startingEase));
    });

    test('good gives one day, easy gives four', () {
      expect(SrsScheduler.rate(fresh(), SrsGrade.good, t0).intervalDays, 1);
      expect(SrsScheduler.rate(fresh(), SrsGrade.easy, t0).intervalDays, 4);
      expect(SrsScheduler.rate(fresh(), SrsGrade.hard, t0).intervalDays, 1);
    });

    test('the advertised delay is the delay that gets stored', () {
      for (final SrsGrade grade in SrsGrade.values) {
        final SrsState state = fresh();
        expect(
          SrsScheduler.preview(state, grade),
          SrsScheduler.rate(state, grade, t0).dueAt.difference(t0),
        );
      }
    });
  });

  group('reviewing', () {
    final SrsState mature = SrsState(
      ease: 2.5,
      intervalDays: 20,
      reps: 5,
      lapses: 1,
      phase: SrsPhase.review,
      dueAt: t0,
    );

    test('again sends it back to learning and counts a lapse', () {
      final SrsState state = SrsScheduler.rate(mature, SrsGrade.again, t0);
      expect(state.phase, SrsPhase.learning);
      expect(state.lapses, 2);
      expect(state.reps, 0);
      expect(state.dueAt, t0.add(SrsScheduler.learningStep));
    });

    test('good multiplies the interval by the ease factor', () {
      final SrsState state = SrsScheduler.rate(mature, SrsGrade.good, t0);
      expect(state.intervalDays, 50);
      expect(state.ease, mature.ease);
    });

    test('hard keeps a shorter interval and loses ease', () {
      final SrsState state = SrsScheduler.rate(mature, SrsGrade.hard, t0);
      expect(state.intervalDays, lessThan(mature.intervalDays * 2));
      expect(state.ease, lessThan(mature.ease));
    });

    test('easy gains ease and jumps further than good', () {
      final SrsState state = SrsScheduler.rate(mature, SrsGrade.easy, t0);
      expect(state.ease, greaterThan(mature.ease));
      expect(
        state.intervalDays,
        greaterThan(SrsScheduler.rate(mature, SrsGrade.good, t0).intervalDays),
      );
    });

    test('the second review lands on six days whatever the ease', () {
      final SrsState first = SrsScheduler.rate(fresh(), SrsGrade.good, t0);
      final SrsState second = SrsScheduler.rate(first, SrsGrade.good, day(1));
      expect(second.intervalDays, 6);
    });
  });

  group('bounds', () {
    test('ease never leaves 1.3 to 3.0', () {
      SrsState state = fresh();
      for (int index = 0; index < 40; index += 1) {
        state = SrsScheduler.rate(state, SrsGrade.easy, day(index));
      }
      expect(state.ease, lessThanOrEqualTo(SrsScheduler.maxEase));

      SrsState low = fresh();
      for (int index = 0; index < 40; index += 1) {
        low = SrsScheduler.rate(low, SrsGrade.again, day(index));
      }
      expect(low.ease, greaterThanOrEqualTo(SrsScheduler.minEase));
    });

    test('an interval is capped at ten years', () {
      SrsState state = SrsState(
        ease: 3.0,
        intervalDays: 3000,
        reps: 30,
        lapses: 0,
        phase: SrsPhase.review,
        dueAt: t0,
      );
      state = SrsScheduler.rate(state, SrsGrade.easy, t0);
      expect(
        state.intervalDays,
        lessThanOrEqualTo(SrsScheduler.maxIntervalDays),
      );
      expect(
        SrsScheduler.previewDays(state, SrsGrade.easy),
        lessThanOrEqualTo(SrsScheduler.maxIntervalDays),
      );
    });

    test('preview days reports whole days and zero for the learning step', () {
      expect(SrsScheduler.previewDays(fresh(), SrsGrade.again), 0);
      expect(SrsScheduler.previewDays(fresh(), SrsGrade.good), 1);
    });

    test('due cards stop being due once rated', () {
      final SrsState state = SrsScheduler.rate(fresh(), SrsGrade.good, t0);
      expect(state.isDue(t0), isFalse);
      expect(state.isDue(day(1)), isTrue);
    });
  });
}
