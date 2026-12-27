import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' show TileKey, TileResponseData, TileResponseNotFound;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/core/maps/offline/map_blob_store_io.dart';
import 'package:jordan_side/core/maps/offline/offline_maps.dart';
import 'package:jordan_side/core/maps/offline/tile_overzoom.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/map/data/trip_map_store.dart';
import 'package:jordan_side/features/map/data/trip_map_tiles.dart';
import 'package:jordan_side/features/map/data/trip_roads.g.dart';
import 'package:jordan_side/features/map/data/trip_route.dart';
import 'package:jordan_side/features/missions/data/mission_catalog.dart';
import 'package:jordan_side/features/trips/models/trip_plan.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

TripItem _item(String title, TripItemKind kind) => TripItem(id: title, kind: kind, title: title, pricePerPerson: 0);

TripPlan _plan(List<TripItem> items, {String title = 'My Jordan trip', String? region}) =>
    TripPlan(id: 'p1', title: title, region: region, createdAt: DateTime(2026, 12, 27), items: items);

const _style = {
  'sources': {
    'ne2_shaded': {'type': 'raster', 'tiles': ['https://t.test/ne/{z}/{x}/{y}.png']},
    'openmaptiles': {'type': 'vector', 'url': 'https://t.test/planet'},
  },
  'sprite': 'https://t.test/sprite',
  'glyphs': 'https://t.test/fonts/{fontstack}/{range}.pbf',
  'layers': [
    {'layout': {'text-font': ['Noto Sans Regular']}},
  ],
};

