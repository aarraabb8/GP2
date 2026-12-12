import 'package:flutter/material.dart';

import '../../food/screens/restaurants_screen.dart';
import '../data/map_points.dart';
import 'js_map.dart';

/// Map of Jordan with one marker per town that has researched places to eat.
/// Markers are approximate town centres, not exact venues.
class JordanMapView extends StatelessWidget {
  const JordanMapView({super.key});

  @override
  Widget build(BuildContext context) => JsMap(
        initialCenter: jordanCentre,
        initialZoom: 7,
        points: MapPoints.food(),
        onSelect: (p) => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => RestaurantsScreen(initialTown: p.town)),
        ),
      );
}
