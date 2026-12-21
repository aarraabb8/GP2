import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'provider_details_screen.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import '../../../core/theme/js_palette.dart';

class LocalFoodScreen extends StatefulWidget {
  const LocalFoodScreen({super.key});

  @override
  State<LocalFoodScreen> createState() => _LocalFoodScreenState();
}

class _LocalFoodScreenState extends State<LocalFoodScreen> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    return GpPage(
      title: context.tr('Home kitchens (demo)', 'مطابخ منزلية (تجريبي)'),
      children: [
        gpText(context.tr('Near Wadi Musa', 'قرب وادي موسى'), color: gpSoft),
        const SizedBox(height: 12),

        ...foodServices.asMap().entries.map((entry) {
          final service = entry.value;
          final isSelected = selected == entry.key;

          return InkWell(
            onTap: () {
              setState(() {
                selected = entry.key;
              });
            },
            borderRadius: BorderRadius.circular(13),
            child: Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: JsPalette.surface,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isSelected ? gpClay : gpLine,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: gpPhoto(service.image, height: 72, icon: Icons.restaurant),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        gpText(
                          context.tr(service.title, demoProviderAr[service.title]),
                          size: 13,
                          weight: FontWeight.bold,
                        ),
                        const SizedBox(height: 5),
                        gpText(context.tr(service.subtitle, demoProviderAr[service.subtitle]), size: 10, color: gpSoft),
                        const SizedBox(height: 5),
                        gpText(context.tr('DEMO · no real reviews', 'تجريبي · لا توجد مراجعات حقيقية'), size: 10, color: gpClay),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Column(
                    children: [
                      gpText(
                        jodText(context, '${service.price}'),
                        size: 12,
                        weight: FontWeight.bold,
                      ),
                      const SizedBox(height: 8),
                      Icon(
                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                        color: isSelected ? gpClay : gpSoft,
                        size: 19,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 12),

        gpButton(context.tr('View selected provider', 'عرض مقدّم الخدمة المختار'), () {
          if (selected == null) {
            gpNotice(context, context.tr('Select a food provider first', 'اختر مزوّد طعام أولًا'));
            return;
          }

          gpOpen(
            context,
            ProviderDetailsScreen(service: foodServices[selected!]),
          );
        }),

        const SizedBox(height: 10),

        gpButton(context.tr('Skip food', 'تخطي الطعام'), () {
          gpNotice(context, context.tr('Food skipped', 'تم تخطي الطعام'));
          Navigator.of(context).maybePop();
        }, outline: true),
      ],
      bottom: selected == null
          ? null
          : gpButton(context.tr('Add food to trip', 'أضف الطعام إلى الرحلة'), () {
              final service = foodServices[selected!];
              addToTripWithFeedback(
                context,
                kind: TripItemKind.food,
                title: context.tr(service.title, demoProviderAr[service.title]),
                pricePerPerson: service.price,
                detail: context.tr(service.subtitle, demoProviderAr[service.subtitle]),
              );
            }),
    );
  }
}
