import '../../planner/demo_listing_text.dart' show demoListingAr;
import 'dart:math' as math;

import 'package:flutter/widgets.dart' show IconData, immutable;
import 'package:latlong2/latlong.dart';

import '../../discover/models/discover_item.dart';
import '../../discover/models/live_destination.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown, RestaurantCatalog;
import '../../missions/data/mission_catalog.dart';
import '../../planner/engine/demo_marketplace.dart';
import '../../planner/engine/planner_models.dart';

/// What a marker on the explorer map stands for.
///
/// Hiking trails and camps are not listed: the app has no verified trail or
/// camp data yet, so those layers stay off until a sourced dataset exists.
enum MapCategory { place, food, experience }

/// One marker on a JordanSide map.
@immutable
class MapPoint {
  const MapPoint({
    required this.id,
    required this.category,
    required this.position,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    this.approximate = false,
    this.isDemo = false,
    this.stampId,
    this.town,
    this.listingId,
    this.destination,
    this.icon,
  });

  final String id;
  final MapCategory category;
  final LatLng position;
  final String titleEn, titleAr, subtitleEn, subtitleAr;

  /// True when [position] is an area centre, not an exact spot.
  final bool approximate;

  /// Demo inventory. Only shown while a local demo session is running.
  final bool isDemo;

  /// Passport stamp this place grants (places only).
  final String? stampId;

  /// Town the point belongs to (food and experiences).
  final JordanTown? town;

  /// Marketplace listing (experiences only).
  final String? listingId;

  /// The place from the live catalogue this marker stands for.
  final LiveDestination? destination;

  /// Instead of the icon of its [category].
  final IconData? icon;
}

/// Builds map markers from the app's existing, sourced catalogs.
abstract final class MapPoints {
  /// All markers. Demo listings are included only when [includeDemo] is true
  /// (callers pass `DemoMode.isActive`), so demo data never reaches a real
  /// session.
  static List<MapPoint> all({required bool includeDemo, DateTime? now, Iterable<DiscoverItem> catalogue = const []}) => [
        ...withDestinations(catalogue),
        ...food(),
        if (includeDemo) ...demoExperiences(now: now),
      ];

  /// Places from the live catalogue that have coordinates, then the stamp
  /// points that are not one of those same places.
  static List<MapPoint> withDestinations(Iterable<DiscoverItem> catalogue) {
    const d = Distance();
    final live = [
      for (final i in catalogue.whereType<LiveDestination>())
        if (i.latitude != null && i.longitude != null)
          MapPoint(
            id: 'destination:${i.id}',
            category: MapCategory.place,
            position: LatLng(i.latitude!, i.longitude!),
            titleEn: i.name,
            titleAr: i.nameAr,
            subtitleEn: i.areaEn,
            subtitleAr: i.areaAr,
            destination: i,
          ),
    ];
    return [
      ...live,
      for (final p in places())
        if (!live.any((l) => d.as(LengthUnit.Meter, l.position, p.position) < 400)) p,
    ];
  }

  /// Discovery points that grant Passport stamps (approximate public
  /// coordinates; the server copy is authoritative for verification).
  static List<MapPoint> places() => [
        for (final p in MissionCatalog.points)
          MapPoint(
            id: 'place:${p.id}',
            category: MapCategory.place,
            position: LatLng(p.latitude, p.longitude),
            titleEn: p.nameEn,
            titleAr: p.nameAr,
            subtitleEn: p.placeEn,
            subtitleAr: p.placeAr,
            stampId: p.stampId,
          ),
      ];

  /// One marker per town with researched places to eat (town centres).
  static List<MapPoint> food() => [
        for (final t in JordanTown.values.where(RestaurantCatalog.towns.contains))
          MapPoint(
            id: 'food:${t.name}',
            category: MapCategory.food,
            position: LatLng(t.lat, t.lng),
            titleEn: '${t.nameEn} · places to eat',
            titleAr: '${t.nameAr} · أماكن للأكل',
            subtitleEn: '${_enPlaces(RestaurantCatalog.inTown(t).length)} · town centre',
            subtitleAr: '${_arPlaces(RestaurantCatalog.inTown(t).length)} · مركز المدينة',
            approximate: true,
            town: t,
          ),
      ];

