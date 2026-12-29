/// Runs one published activity inside an isolated WebView. The app owns the
/// exit control, the attempt lifecycle and the summary; the page may only post
/// bounded practice messages through the `BakirNative` channel.
///
/// Paid activities are fetched by the app over a signed request from the
/// approved phone, never by the page. A verified copy is kept for offline play
/// until the lease deadline; the store is only ever asked again online.
library;

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../app/app_context.dart';
import '../../../app/app_routes.dart';
import '../../../core/errors/error_codes.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/errors/failure.dart';
import '../../../core/storage/prefs_store.dart';
import '../../../core/theme/tokens.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/states.dart';
import '../../wallet/presentation/wallet_controller.dart';
import '../data/activity_vault.dart';
import '../domain/activity_device.dart';
import '../domain/activity_lease_verifier.dart';
import '../domain/activity_models.dart';
import '../domain/activity_repository.dart';
import '../domain/activity_sanitizer.dart';

enum _Gate { none, paywall, otherDevice, deviceUnsupported, offlineExpired }

class _PlayerData {
  const _PlayerData({
    required this.activity,
    required this.attempt,
    required this.html,
  });

  final Activity activity;

  /// A server attempt, or a local stub (empty id) while playing offline.
  final ActivityAttempt attempt;

  /// The document with the restrictive CSP already injected.
  final String html;
}

class ActivityPlayerScreen extends StatefulWidget {
  const ActivityPlayerScreen({super.key, required this.activityId});

  final String activityId;

  @override
  State<ActivityPlayerScreen> createState() => _ActivityPlayerScreenState();
}

class _ActivityPlayerScreenState extends State<ActivityPlayerScreen> {
  _PlayerData? _data;
  Activity? _activity;
  ActivityAccess? _access;
  Object? _error;
  WebViewController? _controller;

  _Gate _gate = _Gate.none;
  bool _gateBusy = false;
  String? _gateError;

  String? _deviceId;
  ActivityDeviceBinding? _binding;

  bool _offline = false;
  String? _localRunId;
  bool _savedOffline = false;

  bool _webFinished = false;
  bool _slowLoad = false;
  Timer? _watchdog;

  final Map<String, ActivityTask> _tasks = <String, ActivityTask>{};
  Map<String, Object?>? _checkpoint;
  Timer? _saveTimer;
  bool _saving = false;
  bool _saveQueued = false;
  bool _saveFailed = false;

  bool _completing = false;
  bool _completed = false;
  bool _exiting = false;
  ActivityAttempt? _finishedAttempt;

