import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../../core/maps/offline/offline_maps.dart';
import 'trip_route.dart';

/// South, west, north, east of Jordan.
const _jordan = (29.15, 34.85, 33.4, 39.35);

(int, int) _tileAt(LatLng p, int z) {
  final n = 1 << z;
  final la = p.latitude * math.pi / 180;
  return (
    ((p.longitude + 180) / 360 * n).floor(),
    ((1 - math.log(math.tan(la) + 1 / math.cos(la)) / math.pi) / 2 * n).floor(),
  );
}

/// The tiles to save for [route], the most useful first: all of Jordan from
/// afar, then the stops and stamps in full detail, then the road. The list is
/// cut at [limit], so a very long trip loses detail along the road, never at
/// its stops.
List<MapTile> tilesForRoute(TripRoute route, {int limit = OfflineMaps.maxTiles - 50}) {
  final out = <MapTile>{};
  void box((double, double, double, double) b, int from, int to, [String source = MapTile.base]) {
    for (var z = from; z <= to; z++) {
      final (x0, y0) = _tileAt(LatLng(b.$3, b.$2), z);
      final (x1, y1) = _tileAt(LatLng(b.$1, b.$4), z);
      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          out.add(MapTile(source, z, x, y));
        }
      }
    }
  }

  void around(Iterable<LatLng> points, int z, int ring) {
    for (final p in points) {
      final (x, y) = _tileAt(p, z);
      for (var dx = -ring; dx <= ring; dx++) {
        for (var dy = -ring; dy <= ring; dy++) {
          out.add(MapTile(MapTile.base, z, x + dx, y + dy));
        }
      }
    }
  }

  box(_jordan, 0, 6, MapTile.relief);
  box(_jordan, 0, 8);
  if (route.area case final area?) box(area, 9, 14);
  // Half a tile of the deepest zoom, so no tile on the way is jumped over.
  final road = densify(route.road, 900);
  final ways = [for (final w in route.ways) ...densify(w, 900)];
  final stops = [for (final p in [...route.towns, ...route.places, ...route.stamps]) p.position];
  for (var z = 9; z <= 12; z++) {
    around([...stops, ...road, ...ways], z, 1);
  }
  around(stops, 13, 1);
  around(stops, 14, 2);
  around(ways, 13, 0);
  around(ways, 14, 0);
  around(road, 13, 0);
  around(road, 14, 0);
  around(road, 13, 1);
  around(road, 14, 1);
  return out.take(limit).toList();
}

/// A guess of the download size before it starts, from the averages of two real
/// downloads on 27 Dec 2026: Amman, Petra and Wadi Rum (1310 tiles), and Amman
/// itself, whose tiles are many times heavier than the open country.
int estimateBytes(List<MapTile> tiles) => tiles.fold(1200 * 1024, (sum, t) {
      final kb = (t.z >= 12 && _inAmman(t) ? _city[t.z] : _averages[t.z]) ?? 215;
      return sum + kb * 1024;
    });
const _averages = {9: 78, 10: 37, 11: 14, 12: 7, 13: 5, 14: 4};
const _city = {12: 74, 13: 63, 14: 82};

bool _inAmman(MapTile t) {
  final (x0, y0) = _tileAt(const LatLng(32.08, 35.8), t.z);
  final (x1, y1) = _tileAt(const LatLng(31.86, 36.0), t.z);
  return t.x >= x0 && t.x <= x1 && t.y >= y0 && t.y <= y1;
}
