import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/app/app_router.dart';
import 'package:student_app/app/app_routes.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';

void main() {
  group('splash gate', () {
    test('stays only while the session is unresolved', () {
      expect(
        AppRouter.resolve(
          AuthStatus.unknown,
          Routes.splash,
          onboardingDone: true,
        ),
        isNull,
      );
    });

    test('leaves splash as soon as the session is known', () {
      expect(
        AppRouter.resolve(
          AuthStatus.signedOut,
          Routes.splash,
          onboardingDone: true,
        ),
        Routes.welcome,
      );
      expect(
        AppRouter.resolve(
          AuthStatus.signedIn,
          Routes.splash,
          onboardingDone: true,
        ),
        Routes.home,
      );
      expect(
        AppRouter.resolve(
          AuthStatus.blocked,
          Routes.splash,
          onboardingDone: true,
        ),
        Routes.blocked,
      );
    });
  });

  group('signed-out routes', () {
    test('keeps onboarding reachable', () {
      for (final String path in <String>[
        Routes.welcome,
        Routes.login,
        Routes.signup,
      ]) {
        expect(
          AppRouter.resolve(AuthStatus.signedOut, path, onboardingDone: true),
          isNull,
          reason: path,
        );
      }
    });

    test('pushes protected pages to welcome', () {
      for (final String path in <String>[Routes.home, Routes.exams]) {
        expect(
          AppRouter.resolve(AuthStatus.signedOut, path, onboardingDone: true),
          Routes.welcome,
          reason: path,
        );
      }
    });
  });

  group('signed-in routes', () {
    test('sends onboarding and unresolved pages home', () {
      for (final String path in <String>[Routes.welcome, Routes.login]) {
        expect(
          AppRouter.resolve(AuthStatus.signedIn, path, onboardingDone: true),
          Routes.home,
          reason: path,
        );
      }
      expect(
        AppRouter.resolve(AuthStatus.unknown, Routes.home, onboardingDone: true),
        Routes.splash,
      );
    });

    test('keeps tabs and the recovery gate', () {
      for (final String path in <String>[
        Routes.home,
        Routes.exams,
        Routes.recovery,
      ]) {
        expect(
          AppRouter.resolve(AuthStatus.signedIn, path, onboardingDone: true),
          isNull,
          reason: path,
        );
      }
    });
  });

  group('blocked account', () {
    test('is pinned to the blocked screen', () {
      expect(
        AppRouter.resolve(
          AuthStatus.blocked,
          Routes.blocked,
          onboardingDone: true,
        ),
        isNull,
      );
      for (final String path in <String>[Routes.login, Routes.home]) {
        expect(
          AppRouter.resolve(AuthStatus.blocked, path, onboardingDone: true),
          Routes.blocked,
          reason: path,
        );
      }
    });
  });

  group('first-launch onboarding', () {
    test('intro belongs to both signed-out and onboarding route sets', () {
      expect(Routes.intro, '/onboarding');
      expect(Routes.signedOut, contains(Routes.intro));
      expect(Routes.onboarding, contains(Routes.intro));
    });

    for (final bool done in <bool>[false, true]) {
      group('onboardingDone=$done', () {
        test('signed-out launch, welcome and intro honor completion', () {
          for (final String path in <String>[Routes.splash, Routes.welcome]) {
            expect(
              AppRouter.resolve(
                AuthStatus.signedOut,
                path,
                onboardingDone: done,
              ),
              done ? (path == Routes.splash ? Routes.welcome : null) : Routes.intro,
              reason: path,
            );
          }
          expect(
            AppRouter.resolve(
              AuthStatus.signedOut,
              Routes.intro,
              onboardingDone: done,
            ),
            done ? Routes.welcome : null,
          );
        });

        test('signed-in students bypass intro without changing recovery', () {
          for (final String path in <String>[Routes.splash, Routes.intro]) {
            expect(
              AppRouter.resolve(
                AuthStatus.signedIn,
                path,
                onboardingDone: done,
              ),
              Routes.home,
              reason: path,
            );
          }
          expect(
            AppRouter.resolve(
              AuthStatus.signedIn,
              Routes.recovery,
              onboardingDone: done,
            ),
            isNull,
          );
        });

        test('protected routes choose intro or welcome', () {
          for (final String path in <String>[
            Routes.home,
            Routes.exams,
            Routes.subjects,
            Routes.lessonOf('subject-1', 'lesson-1'),
            Routes.practice,
            Routes.wallet,
            Routes.profile,
            Routes.settings,
            Routes.recovery,
            '/missing-route',
          ]) {
            expect(
              AppRouter.resolve(
                AuthStatus.signedOut,
                path,
                onboardingDone: done,
              ),
              done ? Routes.welcome : Routes.intro,
              reason: path,
            );
          }
        });

        test('auth, legal and system routes remain directly accessible', () {
          for (final String path in <String>[
            Routes.login,
            Routes.signup,
            Routes.forgot,
            Routes.terms,
            Routes.privacy,
            Routes.maintenance,
            Routes.forceUpdate,
            Routes.language,
            Routes.blocked,
          ]) {
            expect(
              AppRouter.resolve(
                AuthStatus.signedOut,
                path,
                onboardingDone: done,
              ),
              isNull,
              reason: path,
            );
          }
        });

        test('unknown and blocked gates still take precedence', () {
          for (final String path in <String>[
            Routes.splash,
            Routes.intro,
            Routes.welcome,
            Routes.login,
            Routes.home,
            Routes.blocked,
            Routes.terms,
            Routes.maintenance,
          ]) {
            expect(
              AppRouter.resolve(
                AuthStatus.unknown,
                path,
                onboardingDone: done,
              ),
              path == Routes.splash ? null : Routes.splash,
              reason: 'unknown at $path',
            );
            expect(
              AppRouter.resolve(
                AuthStatus.blocked,
                path,
                onboardingDone: done,
              ),
              path == Routes.blocked ? null : Routes.blocked,
              reason: 'blocked at $path',
            );
          }
        });
      });
    }
  });
}
