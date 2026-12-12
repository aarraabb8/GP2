import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../planner/engine/planner_models.dart';
import '../data/map_points.dart';
import 'js_map.dart';

/// Planner map (Figma PL7): the plan's towns in order, joined by a line, with
/// local experiences near the stops. Distances are straight lines between
/// town centres — not driving routes.
class PlanRouteMap extends StatelessWidget {
  const PlanRouteMap({super.key, required this.days, this.listings = const [], this.height = 260});

  final List<PlanDay> days;
  final List<Listing> listings;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final towns = [for (final d in days) d.town];
    final route = routeOf(towns);
    if (route.isEmpty) return const SizedBox.shrink();
    final uniqueTowns = <dynamic>{};
    final stops = [
      for (final t in towns)
        if (uniqueTowns.add(t)) MapStop(LatLng(t.lat, t.lng), context.tr(t.nameEn, t.nameAr)),
    ];
    final near = listingsNear(towns, listings);
    final points = [
      for (final p in MapPoints.demoExperiences().where((p) => near.any((l) => l.id == p.listingId))) p,
    ];
    final lats = route.map((p) => p.latitude);
    final lngs = route.map((p) => p.longitude);
    final centre = LatLng(
      (lats.reduce((a, b) => a < b ? a : b) + lats.reduce((a, b) => a > b ? a : b)) / 2,
      (lngs.reduce((a, b) => a < b ? a : b) + lngs.reduce((a, b) => a > b ? a : b)) / 2,
    );
    final spread = (lats.reduce((a, b) => a > b ? a : b) - lats.reduce((a, b) => a < b ? a : b)).abs();
    final zoom = spread > 2 ? 6.6 : spread > 1 ? 7.4 : spread > 0.3 ? 8.4 : 10.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      JsLabel(context.tr('Your route', 'مسارك'), role: JsText.h3),
      const SizedBox(height: 4),
      JsLabel(
        context.tr('Stops in order. Lines are straight between towns, not driving routes.',
            'المحطات بالترتيب. الخطوط مستقيمة بين المدن وليست طرق قيادة.'),
        role: JsText.bodyS,
        color: c.textTertiary,
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(JsRadius.xl),
        child: SizedBox(
          height: height,
          child: JsMap(initialCenter: centre, initialZoom: zoom, route: route, stops: stops, points: points, fitPoints: route),
        ),
      ),
      if (points.isNotEmpty) ...[
        const SizedBox(height: 6),
        JsLabel(
          context.tr('${points.length} local experiences near your stops (DEMO in demo mode).',
              '${points.length} تجارب محلية قرب محطاتك (تجريبية في وضع العرض).'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
      ],
    ]);
  }
}
