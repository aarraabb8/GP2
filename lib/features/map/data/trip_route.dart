import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/widgets/js_components.dart';
import '../../bookings/models/booking.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../missions/data/mission_catalog.dart';
import '../../passport/data/passport_catalog.dart';
import '../../planner/engine/planner_catalog.dart';
import '../../trips/models/trip_plan.dart';
import 'trip_roads.g.dart';

/// A named point on a trip's map.
@immutable
class RoutePoint {
  const RoutePoint({required this.id, required this.nameEn, required this.nameAr, required this.position});

  /// Town name, planner place id or stamp id.
  final String id;
  final String nameEn, nameAr;
  final LatLng position;

  String name(BuildContext context) => context.tr(nameEn, nameAr);

  Map<String, Object?> toJson() => {'id': id, 'en': nameEn, 'ar': nameAr, 'lat': position.latitude, 'lng': position.longitude};
  factory RoutePoint.fromJson(Map<String, Object?> j) => RoutePoint(
        id: j['id']! as String,
        nameEn: j['en']! as String,
        nameAr: j['ar']! as String,
        position: LatLng((j['lat']! as num).toDouble(), (j['lng']! as num).toDouble()),
      );
}

/// What a traveller takes with them: the towns of a trip in order, the road
/// between them, the places to visit and the Passport stamps on the way.
@immutable
class TripRoute {
  const TripRoute({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.towns,
    this.places = const [],
    this.stamps = const [],
    this.road = const [],
    this.ways = const [],
    this.km = 0,
    this.area,
  });

  /// `plan:<id>`, `booking:<id>` or `region:<id>`.
  final String id;
  final String titleEn, titleAr;
  final List<RoutePoint> towns, places, stamps;

  /// The road through the towns, and the way from a town to each place.
  final List<LatLng> road;
  final List<List<LatLng>> ways;

  /// Length of [road].
  final int km;

  /// South, west, north, east of a whole region. Null for a trip.
  final (double, double, double, double)? area;

  String title(BuildContext context) => context.tr(titleEn, titleAr);

  /// Every point the map starts fitted to.
  List<LatLng> get bounds => [
        ...road,
        for (final p in [...towns, ...places, ...stamps]) p.position,
      ];

  /// Changes when the trip goes somewhere else, not when it is renamed.
  String get signature => [towns, places, stamps].map((l) => l.map((p) => p.id).join(',')).join('|');

  Map<String, Object?> toJson() => {
        'id': id,
        'en': titleEn,
        'ar': titleAr,
        'towns': [for (final p in towns) p.toJson()],
        'places': [for (final p in places) p.toJson()],
        'stamps': [for (final p in stamps) p.toJson()],
        'road': encodeLine(road),
        'ways': [for (final w in ways) encodeLine(w)],
        'km': km,
        if (area case final a?) 'area': [a.$1, a.$2, a.$3, a.$4],
      };

  factory TripRoute.fromJson(Map<String, Object?> j) {
    List<RoutePoint> points(String key) => [for (final p in j[key]! as List) RoutePoint.fromJson((p as Map).cast())];
    final a = (j['area'] as List?)?.map((v) => (v as num).toDouble()).toList();
    return TripRoute(
      id: j['id']! as String,
      titleEn: j['en']! as String,
      titleAr: j['ar']! as String,
      towns: points('towns'),
      places: points('places'),
      stamps: points('stamps'),
      road: decodeLine(j['road']! as String),
      ways: [for (final w in j['ways']! as List) decodeLine(w as String)],
      km: (j['km']! as num).toInt(),
      area: a == null ? null : (a[0], a[1], a[2], a[3]),
    );
  }

