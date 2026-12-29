import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:student_app/app/app_router.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/app/app_services.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';

class _MockServices extends Mock implements AppServices {}

class _MockAuth extends Mock implements AuthController {}

void main() {
  test('every concrete route still resolves after the shell reshape', () {
    final _MockServices services = _MockServices();
    when(() => services.auth).thenReturn(_MockAuth());
    final GoRouter router = AppRouter.create(services);

    final List<String> paths = <String>[
      Routes.splash,
      Routes.intro,
      Routes.welcome,
      Routes.login,
      Routes.signup,
      Routes.recovery,
      Routes.forgot,
      Routes.terms,
      Routes.privacy,
      Routes.blocked,
      Routes.maintenance,
      Routes.forceUpdate,
      Routes.language,
      Routes.home,
      Routes.subjects,
      Routes.subjectsStudy,
      Routes.subject('s1'),
      Routes.studyOf('s1'),
      Routes.cardsOf('s1'),
      Routes.subjectActivitiesOf('s1'),
      Routes.tutorOf('s1'),
      Routes.tutorOf('s1', lessonId: 'l1'),
      Routes.lessonOf('s1', 'l1'),
      Routes.lessonPartOf('s1', 'l1', 'p1'),
      Routes.lessonCardsOf('s1', 'l1'),
      Routes.exercisesOf('s1', 'l1'),
      Routes.exerciseResultOf('s1', 'l1', 'a1'),
      Routes.exams,
      Routes.exam('e1'),
      Routes.paperOf('e1'),
      Routes.practice,
      Routes.sessionOf('a1'),
      Routes.sessionSetupOf('a1'),
      Routes.resultOf('a1'),
      Routes.adaptive,
      Routes.adaptiveSessionOf('a1'),
      Routes.materials,
      Routes.materialAdd,
      Routes.generationOf('j1'),
      Routes.generationConfirmOf('m1'),
      Routes.wallet,
      Routes.ledger,
      Routes.profile,
      Routes.settings,
      Routes.support,
      Routes.about,
      Routes.diagnostics,
      Routes.gallery,
      Routes.packages,
      Routes.payments,
      Routes.payment('p1'),
      Routes.paymentSubmitOf('p1'),
      Routes.activities,
      Routes.activityOf('x1'),
    ];

    for (final String path in paths) {
      final RouteMatchList match = router.configuration.findMatch(
        Uri.parse(path),
      );
      expect(match.error, isNull, reason: path);
    }
  });
}
