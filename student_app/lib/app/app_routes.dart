/// Every route path in one place; nothing else builds a location string.
library;

class Routes {
  const Routes._();

  static const String splash = '/splash';
  static const String language = '/language';
  static const String welcome = '/welcome';
  static const String intro = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String recovery = '/recovery';
  static const String forgot = '/forgot';
  static const String terms = '/terms';
  static const String privacy = '/privacy';
  static const String blocked = '/blocked';
  static const String maintenance = '/maintenance';
  static const String forceUpdate = '/force-update';

  static const String home = '/home';
  static const String exams = '/exams';
  static const String practice = '/practice';
  static const String wallet = '/wallet';
  static const String profile = '/profile';

  static const String examDetail = '/exams/:id';
  static String exam(String id) => '/exams/$id';
  static const String paper = '/exams/:id/paper';
  static String paperOf(String id) => '/exams/$id/paper';

  static const String session = '/practice/session/:attemptId';
  static String sessionOf(String attemptId) => '/practice/session/$attemptId';
  static const String sessionSetup = '/practice/session/:attemptId/start';
  static String sessionSetupOf(String attemptId) =>
      '/practice/session/$attemptId/start';
  static const String result = '/practice/session/:attemptId/result';
  static String resultOf(String attemptId) =>
      '/practice/session/$attemptId/result';

  static const String adaptive = '/practice/adaptive';
  static const String adaptiveSession = '/practice/adaptive/:attemptId';
  static String adaptiveSessionOf(String attemptId) =>
      '/practice/adaptive/$attemptId';

  static const String materials = '/practice/materials';
  static const String materialAdd = '/practice/materials/add';
  static const String generationConfirm = '/practice/materials/:id/generate';
  static String generationConfirmOf(String materialId) =>
      '/practice/materials/$materialId/generate';
  static const String generation = '/practice/materials/generations/:id';
  static String generationOf(String jobId) =>
      '/practice/materials/generations/$jobId';

  static const String subjects = '/subjects';
  static const String subjectsStudy = '/subjects/study';
  static const String subjectDetail = '/subjects/:id';
  static String subject(String id) => '/subjects/$id';
  static const String lessonReader = '/subjects/:id/lessons/:lessonId';
  static String lessonOf(String subjectId, String lessonId) =>
      '/subjects/$subjectId/lessons/$lessonId';
  static const String lessonExercises =
      '/subjects/:id/lessons/:lessonId/exercises';
  static String exercisesOf(String subjectId, String lessonId) =>
      '/subjects/$subjectId/lessons/$lessonId/exercises';
  static const String exerciseResult =
      '/subjects/:id/lessons/:lessonId/exercises/result/:attemptId';
  static String exerciseResultOf(
    String subjectId,
    String lessonId,
    String attemptId,
  ) => '/subjects/$subjectId/lessons/$lessonId/exercises/result/$attemptId';
  static const String lessonCards = '/subjects/:id/lessons/:lessonId/cards';
  static String lessonCardsOf(String subjectId, String lessonId) =>
      '/subjects/$subjectId/lessons/$lessonId/cards';
  static String lessonPartOf(
    String subjectId,
    String lessonId,
    String partId,
  ) => '/subjects/$subjectId/lessons/$lessonId?part=$partId';
  static const String subjectTutor = '/subjects/:id/tutor';
  static String tutorOf(String subjectId, {String? lessonId}) =>
      lessonId == null
      ? '/subjects/$subjectId/tutor'
      : '/subjects/$subjectId/tutor?lessonId=$lessonId';
  static const String subjectCards = '/subjects/:id/cards';
  static String cardsOf(String subjectId) => '/subjects/$subjectId/cards';
  static const String subjectStudy = '/subjects/:id/study';
  static String studyOf(String subjectId) => '/subjects/$subjectId/study';
  static const String subjectActivities = '/subjects/:id/activities';
  static String subjectActivitiesOf(String subjectId) =>
      '/subjects/$subjectId/activities';

  static const String activities = '/activities';
  static const String activity = '/activities/:id';
  static String activityOf(String id) => '/activities/$id';

  static const String ledger = '/wallet/ledger';
  static const String packages = '/packages';
  static const String payments = '/payments';
  static const String paymentDetail = '/payments/:id';
  static String payment(String id) => '/payments/$id';
  static const String paymentSubmit = '/payments/:id/submit';
  static String paymentSubmitOf(String id) => '/payments/$id/submit';

  static const String unlocks = '/unlocks';
  static const String settings = '/settings';
  static const String support = '/support';
  static const String about = '/about';
  static const String diagnostics = '/diagnostics';
  static const String gallery = '/gallery';

  /// Reachable without a session.
  static const Set<String> signedOut = <String>{
    splash,
    language,
    welcome,
    intro,
    login,
    signup,
    forgot,
    terms,
    privacy,
    blocked,
    maintenance,
    forceUpdate,
  };

  /// Only useful before signing in; a signed-in student is sent home.
  static const Set<String> onboarding = <String>{
    language,
    welcome,
    intro,
    login,
    signup,
    forgot,
  };
}
