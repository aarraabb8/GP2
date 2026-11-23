import 'package:flutter/material.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import '../../../core/theme/js_palette.dart';

class PackageDetailsScreen extends StatelessWidget {
  final TripPackage package;

  PackageDetailsScreen({super.key, TripPackage? package})
    : package = package ?? demoPackages.first;

  @override
  Widget build(BuildContext context) {
    final includedServices = [
      {'name': 'Local guide', 'price': 20},
      {'name': 'Transport', 'price': 12},
      {'name': 'Village lunch', 'price': 8},
      {'name': 'Entry fees', 'price': 3},
    ];

    return GpPage(
      title: package.title,
      children: [
        // Package image
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: gpPhoto(package.image, height: 225),
        ),

        const SizedBox(height: 14),

        // Package badge
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: JsPalette.surfaceAlt,
              borderRadius: BorderRadius.circular(22),
            ),
            child: gpText('Package', size: 11, color: gpInk),
          ),
        ),

        const SizedBox(height: 12),

        // Package title
        gpTitle(package.title, size: 23),

        const SizedBox(height: 6),

        gpText('Tafila · ${package.duration}', color: gpSoft, size: 12),

        const SizedBox(height: 22),

        // Included section
        gpText('Included', size: 17, weight: FontWeight.bold),

        const SizedBox(height: 14),

        ...includedServices.map((service) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, size: 19, color: gpClay),

                const SizedBox(width: 11),

                Expanded(child: gpText(service['name'].toString(), size: 13)),

                gpText(
                  'JOD ${service['price']}',
                  size: 12,
                  weight: FontWeight.bold,
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 4),

        Divider(color: gpLine, thickness: 1),

        const SizedBox(height: 12),

        // Package total
        Row(
          children: [
            gpText('Package total', size: 14, weight: FontWeight.bold),

            const Spacer(),

            gpText('JOD ${package.price}', size: 16, weight: FontWeight.bold),
          ],
        ),

        const SizedBox(height: 20),

        // Cancellation information
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
          decoration: BoxDecoration(
            color: gpGreen,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Color(0xFF3F6B48),
                size: 19,
              ),

              const SizedBox(width: 9),

              Expanded(
                child: gpText(
                  'Free cancellation 48h before',
                  size: 12,
                  color: gpInk,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
      ],

      // Fixed booking bar
      bottom: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                gpText('Total', size: 11, color: gpSoft),

                const SizedBox(height: 4),

                gpText(
                  'JOD ${package.price}',
                  size: 18,
                  weight: FontWeight.bold,
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            flex: 2,
            child: gpButton('Add package to trip', () {
              addToTripWithFeedback(
                context,
                kind: TripItemKind.package,
                title: package.title,
                pricePerPerson: package.price,
                detail: package.duration,
              );
            }),
          ),
        ],
      ),
    );
  }
}
