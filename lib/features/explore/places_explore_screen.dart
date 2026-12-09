import 'package:flutter/material.dart';

import '../../core/theme/js_colors.dart';
import '../../core/theme/js_typography.dart';
import '../../core/widgets/js_components.dart';
import '../discover/screens/search_screen.dart';
import '../food/data/restaurant_catalog.dart';
import '../food/screens/restaurants_screen.dart';
import '../hidden_gems/screens/hidden_gems_screen.dart';
import '../map/widgets/jordan_map_view.dart';
import '../passport/screens/passport_detail_screens.dart';
import '../planner/engine/planner_catalog.dart';
import '../transport/screens/transport_estimator_screen.dart';

/// Explore tab (Figma V4 · E1): places to see and eat on your own.
/// Bookable things run by people live on Home; this tab has none of them.
class PlacesExploreScreen extends StatelessWidget {
  const PlacesExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final tiles = <(IconData, String, String, VoidCallback)>[
      (Icons.auto_stories_outlined, context.tr('Hidden gems', 'جواهر خفية'), context.tr('Less-visited, with stories', 'أماكن أقل زيارة مع حكاياتها'), () => push(const HiddenGemsScreen())),
      (Icons.restaurant_outlined, context.tr('Food', 'الأكل'), context.tr('${RestaurantCatalog.all.length} researched places', '${RestaurantCatalog.all.length} مكانًا موثّقًا'), () => push(const RestaurantsScreen())),
      (Icons.map_outlined, context.tr('Map', 'الخريطة'), context.tr('Towns with places to eat', 'مدن فيها أماكن للأكل'), () => push(const _MapPage())),
      (Icons.directions_bus_outlined, context.tr('Getting around', 'التنقّل'), context.tr('Fare estimates with sources', 'تقدير الأجرة مع المصادر'), () => push(const TransportEstimatorScreen())),
    ];
    final towns = PlannerCatalog.route.where((t) => PlannerCatalog.inTown(t).isNotEmpty).toList();
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            JsLabel(context.tr('Explore Jordan', 'استكشف الأردن'), role: JsText.h1),
            const SizedBox(height: 4),
            JsLabel(context.tr('Places to see and eat on your own. Local trips and guides are on Home.', 'أماكن تزورها وتأكل فيها بنفسك. الرحلات المحلية والمرشدون في الرئيسية.'),
                role: JsText.bodyM, color: c.textSecondary),
            const SizedBox(height: 14),
            JsSearchBar(hint: context.tr('Search places, food, towns…', 'ابحث عن أماكن، أكل، مدن…'), onTap: () => push(const SearchScreen())),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                for (final (icon, title, sub, onTap) in tiles)
                  Material(
                    color: c.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(JsRadius.xl),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(icon, color: c.textBrand),
                          const Spacer(),
                          JsLabel(title, role: JsText.labelL, maxLines: 1),
                          JsLabel(sub, role: JsText.bodyS, color: c.textSecondary, maxLines: 2),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            JsLabel(context.tr('Destinations', 'الوجهات'), role: JsText.h3),
            const SizedBox(height: 4),
            JsLabel(context.tr('Each place is also a Digital Passport stamp.', 'كل مكان هو أيضًا ختم في الجواز الرقمي.'), role: JsText.bodyS, color: c.textTertiary),
            for (final t in towns) ...[
              const SizedBox(height: 14),
              JsLabel(context.tr(t.nameEn, t.nameAr), role: JsText.caps, color: c.textTertiary),
              for (final p in PlannerCatalog.inTown(t))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr(p.nameEn, p.nameAr)),
                  subtitle: Text(context.tr('About ${(p.visitMinutesEstimate / 60).toStringAsFixed(p.visitMinutesEstimate % 60 == 0 ? 0 : 1)} h on site (estimate)',
                      'حوالي ${(p.visitMinutesEstimate / 60).toStringAsFixed(p.visitMinutesEstimate % 60 == 0 ? 0 : 1)} ساعة في المكان (تقدير)')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => push(StampDetailScreen(stampId: p.id)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MapPage extends StatelessWidget {
  const _MapPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: JsTopBar(title: context.tr('Map', 'الخريطة')),
        body: const JordanMapView(),
      );
}
