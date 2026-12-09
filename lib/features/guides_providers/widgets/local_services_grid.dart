import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../screens/guides_screen.dart';
import '../../food/screens/restaurants_screen.dart';
import '../screens/packages_screen.dart';
import '../../transport/screens/transport_estimator_screen.dart';

/// "Meet local Jordan": the four ways JordanSide connects a traveller with
/// local people — guides, home kitchens, drivers and local packages. Each
/// opens its listing; from there services can be added to a trip plan.
class LocalServicesGrid extends StatelessWidget {
  const LocalServicesGrid({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData, Widget)>[
      (context.tr('Local guides', 'مرشدون محليون'), context.tr('Locals who know the way', 'أهل المكان يرشدونك'),
          Icons.hiking, const GuidesScreen()),
      (context.tr('Local food', 'طعام محلي'), context.tr('Real restaurants & home kitchens', 'مطاعم حقيقية ومطابخ منزلية'),
          Icons.restaurant_outlined, const RestaurantsScreen()),
      (context.tr('Transport', 'التنقّل'), context.tr('Fare estimates & drivers', 'تقدير الأجرة والسائقون'),
          Icons.directions_car_outlined, const TransportEstimatorScreen()),
      (context.tr('Packages', 'الباقات'), context.tr('Trips run by locals', 'رحلات يديرها محليون'),
          Icons.card_travel_outlined, const PackagesScreen()),
    ];
    Widget tile((String, String, IconData, Widget) it) {
      final c = context.js;
      final (title, sub, icon, page) = it;
      return Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(context, page),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 20, color: c.textBrand),
              ),
              const SizedBox(height: 10),
              JsLabel(title, role: JsText.title, maxLines: 1),
              JsLabel(sub, role: JsText.bodyS, color: c.textSecondary, maxLines: 2),
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: tile(items[0])),
          const SizedBox(width: 12),
          Expanded(child: tile(items[1])),
        ]),
      ),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: tile(items[2])),
          const SizedBox(width: 12),
          Expanded(child: tile(items[3])),
        ]),
      ),
    ]);
  }
}
