import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/demo/demo_mode.dart';
import '../../trips/data/trip_plan_store.dart';
import '../models/discovery_point.dart';
import '../models/mission_visit.dart';
import 'geo.dart';

/// A live (pending or official) visit already exists for this point.
class DuplicateVisitException implements Exception {
  const DuplicateVisitException(this.existing);
  final MissionVisit existing;
}

/// Captured visits and their photos, stored privately on this device.
///
/// * Photos live in the app's private support folder (never the gallery,
///   never shared storage). Each owner has a separate folder.
/// * The visit list is a JSON file written atomically (temp file + rename),
///   so a crash or a closed app can never leave half a record.
/// * A visit is written only after its photo is safely on disk.
class MissionVisitStore extends ChangeNotifier {
  MissionVisitStore({
    Future<Directory> Function()? rootDir,
    String Function()? owner,
    DateTime Function()? clock,
  })  : _rootDir = rootDir ?? getApplicationSupportDirectory,
        _owner = owner ?? _defaultOwner,
        _clock = clock ?? DateTime.now;

  static MissionVisitStore instance = MissionVisitStore();

  final Future<Directory> Function() _rootDir;
  final String Function() _owner;
  final DateTime Function() _clock;

  static String _defaultOwner() => DemoMode.onboardingUserId() ?? 'guest';

  String? _loadedFor;
  Directory? _dir;
  List<MissionVisit> _visits = const [];
  final Map<String, double> _progress = {};
  Future<void> _writes = Future.value();

  String get owner => _owner();

  /// Newest first.
  List<MissionVisit> get visits => _visits;

  /// Upload progress 0–1 for visits currently uploading (not persisted).
  double? progressOf(String visitId) => _progress[visitId];

  Future<Directory> _ownerDir() async {
    final o = _owner();
    if (_dir != null && _loadedFor == o) return _dir!;
    final root = await _rootDir();
    final safe = o.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final dir = Directory('${root.path}${Platform.pathSeparator}missions${Platform.pathSeparator}$safe');
    await Directory('${dir.path}${Platform.pathSeparator}photos').create(recursive: true);
    return _dir = dir;
  }

  File get _indexFile => File('${_dir!.path}${Platform.pathSeparator}visits.json');

  File photoFile(MissionVisit v) =>
      File('${_dir!.path}${Platform.pathSeparator}photos${Platform.pathSeparator}${v.photoFileName}');

  /// Loads the current owner's visits (no-op if already loaded).
  Future<void> ensureLoaded({bool force = false}) async {
    final o = _owner();
    if (!force && _loadedFor == o) return;
    _dir = null;
    _loadedFor = o;
    // A browser has no private storage for mission photos: nothing to read.
    if (kIsWeb) return;
    await _ownerDir();
    var list = <MissionVisit>[];
    final f = _indexFile;
    if (await f.exists()) {
      try {
        final json = jsonDecode(await f.readAsString()) as Map<String, Object?>;
        list = [
          for (final e in (json['visits'] as List? ?? const []))
            MissionVisit.fromJson(Map<String, Object?>.from(e as Map)),
        ];
      } on FormatException catch (e) {
        // Keep the unreadable file for recovery instead of overwriting it.
        debugPrint('Mission visits unreadable, kept as backup: $e');
        await f.rename('${f.path}.corrupt-${_clock().millisecondsSinceEpoch}');
      }
    }
    _visits = _sorted(list);
    notifyListeners();
  }