void main() {
  test('the map marks a stamp where its photo is accepted, near the checked place', () {
    const d = Distance();
    for (final p in MissionCatalog.points) {
      final at = LatLng(p.latitude, p.longitude), r = MissionCatalog.region(p.regionId)!;
      expect(allStamps().singleWhere((s) => s.id == p.stampId).position, at, reason: p.id);
      expect(p.latitude > r.south && p.latitude < r.north && p.longitude > r.west && p.longitude < r.east, isTrue, reason: p.id);
      // The planner point of the forest is the middle of the woods.
      if (placePositions[p.stampId] case final c? when p.stampId != 'ajloun-forest') {
        expect(d(at, LatLng(c.$1, c.$2)), lessThan(100), reason: p.id);
      }
    }
  });

  group('the route of a trip', () {
    test('a saved plan gives its towns, places, road and stamps', () {
      final r = TripRoute.ofPlan(_plan([
        _item('Amman Citadel', TripItemKind.activity),
        _item('Amman → Petra (Wadi Musa)', TripItemKind.transport),
        _item('Petra · The Treasury', TripItemKind.activity),
        _item('Little Petra', TripItemKind.activity),
        _item('Petra (Wadi Musa) → Wadi Rum Village', TripItemKind.transport),
      ]))!;
      expect(r.towns.map((t) => t.id), ['amman', 'wadiMusa', 'wadiRum']);
      expect(r.km, tripRoads['amman>wadiMusa']!.$1 + tripRoads['wadiMusa>wadiRum']!.$1);
      expect(r.road.length, greaterThan(100));
      expect(r.stamps.map((s) => s.id), containsAll(['amman-citadel', 'treasury', 'monastery', 'rum-camp']));
      expect(r.places.map((p) => p.id), ['little-petra'], reason: 'a stamp place is shown once, as a stamp');
    });

    test('a plan without places uses its name, and one that says nothing gives no route', () {
      expect(TripRoute.ofPlan(_plan([], title: 'عطلة العقبة'))!.towns.map((t) => t.id), ['amman', 'aqaba']);
      expect(TripRoute.ofPlan(_plan([])), isNull);
      expect(TripRoute.ofPlan(_plan([]), towns: [JordanTown.madaba])!.towns.single.id, 'madaba');
    });

    test('towns are read from text in order, as whole words', () {
      expect(townsIn('Jerash & Ajloun'), [JordanTown.jerash, JordanTown.ajloun]);
      expect(townsIn('Bandana workshop'), isEmpty);
    });

    test('a road without stamps still has a map', () {
      final r = TripRoute.through([JordanTown.madaba], id: 'plan:x', titleEn: '', titleAr: '');
      final none = TripRoute(id: r.id, titleEn: '', titleAr: '', towns: r.towns);
      expect(none.stamps, isEmpty);
      expect(tilesForRoute(none), isNotEmpty);
    });

    test('every pair of towns has a road that starts and ends at them', () {
      const d = Distance();
      for (final a in JordanTown.values) {
        for (final b in JordanTown.values.where((b) => b != a)) {
          final road = roadBetween(a, b)!;
          expect(d(road.$2.first, LatLng(a.lat, a.lng)), lessThan(1600), reason: '$a $b');
          expect(d(road.$2.last, LatLng(b.lat, b.lng)), lessThan(1600), reason: '$a $b');
        }
      }
    });

    test('is the same after it is saved and read', () {
      final r = TripRoute.through([JordanTown.amman, JordanTown.jerash], id: 'a', titleEn: 'A', titleAr: 'أ', placeIds: ['dibbin-forest']);
      final again = TripRoute.fromJson((jsonDecode(jsonEncode(r.toJson())) as Map).cast());
      expect(jsonEncode(again.toJson()), jsonEncode(r.toJson()));
      expect(again.signature, r.signature);
      expect(again.road.last, r.road.last);
    });
  });

  group('tiles', () {
    test('stay within what the map provider allows, stops first', () {
      final long = TripRoute.through(JordanTown.values, id: 'a', titleEn: '', titleAr: '');
      final tiles = tilesForRoute(long);
      expect(tiles.length, lessThanOrEqualTo(OfflineMaps.maxTiles));
      expect(tiles.toSet().length, tiles.length);
      // Petra in full detail even on the longest trip.
      expect(tiles, contains(const MapTile(MapTile.base, 14, 9804, 6742)));
      for (final r in MissionCatalog.regions) {
        expect(tilesForRoute(TripRoute.ofRegion(r)).length, lessThan(OfflineMaps.maxTiles), reason: r.id);
      }
    });

    test('a wider tile is cut for a deeper one', () {
      // One layer, extent 4096, one point at (3000, 1000).
      final tile = Uint8List.fromList([26, 17, 10, 1, 97, 18, 9, 24, 1, 34, 5, 9, 240, 46, 208, 15, 40, 128, 32]);
      // Twice as large, the right half: x = 3000 * 2 - 4096 = 1904, y = 2000.
      expect(overzoomTile(tile, 1, 1, 0), [26, 17, 10, 1, 97, 18, 9, 24, 1, 34, 5, 9, 224, 29, 160, 31, 40, 128, 32]);
      expect(overzoomTile(tile, 1, 0, 0), [26, 6, 10, 1, 97, 40, 128, 32], reason: 'the point is not in the left half');
    });
  });

  group('download', () {
    late Directory dir;
    late int asked, atOnce, most;
    var down = false;

    http.Client server() => MockClient((q) async {
          atOnce++;
          most = atOnce > most ? atOnce : most;
          await Future<void>.delayed(Duration.zero);
          atOnce--;
          if (down) throw http.ClientException('offline');
          expect(q.headers['User-Agent'], startsWith('JordanSide/'));
          asked++;
          final p = q.url.path;
          if (p.startsWith('/styles/')) return http.Response(jsonEncode(_style), 200);
          if (p == '/planet') return http.Response(jsonEncode({'tiles': ['https://t.test/planet/v1/{z}/{x}/{y}.pbf']}), 200);
          if (p.startsWith('/planet/v1/14/')) return http.Response('', 404);
          return http.Response.bytes([1, 2, 3], 200);
        });

    final route = TripRoute.through([JordanTown.madaba], id: 'plan:x', titleEn: 'M', titleAr: 'م');
    TripMapStore store() => TripMapStore(client: server(), retryWait: Duration.zero);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dir = await Directory.systemTemp.createTemp('trip_maps');
      OfflineMaps.blobs = FileMapBlobStore(() async => dir);
      OfflineMaps.reset();
      asked = atOnce = most = 0;
      down = false;
    });
    tearDown(() => dir.delete(recursive: true));

    test('saves the whole map, then reads it with no network', () async {
      final s = store();
      await s.download(route);
      final m = s.of('plan:x')!;
      expect(m.phase, TripMapPhase.ready);
      expect(m.done, tilesForRoute(route).length);
      expect(most, lessThanOrEqualTo(OfflineMaps.parallel));
      expect(await OfflineMaps.packs(), ['plan_x']);

      down = true;
      final style = await OfflineMaps.savedStyle().get(Uri.parse('https://tiles.openfreemap.org/styles/liberty'));
      expect(style.statusCode, 200);
      expect((await OfflineMaps.savedStyle().get(Uri.parse('https://t.test/fonts/Noto%20Sans%20Regular/0-255.pbf'))).statusCode, 200);
      final t = tilesForRoute(route).firstWhere((t) => t.z == 12);
      final tiles = SavedTileProvider(MapTile.base);
      expect(await tiles.load(TileKey(12, t.x, t.y)), isA<TileResponseData>());
      final empty = tilesForRoute(route).firstWhere((t) => t.z == 14);
      expect(await tiles.load(TileKey(14, empty.x, empty.y)), isA<TileResponseNotFound>());

      // A new start of the app finds it again.
      final again = store();
      await again.ensureLoaded();
      expect(again.of('plan:x')!.isReady, isTrue);
      expect(again.of('plan:x')!.route.signature, route.signature);

      await again.remove('plan:x');
      expect(again.all, isEmpty);
      expect(await OfflineMaps.packs(), isEmpty);
      expect(await OfflineMaps.blobs.keys('plan_x'), isEmpty);
    });

    test('pauses, and carries on without asking twice', () async {
      final s = store();
      s.addListener(() {
        if ((s.of('plan:x')?.done ?? 0) == 40) s.pause('plan:x');
      });
      await s.download(route);
      final half = s.of('plan:x')!;
      expect(half.phase, TripMapPhase.paused);
      expect(half.isUsable, isFalse);
      expect(await OfflineMaps.packs(), isEmpty);
      final before = asked;
      await s.download(route);
      expect(s.of('plan:x')!.isReady, isTrue);
      expect(asked - before, lessThan(tilesForRoute(route).length - 30));
    });

    test('a lost connection keeps what came down and says so', () async {
      final s = store();
      s.addListener(() {
        if ((s.of('plan:x')?.done ?? 0) == 40) down = true;
      });
      await s.download(route);
      final m = s.of('plan:x')!;
      expect(m.phase, TripMapPhase.failed);
      expect(m.failure, TripMapFailure.network);
      expect(m.done, greaterThanOrEqualTo(40));
    });
  });
}
