import 'package:flutter/material.dart';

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
      title: 'Home kitchens (demo)',
      children: [
        gpText('Near Wadi Musa', color: gpSoft),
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
                          service.title,
                          size: 13,
                          weight: FontWeight.bold,
                        ),
                        const SizedBox(height: 5),
                        gpText(service.subtitle, size: 10, color: gpSoft),
                        const SizedBox(height: 5),
                        gpText('DEMO · no real reviews', size: 10, color: gpClay),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Column(
                    children: [
                      gpText(
                        'JOD ${service.price}',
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

        gpButton('View selected provider', () {
          if (selected == null) {
            gpNotice(context, 'Select a food provider first');
            return;
          }

          gpOpen(
            context,
            ProviderDetailsScreen(service: foodServices[selected!]),
          );
        }),

        const SizedBox(height: 10),

        gpButton('Skip food', () {
          gpNotice(context, 'Food skipped');
          Navigator.of(context).maybePop();
        }, outline: true),
      ],
      bottom: selected == null
          ? null
          : gpButton('Add food to trip', () {
              final service = foodServices[selected!];
              addToTripWithFeedback(
                context,
                kind: TripItemKind.food,
                title: service.title,
                pricePerPerson: service.price,
                detail: service.subtitle,
              );
            }),
    );
  }
}
