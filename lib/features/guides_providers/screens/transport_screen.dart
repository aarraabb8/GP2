import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import 'provider_details_screen.dart';
import 'local_food_screen.dart';
import '../../../core/theme/js_palette.dart';

class TransportScreen extends StatefulWidget {
  const TransportScreen({super.key});

  @override
  State<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends State<TransportScreen> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    return GpPage(
      title: context.tr('Transport', 'النقل'),
      children: [
        gpText(context.tr('Near Wadi Musa', 'قرب وادي موسى'), color: gpSoft),
        const SizedBox(height: 12),

        ...transportServices.asMap().entries.map((entry) {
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
                      child: gpPhoto(service.image, height: 72, icon: Icons.directions_car),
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
                        size: 19,
                        color: isSelected ? gpClay : gpSoft,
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
            gpNotice(context, context.tr('Select transport first', 'اختر وسيلة النقل أولًا'));
            return;
          }

          gpOpen(
            context,
            ProviderDetailsScreen(service: transportServices[selected!]),
          );
        }),

        const SizedBox(height: 10),

        gpButton(context.tr('Skip transport', 'تخطي النقل'), () {
          gpOpen(context, const LocalFoodScreen());
        }, outline: true),
      ],
      bottom: selected == null
          ? null
          : gpButton(context.tr('Add transport & continue', 'أضف النقل وتابع'), () async {
              final service = transportServices[selected!];
              final navigator = Navigator.of(context);
              await addToTripWithFeedback(
                context,
                kind: TripItemKind.transport,
                title: context.tr(service.title, demoProviderAr[service.title]),
                pricePerPerson: service.price,
                detail: context.tr(service.subtitle, demoProviderAr[service.subtitle]),
              );
              navigator.push(
                MaterialPageRoute<void>(builder: (_) => const LocalFoodScreen()),
              );
            }),
    );
  }
}