  /// DEMO listings placed around their town centre. They are clearly flagged
  /// and approximate: real meeting points come from approved providers.
  static List<MapPoint> demoExperiences({DateTime? now}) {
    final listings = DemoMarketplace.listings(from: now);
    final perTown = <JordanTown, int>{};
    return [
      for (final l in listings)
        () {
          final i = perTown.update(l.town, (v) => v + 1, ifAbsent: () => 0);
          return MapPoint(
            id: 'experience:${l.id}',
            category: MapCategory.experience,
            position: _ring(LatLng(l.town.lat, l.town.lng), i),
            titleEn: l.titleEn,
            titleAr: demoListingAr(l.titleEn) ?? l.titleEn,
            subtitleEn: 'DEMO · ${l.providerName} · ${l.town.nameEn}',
            subtitleAr: 'تجريبي · ${demoListingAr(l.providerName) ?? l.providerName} · ${l.town.nameAr}',
            approximate: true,
            isDemo: true,
            town: l.town,
            listingId: l.id,
          );
        }(),
    ];
  }

  static List<MapPoint> filter(Iterable<MapPoint> points, MapCategory? only) =>
      only == null ? points.toList() : points.where((p) => p.category == only).toList();

  /// Spreads several markers in one town on a small ring (~700 m) so they
  /// don't sit on top of each other.
  static LatLng _ring(LatLng c, int i) {
    if (i == 0) return c;
    final a = i * 2 * math.pi / 6;
    return LatLng(c.latitude + 0.0063 * math.sin(a), c.longitude + 0.0075 * math.cos(a));
  }
}

/// Where guests meet a provider.
///
/// Providers who host at home can publish only an approximate area: the
/// public point is snapped to a grid so the exact address cannot be read off
/// the map. The exact pin is meant for guests whose booking was accepted.
@immutable
class MeetingPoint {
  const MeetingPoint({required this.exact, required this.publicName, this.approximateOnly = false});

  final LatLng exact;
  final String publicName;
  final bool approximateOnly;

  /// Radius shown around [publicPosition] when only the area is public.
  static const double areaRadiusMeters = 500;

  LatLng get publicPosition => approximateOnly ? snapToGrid(exact) : exact;

  MeetingPoint copyWith({LatLng? exact, String? publicName, bool? approximateOnly}) => MeetingPoint(
        exact: exact ?? this.exact,
        publicName: publicName ?? this.publicName,
        approximateOnly: approximateOnly ?? this.approximateOnly,
      );

  /// Rounds a position to a ~[gridMeters] grid (deterministic, so the same
  /// address always gives the same public point and repeated edits can't be
  /// averaged out).
  static LatLng snapToGrid(LatLng p, {double gridMeters = 500}) {
    const metersPerDegLat = 111320.0;
    final latStep = gridMeters / metersPerDegLat;
    final lat = (p.latitude / latStep).roundToDouble() * latStep;
    final lngStep = gridMeters / (metersPerDegLat * math.cos(lat * math.pi / 180));
    final lng = (p.longitude / lngStep).roundToDouble() * lngStep;
    return LatLng(lat, lng);
  }
}

/// Approximate centre of Jordan, used before a location is known.
const LatLng jordanCentre = LatLng(31.2, 36.0);

/// Ordered stops of a plan, for the planner map.
List<LatLng> routeOf(Iterable<JordanTown> towns) {
  final out = <LatLng>[];
  for (final t in towns) {
    final p = LatLng(t.lat, t.lng);
    if (out.isEmpty || out.last != p) out.add(p);
  }
  return out;
}

/// Listings within [km] of any stop (great-circle).
List<Listing> listingsNear(Iterable<JordanTown> stops, Iterable<Listing> listings, {double km = 25}) {
  const d = Distance();
  final pts = stops.map((t) => LatLng(t.lat, t.lng)).toList();
  return [
    for (final l in listings)
      if (pts.any((p) => d.as(LengthUnit.Kilometer, p, LatLng(l.town.lat, l.town.lng)) <= km)) l,
  ];
}

String _enPlaces(int n) => '$n researched ${n == 1 ? 'place' : 'places'}';

String _arPlaces(int n) => switch (n) {
      1 => 'مكان موثّق واحد',
      2 => 'مكانان موثّقان',
      >= 3 && <= 10 => '$n أماكن موثّقة',
      _ => '$n مكانًا موثّقًا',
    };
