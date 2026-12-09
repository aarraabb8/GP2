import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../food/data/restaurant_catalog.dart';
import '../../food/screens/restaurants_screen.dart';

/// Map tile source. Defaults to the public OpenStreetMap tile server, which
/// is fine for development/demo only: its usage policy forbids heavy use, so a
/// production build must pass its own provider, e.g.
/// `--dart-define=JORDANSIDE_TILE_URL=https://.../{z}/{x}/{y}.png`.
const _tileUrl = String.fromEnvironment(
  'JORDANSIDE_TILE_URL',
  defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
);

const _usingOsmDefault = !bool.hasEnvironment('JORDANSIDE_TILE_URL');

/// Map of Jordan with one pin per town that has researched places to eat.
/// Pins mark approximate town centres, not exact venues (venue coordinates
/// were not verified).
class JordanMapView extends StatelessWidget {
  const JordanMapView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final towns = JordanTown.values.where(RestaurantCatalog.towns.contains);
    return Stack(children: [
      FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(31.0, 35.8),
          initialZoom: 7,
          minZoom: 6,
          maxZoom: 16,
        ),
        children: [
          TileLayer(urlTemplate: _tileUrl, userAgentPackageName: 'com.jordanside.app'),
          MarkerLayer(markers: [
            for (final t in towns)
              Marker(
                point: LatLng(t.lat, t.lng),
                width: 132,
                height: 40,
                child: Semantics(
                  button: true,
                  label: context.tr('${t.nameEn}: places to eat', '${t.nameAr}: أماكن للأكل'),
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => RestaurantsScreen(initialTown: t)),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(JsRadius.pill),
                        border: Border.all(color: c.borderStrong),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.restaurant, size: 14, color: c.textBrand),
                        const SizedBox(width: 4),
                        Flexible(
                          child: JsLabel(
                            '${context.tr(t.nameEn, t.nameAr)} · ${RestaurantCatalog.inTown(t).length}',
                            role: JsText.labelM,
                            maxLines: 1,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
          RichAttributionWidget(attributions: [
            TextSourceAttribution(
              'OpenStreetMap contributors',
              onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
            ),
          ]),
        ],
      ),
      PositionedDirectional(
        start: 12,
        end: 12,
        top: 12,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: c.surface.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(JsRadius.lg)),
          child: JsLabel(
            context.tr(
              'Pins are approximate town centres with researched places to eat — tap one to see them.${_usingOsmDefault ? ' Development map tiles.' : ''}',
              'الدبابيس مراكز مدن تقريبية فيها أماكن أكل بحثنا عنها — اضغط عليها لعرضها.${_usingOsmDefault ? ' خرائط للتطوير فقط.' : ''}',
            ),
            role: JsText.bodyS,
          ),
        ),
      ),
    ]);
  }
}