  static List<MissionVisit> _sorted(List<MissionVisit> l) =>
      [...l]..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));

  MissionVisit? byId(String visitId) {
    for (final v in _visits) {
      if (v.visitId == visitId) return v;
    }
    return null;
  }

  /// The pending or official visit that holds this point's stamp, if any.
  MissionVisit? liveVisitForPoint(String pointId) {
    for (final v in _visits) {
      if (v.pointId == pointId && v.isLive) return v;
    }
    return null;
  }

  /// Latest visit for a stamp (live first, then the latest rejected one).
  MissionVisit? visitForStamp(String stampId) {
    MissionVisit? rejected;
    for (final v in _visits) {
      if (v.stampId != stampId) continue;
      if (v.isLive) return v;
      rejected ??= v;
    }
    return rejected;
  }

  List<MissionVisit> visitsInRegion(String regionId) =>
      _visits.where((v) => v.regionId == regionId).toList();

  /// Saves a confirmed capture: copies the photo into private storage,
  /// fingerprints it, then writes the visit record. Returns the new visit,
  /// which shows as a provisional (pending) stamp straight away.
  Future<MissionVisit> recordCapture({
    required DiscoveryPoint point,
    required String capturedPhotoPath,
    required LocationFix fix,
    required String captureSessionId,
    String? tripId,
  }) async {
    await ensureLoaded();
    final existing = liveVisitForPoint(point.id);
    if (existing != null) throw DuplicateVisitException(existing);

    final visitId = const Uuid().v4();
    final dir = await _ownerDir();
    final fileName = '$visitId.jpg';
    final target = File('${dir.path}${Platform.pathSeparator}photos${Platform.pathSeparator}$fileName');
    final source = File(capturedPhotoPath);
    await source.copy(target.path);
    final bytes = await target.length();
    if (bytes == 0) {
      await target.delete();
      throw const FileSystemException('Captured photo is empty');
    }
    final digest = await sha256.bind(target.openRead()).first;

    final visit = MissionVisit(
      visitId: visitId,
      ownerId: _owner(),
      pointId: point.id,
      stampId: point.stampId,
      regionId: point.regionId,
      tripId: tripId ?? _matchTrip(point.regionId, fix.timestamp),
      captureSessionId: captureSessionId,
      capturedAt: _clock().toUtc(),
      latitude: fix.latitude,
      longitude: fix.longitude,
      accuracyMeters: fix.accuracyMeters,
      distanceMeters: distanceMeters(fix.latitude, fix.longitude, point.latitude, point.longitude),
      isMocked: fix.isMocked,
      photoFileName: fileName,
      photoBytes: bytes,
      photoSha256: digest.toString(),
    );
    _visits = _sorted([..._visits, visit]);
    await _persist();
    notifyListeners();
    // The camera's temporary file is no longer needed.
    try {
      if (await source.exists()) await source.delete();
    } on FileSystemException {
      // The OS cleans its cache folder; nothing is lost.
    }
    return visit;
  }

  /// Picks the local trip plan for this region closest to the capture date.
  String? _matchTrip(String regionId, DateTime at) {
    try {
      final plans = TripPlanStore.instance.plans.where((p) {
        final r = (p.region ?? '').toLowerCase().replaceAll(' ', '');
        return r.isNotEmpty && (r == regionId || r.contains(regionId) || regionId.contains(r));
      }).toList();
      if (plans.isEmpty) return null;
      plans.sort((a, b) {
        final da = (a.date ?? a.createdAt).difference(at).abs();
        final db = (b.date ?? b.createdAt).difference(at).abs();
        return da.compareTo(db);
      });
      final best = plans.first;
      final gap = (best.date ?? best.createdAt).difference(at).abs();
      return gap <= const Duration(days: 14) ? best.id : null;
    } catch (_) {
      return null;
    }
  }

  /// Replaces a visit and persists the list.
  Future<void> update(MissionVisit v) async {
    _visits = _sorted([for (final x in _visits) x.visitId == v.visitId ? v : x]);
    if (v.upload != UploadState.uploading) _progress.remove(v.visitId);
    await _persist();
    notifyListeners();
  }

  /// Upload progress is UI-only and never written to disk.
  void setProgress(String visitId, double value) {
    _progress[visitId] = value.clamp(0, 1);
    notifyListeners();
  }

  /// Deletes the photo. A pending, unsubmitted visit is removed entirely
  /// (its provisional stamp disappears). A submitted visit keeps its record,
  /// so an official stamp stays in the passport.
  Future<void> deleteLocalPhoto(MissionVisit v) async {
    final f = photoFile(v);
    if (await f.exists()) await f.delete();
    if (v.verification == VerificationState.notSubmitted && v.upload != UploadState.uploaded) {
      _visits = _visits.where((x) => x.visitId != v.visitId).toList();
      await _persist();
      notifyListeners();
    } else {
      await update(v.copyWith(localPhotoRemoved: true));
    }
  }

  /// Removes local photo copies that the server holds and has decided on,
  /// once they are older than [retention]. Never touches anything pending.
  Future<int> cleanupSyncedPhotos(Duration retention) async {
    await ensureLoaded();
    var removed = 0;
    final cutoff = _clock().toUtc().subtract(retention);
    for (final v in [..._visits]) {
      final safe = v.upload == UploadState.uploaded &&
          v.remotePath != null &&
          v.isFinal &&
          !v.localPhotoRemoved &&
          (v.verifiedAt ?? v.capturedAt).isBefore(cutoff);
      if (!safe) continue;
      final f = photoFile(v);
      if (await f.exists()) await f.delete();
      await update(v.copyWith(localPhotoRemoved: true));
      removed++;
    }
    return removed;
  }

  /// Bytes used by mission photos on this device.
  Future<int> photoBytesOnDevice() async {
    final dir = await _ownerDir();
    final photos = Directory('${dir.path}${Platform.pathSeparator}photos');
    var total = 0;
    if (!await photos.exists()) return 0;
    await for (final e in photos.list()) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  /// Completes when every queued write has reached the disk.
  Future<void> flush() => _writes;

  Future<void> _persist() {
    final snapshot = jsonEncode({
      'version': 1,
      'visits': [for (final v in _visits) v.toJson()],
    });
    _writes = _writes.then((_) async {
      await _ownerDir();
      final f = _indexFile;
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(snapshot, flush: true);
      await tmp.rename(f.path);
    });
    return _writes;
  }

  @visibleForTesting
  void debugReset() {
    _loadedFor = null;
    _dir = null;
    _visits = const [];
    _progress.clear();
  }
}
