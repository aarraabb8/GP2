import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/missions/data/mission_catalog.dart';
import 'package:jordan_side/features/missions/mission_config.dart';
import 'package:jordan_side/features/missions/models/mission_visit.dart';
import 'package:jordan_side/features/missions/screens/mission_camera_screen.dart';
import 'package:jordan_side/features/missions/screens/photo_confirm_screen.dart';
import 'package:jordan_side/features/missions/screens/sync_status_screen.dart';
import 'package:jordan_side/features/missions/screens/trip_history_screen.dart';
import 'package:jordan_side/features/missions/services/geo.dart';
import 'package:jordan_side/features/missions/services/location_service.dart';
import 'package:jordan_side/features/missions/services/mission_backend.dart';
import 'package:jordan_side/features/missions/services/mission_camera.dart';
import 'package:jordan_side/features/missions/services/mission_sync_service.dart';
import 'package:jordan_side/features/missions/services/mission_visit_store.dart';
import 'package:jordan_side/features/missions/services/offline_map_store.dart';
import 'package:jordan_side/features/passport/data/passport_catalog.dart';
import 'package:jordan_side/features/passport/data/passport_repository.dart';
import 'package:jordan_side/features/passport/screens/passport_detail_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ───────────────────────────────────────────────────────────────── fakes

final treasury = MissionCatalog.point('treasury-viewpoint')!;
final royalTombs = MissionCatalog.point('royal-tombs')!;

LocationFix fixAt(double lat, double lng, {double accuracy = 8, DateTime? at, bool mocked = false}) => LocationFix(
      latitude: lat,
      longitude: lng,
      accuracyMeters: accuracy,
      timestamp: at ?? DateTime.now(),
      isMocked: mocked,
    );

/// ~38 m north of the Treasury Viewpoint.
LocationFix nearTreasury({double accuracy = 8}) => fixAt(treasury.latitude + 0.00034, treasury.longitude, accuracy: accuracy);

class FakeConnectivity implements ConnectivitySource {
  FakeConnectivity(this.online);
  bool online;
  final _c = StreamController<bool>.broadcast();

  void set(bool v) {
    online = v;
    _c.add(v);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get changes => _c.stream;
}

/// In-memory stand-in for Supabase Storage + submit_discovery_visit().
/// Decisions are made here, "on the server" — never by the client code.
class FakeBackend implements MissionBackend {
  String? unavailable;
  final uploads = <String, int>{};
  final decided = <String, VerificationOutcome>{};
  final stampsAwarded = <String>{};
  int submitCalls = 0;
  final failUploads = <BackendFailure>[];
  bool photoMissingOnce = false;
  VerificationState decision = VerificationState.official;
  String? reason;

  @override
  String? get unavailableReason => unavailable;

  @override
  Future<String> uploadPhoto(MissionVisit visit, File photo, void Function(double) onProgress) async {
    if (failUploads.isNotEmpty) throw failUploads.removeAt(0);
    expect(await photo.exists(), isTrue, reason: 'never upload a missing local photo');
    onProgress(0.5);
    onProgress(1);
    final path = 'u1/${visit.visitId}.jpg';
    uploads[path] = (uploads[path] ?? 0) + 1;
    return path;
  }

  @override
  Future<VerificationOutcome> submit(MissionVisit visit) async {
    submitCalls++;
    if (photoMissingOnce) {
      photoMissingOnce = false;
      throw const PhotoMissing();
    }
    // Idempotent by visit id, like the SQL function.
    return decided.putIfAbsent(visit.visitId, () {
      if (decision == VerificationState.official) stampsAwarded.add(visit.stampId);
      return VerificationOutcome(decision, reason: reason, verifiedAt: DateTime.utc(2026, 11, 20, 18, 5));
    });
  }

  @override
  Future<Map<String, VerificationOutcome>> fetchStatus(List<String> visitIds) async =>
      {for (final id in visitIds) if (decided.containsKey(id)) id: decided[id]!};