  /// The route through [towns] in order, with the places of [placeIds].
  factory TripRoute.through(List<JordanTown> towns, {required String id, required String titleEn, required String titleAr, List<String> placeIds = const []}) {
    final road = <LatLng>[];
    var km = 0;
    for (var i = 1; i < towns.length; i++) {
      final leg = roadBetween(towns[i - 1], towns[i]);
      if (leg == null) continue;
      km += leg.$1;
      road.addAll(leg.$2);
    }
    final places = <RoutePoint>[];
    final ways = <List<LatLng>>[];
    for (final id in placeIds.toSet()) {
      final p = PlannerCatalog.byId(id), at = placePositions[id];
      if (p == null || at == null) continue;
      places.add(RoutePoint(id: id, nameEn: p.nameEn, nameAr: p.nameAr, position: LatLng(at.$1, at.$2)));
      if (placeWays[id] case final way?) ways.add(decodeLine(way.$3));
    }
    final townPoints = [
      for (final t in <JordanTown>{...towns}) RoutePoint(id: t.name, nameEn: t.nameEn, nameAr: t.nameAr, position: LatLng(t.lat, t.lng)),
    ];
    final stamps = stampsNear([...townPoints.map((t) => t.position), ...places.map((p) => p.position)], road);
    return TripRoute(
      id: id,
      titleEn: titleEn,
      titleAr: titleAr,
      towns: townPoints,
      places: [
        for (final p in places)
          if (!stamps.any((s) => s.id == p.id)) p,
      ],
      stamps: stamps,
      road: road,
      ways: ways,
      km: km,
    );
  }

  /// A saved plan. Null when nothing in it says where it goes.
  /// [towns] is the traveller's own choice, when they made one.
  static TripRoute? ofPlan(TripPlan plan, {List<JordanTown>? towns}) {
    final found = <JordanTown>[];
    final placeIds = <String>[];
    void visit(JordanTown? t) {
      if (t != null && (found.isEmpty || found.last != t)) found.add(t);
    }

    for (final item in plan.items) {
      if (item.kind == TripItemKind.transport && item.title.contains(' → ')) {
        for (final name in item.title.split(' → ')) {
          visit(JordanTown.values.where((t) => t.nameEn == name).firstOrNull);
        }
      } else if (PlannerCatalog.places.where((p) => p.nameEn == item.title).firstOrNull case final place?) {
        visit(place.town);
        placeIds.add(place.id);
      }
    }
    if (found.isEmpty) found.addAll(_fromAmman(townsIn('${plan.region ?? ''} ${plan.title}')));
    final list = towns ?? found;
    if (list.isEmpty) return null;
    return TripRoute.through(list, id: 'plan:${plan.id}', titleEn: plan.title, titleAr: plan.title == 'My Jordan trip' ? 'رحلتي في الأردن' : plan.title, placeIds: placeIds);
  }

  /// A booked trip: from Amman to its destination, unless the traveller chose
  /// other [towns]. The booking has no start point the app can place on a map.
  static TripRoute? ofBooking(Booking b, {List<JordanTown>? towns}) {
    var named = townsIn(b.destinationEn);
    if (named.isEmpty) named = townsIn(b.titleEn);
    final list = towns ?? _fromAmman(named);
    if (list.isEmpty) return null;
    return TripRoute.through(list, id: 'booking:${b.id}', titleEn: b.titleEn, titleAr: b.titleAr);
  }

  factory TripRoute.ofRegion(OfflineRegion r) {
    bool inside(LatLng p) => p.latitude >= r.south && p.latitude <= r.north && p.longitude >= r.west && p.longitude <= r.east;
    return TripRoute(
      id: 'region:${r.id}',
      titleEn: r.nameEn,
      titleAr: r.nameAr,
      towns: const [],
      places: [
        for (final p in PlannerCatalog.places)
          if (placePositions[p.id] case final at? when PassportCatalog.stamp(p.id) == null && inside(LatLng(at.$1, at.$2)))
            RoutePoint(id: p.id, nameEn: p.nameEn, nameAr: p.nameAr, position: LatLng(at.$1, at.$2)),
      ],
      stamps: [for (final s in allStamps()) if (inside(s.position)) s],
      area: (r.south, r.west, r.north, r.east),
    );
  }

  static List<JordanTown> _fromAmman(List<JordanTown> towns) =>
      towns.isEmpty || towns.first == JordanTown.amman ? towns : [JordanTown.amman, ...towns];
}

const _words = {
  JordanTown.amman: ['amman', 'عمان', 'عمّان'],
  JordanTown.madaba: ['madaba', 'mount nebo', 'مادبا', 'نيبو'],
  JordanTown.jerash: ['jerash', 'جرش'],
  JordanTown.ajloun: ['ajloun', 'عجلون'],
  JordanTown.deadSea: ['dead sea', 'mujib', 'البحر الميت', 'الموجب'],
  JordanTown.karak: ['karak', 'kerak', 'الكرك'],
  JordanTown.dana: ['dana', 'shobak', 'ضانا', 'الشوبك'],
  JordanTown.wadiMusa: ['petra', 'wadi musa', 'البترا', 'البتراء', 'وادي موسى'],
  JordanTown.wadiRum: ['wadi rum', 'wadirum', 'وادي رم'],
  JordanTown.aqaba: ['aqaba', 'العقبة'],
};

