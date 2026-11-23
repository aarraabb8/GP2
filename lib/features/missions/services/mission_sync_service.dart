import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mission_config.dart';
import '../models/mission_visit.dart';
import 'mission_backend.dart';
import 'mission_visit_store.dart';

/// Source of "is there a network?" signals. Replaceable in tests.
abstract interface class ConnectivitySource {
  Future<bool> isOnline();
  Stream<bool> get changes;
}

class PlusConnectivitySource implements ConnectivitySource {
  final _c = Connectivity();

  static bool _online(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);

  @override
  Future<bool> isOnline() async => _online(await _c.checkConnectivity());

  @override
  Stream<bool> get changes => _c.onConnectivityChanged.map(_online);
}

/// Moves captured visits from the device to the server, then follows the
/// server's verification result.
///
/// Order per visit: upload photo → submit evidence → wait for verification.
/// A finished upload never changes the stamp; only the server's answer does.
/// Every step is idempotent (fixed object path per visit, `visit_id` as the
/// server's primary key), so retries after a crash or a lost response are
/// safe and never create a second visit or a second stamp.
class MissionSyncService extends ChangeNotifier {
  MissionSyncService({
    required this.store,
    required this.backend,
    ConnectivitySource? connectivity,
    this.config = MissionConfig.standard,
    DateTime Function()? clock,
  })  : _connectivity = connectivity ?? PlusConnectivitySource(),
        _clock = clock ?? DateTime.now;

  static MissionSyncService? _instance;
  static MissionSyncService get instance => _instance ??= MissionSyncService(
        store: MissionVisitStore.instance,
        backend: SupabaseMissionBackend(),
      );
  @visibleForTesting
  static set instance(MissionSyncService s) => _instance = s;

  final MissionVisitStore store;
  final MissionBackend backend;
  final MissionConfig config;
  final ConnectivitySource _connectivity;
  final DateTime Function() _clock;

  static const _lastSyncKey = 'missions_last_synced_at';

  StreamSubscription<bool>? _sub;
  Timer? _retryTimer;
  Future<void>? _running;
  bool _online = true;
  DateTime? _lastSyncedAt;
  String? _blockedReason;

  bool get isOnline => _online;
  bool get isSyncing => _running != null;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Why nothing can be uploaded right now (`demo`, `signed_out`,
  /// `not_deployed`), or null.
  String? get blockedReason => _blockedReason;

  /// Starts listening for connectivity. Safe to call more than once.
  Future<void> start() async {
    if (_sub != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastSyncKey);
      _lastSyncedAt = raw == null ? null : DateTime.tryParse(raw);
      _online = await _connectivity.isOnline();
    } catch (_) {}
    _sub = _connectivity.changes.listen((online) {
      final cameBack = online && !_online;
      _online = online;
      notifyListeners();
      if (cameBack) unawaited(syncNow());
    });
    notifyListeners();
    unawaited(syncNow());
  }

  @override
  void dispose() {
    _sub?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }

  /// Runs one sync pass. Concurrent calls share the same pass.
  /// [force] ignores back-off timers (the "Retry" buttons).
  Future<void> syncNow({bool force = false}) {
    return _running ??= _pass(force).catchError((Object e) {
      // Never let a sync pass crash the app; visits stay safely queued.
      debugPrint('Mission sync pass failed: $e');
    }).whenComplete(() {
      _running = null;
      notifyListeners();
    });
  }

