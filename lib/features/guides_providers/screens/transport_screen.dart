import 'package:flutter/material.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'provider_details_screen.dart';
import 'local_food_screen.dart';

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
      title: 'Transport',
      children: [
        gpText('Near Wadi Musa', color: gpSoft),
        const SizedBox(height: 12),

        ...transportServices.asMap().entries.map((e) {
          final service = e.value;
          final isSelected = selected == e.key;

          return InkWell(
            onTap: () {
              setState(() {
                selected = e.key;
              });
            },
            borderRadius: BorderRadius.circular(13),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: isSelected ? gpClay : gpLine),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 65,
                      child: gpPhoto(service.image, height: 65),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        gpText(service.title, weight: FontWeight.bold),
                        gpText(service.subtitle, color: gpSoft, size: 10),
                        gpText('★ 4.8 (87)', size: 10, color: gpClay),
                      ],
                    ),
                  ),
                  gpText('JOD ${service.price}', weight: FontWeight.bold),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 6),

        gpButton('View selected provider', () {
          if (selected == null) {
            gpNotice(context, 'Select transport first');
            return;
          }

          gpOpen(
            context,
            ProviderDetailsScreen(service: transportServices[selected!]),
          );
        }),

        const SizedBox(height: 8),

        gpButton('Skip transport', () {
          gpOpen(context, const LocalFoodScreen());
        }, outline: true),
      ],
      bottom: selected == null
          ? null
          : gpButton('Continue to food', () {
              gpOpen(context, const LocalFoodScreen());
            }),
    );
  }
}
