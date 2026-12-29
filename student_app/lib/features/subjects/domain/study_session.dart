/// Who owns the durable study data, and which sign-in session is allowed to
/// touch it.
///
/// Storage keeps every row under `(environmentId, userId)`, so a stale screen or
/// a late network callback cannot write into the next account's library: it
/// captures a [StudySessionToken], and the repository refuses the write as soon
/// as the access object has moved on.
library;

/// The API environment a library belongs to. Fake mode and a configured backend
/// are different worlds, so their libraries never mix.
class StudyEnvironment {
  const StudyEnvironment._();

  /// Distinguishes fake mode from the configured backend without embedding any
  /// token or secret: only the base URL, which is public configuration.
  static String id(String apiBaseUrl, {required bool fake}) {
    if (fake) return 'fake';
    final Uri uri = Uri.parse(apiBaseUrl);
    return 'api:${uri.scheme}://${uri.host}${uri.path}';
  }
}

class StudyOwner {
  const StudyOwner({required this.environmentId, required this.userId});

  final String environmentId;
  final String userId;

  bool get isValid => environmentId.isNotEmpty && userId.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is StudyOwner &&
      other.environmentId == environmentId &&
      other.userId == userId;

  @override
  int get hashCode => Object.hash(environmentId, userId);

  @override
  String toString() => 'StudyOwner($environmentId, $userId)';
}

/// A captured sign-in identity. The generation changes on every sign-in and
/// sign-out, so two tokens from the same account are still distinguishable
/// across sessions.
class StudySessionToken {
  const StudySessionToken({required this.owner, required this.generation});

  final StudyOwner owner;
  final int generation;

  @override
  bool operator ==(Object other) =>
      other is StudySessionToken &&
      other.owner == owner &&
      other.generation == generation;

  @override
  int get hashCode => Object.hash(owner, generation);
}

class StudyAccessException implements Exception {
  const StudyAccessException(this.message);

  final String message;

  @override
  String toString() => 'StudyAccessException: $message';
}

/// Holds the current owner and issues tokens. It is intentionally not a widget
/// or a ChangeNotifier: screens listen to their own controllers, and a repository
/// only needs to answer "is this token still the signed-in student?".
class StudyAccess {
  StudyOwner? _owner;
  int _generation = 0;

  StudyOwner? get owner => _owner;
  bool get isSignedIn => _owner != null;
  int get generation => _generation;

  StudySessionToken? get token => _owner == null
      ? null
      : StudySessionToken(owner: _owner!, generation: _generation);

  StudySessionToken signIn(StudyOwner owner) {
    _owner = owner;
    _generation += 1;
    return token!;
  }

  /// Signs out. The generation still moves so tokens captured before the
  /// sign-out can never be accepted afterwards, even if the same account signs
  /// back in later.
  void signOut() {
    _owner = null;
    _generation += 1;
  }

  bool isCurrent(StudySessionToken token) =>
      _owner != null && token == this.token;
}