  Future<void> _pass(bool force) async {
    notifyListeners();
    await store.ensureLoaded();
    try {
      _online = await _connectivity.isOnline();
    } catch (_) {}
    if (!_online) return;

    _blockedReason = backend.unavailableReason;
    if (_blockedReason != null) return;

    final now = _clock();
    var reachedServer = false;
    // Oldest first, so the first capture becomes official first.
    final queue = store.visits.reversed.where((v) => !v.isFinal).toList();
    for (final original in queue) {
      var v = store.byId(original.visitId) ?? original;
      if (!force && v.nextAttemptAt != null && v.nextAttemptAt!.isAfter(now)) continue;
      try {
        if (v.upload != UploadState.uploaded) {
          v = await _upload(v);
          reachedServer = true;
        }
        if (v.verification == VerificationState.notSubmitted) {
          v = await _submit(v);
          reachedServer = true;
        }
      } on BackendUnavailable catch (e) {
        _blockedReason = e.message;
        await _resetUploading(v);
        break;
      } on PhotoMissing {
        await store.update(v.copyWith(upload: UploadState.waiting, lastError: 'photo_missing'));
      } on PermanentFailure catch (e) {
        await store.update(v.copyWith(
          upload: v.upload == UploadState.uploaded ? UploadState.uploaded : UploadState.failed,
          lastError: e.message,
          attempts: v.attempts + 1,
          clearNextAttempt: true,
        ));
      } on TransientFailure catch (e) {
        await _backoff(v, e.message);
      } catch (e) {
        await _backoff(v, 'unexpected: $e');
      }
    }

    // Follow up on visits the server is still checking.
    if (_blockedReason == null) {
      final waiting = store.visits
          .where((v) => v.verification == VerificationState.verifying || v.verification == VerificationState.review)
          .map((v) => v.visitId)
          .toList();
      try {
        final statuses = await backend.fetchStatus(waiting);
        reachedServer = true;
        for (final e in statuses.entries) {
          final v = store.byId(e.key);
          if (v == null || v.verification == e.value.state) continue;
          await store.update(v.copyWith(
            verification: e.value.state,
            reason: e.value.reason,
            verifiedAt: e.value.verifiedAt ?? (e.value.state == VerificationState.official ? _clock().toUtc() : null),
          ));
        }
      } on BackendUnavailable catch (e) {
        _blockedReason = e.message;
      } on BackendFailure catch (e) {
        debugPrint('Status check failed: $e');
      }
    }

    if (reachedServer) {
      _lastSyncedAt = _clock();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_lastSyncKey, _lastSyncedAt!.toIso8601String());
      } catch (_) {}
      await store.cleanupSyncedPhotos(config.localPhotoRetention);
    }
    _scheduleRetry();
  }

  Future<MissionVisit> _upload(MissionVisit v) async {
    final file = store.photoFile(v);
    if (!await file.exists()) {
      throw const PermanentFailure('local_photo_missing');
    }
    v = v.copyWith(upload: UploadState.uploading, clearError: true);
    await store.update(v);
    store.setProgress(v.visitId, 0);
    final path = await backend.uploadPhoto(v, file, (p) => store.setProgress(v.visitId, p));
    v = v.copyWith(
      upload: UploadState.uploaded,
      remotePath: path,
      uploadedAt: _clock().toUtc(),
      attempts: 0,
      clearNextAttempt: true,
      clearError: true,
    );
    await store.update(v);
    return v;
  }

  Future<MissionVisit> _submit(MissionVisit v) async {
    final outcome = await backend.submit(v);
    v = v.copyWith(
      verification: outcome.state,
      reason: outcome.reason,
      verifiedAt: outcome.verifiedAt ?? (outcome.state == VerificationState.official ? _clock().toUtc() : null),
      clearNextAttempt: true,
      clearError: true,
    );
    await store.update(v);
    return v;
  }

  Future<void> _resetUploading(MissionVisit v) async {
    final current = store.byId(v.visitId);
    if (current != null && current.upload == UploadState.uploading) {
      await store.update(current.copyWith(upload: UploadState.waiting));
    }
  }

  Future<void> _backoff(MissionVisit v, String error) async {
    final current = store.byId(v.visitId) ?? v;
    final attempts = current.attempts + 1;
    await store.update(current.copyWith(
      upload: current.upload == UploadState.uploaded ? UploadState.uploaded : UploadState.failed,
      attempts: attempts,
      nextAttemptAt: _clock().add(config.retryDelay(attempts)),
      lastError: error,
    ));
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    DateTime? next;
    for (final v in store.visits) {
      final t = v.nextAttemptAt;
      if (t != null && !v.isFinal && (next == null || t.isBefore(next))) next = t;
    }
    if (next == null) return;
    final wait = next.difference(_clock());
    _retryTimer = Timer(wait.isNegative ? Duration.zero : wait, () => unawaited(syncNow()));
  }
}