  @override
  Future<String> signedPhotoUrl(String remotePath) async => 'https://example.invalid/$remotePath';
}

class FakeLocation implements LocationService {
  FakeLocation({this.status = LocationAvailability.ready, LocationFix? fix}) : fix = fix ?? nearTreasury();
  LocationAvailability status;
  LocationFix fix;
  int reads = 0;

  @override
  Future<LocationAvailability> availability() async => status;

  @override
  Future<LocationAvailability> requestPermission() async => status;

  @override
  Future<LocationFix> currentFix() async {
    reads++;
    if (status != LocationAvailability.ready) throw LocationUnavailable(status);
    return LocationFix(
      latitude: fix.latitude,
      longitude: fix.longitude,
      accuracyMeters: fix.accuracyMeters,
      timestamp: DateTime.now(),
      isMocked: fix.isMocked,
    );
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class FakeCamera implements MissionCamera {
  FakeCamera({this.error, this.answer});
  final Object? error;

  /// The permission dialog: the start waits until it is answered.
  final Completer<void>? answer;
  bool _ready = false;

  @override
  Future<void> initialize() async {
    if (error != null) throw error!;
    await answer?.future;
    _ready = true;
  }

  @override
  bool get isReady => _ready;

  @override
  Widget preview() => const ColoredBox(color: Colors.black);

  @override
  Future<String> takePicture() async => throw UnimplementedError();

  @override
  Future<void> dispose() async => _ready = false;
}

Future<String> tempPhoto(Directory dir, [String name = 'cam.jpg']) async {
  final f = File('${dir.path}${Platform.pathSeparator}$name');
  await f.writeAsBytes(List<int>.generate(2048, (i) => i % 251));
  return f.path;
}

/// Deletes the test folder. On Windows a just-closed file can stay locked
/// for a moment by the indexer / antivirus, so a failed delete is retried a
/// few times; open handles in our own code are closed before this runs.
Future<void> deleteTemp(Directory dir) async {
  for (var attempt = 0;; attempt++) {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
      return;
    } on FileSystemException {
      if (attempt >= 4) rethrow;
      await Future<void>.delayed(Duration(milliseconds: 100 * (attempt + 1)));
    }
  }
}

/// A phone-sized test view (iPhone 13/14: 390 × 844 logical px).
void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Lets real file I/O started by a widget finish, then rebuilds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

// ───────────────────────────────────────────────────────────────── tests

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late MissionVisitStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    DemoMode.realUserId = () => 'u1';
    tmp = await Directory.systemTemp.createTemp('missions_test');
    store = MissionVisitStore(rootDir: () async => tmp, owner: () => 'u1');
    MissionVisitStore.instance = store;
  });

  tearDown(() async {
    // Everything that touches the temp folder must be finished first.
    await store.flush();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await deleteTemp(tmp);
  });

  group('location validation (150 m, ±50 m, read once)', () {
    const v = LocationValidator();

    test('haversine distance is in metres', () {
      // One thousandth of a degree of latitude ≈ 111 m.
      expect(distanceMeters(30, 35, 30.001, 35), closeTo(111.2, 0.5));
    });

    test('inside the radius with a good fix', () {
      expect(v.check(nearTreasury(), treasury), isA<InRange>());
    });

    test('too far away', () {
      final far = fixAt(treasury.latitude + 0.02, treasury.longitude);
      final c = v.check(far, treasury);
      expect(c, isA<TooFar>());
      expect(c.distanceMeters, greaterThan(2000));
    });

    test('poor GPS accuracy is checked before distance', () {
      expect(v.check(nearTreasury(accuracy: 85), treasury), isA<WeakSignal>());
    });

    test('a stale fix is not evidence', () {
      final old = fixAt(treasury.latitude, treasury.longitude, at: DateTime.now().subtract(const Duration(minutes: 5)));
      expect(v.check(old, treasury), isA<StaleFix>());
    });

    test('values come from configuration, not hard-coded checks', () {
      const strict = LocationValidator(MissionConfig(visitRadiusMeters: 20, maxAccuracyMeters: 5));
      expect(strict.check(nearTreasury(), treasury), isA<WeakSignal>());
      expect(strict.check(nearTreasury(accuracy: 4), treasury), isA<TooFar>());
    });

    test('retry back-off grows and is capped', () {
      const c = MissionConfig();
      expect(c.retryDelay(1), const Duration(seconds: 30));
      expect(c.retryDelay(2), const Duration(minutes: 1));
      expect(c.retryDelay(20), const Duration(minutes: 30));
    });
  });

  group('local storage (offline capture survives restarts)', () {
    test('capture is saved privately and survives an app restart', () async {
      final v = await store.recordCapture(
        point: treasury,
        capturedPhotoPath: await tempPhoto(tmp),
        fix: nearTreasury(),
        captureSessionId: 's1',
      );
      expect(v.stampStatus, MissionStampStatus.pending, reason: 'provisional stamp right after capture');
      expect(v.upload, UploadState.waiting);
      expect(v.photoBytes, 2048);
      expect(v.photoSha256, sha256.convert(List<int>.generate(2048, (i) => i % 251)).toString());
      expect(await store.photoFile(v).exists(), isTrue);
      expect(store.photoFile(v).path, contains('missions'));

      // "Close and reopen the app": a brand-new store reading the same folder.
      final reopened = MissionVisitStore(rootDir: () async => tmp, owner: () => 'u1');
      await reopened.ensureLoaded();
      expect(reopened.visits, hasLength(1));
      final again = reopened.visits.single;
      expect(again.visitId, v.visitId);
      expect(again.stampStatus, MissionStampStatus.pending);
      expect(await reopened.photoFile(again).exists(), isTrue);
    });

    test('an upload interrupted by a restart is retried, not lost', () async {
      final v = await store.recordCapture(
          point: treasury, capturedPhotoPath: await tempPhoto(tmp), fix: nearTreasury(), captureSessionId: 's1');
      await store.update(v.copyWith(upload: UploadState.uploading));
      final reopened = MissionVisitStore(rootDir: () async => tmp, owner: () => 'u1');
      await reopened.ensureLoaded();
      expect(reopened.visits.single.upload, UploadState.waiting);
    });

    test('no second visit (or stamp) for a point that is already live', () async {
      await store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp), fix: nearTreasury(), captureSessionId: 's1');
      await expectLater(
        store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp, 'b.jpg'), fix: nearTreasury(), captureSessionId: 's2'),
        throwsA(isA<DuplicateVisitException>()),
      );
      expect(store.visits, hasLength(1));
    });

    test('a rejected point can be captured again', () async {
      final v = await store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp), fix: nearTreasury(), captureSessionId: 's1');
      await store.update(v.copyWith(upload: UploadState.uploaded, verification: VerificationState.rejected, reason: 'too_far'));
      await store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp, 'b.jpg'), fix: nearTreasury(), captureSessionId: 's2');
      expect(store.visits, hasLength(2));
    });

    test('visits of different accounts never mix', () async {
      await store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp), fix: nearTreasury(), captureSessionId: 's1');
      final other = MissionVisitStore(rootDir: () async => tmp, owner: () => 'u2');
      await other.ensureLoaded();
      expect(other.visits, isEmpty);
    });

    test('local cleanup never removes an unsynced or undecided photo', () async {
      final v = await store.recordCapture(point: treasury, capturedPhotoPath: await tempPhoto(tmp), fix: nearTreasury(), captureSessionId: 's1');
      expect(await store.cleanupSyncedPhotos(Duration.zero), 0);
      await store.update(v.copyWith(upload: UploadState.uploaded, remotePath: 'u1/x.jpg', verification: VerificationState.verifying));
      expect(await store.cleanupSyncedPhotos(Duration.zero), 0);
      await store.update(store.byId(v.visitId)!.copyWith(
          verification: VerificationState.official, verifiedAt: DateTime.now().toUtc().subtract(const Duration(days: 1))));
      expect(await store.cleanupSyncedPhotos(Duration.zero), 1);
      expect(store.byId(v.visitId)!.localPhotoRemoved, isTrue);
      expect(store.byId(v.visitId)!.verification, VerificationState.official, reason: 'the stamp stays official');
    });
  });

  group('synchronisation and verification', () {
    late FakeBackend backend;
    late FakeConnectivity net;
    late MissionSyncService sync;

    setUp(() {
      backend = FakeBackend();
      net = FakeConnectivity(false);
      sync = MissionSyncService(store: store, backend: backend, connectivity: net);
    });

    tearDown(() => sync.dispose());

    Future<MissionVisit> capture([String session = 's1']) => tempPhoto(tmp, '$session.jpg').then((p) =>
        store.recordCapture(point: treasury, capturedPhotoPath: p, fix: nearTreasury(), captureSessionId: session));

    test('offline: nothing is uploaded and the stamp stays provisional', () async {
      final v = await capture();
      await sync.syncNow();
      expect(backend.uploads, isEmpty);
      expect(store.byId(v.visitId)!.stampStatus, MissionStampStatus.pending);
    });

    test('back online: upload, then server verification makes the same stamp official', () async {
      final v = await capture();
      await sync.syncNow();
      net.online = true;
      await sync.syncNow();
      final after = store.byId(v.visitId)!;
      expect(after.upload, UploadState.uploaded);
      expect(after.remotePath, 'u1/${v.visitId}.jpg');
      expect(after.verification, VerificationState.official);
      expect(backend.stampsAwarded, {'treasury'});
      expect(sync.lastSyncedAt, isNotNull);

      PassportStore.instance.debugReset();
      expect(PassportStore.instance.isCollected('treasury'), isTrue);
      expect(PassportStore.instance.collected.where((s) => s.stampId == 'treasury'), hasLength(1));
    });

    test('a finished upload alone does not make the stamp official', () async {
      backend.decision = VerificationState.review;
      backend.reason = 'mock_location';
      net.online = true;
      final v = await capture();
      await sync.syncNow();
      final after = store.byId(v.visitId)!;
      expect(after.upload, UploadState.uploaded);
      expect(after.verification, VerificationState.review);
      expect(after.stampStatus, MissionStampStatus.pending);
      PassportStore.instance.debugReset();
      expect(PassportStore.instance.isCollected('treasury'), isFalse);

      // A reviewer approves it on the server; the next sync mirrors that.
      backend.decided[v.visitId] = const VerificationOutcome(VerificationState.official);
      await sync.syncNow();
      expect(store.byId(v.visitId)!.verification, VerificationState.official);
    });

    test('upload failure is kept for retry and the retry succeeds', () async {
      net.online = true;
      backend.failUploads.add(const TransientFailure('offline: connection reset'));
      final v = await capture();
      await sync.syncNow();
      var after = store.byId(v.visitId)!;
      expect(after.upload, UploadState.failed);
      expect(after.attempts, 1);
      expect(after.nextAttemptAt, isNotNull);
      expect(after.needsAttention, isTrue);
      expect(await store.photoFile(after).exists(), isTrue, reason: 'photo is safe on the phone');

      await sync.syncNow(); // inside back-off: skipped
      expect(backend.uploads, isEmpty);

      await sync.syncNow(force: true); // "Retry failed uploads"
      after = store.byId(v.visitId)!;
      expect(after.upload, UploadState.uploaded);
      expect(after.verification, VerificationState.official);
    });

    test('server rejection keeps the stamp unofficial', () async {
      net.online = true;
      backend.decision = VerificationState.rejected;
      backend.reason = 'too_far';
      final v = await capture();
      await sync.syncNow();
      final after = store.byId(v.visitId)!;
      expect(after.stampStatus, MissionStampStatus.rejected);
      expect(after.reason, 'too_far');
      PassportStore.instance.debugReset();
      expect(PassportStore.instance.isCollected('treasury'), isFalse);
      expect(PassportStore.instance.missionStatus('treasury'), MissionStampStatus.rejected);
    });

    test('repeated syncs never upload or submit a visit twice', () async {
      net.online = true;
      final v = await capture();
      await Future.wait([sync.syncNow(), sync.syncNow(), sync.syncNow()]);
      await sync.syncNow(force: true);
      expect(backend.uploads['u1/${v.visitId}.jpg'], 1);
      expect(backend.submitCalls, 1);
      expect(backend.stampsAwarded, hasLength(1));
    });

    test('server says the photo is missing: it is uploaded again', () async {
      net.online = true;
      backend.photoMissingOnce = true;
      final v = await capture();
      await sync.syncNow();
      expect(store.byId(v.visitId)!.upload, UploadState.waiting);
      await sync.syncNow(force: true);
      expect(store.byId(v.visitId)!.verification, VerificationState.official);
      expect(backend.uploads['u1/${v.visitId}.jpg'], 2);
    });

    test('backend not deployed / signed out: visits wait safely', () async {
      net.online = true;
      backend.unavailable = 'not_deployed';
      final v = await capture();
      await sync.syncNow();
      expect(sync.blockedReason, 'not_deployed');
      expect(store.byId(v.visitId)!.upload, UploadState.waiting);
      expect(store.byId(v.visitId)!.stampStatus, MissionStampStatus.pending);
    });

    test('connectivity returning triggers a sync by itself', () async {
      final v = await capture();
      await sync.start();
      net.set(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sync.syncNow();
      expect(store.byId(v.visitId)!.verification, VerificationState.official);
    });

    test('demo accounts are never uploaded', () async {
      net.online = true;
      backend.unavailable = 'demo';
      await capture();
      await sync.syncNow();
      expect(backend.uploads, isEmpty);
    });
  });

  group('offline map downloads', () {
    const base = 'https://maps.example.test/offline';
    final payload = List<int>.generate(10000, (i) => i % 256);
    final digest = sha256.convert(payload).toString();

    Map<String, Object?> manifest({int version = 1, String? sha}) => {
          'regions': [
            {'id': 'petra', 'version': version, 'bytes': payload.length, 'file': 'petra-v$version.mbtiles', 'sha256': sha ?? digest},
          ],
        };

    OfflineMapStore storeWith(MockClient client, {bool valid = true}) => OfflineMapStore(
          // The download machinery is tested with maps switched on explicitly.
          config: const MissionConfig(mapBaseUrl: base, mapsEnabled: true),
          httpClient: client,
          rootDir: () async => tmp,
          validator: (_) async => valid,
        );

    http.StreamedResponse fileResponse(http.BaseRequest req, {bool breakAt5000 = false}) {
      final range = req.headers['Range'];
      final from = range == null ? 0 : int.parse(range.substring(6, range.length - 1));
      final body = payload.sublist(from);
      final controller = StreamController<List<int>>();
      () async {
        for (var i = 0; i < body.length; i += 1000) {
          if (breakAt5000 && from + i >= 5000) {
            controller.addError(const SocketException('Connection reset'));
            break;
          }
          controller.add(body.sublist(i, (i + 1000).clamp(0, body.length)));
          await Future<void>.delayed(Duration.zero);
        }
        await controller.close();
      }();
      return http.StreamedResponse(controller.stream, range == null ? 200 : 206,
          contentLength: body.length, request: req);
    }

    test('maps are deferred by default: no downloads, even with a URL', () async {
      final maps = OfflineMapStore(rootDir: () async => tmp, config: const MissionConfig(mapBaseUrl: base));
      await maps.ensureLoaded();
      expect(maps.hosted, isFalse);
      expect(maps.stateOf('petra').phase, MapPhase.notHosted);
      await maps.download('petra');
      expect(maps.fileFor('petra'), isNull);
    });

    test('a file that is not an SQLite database fails the header check', () async {
      final f = File('${tmp.path}${Platform.pathSeparator}x.mbtiles');
      await f.writeAsBytes(List<int>.filled(64, 7));
      expect(await validateMapFileHeader(f), isFalse);
      await f.writeAsBytes([...ascii.encode('SQLite format 3'), 0, ...List<int>.filled(48, 0)]);
      expect(await validateMapFileHeader(f), isTrue);
    });

    test('without hosted map files, nothing pretends to be a map', () async {
      final maps = OfflineMapStore(rootDir: () async => tmp, config: const MissionConfig(mapBaseUrl: ''));
      await maps.ensureLoaded();
      expect(maps.stateOf('petra').phase, MapPhase.notHosted);
      await maps.download('petra');
      expect(maps.fileFor('petra'), isNull);
    });

    test('downloads with progress, verifies, and opens from disk', () async {
      final progress = <double>[];
      late OfflineMapStore maps;
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest()))), 200);
        }
        return fileResponse(req);
      });
      maps = storeWith(client);
      maps.addListener(() {
        final s = maps.stateOf('petra');
        if (s.phase == MapPhase.downloading) progress.add(s.progress);
      });
      await maps.download('petra');
      final s = maps.stateOf('petra');
      expect(s.phase, MapPhase.downloaded);
      expect(progress, isNotEmpty);
      expect(progress.last, greaterThan(0.5));
      expect(progress.last, 1.0, reason: 'the UI sees the download reach 100 % before verification');
      expect(progress.where((p) => p > 0 && p < 1), isNotEmpty, reason: 'intermediate progress is observable');
      expect(await maps.fileFor('petra')!.readAsBytes(), payload);
      expect(maps.mapBytes, payload.length);
    });

    test('an interrupted download keeps its data and resumes with a Range request', () async {
      var breakIt = true;
      final ranges = <String?>[];
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest()))), 200);
        }
        ranges.add(req.headers['Range']);
        final r = fileResponse(req, breakAt5000: breakIt);
        breakIt = false;
        return r;
      });
      final maps = storeWith(client);
      await maps.download('petra');
      var s = maps.stateOf('petra');
      expect(s.phase, MapPhase.failed);
      expect(s.failure, MapFailure.network);
      expect(s.received, 5000);

      await maps.download('petra');
      s = maps.stateOf('petra');
      expect(s.phase, MapPhase.downloaded);
      expect(ranges, [null, 'bytes=5000-']);
      expect(await maps.fileFor('petra')!.readAsBytes(), payload);
    });

    test('a damaged file is rejected and never installed', () async {
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest(sha: 'deadbeef')))), 200);
        }
        return fileResponse(req);
      });
      final maps = storeWith(client);
      await maps.download('petra');
      expect(maps.stateOf('petra').failure, MapFailure.corrupt);
      expect(maps.fileFor('petra'), isNull);
    });

    test('a file that is not a raster MBTiles map is rejected', () async {
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest()))), 200);
        }
        return fileResponse(req);
      });
      final maps = storeWith(client, valid: false);
      await maps.download('petra');
      expect(maps.stateOf('petra').failure, MapFailure.corrupt);
    });

    test('remove deletes the map but keeps visits and photos', () async {
      final v = await store.recordCapture(point: royalTombs, capturedPhotoPath: await tempPhoto(tmp), fix: fixAt(royalTombs.latitude, royalTombs.longitude), captureSessionId: 's1');
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest()))), 200);
        }
        return fileResponse(req);
      });
      final maps = storeWith(client);
      await maps.download('petra');
      final file = maps.fileFor('petra')!;
      await maps.remove('petra');
      expect(await file.exists(), isFalse);
      expect(maps.stateOf('petra').phase, MapPhase.available);
      expect(store.byId(v.visitId), isNotNull);
      expect(await store.photoFile(v).exists(), isTrue);
    });

    test('a newer hosted version shows as an update', () async {
      var version = 1;
      final client = MockClient.streaming((req, _) async {
        if (req.url.path.endsWith('manifest.json')) {
          return http.StreamedResponse(Stream.value(utf8.encode(jsonEncode(manifest(version: version)))), 200);
        }
        return fileResponse(req);
      });
      final maps = storeWith(client);
      await maps.download('petra');
      version = 2;
      await maps.refreshManifest();
      expect(maps.stateOf('petra').phase, MapPhase.updateAvailable);
    });
  });

  group('screens', () {
    Widget app(Widget home, {bool arabic = false, bool dark = false}) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) =>
              Directionality(textDirection: arabic ? TextDirection.rtl : TextDirection.ltr, child: child!),
          home: home,
        );

    setUp(() {
      MissionSyncService.instance = MissionSyncService(
        store: store,
        backend: FakeBackend()..unavailable = 'signed_out',
        connectivity: FakeConnectivity(false),
      );
    });

    testWidgets('E1 shows the exact privacy text and no gallery option', (tester) async {
      phone(tester);
      final photo = await tester.runAsync(() => tempPhoto(tmp));
      await tester.pumpWidget(app(PhotoConfirmScreen(point: treasury, photoPath: photo!, fix: nearTreasury(), captureSessionId: 's1')));
      await settle(tester);
      expect(
        find.text('The photo will remain private in your Trip History. Your stamp will appear immediately as provisional and become official after verification.'),
        findsOneWidget,
      );
      expect(find.text('Retake'), findsOneWidget);
      expect(find.text('Confirm & save'), findsOneWidget);
      expect(find.textContaining('gallery', findRichText: true), findsNothing);
      expect(find.textContaining('Share'), findsNothing);
    });

    testWidgets('E1 in Arabic is right-to-left', (tester) async {
      phone(tester);
      final photo = await tester.runAsync(() => tempPhoto(tmp));
      await tester.pumpWidget(app(
        PhotoConfirmScreen(point: treasury, photoPath: photo!, fix: nearTreasury(), captureSessionId: 's1'),
        arabic: true,
      ));
      await settle(tester);
      expect(find.text('لحظتك'), findsOneWidget);
      expect(find.text('تأكيد وحفظ'), findsOneWidget);
      expect(Directionality.of(tester.element(find.text('لحظتك'))), TextDirection.rtl);
    });

    testWidgets('D3: location permission denied', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(status: LocationAvailability.denied),
        cameraFactory: FakeCamera.new,
      )));
      await settle(tester);
      expect(find.text('Allow location for this capture'), findsOneWidget);
      expect(find.textContaining('never tracked in the background'), findsOneWidget);
    });

    testWidgets('D4: location services off', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(status: LocationAvailability.serviceDisabled),
        cameraFactory: FakeCamera.new,
      )));
      await settle(tester);
      expect(find.text('Location services are off'), findsOneWidget);
    });

    testWidgets('D2: camera permission denied', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(),
        cameraFactory: () => FakeCamera(error: const CameraAccessDenied('CameraAccessDenied')),
      )));
      await settle(tester);
      expect(find.text('Allow camera to capture'), findsOneWidget);
    });

    testWidgets('the camera starts once when the permission dialog pauses the app', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      final answer = Completer<void>();
      var started = 0;
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(),
        // A second camera at the same time is refused, like on a phone.
        cameraFactory: () => ++started == 1 ? FakeCamera(answer: answer) : FakeCamera(error: const CameraStartFailed('busy')),
      )));
      await settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      answer.complete();
      await settle(tester);
      expect(started, 1);
      expect(find.text('The camera can’t start'), findsNothing);
      expect(find.textContaining('In range'), findsOneWidget);
    });

    testWidgets('D6: camera cannot start', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(),
        cameraFactory: () => FakeCamera(error: const CameraStartFailed('busy')),
      )));
      await settle(tester);
      expect(find.text('The camera can’t start'), findsOneWidget);
    });

    testWidgets('D5: weak GPS keeps the shutter locked', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(
        pointId: treasury.id,
        location: FakeLocation(fix: nearTreasury(accuracy: 85)),
        cameraFactory: FakeCamera.new,
      )));
      await settle(tester);
      expect(find.text('Capture unlocks at ±50 m or better'), findsOneWidget);
      expect(find.textContaining('too weak'), findsOneWidget);
    });

    testWidgets('D1: in range with a good fix', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(MissionCameraScreen(pointId: treasury.id, location: FakeLocation(), cameraFactory: FakeCamera.new)));
      await settle(tester);
      expect(find.textContaining('In range'), findsOneWidget);
      expect(find.text('New photos only · saved privately to your trip'), findsOneWidget);
    });

    testWidgets('I1: trip history states that photos are private', (tester) async {
      phone(tester);
      await tester.runAsync(store.ensureLoaded);
      await tester.pumpWidget(app(const TripHistoryScreen()));
      await settle(tester);
      expect(
        find.text('Only you can see these photos. They are never shown on profiles, feeds or destination galleries.'),
        findsOneWidget,
      );
    });

    testWidgets('J2: offline sync status in dark mode', (tester) async {
      phone(tester);
      await tester.runAsync(() async {
        final p = await tempPhoto(tmp);
        await store.recordCapture(point: treasury, capturedPhotoPath: p, fix: nearTreasury(), captureSessionId: 's1');
      });
      await tester.pumpWidget(app(const SyncStatusScreen(), dark: true));
      await settle(tester);
      expect(find.text('You’re offline'), findsOneWidget);
      expect(find.text('HOW IT WORKS'), findsOneWidget);
      expect(Theme.of(tester.element(find.text('HOW IT WORKS'))).brightness, Brightness.dark);
    });
  });

  test('every discovery point awards an existing passport stamp, once', () {
    final stampIds = MissionCatalog.points.map((p) => p.stampId).toList();
    expect(stampIds.toSet(), hasLength(stampIds.length));
    for (final p in MissionCatalog.points) {
      expect(PassportCatalog.stamp(p.stampId), isNotNull, reason: p.id);
      expect(MissionCatalog.region(p.regionId), isNotNull, reason: p.id);
    }
    expect(MissionCatalog.pointsIn('petra'), hasLength(5));
  });

  group('points the server adds later', () {
    tearDown(() => MissionCatalog.useServerPoints(const []));

    test('stay out of the app until the server lists them', () async {
      SharedPreferences.setMockInitialValues({});
      expect(MissionCatalog.pointForStamp('oval-plaza'), isNull);
      expect(MissionCatalog.region('jerash'), isNull);

      await MissionCatalog.refresh(read: () async => ['jerash-oval-plaza', 'not-in-this-build']);
      expect(MissionCatalog.pointForStamp('oval-plaza')?.id, 'jerash-oval-plaza');
      expect(MissionCatalog.pointForStamp('hadrians-arch'), isNull);
      expect(MissionCatalog.region('jerash'), isNotNull);

      // Offline at the next start: what the server had last time.
      MissionCatalog.useServerPoints(const []);
      await MissionCatalog.refresh(read: () async => throw Exception('offline'));
      expect(MissionCatalog.pointForStamp('oval-plaza'), isNotNull);

      // Switched off on the server.
      await MissionCatalog.refresh(read: () async => []);
      expect(MissionCatalog.pointForStamp('oval-plaza'), isNull);
      expect(MissionCatalog.point('jerash-oval-plaza'), isNotNull, reason: 'for photos already taken');
    });

    test('give every stamp of the passport one point, inside its own area', () {
      MissionCatalog.useServerPoints([for (final p in MissionCatalog.addedPoints) p.id]);
      expect(MissionCatalog.points.map((p) => p.stampId).toSet(), PassportCatalog.stamps.map((s) => s.id).toSet());
      expect(MissionCatalog.points, hasLength(PassportCatalog.stamps.length));
      for (final p in MissionCatalog.points) {
        expect(PassportCatalog.stamp(p.stampId)!.regionId, p.regionId, reason: p.id);
        final r = MissionCatalog.region(p.regionId);
        if (p.regionId == 'more') {
          expect(r, isNull, reason: 'its places are far apart, so there is no map to open');
          continue;
        }
        expect(p.latitude > r!.south && p.latitude < r.north && p.longitude > r.west && p.longitude < r.east, isTrue, reason: p.id);
      }
    });

    testWidgets('the region page offers a map only where there is one', (tester) async {
      MissionCatalog.useServerPoints([for (final p in MissionCatalog.addedPoints) p.id]);
      for (final (id, shown) in [('jerash', findsOneWidget), ('more', findsNothing)]) {
        await tester.pumpWidget(MaterialApp(key: ValueKey(id), home: RegionScreen(regionId: id)));
        await tester.pump();
        await tester.scrollUntilVisible(find.textContaining('Check in at'), 300, scrollable: find.byType(Scrollable).first);
        expect(find.text('Discovery points'), shown, reason: id);
      }
    });
  });
}
