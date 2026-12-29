import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_app/core/errors/failure.dart';
import 'package:student_app/core/storage/app_database.dart';
import 'package:student_app/core/storage/cache_store.dart';
import 'package:student_app/core/storage/prefs_store.dart';
import 'package:student_app/core/storage/secret_box.dart';
import 'package:student_app/core/storage/secure_token_store.dart';
import 'package:student_app/core/storage/user_scope.dart';
import 'package:student_app/features/auth/domain/auth_repository.dart';
import 'package:student_app/features/auth/domain/entities.dart';
import 'package:student_app/features/auth/presentation/auth_controller.dart';
import 'package:student_app/features/wallet/domain/entities.dart';

class _Repo extends Mock implements AuthRepository {}

// flutter_secure_storage talks to the platform over this channel; in tests an
// in-memory jar stands in for the keystore.
const MethodChannel _secureChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

const AppUser _user = AppUser(
  id: 'u1',
  name: 'سلمى',
  email: 'salma@example.test',
);
const StudentProfile _profile = StudentProfile(
  classLevel: 'Grade 3',
  stream: 'Science',
);
const SessionSnapshot _snapshot = SessionSnapshot(
  user: _user,
  profile: _profile,
  wallet: WalletSnapshot.empty,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> jar;

  setUp(() {
    jar = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_secureChannel, (MethodCall call) async {
          final Map<Object?, Object?> args =
              (call.arguments as Map?) ?? const <Object?, Object?>{};
          final Object? key = args['key'];
          switch (call.method) {
            case 'read':
              return jar[key];
            case 'write':
              jar[key as String] = args['value'] as String;
              return null;
            case 'delete':
              jar.remove(key);
              return null;
            case 'containsKey':
              return jar.containsKey(key);
            case 'readAll':
              return Map<String, String>.from(jar);
            case 'deleteAll':
              jar.clear();
              return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_secureChannel, null);
  });

  Future<({AuthController controller, AppDatabase db})> build(
    AuthRepository repo,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final AuthController controller = AuthController(
      repository: repo,
      tokens: TokenStore(),
      prefs: await PrefsStore.open(),
      cache: CacheStore(db, SecretBox()),
      scope: UserScope(),
    );
    return (controller: controller, db: db);
  }

  Future<_Repo> signedInRepo() async {
    final _Repo repo = _Repo();
    final TokenStore tokens = TokenStore();
    when(
      () => repo.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async {
      // The real repository persists the pair; the fake must too, otherwise
      // there is nothing for the next launch to restore.
      await tokens.save(accessToken: 'access', refreshToken: 'refresh');
      return const AuthResult(
        user: _user,
        tokens: AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
      );
    });
    when(() => repo.me()).thenAnswer((_) async => _snapshot);
    return repo;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'a cold start without a network opens the last confirmed session',
    () async {
      final _Repo repo = await signedInRepo();
      final first = await build(repo);
      expect(
        await first.controller.login(
          email: 'salma@example.test',
          password: 'password123',
        ),
        isTrue,
      );
      expect(first.controller.status, AuthStatus.signedIn);

      when(() => repo.me()).thenThrow(AppFailure.network());
      final second = await build(repo);
      await second.controller.restore();

      expect(second.controller.status, AuthStatus.signedIn);
      expect(second.controller.user?.id, 'u1');
      expect(second.controller.profile?.classLevel, 'Grade 3');
      expect(jar, isNotEmpty, reason: 'tokens must survive a dead connection');
    },
  );

  test(
    'an offline launch with nothing cached keeps the tokens for the next try',
    () async {
      final _Repo repo = _Repo();
      when(() => repo.me()).thenThrow(AppFailure.timeout());
      final tokenStore = TokenStore();
      await tokenStore.save(accessToken: 'access', refreshToken: 'refresh');

      final built = await build(repo);
      await built.controller.restore();

      expect(built.controller.status, AuthStatus.signedOut);
      expect(await TokenStore().readAccessToken(), 'access');
    },
  );

  test('a failing server does not sign the student out', () async {
    final _Repo repo = await signedInRepo();
    final first = await build(repo);
    await first.controller.login(
      email: 'salma@example.test',
      password: 'password123',
    );

    when(() => repo.me()).thenThrow(AppFailure.server(status: 503));
    final second = await build(repo);
    await second.controller.restore();

    expect(second.controller.status, AuthStatus.signedIn);
    expect(jar, isNotEmpty);
  });

  test(
    'a rejected token still signs the student out and clears the keystore',
    () async {
      final _Repo repo = await signedInRepo();
      final first = await build(repo);
      await first.controller.login(
        email: 'salma@example.test',
        password: 'password123',
      );

      when(
        () => repo.me(),
      ).thenThrow(AppFailure.api(code: 'INVALID_TOKEN', status: 401));
      final second = await build(repo);
      await second.controller.restore();

      expect(second.controller.status, AuthStatus.signedOut);
      expect(jar, isEmpty);
    },
  );
}
