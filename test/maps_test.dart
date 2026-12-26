import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/maps/map_config.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart';
import 'package:jordan_side/features/map/data/map_points.dart';
import 'package:jordan_side/features/map/screens/explore_map_screen.dart';
import 'package:jordan_side/features/map/widgets/js_map.dart';
import 'package:jordan_side/features/missions/services/geo.dart';
import 'package:jordan_side/features/missions/services/location_service.dart';
import 'package:jordan_side/features/planner/engine/demo_marketplace.dart';
import 'package:latlong2/latlong.dart';

class _FakeLocation implements LocationService {
  _FakeLocation(this.state);
  LocationAvailability state;
  int requests = 0;
  @override
  Future<LocationAvailability> availability() async => state;
  @override
  Future<LocationAvailability> requestPermission() async {
    requests++;
    return state;
  }

  @override
  Future<LocationFix> currentFix() async {
    throw const LocationUnavailable(LocationAvailability.denied);
  }

  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
}

Widget _app(Widget home) => MaterialApp(theme: AppTheme.light, home: home);

void main() {
  group('MapConfig', () {
    test('MapTiler key wins and builds a raster URL with retina placeholder', () {
      const c = MapConfig(mapTilerKey: 'abc', isRelease: true);
      expect(c.source, MapTileSource.mapTiler);
      expect(c.tileUrl(MapStyle.streetsDark), 'https://api.maptiler.com/maps/streets-v2-dark/256/{z}/{x}/{y}{r}.png?key=abc');
      expect(c.attributions, contains('© MapTiler'));
      expect(c.supportsRetina, isTrue);
    });

    test('release build without a key is not configured (never falls back to OSM)', () {
      const c = MapConfig(isRelease: true, openMap: false);
      expect(c.source, MapTileSource.notConfigured);
      expect(c.tileUrl(MapStyle.streets), isNull);
      expect(c.isAvailable, isFalse);
    });

    test('debug build without a key uses OSM and is flagged development-only', () {
      const c = MapConfig(isRelease: false, openMap: false);
      expect(c.source, MapTileSource.developmentOsm);
      expect(c.isDevelopmentOnly, isTrue);
    });

    test('without a key every build uses OpenFreeMap, with its attribution', () {
      for (final release in [true, false]) {
        final c = MapConfig(isRelease: release);
        expect(c.source, MapTileSource.openFreeMap);
        expect(c.isAvailable, isTrue);
        expect(c.isDevelopmentOnly, isFalse);
        expect(c.tileUrl(MapStyle.streets), isNull);
        expect(c.vectorStyleUrl(MapStyle.streets), endsWith('/liberty'));
        expect(c.vectorStyleUrl(MapStyle.streetsDark), endsWith('/fiord'));
        expect(c.attributions, contains('© OpenStreetMap contributors'));
      }
      expect(const MapConfig(mapTilerKey: 'abc').vectorStyleUrl(MapStyle.streets), isNull);
    });

    test('toString never contains the key', () {
      const c = MapConfig(mapTilerKey: 'secret-123', isRelease: true);
      expect(c.toString(), isNot(contains('secret-123')));
    });
  });

  group('MapPoints', () {
    test('places come from discovery points and carry stamp ids', () {
      final ps = MapPoints.places();
      expect(ps, isNotEmpty);
      expect(ps.every((p) => p.category == MapCategory.place && p.stampId != null), isTrue);
    });

    test('demo experiences are excluded unless demo is requested', () {
      expect(MapPoints.all(includeDemo: false).any((p) => p.isDemo), isFalse);
      final withDemo = MapPoints.all(includeDemo: true, now: DateTime(2026, 2, 1));
      expect(withDemo.where((p) => p.category == MapCategory.experience).every((p) => p.isDemo && p.approximate), isTrue);
    });

    test('food markers are approximate town centres', () {
      expect(MapPoints.food().every((p) => p.approximate && p.town != null), isTrue);
    });

    test('filter keeps only the chosen category', () {
      final all = MapPoints.all(includeDemo: true, now: DateTime(2026, 2, 1));
      expect(MapPoints.filter(all, MapCategory.food).every((p) => p.category == MapCategory.food), isTrue);
      expect(MapPoints.filter(all, null).length, all.length);
    });
  });

  group('MeetingPoint privacy', () {
    const home = LatLng(31.95871, 35.89234);

    test('approximate point is snapped and stays within ~500 m', () {
      const m = MeetingPoint(exact: home, publicName: 'Jabal Al-Weibdeh', approximateOnly: true);
      final pub = m.publicPosition;
      expect(pub, isNot(equals(home)));
      expect(distanceMeters(home.latitude, home.longitude, pub.latitude, pub.longitude), lessThan(400));
    });

    test('snapping is deterministic', () {
      expect(MeetingPoint.snapToGrid(home), MeetingPoint.snapToGrid(home));
    });

    test('exact point is public only when approximate mode is off', () {
      const m = MeetingPoint(exact: home, publicName: 'Visitor Centre');
      expect(m.publicPosition, home);
    });
  });

  group('Planner map helpers', () {
    test('routeOf keeps order and drops consecutive duplicates', () {
      final r = routeOf([JordanTown.amman, JordanTown.amman, JordanTown.wadiMusa]);
      expect(r.length, 2);
      expect(r.first, LatLng(JordanTown.amman.lat, JordanTown.amman.lng));
    });

    test('listingsNear returns listings in or near stop towns', () {
      final ls = DemoMarketplace.listings(from: DateTime(2026, 2, 1));
      final near = listingsNear([JordanTown.wadiMusa], ls);
      expect(near.every((l) => l.town == JordanTown.wadiMusa || l.town == JordanTown.wadiRum || l.town == JordanTown.dana), isTrue);
    });
  });

  group('Map widgets', () {
    testWidgets('not-configured map shows an honest state with list fallback', (tester) async {
      var listed = false;
      await tester.pumpWidget(_app(Scaffold(
        body: JsMap(config: const MapConfig(isRelease: true, openMap: false), onShowList: () => listed = true),
      )));
      expect(find.text('Map isn’t available in this build'), findsOneWidget);
      await tester.tap(find.text('Show as list'));
      expect(listed, isTrue);
    });

    testWidgets('explore map: filters exist and list fallback opens when not configured', (tester) async {
      DemoMode.debugEnabledOverride = false;
      addTearDown(() => DemoMode.debugEnabledOverride = null);
      await tester.pumpWidget(_app(const ExploreMapScreen(config: MapConfig(isRelease: true, openMap: false))));
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Places'), findsOneWidget);
      expect(find.text('Experiences'), findsNothing, reason: 'no demo session, no real listings yet');
      await tester.tap(find.text('Show as list'));
      await tester.pumpAndSettle();
      expect(find.textContaining('on the map'), findsWidgets);
    });

    testWidgets('location denied forever → manual area picker centres the map', (tester) async {
      DemoMode.debugEnabledOverride = false;
      addTearDown(() => DemoMode.debugEnabledOverride = null);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final loc = _FakeLocation(LocationAvailability.deniedForever);
      await tester.pumpWidget(_app(ExploreMapScreen(config: const MapConfig(isRelease: false, openMap: false), location: loc)));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Show my location'));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Location permission is off'), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      await tester.ensureVisible(find.widgetWithText(ListTile, 'Amman'));
      await tester.tap(find.widgetWithText(ListTile, 'Amman'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(BottomSheet), findsNothing, reason: 'the sheet closes after choosing');
      expect(find.textContaining('Around Amman'), findsOneWidget);
      expect(loc.requests, 0, reason: 'never re-prompt after a permanent denial');
    });
  });
}
