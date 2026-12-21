import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';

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
      {'name': context.tr('Local guide', 'مرشد محلي'), 'price': 20},
      {'name': context.tr('Transport', 'النقل'), 'price': 12},
      {'name': context.tr('Village lunch', 'غداء في القرية'), 'price': 8},
      {'name': context.tr('Entry fees', 'رسوم الدخول'), 'price': 3},
    ];

    return GpPage(
      title: context.tr(package.title, demoProviderAr[package.title]),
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
            child: gpText(context.tr('Package', 'الباقة'), size: 11, color: gpInk),
          ),
        ),

        const SizedBox(height: 12),

        // Package title
        gpTitle(context.tr(package.title, demoProviderAr[package.title]), size: 23),

        const SizedBox(height: 6),

        gpText(context.tr('Tafila · ${package.duration}', 'الطفيلة · ${demoProviderAr[package.duration] ?? package.duration}'), color: gpSoft, size: 12),

        const SizedBox(height: 22),

        // Included section
        gpText(context.tr('Included', 'يشمل'), size: 17, weight: FontWeight.bold),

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
                  jodText(context, '${service['price']}'),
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
            gpText(context.tr('Package total', 'إجمالي الباقة'), size: 14, weight: FontWeight.bold),

            const Spacer(),

            gpText(jodText(context, '${package.price}'), size: 16, weight: FontWeight.bold),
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
                  context.tr('Free cancellation 48h before', 'إلغاء مجاني قبل 48 ساعة'),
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
                gpText(context.tr('Total', 'الإجمالي'), size: 11, color: gpSoft),

                const SizedBox(height: 4),

                gpText(
                  jodText(context, '${package.price}'),
                  size: 18,
                  weight: FontWeight.bold,
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            flex: 2,
            child: gpButton(context.tr('Add package to trip', 'أضف الباقة إلى الرحلة'), () {
              addToTripWithFeedback(
                context,
                kind: TripItemKind.package,
                title: context.tr(package.title, demoProviderAr[package.title]),
                pricePerPerson: package.price,
                detail: context.tr(package.duration, demoProviderAr[package.duration]),
              );
            }),
          ),
        ],
      ),
    );
  }
}