  bool get _supportsWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _saveTimer?.cancel();
    super.dispose();
  }

  Future<void> _boot() async {
    _watchdog?.cancel();
    _saveTimer?.cancel();
    setState(() {
      _data = null;
      _activity = null;
      _access = null;
      _error = null;
      _controller = null;
      _gate = _Gate.none;
      _gateBusy = false;
      _gateError = null;
      _deviceId = null;
      _binding = null;
      _offline = false;
      _localRunId = null;
      _savedOffline = false;
      _webFinished = false;
      _slowLoad = false;
      _saving = false;
      _saveQueued = false;
      _saveFailed = false;
      _completing = false;
      _completed = false;
      _exiting = false;
      _finishedAttempt = null;
      _tasks.clear();
      _checkpoint = null;
    });
    final ActivitiesRepository repository = context.activities;
    try {
      final Activity activity = await repository.activity(widget.activityId);
      if (!mounted) return;
      _activity = activity;
      final ActivityAccess access = activity.access;
      if (access.isLocked || access.isExpired) {
        await _recoverPendingPurchase(activity);
        return;
      }
      if (access.isOtherDevice) {
        await _refreshBinding();
        if (!mounted) return;
        await _purgeMovedCopy(activity);
        if (!mounted) return;
        setState(() => _gate = _Gate.otherDevice);
        return;
      }
      if (access.isUnavailable) {
        setState(
          () => _error = AppFailure.api(
            code: ErrorCodes.activityUnavailable,
            status: 404,
          ),
        );
        return;
      }
      await _open(activity, access: access);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isOffline) {
        await _openSaved();
        return;
      }
      await _handleAccessFailure(failure);
    } catch (_) {
      if (mounted) setState(() => _error = const AppFailure.unknown());
    }
  }

  Activity _withAccess(Activity activity, ActivityAccess access) =>
      Activity.fromJson(<String, Object?>{
        ...activity.toJson(),
        'access': access.toJson(),
      });

  Future<void> _recoverPendingPurchase(Activity activity) async {
    final ActivitiesRepository repository = context.activities;
    final PrefsStore prefs = context.services.prefs;
    final WalletController wallet = context.walletController;
    final String? key = prefs.activityOperationKey(widget.activityId);
    if (key == null || key.isEmpty) {
      _showPaywall(activity);
      return;
    }
    try {
      final ActivityUnlockResult result = await repository.recoverPurchase(key);
      await prefs.clearActivityOperationKey(widget.activityId);
      unawaited(wallet.refresh());
      if (!mounted) return;
      if (result.access.isOpenable) {
        final Activity updated = _withAccess(activity, result.access);
        _activity = updated;
        await _open(updated, access: result.access);
      } else {
        _showPaywall(activity);
      }
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isOffline) {
        await _openSaved();
        return;
      }
      if (failure.code == ErrorCodes.activityPurchaseNotFound) {
        await prefs.clearActivityOperationKey(widget.activityId);
        if (!mounted) return;
        _showPaywall(activity);
        return;
      }
      setState(() => _error = failure);
    }
  }

  void _showPaywall(Activity activity) {
    setState(() {
      _activity = activity;
      _access = activity.access;
      _gate = _Gate.paywall;
      _gateBusy = false;
      _gateError = null;
      _data = null;
      _controller = null;
      _error = null;
    });
    unawaited(context.walletController.refresh());
  }

  /// 402/409 answers from the store or the content endpoint. Paid content is
  /// never opened by falling back to a free copy.
  Future<void> _handleAccessFailure(AppFailure failure) async {
    if (!mounted) return;
    final Activity? activity = _activity;
    switch (failure.code) {
      case ErrorCodes.activityLocked:
      case ErrorCodes.activityExpired:
        if (activity == null) {
          setState(() => _error = failure);
          return;
        }
        final String state = failure.code == ErrorCodes.activityLocked
            ? ActivityAccessState.locked
            : ActivityAccessState.expired;
        final ActivityAccess next = activity.access.copyWith(state: state);
        _access = next;
        _activity = _withAccess(activity, next);
        setState(() {
          _gate = _Gate.paywall;
          _gateBusy = false;
          _gateError = null;
          _data = null;
          _controller = null;
        });
        unawaited(context.walletController.refresh());
      case ErrorCodes.activityOtherDevice:
        if (activity == null) {
          setState(() => _error = failure);
          return;
        }
        await _purgeMovedCopy(activity);
        if (!mounted) return;
        setState(() {
          _gate = _Gate.otherDevice;
          _gateBusy = false;
          _gateError = null;
          _data = null;
          _controller = null;
        });
        await _refreshBinding();
      case ErrorCodes.activityPriceChanged:
        await _refreshAccess(showPriceChanged: true);
      case ErrorCodes.activityDeviceUnsupported:
        setState(() {
          _gate = _Gate.deviceUnsupported;
          _gateBusy = false;
          _gateError = null;
          _data = null;
          _controller = null;
        });
      default:
        setState(() => _error = failure);
    }
  }

  static bool _isProofFailure(AppFailure failure) =>
      failure.code == ErrorCodes.activityDeviceProofRequired ||
      failure.code == ErrorCodes.activityDeviceProofInvalid ||
      failure.code == ErrorCodes.activityDeviceProofExpired ||
      failure.code == ErrorCodes.activityDeviceRequired ||
      failure.code == ErrorCodes.activityDeviceUnknown;

  static bool _isDeviceFailure(AppFailure failure) =>
      failure.code == ErrorCodes.activityDeviceUnsupported;

  Future<void> _open(
    Activity activity, {
    ActivityAccess? access,
    bool retryProof = true,
  }) async {
    final ActivitiesRepository repository = context.activities;
    final ActivityAccess effective = access ?? activity.access;
    final bool paid = effective.isPaid;
    String? deviceId;
    ActivityDeviceBinding? binding;
    if (paid) {
      try {
        if (!retryProof) {
          // The stored proof key was rejected; re-enrol this phone without
          // moving the approved-phone binding.
          final ActivityDeviceRegistration registration = await repository
              .ensureDevice(force: true);
          deviceId = registration.deviceId;
          binding = registration.binding;
        } else {
          final String? known = repository.knownDeviceId();
          if (known == null || known.isEmpty) {
            final ActivityDeviceRegistration registration = await repository
                .ensureDevice();
            deviceId = registration.deviceId;
            binding = registration.binding;
          } else {
            deviceId = known;
            binding = await repository.deviceBinding();
          }
        }
      } on AppFailure catch (failure) {
        if (!mounted) return;
        if (failure.isOffline) {
          await _openSaved();
          return;
        }
        if (_isDeviceFailure(failure) || _isProofFailure(failure)) {
          _deviceId = repository.knownDeviceId();
          final bool unsupported = _isDeviceFailure(failure);
          setState(() {
            _activity = activity;
            _access = effective;
            _gate = unsupported ? _Gate.deviceUnsupported : _Gate.otherDevice;
            _gateBusy = false;
            _gateError = unsupported
                ? null
                : context.l10n.errorActivityDeviceNotActivated;
            _data = null;
            _controller = null;
          });
          return;
        }
        setState(() => _error = failure);
        return;
      }
      if (!mounted) return;
      _deviceId = deviceId;
      _binding = binding;
      if (binding.hasDevice && binding.activeDeviceId != deviceId) {
        await _purgeMovedCopy(activity);
        if (!mounted) return;
        setState(() {
          _activity = activity;
          _access = effective;
          _gate = _Gate.otherDevice;
          _gateBusy = false;
          _gateError = null;
          _data = null;
          _controller = null;
        });
        return;
      }
    }
    try {
      final String raw = await repository.activityHtml(
        widget.activityId,
        paid: paid,
      );
      if (activityHtmlBytes(raw) > activityMaxHtmlBytes) {
        throw AppFailure.api(
          code: ErrorCodes.activityHtmlTooLarge,
          status: 413,
        );
      }
      final ActivityAttempt attempt = await repository.startAttempt(
        widget.activityId,
        paid: paid,
      );
      if (!mounted) return;
      _tasks
        ..clear()
        ..addEntries(
          attempt.tasks.map(
            (ActivityTask task) =>
                MapEntry<String, ActivityTask>(task.id, task),
          ),
        );
      _checkpoint = attempt.state;
      final _PlayerData data = _PlayerData(
        activity: activity,
        attempt: attempt,
        html: prepareActivityHtml(raw),
      );
      setState(() {
        _data = data;
        _activity = activity;
        _access = effective;
        _gate = _Gate.none;
        _gateBusy = false;
        _gateError = null;
        _error = null;
        _offline = false;
        _localRunId = null;
        _savedOffline = false;
        _webFinished = false;
        _slowLoad = false;
        _completed = false;
        _completing = false;
        _finishedAttempt = null;
        _saveFailed = false;
      });
      if (_supportsWebView) await _attachController(data);
      unawaited(_saveOfflineCopy(activity, effective, raw));
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isOffline) {
        await _openSaved();
        return;
      }
      if (paid && retryProof && _isProofFailure(failure)) {
        await _open(activity, access: effective, retryProof: false);
        return;
      }
      await _handleAccessFailure(failure);
    }
  }

  Future<void> _refreshBinding() async {
    final ActivitiesRepository repository = context.activities;
    final String? known = repository.knownDeviceId();
    try {
      final ActivityDeviceBinding binding = await repository.deviceBinding();
      if (!mounted) return;
      setState(() {
        _deviceId = known;
        _binding = binding;
      });
    } on AppFailure {
      // The gate still explains the state; opening re-checks the server.
    }
  }

  /// The phone is no longer approved for paid activities, so it keeps none:
  /// the cached document, local runs and unsent drafts are removed. The server
  /// refuses this phone's requests anyway; this only makes the device agree.
  Future<void> _purgeMovedCopy([Activity? target]) async {
    try {
      final Activity? activity = target ?? _activity;
      if (activity == null || !activity.access.isPaid) return;
      await context.services.activitiesVault.purge(widget.activityId);
      if (mounted) setState(() => _savedOffline = false);
    } on Object {
      // A failed purge must not hide the gate.
    }
  }

  Future<void> _refreshAccess({bool showPriceChanged = false}) async {
    final ActivitiesRepository repository = context.activities;
    try {
      final Activity activity = await repository.activity(widget.activityId);
      if (!mounted) return;
      if (showPriceChanged) context.snack(context.l10n.activityPriceChangedBody);
      _showPaywall(activity);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (!failure.isOffline) setState(() => _error = failure);
    }
  }

  /// Saves a verified copy with its signed lease. Any failure only means no
  /// offline copy; the online run continues untouched.
  Future<void> _saveOfflineCopy(
    Activity activity,
    ActivityAccess access,
    String raw,
  ) async {
    final ActivitiesRepository repository = context.activities;
    final ActivityVault vault = context.services.activitiesVault;
    final PrefsStore prefs = context.services.prefs;
    final String environmentId = context.services.studyEnvironmentId;
    final String userId = context.auth.userId ?? '';
    final String deviceId = _deviceId ?? repository.knownDeviceId() ?? '';
    final DateTime? trusted = vault.trustedTime;
    try {
      final ActivityLease lease = await repository.offlineLease(
        widget.activityId,
        paid: access.isPaid,
      );
      final ActivityLeaseKey key = await repository.leaseKey();
      final String digest = sha256.convert(utf8.encode(raw)).toString();
      final ActivityLeaseVerdict verdict = const ActivityLeaseVerifier().verify(
        lease,
        key: key,
        activityId: widget.activityId,
        userId: userId,
        deviceId: deviceId,
        sha256: digest,
        revision: activity.htmlVersion,
        trustedTime: trusted,
      );
      if (!verdict.valid) return;
      await vault.saveLeaseKey(key);
      await prefs.setActivityLeaseKey(
        environmentId,
        jsonEncode(key.toJson()),
      );
      final DateTime? serverTime = lease.serverTime;
      if (serverTime != null) await vault.touchTrustedTime(serverTime);
      final bool saved = await vault.saveDownload(
        activity: activity,
        html: raw,
        lease: lease,
        sha256: digest,
      );
      if (saved && mounted) setState(() => _savedOffline = true);
    } on Object {
      // No offline copy is better than a copy that cannot be verified.
    }
  }

  ActivityLeaseKey? _storedLeaseKey() {
    final ActivityLeaseKey? saved = context.services.activitiesVault.leaseKey;
    if (saved != null) return saved;
    final String? raw = context.services.prefs.activityLeaseKey(
      context.services.studyEnvironmentId,
    );
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is Map
          ? ActivityLeaseKey.fromJson(decoded.cast<String, Object?>())
          : null;
    } on Object {
      return null;
    }
  }

  Future<void> _openSaved() async {
    final ActivityVault vault = context.services.activitiesVault;
    final String userId = context.auth.userId ?? '';
    final String? known = context.activities.knownDeviceId();
    final ActivityLeaseKey? key = _storedLeaseKey();
    final DateTime? trusted = vault.trustedTime;
    try {
      final ActivityDownload? download = await vault.download(
        widget.activityId,
      );
      final String? html = await vault.readHtml(widget.activityId);
      if (!mounted) return;
      if (download == null || html == null || key == null) {
        if (_error == null) {
          setState(() => _error = const AppFailure.network());
        }
        return;
      }
      final String digest = sha256.convert(utf8.encode(html)).toString();
      final ActivityLeaseVerdict verdict = const ActivityLeaseVerifier().verify(
        download.lease,
        key: key,
        activityId: widget.activityId,
        userId: userId,
        deviceId: _deviceId ?? known ?? '',
        sha256: digest,
        revision: download.revision,
        trustedTime: trusted,
      );
      if (!verdict.valid) {
        setState(() {
          _gate = _Gate.offlineExpired;
          _gateBusy = false;
          _gateError = null;
          _data = null;
          _controller = null;
          _error = null;
        });
        return;
      }
      final ActivityLocalRun? run = vault.openRun(widget.activityId);
      final List<ActivityTask> tasks = run?.tasks ?? const <ActivityTask>[];
      _tasks
        ..clear()
        ..addEntries(
          tasks.map(
            (ActivityTask task) =>
                MapEntry<String, ActivityTask>(task.id, task),
          ),
        );
      _checkpoint = run?.state;
      _localRunId = run?.clientAttemptId;
      final ActivityAttempt attempt = ActivityAttempt(
        id: '',
        activityId: widget.activityId,
        htmlVersion: download.revision,
        connected: download.activity.isConnected,
        status: 'open',
        state: run?.state,
        tasks: tasks,
        summary: AttemptSummary.fromTasks(tasks),
      );
      final _PlayerData data = _PlayerData(
        activity: download.activity,
        attempt: attempt,
        html: prepareActivityHtml(html),
      );
      setState(() {
        _data = data;
        _activity = download.activity;
        _access = download.activity.access;
        _offline = true;
        _savedOffline = true;
        _gate = _Gate.none;
        _gateBusy = false;
        _gateError = null;
        _error = null;
        _webFinished = false;
        _slowLoad = false;
        _completed = false;
        _completing = false;
        _finishedAttempt = null;
        _saveFailed = false;
      });
      if (_supportsWebView) await _attachController(data);
    } on Object {
      if (mounted && _error == null) {
        setState(() => _error = const AppFailure.network());
      }
    }
  }

  Future<void> _attachController(_PlayerData data) async {
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(context.scheme.surface)
      ..addJavaScriptChannel('BakirNative', onMessageReceived: _onPageMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final Uri? uri = Uri.tryParse(request.url);
            if (uri != null &&
                (uri.scheme == 'about' || uri.scheme == 'data')) {
              return NavigationDecision.navigate;
            }
            // http(s), file, content, intent and custom schemes never load.
            return NavigationDecision.prevent;
          },
          onPageFinished: (String url) => _onPageFinished(),
          onWebResourceError: (WebResourceError error) {
            debugPrint('activity resource error: ${error.description}');
          },
        ),
      );
    if (defaultTargetPlatform == TargetPlatform.android) {
      final AndroidWebViewController android =
          controller.platform as AndroidWebViewController;
      await android.setAllowFileAccess(false);
      await android.setAllowContentAccess(false);
      await android.setGeolocationEnabled(false);
      await android.setMediaPlaybackRequiresUserGesture(true);
      await android.setMixedContentMode(MixedContentMode.neverAllow);
      await android.setPaymentRequestEnabled(false);
    }
    if (!mounted) return;
    setState(() => _controller = controller);
    _startWatchdog();
    await controller.loadHtmlString(data.html, baseUrl: 'about:blank');
  }

  void _startWatchdog() {
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 12), () {
      if (mounted && !_webFinished) setState(() => _slowLoad = true);
    });
  }

  void _onPageFinished() {
    _watchdog?.cancel();
    if (!mounted) return;
    setState(() {
      _webFinished = true;
      _slowLoad = false;
    });
  }

  void _onPageMessage(JavaScriptMessage message) {
    final ActivityMessage? parsed = parseActivityMessage(message.message);
    if (parsed == null) return;
    switch (parsed) {
      case ActivityReadyMessage():
        _watchdog?.cancel();
        if (mounted && !_webFinished) setState(() => _webFinished = true);
      case ActivityTaskMessage(:final ActivityTask task):
        _tasks[task.id] = task;
        _scheduleSave();
      case ActivityCheckpointMessage(:final Map<String, Object?> state):
        _checkpoint = state;
        _scheduleSave();
      case ActivityCompleteMessage():
        unawaited(_finish());
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 1200), _save);
  }

  Future<void> _save() async {
    final _PlayerData? data = _data;
    if (data == null || _completing || _completed) return;
    if (_offline) {
      await _saveLocal(closed: false);
      return;
    }
    if (!data.attempt.isOpen) return;
    if (_saving) {
      _saveQueued = true;
      return;
    }
    final ActivitiesRepository repository = context.activities;
    _saving = true;
    try {
      await repository.saveAttempt(
        data.attempt.id,
        state: _checkpoint,
        tasks: _tasks.values.toList(growable: false),
        paid: data.activity.access.isPaid,
      );
      if (mounted) setState(() => _saveFailed = false);
    } on AppFailure {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      _saving = false;
      if (_saveQueued) {
        _saveQueued = false;
        _scheduleSave();
      }
    }
  }

  Future<void> _saveLocal({required bool closed}) async {
    final _PlayerData? data = _data;
    if (data == null) return;
    final ActivityVault vault = context.services.activitiesVault;
    _localRunId ??= newActivityAttemptId();
    await vault.saveRun(
      ActivityLocalRun(
        clientAttemptId: _localRunId!,
        activityId: widget.activityId,
        htmlVersion: data.attempt.htmlVersion,
        updatedAt: DateTime.now(),
        state: _checkpoint,
        tasks: _tasks.values.toList(growable: false),
        closed: closed,
      ),
    );
  }

  Future<void> _finish() async {
    if (_completing || _completed) return;
    final _PlayerData? data = _data;
    if (data == null) return;
    final List<ActivityTask> tasks = _tasks.values.toList(growable: false);
    _saveTimer?.cancel();
    setState(() => _completing = true);
    if (_offline) {
      await _saveLocal(closed: true);
      if (!mounted) return;
      setState(() {
        _completing = false;
        _completed = true;
        _finishedAttempt = null;
      });
      await _showSummary(
        summary: AttemptSummary.fromTasks(tasks),
        saved: true,
        queued: true,
      );
      return;
    }
    final ActivitiesRepository repository = context.activities;
    ActivityAttempt? attempt;
    try {
      attempt = await repository.completeAttempt(
        data.attempt.id,
        tasks: tasks,
        paid: data.activity.access.isPaid,
      );
    } on AppFailure {
      attempt = null;
    }
    if (!mounted) return;
    setState(() {
      _completing = false;
      _completed = true;
      _finishedAttempt = attempt;
    });
    final AttemptSummary summary =
        _finishedAttempt?.summary ?? AttemptSummary.fromTasks(tasks);
    await _showSummary(summary: summary, saved: _finishedAttempt != null);
  }

  Future<void> _showSummary({
    required AttemptSummary summary,
    required bool saved,
    bool queued = false,
  }) async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => _SummarySheet(
        summary: summary,
        saved: saved,
        queued: queued,
        onTryAgain: () {
          Navigator.of(sheetContext).pop();
          unawaited(_retry());
        },
        onClose: () {
          Navigator.of(sheetContext).pop();
          if (mounted) context.pop();
        },
      ),
    );
  }

  Future<void> _retry() async {
    final _PlayerData? data = _data;
    if (data == null) return;
    setState(() {
      _tasks.clear();
      _checkpoint = null;
      _completed = false;
      _completing = false;
      _finishedAttempt = null;
      _webFinished = false;
      _slowLoad = false;
      _saveFailed = false;
    });
    if (_offline) {
      _localRunId = newActivityAttemptId();
      await _saveLocal(closed: false);
      if (!mounted) return;
      _reloadPage();
      return;
    }
    final ActivitiesRepository repository = context.activities;
    try {
      final bool paid = data.activity.access.isPaid;
      ActivityAttempt attempt;
      try {
        attempt = await repository.startAttempt(
          widget.activityId,
          paid: paid,
        );
      } on AppFailure catch (failure) {
        if (paid && _isProofFailure(failure)) {
          await repository.ensureDevice(force: true);
          attempt = await repository.startAttempt(
            widget.activityId,
            paid: true,
          );
        } else {
          rethrow;
        }
      }
      if (!mounted) return;
      final _PlayerData next = _PlayerData(
        activity: data.activity,
        attempt: attempt,
        html: data.html,
      );
      setState(() => _data = next);
      if (_supportsWebView) await _attachController(next);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isOffline) {
        await _openSaved();
        return;
      }
      await _handleAccessFailure(failure);
    }
  }

  Future<void> _confirmRestart() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(context.l10n.activityRestartTitle),
        content: Text(context.l10n.activityRestartBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.l10n.activityRestartConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) await _retry();
  }

  Future<void> _confirmUnlock() async {
    final Activity? activity = _activity;
    if (activity == null || _gateBusy) return;
    final ActivityAccess access = _access ?? activity.access;
    unawaited(context.walletController.refresh());
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final int? days = access.durationDays;
        return AlertDialog(
          title: Text(context.l10n.activityUnlockTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(context.l10n.activityUnlockBody),
                const SizedBox(height: AppSpacing.sm),
                if (access.priceCredits > 0 && days != null)
                  Text(
                    context.l10n.activityUnlockPrice(
                      context.fmt.integer(access.priceCredits),
                      context.fmt.integer(days),
                    ),
                    style: context.text.titleMedium,
                  ),
                const SizedBox(height: AppSpacing.xxs),
                AnimatedBuilder(
                  animation: context.walletController,
                  builder: (BuildContext context, Widget? child) => Text(
                    context.l10n.activityUnlockBalance(
                      context.fmt.integer(context.walletController.available),
                    ),
                    style: context.text.bodyMedium?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.activityUnlockOnePhone,
                  style: context.text.bodySmall?.copyWith(
                    color: context.scheme.onSurfaceVariant,
                  ),
                ),
                if (_gateError != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _gateError!,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.l10n.activityUnlockConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed == true) await _unlock(activity);
  }

  Future<void> _unlock(Activity activity) async {
    if (_gateBusy) return;
    final ActivityAccess access = _access ?? activity.access;
    final String activityId = activity.id;
    final PrefsStore prefs = context.services.prefs;
    final WalletController wallet = context.walletController;
    String? key = prefs.activityOperationKey(activityId);
    if (key == null || key.isEmpty) {
      key = newActivityOperationKey();
      await prefs.setActivityOperationKey(activityId, key);
    }
    final String operationKey = key;
    setState(() {
      _gateBusy = true;
      _gateError = null;
    });
    try {
      final ActivityUnlockResult result = await _purchase(
        activityId,
        operationKey,
        access.pricingVersion,
      );
      await prefs.clearActivityOperationKey(activityId);
      unawaited(wallet.refresh());
      if (!mounted) return;
      setState(() => _gateBusy = false);
      if (!result.access.isOpenable) {
        await _refreshAccess();
        return;
      }
      final Activity updated = _withAccess(activity, result.access);
      _activity = updated;
      await _open(updated, access: result.access);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (failure.isTimeout || failure.isOffline) {
        await _recoverAfterTimeout(activity, operationKey);
        return;
      }
      if (failure.code == ErrorCodes.activityPriceChanged ||
          failure.code == ErrorCodes.activityNotOnSale) {
        await prefs.clearActivityOperationKey(activityId);
        if (!mounted) return;
        setState(() {
          _gateBusy = false;
          _gateError = context.l10n.activityPriceChangedBody;
        });
        await _refreshAccess();
        return;
      }
      if (failure.code == ErrorCodes.insufficientCredits) {
        await prefs.clearActivityOperationKey(activityId);
        if (!mounted) return;
        setState(() {
          _gateBusy = false;
          _gateError = context.l10n.activityUnlockNotEnough;
        });
        unawaited(wallet.refresh());
        return;
      }
      setState(() {
        _gateBusy = false;
        _gateError = failureMessage(context.l10n, failure);
      });
    }
  }

  Future<ActivityUnlockResult> _purchase(
    String activityId,
    String operationKey,
    int pricingVersion,
  ) async {
    final ActivitiesRepository repository = context.activities;
    try {
      return await repository.unlock(
        activityId,
        operationKey: operationKey,
        expectedPricingVersion: pricingVersion,
      );
    } on AppFailure catch (failure) {
      if (!_isProofFailure(failure)) rethrow;
      await repository.ensureDevice(force: true);
      return repository.unlock(
        activityId,
        operationKey: operationKey,
        expectedPricingVersion: pricingVersion,
      );
    }
  }

  Future<void> _recoverAfterTimeout(
    Activity activity,
    String operationKey,
  ) async {
    final ActivitiesRepository repository = context.activities;
    final PrefsStore prefs = context.services.prefs;
    final WalletController wallet = context.walletController;
    try {
      final ActivityUnlockResult result = await repository.recoverPurchase(
        operationKey,
      );
      await prefs.clearActivityOperationKey(activity.id);
      unawaited(wallet.refresh());
      if (!mounted) return;
      setState(() => _gateBusy = false);
      if (!result.access.isOpenable) {
        await _refreshAccess();
        return;
      }
      final Activity updated = _withAccess(activity, result.access);
      _activity = updated;
      await _open(updated, access: result.access);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      if (!failure.isOffline &&
          failure.code == ErrorCodes.activityPurchaseNotFound) {
        await prefs.clearActivityOperationKey(activity.id);
      }
      if (!mounted) return;
      setState(() {
        _gateBusy = false;
        _gateError = context.l10n.activityUnlockUnconfirmed;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _gateBusy = false;
        _gateError = context.l10n.activityUnlockUnconfirmed;
      });
    }
  }

  Future<void> _removeDownload() async {
    final ActivityVault vault = context.services.activitiesVault;
    await vault.removeDownload(widget.activityId);
    if (!mounted) return;
    setState(() => _savedOffline = false);
    context.snack(context.l10n.activityRemoveDownloadDone);
    if (_offline) {
      _watchdog?.cancel();
      _saveTimer?.cancel();
      setState(() {
        _offline = false;
        _data = null;
        _controller = null;
        _gate = _Gate.offlineExpired;
        _gateBusy = false;
        _gateError = null;
      });
    }
  }

  void _reloadPage() {
    final _PlayerData? data = _data;
    final WebViewController? controller = _controller;
    if (data == null || controller == null) {
      unawaited(_boot());
      return;
    }
    _watchdog?.cancel();
    setState(() {
      _webFinished = false;
      _slowLoad = false;
    });
    _startWatchdog();
    unawaited(controller.loadHtmlString(data.html, baseUrl: 'about:blank'));
  }

  Future<void> _handleExit() async {
    if (_exiting) return;
    _exiting = true;
    _saveTimer?.cancel();
    final _PlayerData? data = _data;
    if (data != null && !_completed) {
      await _save();
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final String title =
        _activity?.title ??
        _data?.activity.title ??
        context.l10n.activitiesTitle;
    final bool canRestart =
        _gate == _Gate.none &&
        _data != null &&
        _controller != null &&
        _data!.activity.isConnected;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        unawaited(_handleExit());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => unawaited(_handleExit()),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: <Widget>[
            if (canRestart)
              IconButton(
                onPressed: _completing ? null : _confirmRestart,
                icon: const Icon(Icons.restart_alt_rounded),
                tooltip: context.l10n.activityRestart,
              ),
            if (_savedOffline)
              PopupMenuButton<String>(
                tooltip: context.l10n.activityDownloaded,
                icon: const Icon(Icons.download_done_rounded),
                onSelected: (String value) {
                  if (value == 'remove') unawaited(_removeDownload());
                },
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        enabled: false,
                        child: Text(context.l10n.activityDownloaded),
                      ),
                      PopupMenuItem<String>(
                        value: 'remove',
                        child: Text(context.l10n.activityRemoveDownload),
                      ),
                    ],
              ),
          ],
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    switch (_gate) {
      case _Gate.deviceUnsupported:
        return EmptyView(
          title: context.l10n.activityDeviceUnsupportedTitle,
          message: context.l10n.activityDeviceUnsupportedBody,
          icon: Icons.smartphone_outlined,
        );
      case _Gate.offlineExpired:
        return EmptyView(
          title: context.l10n.activityOfflineTitle,
          message: context.l10n.activityOfflineExpiredBody,
          icon: Icons.cloud_off_outlined,
          action: PrimaryButton(
            label: context.l10n.retry,
            icon: Icons.refresh_rounded,
            onPressed: () => unawaited(_boot()),
            expanded: false,
          ),
        );
      case _Gate.otherDevice:
        return _otherDeviceBody();
      case _Gate.paywall:
        return _paywallBody();
      case _Gate.none:
        break;
    }
    final Object? error = _error;
    if (error != null) {
      return ErrorView(
        failure: error is AppFailure ? error : const AppFailure.network(),
        onRetry: () => unawaited(_boot()),
      );
    }
    final _PlayerData? data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_supportsWebView) {
      return EmptyView(
        title: context.l10n.activityUnsupported,
        message: context.l10n.activityUnsupportedHint,
        icon: Icons.phone_android_outlined,
      );
    }
    final WebViewController? controller = _controller;
    return Column(
      children: <Widget>[
        if (_offline)
          _offlineNotice()
        else if (!data.activity.isConnected)
          _standaloneNotice(),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (controller != null)
                WebViewWidget(controller: controller)
              else
                const SizedBox.shrink(),
              if (!_webFinished || _completing) _loadingOverlay(),
              if (!_offline &&
                  data.activity.isConnected &&
                  _webFinished &&
                  !_completed &&
                  (_saving || _saveFailed))
                _saveStatusBar(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _paywallBody() {
    final ActivityAccess access =
        _access ?? const ActivityAccess(state: ActivityAccessState.locked);
    final Activity? activity = _activity;
    final int? days = access.durationDays;
    final bool priced = access.priceCredits > 0 && days != null;
    final bool expired = access.isExpired;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        const SizedBox(height: AppSpacing.lg),
        Icon(
          Icons.lock_outline_rounded,
          size: 56,
          color: context.scheme.primary,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          activity?.title ?? context.l10n.activitiesTitle,
          style: context.text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          expired
              ? context.l10n.errorActivityExpired
              : context.l10n.activityUnlockBody,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (priced)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    context.l10n.activityUnlockPrice(
                      context.fmt.integer(access.priceCredits),
                      context.fmt.integer(days),
                    ),
                    style: context.text.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  AnimatedBuilder(
                    animation: context.walletController,
                    builder: (BuildContext context, Widget? child) => Text(
                      context.l10n.activityUnlockBalance(
                        context.fmt.integer(context.walletController.available),
                      ),
                      style: context.text.bodyMedium?.copyWith(
                        color: context.scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l10n.activityUnlockOnePhone,
                    style: context.text.bodySmall?.copyWith(
                      color: context.scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Text(
            context.l10n.errorActivityNotOnSale,
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(
              color: context.scheme.error,
            ),
          ),
        if (_gateError != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(
            _gateError!,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: context.l10n.activityUnlockConfirm,
          icon: Icons.lock_open_rounded,
          isLoading: _gateBusy,
          onPressed: access.canPurchase && priced ? _confirmUnlock : null,
        ),
      ],
    );
  }

  Widget _otherDeviceBody() {
    final ActivityDeviceBinding? binding = _binding;
    final String device = (binding?.deviceLabel ?? '').trim().isEmpty
        ? context.l10n.activityBadgeOtherDevice
        : binding!.deviceLabel!;
    final String body = context.l10n.activityOtherDeviceBody(device);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: <Widget>[
        const SizedBox(height: AppSpacing.lg),
        Icon(
          Icons.smartphone_outlined,
          size: 56,
          color: context.scheme.onSurfaceVariant,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _activity?.title ?? context.l10n.activityOtherDeviceTitle,
          style: context.text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.l10n.activityOtherDeviceTitle,
          style: context.text.titleSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          body,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(
            color: context.scheme.onSurfaceVariant,
          ),
        ),
        if (_gateError != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(
            _gateError!,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(
              color: context.scheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: context.l10n.support,
          icon: Icons.support_agent_rounded,
          onPressed: () => context.push(Routes.support),
        ),
        const SizedBox(height: AppSpacing.xs),
        SecondaryButton(
          label: context.l10n.retry,
          onPressed: _gateBusy ? null : () => unawaited(_boot()),
        ),
      ],
    );
  }

  Widget _offlineNotice() {
    final ColorScheme scheme = context.scheme;
    return Container(
      width: double.infinity,
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              context.l10n.activityOfflineTitle,
              style: context.text.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _standaloneNotice() {
    final ColorScheme scheme = context.scheme;
    return Container(
      width: double.infinity,
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              context.l10n.activityStandaloneNotice,
              style: context.text.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingOverlay() {
    final ColorScheme scheme = context.scheme;
    return Container(
      color: scheme.surface.withValues(alpha: 0.94),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const CircularProgressIndicator(),
          const SizedBox(height: AppSpacing.md),
          Text(
            _completing
                ? context.l10n.activitySavingResult
                : context.l10n.activityLoading,
            textAlign: TextAlign.center,
          ),
          if (_slowLoad && !_completing) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.activitySlowLoad,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: _reloadPage,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.l10n.activityReload),
            ),
          ],
        ],
      ),
    );
  }

  Widget _saveStatusBar() {
    final ColorScheme scheme = context.scheme;
    final bool failed = _saveFailed && !_saving;
    return PositionedDirectional(
      start: AppSpacing.md,
      end: AppSpacing.md,
      bottom: AppSpacing.md,
      child: IgnorePointer(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: failed ? scheme.errorContainer : scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (_saving)
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    Icons.error_outline,
                    size: 14,
                    color: scheme.onErrorContainer,
                  ),
                const SizedBox(width: AppSpacing.xxs),
                Text(
                  failed
                      ? context.l10n.activitySaveFailed
                      : context.l10n.activitySaving,
                  style: context.text.labelSmall?.copyWith(
                    color: failed
                        ? scheme.onErrorContainer
                        : scheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummarySheet extends StatelessWidget {
  const _SummarySheet({
    required this.summary,
    required this.saved,
    required this.onTryAgain,
    required this.onClose,
    this.queued = false,
  });

  final AttemptSummary summary;
  final bool saved;
  final bool queued;
  final VoidCallback onTryAgain;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              context.l10n.activityFinishedTitle,
              style: context.text.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (queued) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.activityQueuedResult,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else if (!saved) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.activitySummaryNotSaved,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _SummaryRow(
              icon: Icons.checklist_rounded,
              label: context.l10n.activitySummaryTotal(
                context.fmt.integer(summary.totalTasks),
              ),
            ),
            _SummaryRow(
              icon: Icons.check_circle_outline,
              label: context.l10n.activitySummaryFirstTry(
                context.fmt.integer(summary.firstTryCorrect),
              ),
            ),
            _SummaryRow(
              icon: Icons.flag_outlined,
              label: context.l10n.activitySummaryReview(
                context.fmt.integer(summary.needsReview),
              ),
            ),
            _SummaryRow(
              icon: Icons.lightbulb_outline,
              label: context.l10n.activitySummaryHints(
                context.fmt.integer(summary.hints),
              ),
            ),
            _SummaryRow(
              icon: Icons.visibility_outlined,
              label: context.l10n.activitySummaryReveals(
                context.fmt.integer(summary.reveals),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: context.l10n.activityTryAgain,
              icon: Icons.refresh_rounded,
              onPressed: onTryAgain,
            ),
            const SizedBox(height: AppSpacing.xs),
            SecondaryButton(
              label: context.l10n.activityClose,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = context.scheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(label, style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}