/// The towns [text] names, in the order it names them.
List<JordanTown> townsIn(String text) {
  final t = text.toLowerCase();
  final at = <JordanTown, int>{};
  _words.forEach((town, words) {
    for (final w in words) {
      final i = t.indexOf(RegExp('(?<![a-z])${RegExp.escape(w)}(?![a-z])'));
      if (i >= 0 && i < (at[town] ?? t.length)) at[town] = i;
    }
  });
  return at.keys.toList()..sort((a, b) => at[a]!.compareTo(at[b]!));
}

/// Length in km and line of the road from [a] to [b].
(int, List<LatLng>)? roadBetween(JordanTown a, JordanTown b) {
  if (tripRoads['${a.name}>${b.name}'] case final r?) return (r.$1, decodeLine(r.$2));
  if (tripRoads['${b.name}>${a.name}'] case final r?) return (r.$1, decodeLine(r.$2).reversed.toList());
  return null;
}

/// Every stamp whose place is known. The point where the photo is taken comes
/// first, so the map leads to the spot that gives the stamp.
List<RoutePoint> allStamps() => [
      for (final s in PassportCatalog.stamps)
        if (_stampPosition(s.id) case final at?) RoutePoint(id: s.id, nameEn: s.nameEn, nameAr: s.nameAr, position: at),
    ];

LatLng? _stampPosition(String id) {
  final p = MissionCatalog.points.where((p) => p.stampId == id).firstOrNull;
  if (p != null) return LatLng(p.latitude, p.longitude);
  if (placePositions[id] case final at?) return LatLng(at.$1, at.$2);
  return null;
}

/// Stamps of [towns] that have no known place yet, so they are not on the map.
List<PassportStamp> stampsNotOnMap(TripRoute route) => [
      for (final s in PassportCatalog.stamps)
        if (_stampPosition(s.id) == null && route.towns.any((t) => t.id == PlannerCatalog.byId(s.id)?.town.name)) s,
    ];

/// Stamps up to 15 km from a stop, or 3 km from the road.
List<RoutePoint> stampsNear(List<LatLng> stops, List<LatLng> road) {
  const d = Distance();
  final dense = densify(road, 1500);
  return [
    for (final s in allStamps())
      if (stops.any((p) => d(p, s.position) <= 15000) || dense.any((p) => d(p, s.position) <= 3000)) s,
  ];
}

/// [line] with a point at least every [meters].
List<LatLng> densify(List<LatLng> line, double meters) {
  if (line.length < 2) return line;
  const d = Distance();
  final out = <LatLng>[line.first];
  for (var i = 1; i < line.length; i++) {
    final a = line[i - 1], b = line[i];
    final n = (d(a, b) / meters).ceil();
    for (var k = 1; k <= n; k++) {
      out.add(LatLng(a.latitude + (b.latitude - a.latitude) * k / n, a.longitude + (b.longitude - a.longitude) * k / n));
    }
  }
  return out;
}

/// Google's encoded polyline format with five decimals, written without shifts
/// so it gives the same result in a browser.
List<LatLng> decodeLine(String s) {
  final out = <LatLng>[];
  var i = 0, lat = 0, lng = 0;
  int next() {
    var v = 0, m = 1, c = 0;
    do {
      c = s.codeUnitAt(i++) - 63;
      v += (c % 32) * m;
      m *= 32;
    } while (c >= 32);
    return v.isOdd ? -((v + 1) ~/ 2) : v ~/ 2;
  }

  while (i < s.length) {
    lat += next();
    lng += next();
    out.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return out;
}

String encodeLine(List<LatLng> line) {
  final out = StringBuffer();
  var lat = 0, lng = 0;
  void add(int d) {
    var v = d < 0 ? -d * 2 - 1 : d * 2;
    while (v >= 32) {
      out.writeCharCode(v % 32 + 32 + 63);
      v = v ~/ 32;
    }
    out.writeCharCode(v + 63);
  }

  for (final p in line) {
    final a = (p.latitude * 1e5).round(), b = (p.longitude * 1e5).round();
    add(a - lat);
    add(b - lng);
    lat = a;
    lng = b;
  }
  return out.toString();
}
