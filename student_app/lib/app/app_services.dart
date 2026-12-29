/// Composition root. Every dependency is built once here and handed to the
/// widget tree through provider; nothing else constructs a repository.
library;

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/audio/sound_controller.dart';
import '../core/config/env.dart';
import '../core/l10n/locale_controller.dart';
import '../core/network/api_client.dart';
import '../core/network/connectivity_controller.dart';
import '../core/storage/app_database.dart';
import '../core/storage/cache_store.dart';
import '../core/storage/prefs_store.dart';
import '../core/storage/secret_box.dart';
import '../core/storage/secure_token_store.dart';
import '../core/storage/user_scope.dart';
import '../core/theme/theme_controller.dart';
import '../dev/fake_api_adapter.dart';
import '../dev/fake_backend.dart';
import '../features/activities/data/activity_device_channel.dart';
import '../features/activities/data/activity_device_gateway.dart';
import '../features/activities/data/activity_vault.dart';
import '../features/activities/data/api_activities_repository.dart';
import '../features/activities/domain/activity_repository.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/exams/data/api_exam_repository.dart';
import '../features/exams/domain/exam_repository.dart';
import '../features/lesson_practice/data/api_exercise_repository.dart';
import '../features/lesson_practice/domain/exercise_repository.dart';
import '../features/materials/data/api_materials_repository.dart';
import '../features/materials/domain/materials_repository.dart';
import '../features/payments/data/api_payment_repository.dart';
import '../features/payments/domain/payment_repository.dart';
import '../features/practice/data/api_practice_repository.dart';
import '../features/practice/domain/practice_repository.dart';
import '../features/subjects/data/api_study_ai_repository.dart';
import '../features/subjects/data/api_study_library_repository.dart';
import '../features/subjects/data/library_downloads.dart';
import '../features/subjects/data/local_study_repository.dart';
import '../features/subjects/data/study_database.dart';
import '../features/subjects/domain/study_ai.dart';
import '../features/subjects/domain/study_ai_store.dart';
import '../features/subjects/domain/study_session.dart';
import '../features/wallet/data/wallet_repository_impl.dart';
import '../features/wallet/domain/wallet_repository.dart';
import '../features/wallet/presentation/wallet_controller.dart';

class AppServices {
  AppServices._({
    required this.prefs,
    required this.tokens,
    required this.database,
    required this.cache,
    required this.scope,
    required this.api,
    required this.connectivity,
    required this.locale,
    required this.theme,
    required this.sound,
    required this.auth,
    required this.wallet,
    required this.authRepository,
    required this.walletRepository,
    required this.activitiesRepository,
    required this.activityDeviceGateway,
    required this.activitiesVault,
    required this.examRepository,
    required this.practiceRepository,
    required this.exerciseRepository,
    required this.paymentRepository,
    required this.materialsRepository,
    required this.studyDatabase,
    required this.studyAccess,
    required this.studyRepository,
    required this.studyDownloads,
    required this.studyAiRepository,
    required this.studyEnvironmentId,
  });

  final PrefsStore prefs;
  final TokenStore tokens;
  final AppDatabase database;
  final CacheStore cache;
  final UserScope scope;
  final ApiClient api;
  final ConnectivityController connectivity;
  final LocaleController locale;
  final ThemeController theme;
  final SoundController sound;
  final AuthController auth;
  final WalletController wallet;
  final AuthRepository authRepository;
  final WalletRepository walletRepository;
  final ActivitiesRepository activitiesRepository;
  final ActivityDeviceGateway activityDeviceGateway;
  final ActivityVault activitiesVault;
  final ExamRepository examRepository;
  final PracticeRepository practiceRepository;
  final ExerciseRepository exerciseRepository;
  final PaymentRepository paymentRepository;
  final MaterialsRepository materialsRepository;
  final StudyDatabase studyDatabase;
  final StudyAccess studyAccess;
  final LocalStudyRepository studyRepository;
  final LibraryDownloads studyDownloads;
  final StudyAiRepository studyAiRepository;

  /// The same owner-scoped store, typed for AI persistence.
  StudyAiStore get studyAiStore => studyRepository;
  final String studyEnvironmentId;

