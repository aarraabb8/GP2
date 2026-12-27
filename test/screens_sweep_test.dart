import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_data.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/data/booking_store.dart';
import 'package:jordan_side/features/bookings/screens/guide_trips_screen.dart';
import 'package:jordan_side/features/bookings/screens/my_bookings_screen.dart';
import 'package:jordan_side/features/missions/data/mission_catalog.dart';
import 'package:jordan_side/features/missions/screens/discovery_map_screen.dart';
import 'package:jordan_side/features/missions/screens/mission_visit_screen.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/map/data/trip_route.dart';
import 'package:jordan_side/features/map/screens/trip_map_screen.dart';
import 'package:jordan_side/features/missions/screens/offline_maps_screen.dart';
import 'package:jordan_side/features/missions/screens/provisional_stamp_screen.dart';
import 'package:jordan_side/features/missions/screens/sync_status_screen.dart';
import 'package:jordan_side/features/missions/services/geo.dart';
import 'package:jordan_side/features/missions/services/mission_visit_store.dart';
import 'package:jordan_side/features/notifications/data/notification_store.dart';
import 'package:jordan_side/features/notifications/screens/notification_list.dart';
import 'package:jordan_side/features/passport/data/passport_catalog.dart';
import 'package:jordan_side/features/passport/data/passport_repository.dart';
import 'package:jordan_side/features/passport/progress/passport_progress.dart';
import 'package:jordan_side/features/passport/screens/passport_detail_screens.dart';
import 'package:jordan_side/features/passport/screens/progress_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Inbox implements NotificationSource {
  final read = <String>[];
  @override
  Future<List<AppNotification>> load() async =>
      [AppNotification(id: 'n-1', type: 'booking_confirmed', title: 'Booking confirmed', body: '', createdAt: DateTime(2026, 12, 10))];
  @override
  Future<void> markRead(String id) async => read.add(id);
}

/// Opens the screens that only a trip, a camera or a stamp leads to, in both
/// languages, light and dark, on a short phone with larger text.
void main() {
  late Directory tmp;
  late String visitId;
  late String? Function() originalRealUserId;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    for (final (family, file) in const [
      ('ReadexPro', 'ReadexPro-Regular'),
      ('ReadexPro', 'ReadexPro-Medium'),
      ('ReemKufi', 'ReemKufi-SemiBold'),
      ('CormorantGaramond', 'CormorantGaramond-SemiBold'),
    ]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), detectSessionInUri: false, autoRefreshToken: false),
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
    DemoMode.debugEnabledOverride = true;
    BookingStore.instance.debugReset();
    PassportStore.instance.debugReset();
    DemoMode.start();
    await DemoData.prepare();
    tmp = await Directory.systemTemp.createTemp('sweep_test');
    final store = MissionVisitStore(rootDir: () async => tmp, owner: () => 'sweep');
    MissionVisitStore.instance = store;
    final photo = File('${tmp.path}/shot.jpg')..writeAsBytesSync(File('assets/images/petra.jpg').existsSync() ? File('assets/images/petra.jpg').readAsBytesSync() : List.filled(64, 1));
    final point = MissionCatalog.points.first;
    final visit = await store.recordCapture(
      point: point,
      capturedPhotoPath: photo.path,
      fix: LocationFix(latitude: point.latitude, longitude: point.longitude, accuracyMeters: 8, timestamp: DateTime.now()),
      captureSessionId: 's',
    );
    visitId = visit.visitId;
  });

  tearDown(() async {
    await MissionVisitStore.instance.flush();
    DemoMode.end();
    DemoMode.debugEnabledOverride = null;
    DemoMode.realUserId = originalRealUserId;
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows can keep an image open a moment longer.
    }
  });

  Future<void> pump(WidgetTester tester, Widget child, {bool ar = false, bool dark = false, double width = 360, double height = 2600, double scale = 1}) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: c!),
      ),
      home: child,
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a booking notification opens My bookings and is marked read', (tester) async {
    final inbox = _Inbox();
    await pump(tester, Scaffold(body: NotificationList(source: inbox)));
    await tester.tap(find.textContaining('Booking confirmed'));
    await tester.pumpAndSettle();
    expect(find.byType(MyBookingsScreen), findsOneWidget);
    expect(inbox.read, ['n-1']);
  });

  bool latin(String s) => RegExp(r'[A-Za-z]{2,}').hasMatch(s.replaceAll(RegExp('JordanSide|DEMO|QR|OpenStreetMap|OpenFreeMap|OpenMapTiles|flutter_map|Made with|contributors|ODbL|GPS|MB|Wi-Fi'), ''));

  final stamp = PassportCatalog.stamps.first.id;
  final screens = <String, Widget Function()>{
    'check-in': () => CheckInScreen(stampId: stamp),
    'location check-in': () => LocationCheckInScreen(stampId: stamp, onContinue: () async {}),
    'stamp collected': () => StampCollectedScreen(stampId: stamp),
    'achievements': () => const AchievementsScreen(),
    'visit history': () => const VisitHistoryScreen(),
    'points history': () => const PointsHistoryScreen(),
    for (final l in ExplorerLevels.all) 'level ${l.nameEn}': () => LevelReachedScreen(level: l),
    for (final c in PassportChallenges.starter) 'challenge ${c.id}': () => ChallengeDetailScreen(challengeId: c.id),
    for (final r in MissionCatalog.regions) 'discovery map ${r.id}': () => DiscoveryMapScreen(regionId: r.id),
    'manage downloads': () => const ManageDownloadsScreen(),
    'offline maps': () => const OfflineMapsScreen(),
    'trip map': () => TripMapScreen(
          tripId: 'plan:a',
          title: '3',
          route: (_) => TripRoute.through([JordanTown.amman, JordanTown.jerash, JordanTown.wadiMusa], id: 'plan:a', titleEn: '3', titleAr: '3', placeIds: ['dibbin-forest', 'little-petra']),
        ),
    'trip map without a destination': () => TripMapScreen(tripId: 'plan:b', title: '3', route: (_) => null),
    'region map': () => TripMapScreen(tripId: 'region:petra', title: '3', route: (_) => TripRoute.ofRegion(MissionCatalog.regions.first)),
    'sync': () => const SyncStatusScreen(),
    'pending stamp': () => ProvisionalStampScreen(visitId: visitId),
    'mission visit': () => MissionVisitScreen(visitId: visitId),
    'guide trips': () => GuideTripsScreen(store: BookingStore.instance),
  };
  for (final MapEntry(key: name, value: build) in screens.entries) {
    testWidgets(name, (tester) async {
      await pump(tester, build());
      expect(tester.takeException(), isNull, reason: 'English');
      expect(find.byType(Text), findsWidgets, reason: 'the screen is empty');
      await pump(tester, build(), ar: true, dark: true);
      expect(tester.takeException(), isNull, reason: 'Arabic, dark');
      expect([
        for (final t in tester.widgetList<Text>(find.byType(Text, skipOffstage: false)))
          if (latin(t.data ?? '')) t.data,
      ], isEmpty);
      await pump(tester, build(), ar: true, height: 640, scale: 1.3);
      expect(tester.takeException(), isNull, reason: 'Arabic, short screen, larger text');
      for (final (w, h, scale) in const [(320.0, 568.0, 1.0), (320.0, 568.0, 1.5), (740.0, 360.0, 1.0)]) {
        await pump(tester, build(), width: w, height: h, scale: scale);
        expect(tester.takeException(), isNull, reason: '$w x $h, text $scale');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });
  }
}
