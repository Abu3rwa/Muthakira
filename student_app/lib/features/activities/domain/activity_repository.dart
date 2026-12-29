import 'activity_models.dart';

/// Published activities and the student's own runs. The page never chooses a
/// student, an attempt or an API route; every call is bound to the signed-in
/// session and the server rejects anything else.
abstract interface class ActivitiesRepository {
  Future<List<ActivitySubject>> subjects();

  Future<ActivityPage> listActivities({
    String? subjectId,
    bool general = false,
    int skip = 0,
  });

  Future<Activity> activity(String id);

  /// The raw HTML document, as `text/plain`. Paid documents require a signed
  /// request from the approved phone. Callers must sanitise it before handing
  /// it to a WebView (see `prepareActivityHtml`).
  Future<String> activityHtml(String id, {bool paid = false});

  /// Opens or resumes the single open attempt for this activity.
  Future<ActivityAttempt> startAttempt(String id, {bool paid = false});

  /// Paid work is signed by the approved phone; the server refuses it from any
  /// other phone.
  Future<ActivityAttempt> saveAttempt(
    String attemptId, {
    Map<String, Object?>? state,
    List<ActivityTask>? tasks,
    bool paid = false,
  });

  /// Closes the attempt idempotently and returns the server summary.
  Future<ActivityAttempt> completeAttempt(
    String attemptId, {
    required List<ActivityTask> tasks,
    bool paid = false,
  });

  /// The account's approved-phone binding, including the phone label and the
  /// next permitted transfer date.
  Future<ActivityDeviceBinding> deviceBinding();

  /// The phone id registered for this account on this environment, if any.
  String? knownDeviceId();

  /// Registers or re-enrols this phone. A reinstall of the same recognised
  /// phone keeps the paid term and transfer date. [force] re-stores the proof
  /// key when the local device id survived but the key did not. Moving the
  /// approved phone is an owner action in the dashboard, never a student one.
  Future<ActivityDeviceRegistration> ensureDevice({bool force = false});

  /// Buys time-limited access. [operationKey] must be reused when retrying a
  /// request whose response was lost.
  Future<ActivityUnlockResult> unlock(
    String id, {
    required String operationKey,
    int? expectedPricingVersion,
  });

  /// Recovers a purchase after a timeout without charging again.
  Future<ActivityUnlockResult> recoverPurchase(String operationKey);

  /// Issues a signed lease that permits offline playback until its deadline.
  Future<ActivityLease> offlineLease(String id, {required bool paid});

  /// The public key that signs leases for this environment.
  Future<ActivityLeaseKey> leaseKey();

  /// Replays locally recorded runs. Returns one result per draft.
  Future<List<ActivitySyncItem>> syncAttempts(List<ActivitySyncDraft> drafts);

  /// Active purchases, including activities later archived or unpublished.
  Future<ActivityPage> ownedActivities({int skip = 0});
}