  static Future<AppServices> create() async {
    final PrefsStore prefs = await PrefsStore.open();
    final TokenStore tokens = TokenStore();
    await tokens.load();

    final AppDatabase database = AppDatabase.open();
    final CacheStore cache = CacheStore(database, SecretBox());
    final UserScope scope = UserScope();

    // The durable study library lives in its own file, so nothing that wipes
    // the cache can reach it. Subjects arrive from the school's published
    // library; cards, SRS history and tutor threads stay private on device.
    final StudyDatabase studyDatabase = StudyDatabase.open();
    final StudyAccess studyAccess = StudyAccess();
    final String studyEnvironmentId = StudyEnvironment.id(
      Env.apiBaseUrl,
      fake: Env.useFakeApi,
    );

    // The interceptor can fire before the controller exists, so the callback
    // closes over a nullable reference that is filled in below.
    AuthController? sessionOwner;
    final ApiClient api = ApiClient(
      tokens: tokens,
      onSessionExpired: (String code) =>
          unawaited(sessionOwner?.onSessionExpired(code)),
      adapter: Env.useFakeApi ? FakeApiAdapter(FakeBackend()) : null,
    );

    final ApiStudyLibraryRepository librarySource = ApiStudyLibraryRepository(
      api,
    );
    final LocalStudyRepository studyRepository = LocalStudyRepository(
      database: studyDatabase,
      access: studyAccess,
      environmentId: studyEnvironmentId,
      remote: librarySource,
    );

    // Downloads live outside the databases: the rows index files under the
    // app's own support directory, one folder per environment and account.
    final Directory downloadRoot = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'library'),
    );
    final LibraryDownloads studyDownloads = LibraryDownloads(
      database: studyDatabase,
      access: studyAccess,
      environmentId: studyEnvironmentId,
      root: downloadRoot,
      source: librarySource,
    );

    final AuthRepository authRepository = ApiAuthRepository(
      api: api,
      tokens: tokens,
    );
    final WalletRepository walletRepository = ApiWalletRepository(
      api: api,
      cache: cache,
      scope: scope,
    );
    final ActivityDeviceGateway activityDeviceGateway = ActivityDeviceGateway(
      api: api,
      device: const ActivityMethodChannelDevice(),
      prefs: prefs,
      scope: scope,
      environmentId: studyEnvironmentId,
    );
    final ActivityVault activitiesVault = ActivityVault(
      root: Directory(
        p.join((await getApplicationSupportDirectory()).path, 'activities'),
      ),
      cipher: ActivitySecretBoxCipher(),
      environmentId: studyEnvironmentId,
      scope: scope,
    );
    final ActivitiesRepository activitiesRepository = ApiActivitiesRepository(
      api,
      cache: cache,
      scope: scope,
      access: activityDeviceGateway,
    );
    final ExamRepository examRepository = ApiExamRepository(
      api: api,
      cache: cache,
      scope: scope,
    );
    final PracticeRepository practiceRepository = ApiPracticeRepository(
      api,
      cache,
      scope,
    );
    final ExerciseRepository exerciseRepository = ApiExerciseRepository(api);
    final PaymentRepository paymentRepository = ApiPaymentRepository(
      api,
      cache,
      scope,
    );
    final MaterialsRepository materialsRepository = ApiMaterialsRepository(api);
    final StudyAiRepository studyAiRepository = ApiStudyAiRepository(api);

    final AuthController auth = AuthController(
      repository: authRepository,
      tokens: tokens,
      prefs: prefs,
      cache: cache,
      scope: scope,
    );
    sessionOwner = auth;

    final WalletController wallet = WalletController(
      repository: walletRepository,
    );
    final AppServices services = AppServices._(
      prefs: prefs,
      tokens: tokens,
      database: database,
      cache: cache,
      scope: scope,
      api: api,
      connectivity: ConnectivityController(),
      locale: LocaleController(prefs),
      theme: ThemeController(prefs),
      sound: SoundController(prefs: prefs),
      auth: auth,
      wallet: wallet,
      authRepository: authRepository,
      walletRepository: walletRepository,
      activitiesRepository: activitiesRepository,
      activityDeviceGateway: activityDeviceGateway,
      activitiesVault: activitiesVault,
      examRepository: examRepository,
      practiceRepository: practiceRepository,
      exerciseRepository: exerciseRepository,
      paymentRepository: paymentRepository,
      materialsRepository: materialsRepository,
      studyDatabase: studyDatabase,
      studyAccess: studyAccess,
      studyRepository: studyRepository,
      studyDownloads: studyDownloads,
      studyAiRepository: studyAiRepository,
      studyEnvironmentId: studyEnvironmentId,
    );
    services._watchSession();
    unawaited(auth.restore());
    return services;
  }

  /// The balance is loaded once per sign-in and cleared on sign-out, so no
  /// screen can ever show the previous student's credits. The study library is
  /// bound to the same transition: signed out, the local repository refuses
  /// every call, and the rows stay on disk for that account.
  void _watchSession() {
    AuthStatus last = auth.status;
    String? lastUserId = auth.userId;
    void applySession() {
      final AuthStatus status = auth.status;
      final String? userId = auth.userId;
      if (status == AuthStatus.signedIn &&
          userId != null &&
          userId.isNotEmpty) {
        studyAccess.signIn(
          StudyOwner(environmentId: studyEnvironmentId, userId: userId),
        );
        unawaited(studyDownloads.load());
        unawaited(activitiesVault.load());
      } else {
        studyAccess.signOut();
        studyDownloads.forgetSession();
        activitiesVault.signOut();
      }
    }

    applySession();
    auth.addListener(() {
      final AuthStatus next = auth.status;
      final String? nextUserId = auth.userId;
      if (next == last && nextUserId == lastUserId) return;
      last = next;
      lastUserId = nextUserId;
      if (next == AuthStatus.signedIn) {
        unawaited(wallet.load());
      } else {
        wallet.reset();
      }
      applySession();
    });
  }

  bool get usesFakeApi => Env.useFakeApi;

  Future<void> dispose() async {
    connectivity.dispose();
    auth.dispose();
    wallet.dispose();
    locale.dispose();
    theme.dispose();
    sound.dispose();
    studyDownloads.dispose();
    await database.close();
    await studyDatabase.close();
  }
}
