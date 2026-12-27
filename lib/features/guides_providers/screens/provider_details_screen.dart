import 'package:flutter/material.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart';
import 'reviews_screen.dart';
import '../../../core/theme/js_palette.dart';

class ProviderDetailsScreen extends StatelessWidget {
  final LocalService service;

  const ProviderDetailsScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    final isTransport = transportServices.any(
      (item) => item.title == service.title,
    );

    return GpPage(
      title: context.tr(service.title, demoProviderAr[service.title]),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: gpPhoto(
            service.image,
            height: 240,
            icon: foodServices.contains(service)
                ? Icons.restaurant
                : Icons.directions_car,
          ),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: gpGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: gpText(context.tr('DEMO listing', 'عرض تجريبي'), size: 11, color: gpInk),
            ),
          ],
        ),

        const SizedBox(height: 12),

        gpTitle(context.tr(service.title, demoProviderAr[service.title]), size: 24),

        const SizedBox(height: 7),

        gpText(context.tr(service.subtitle, demoProviderAr[service.subtitle]), color: gpSoft),

        const SizedBox(height: 18),

        Row(
          children: [
            _infoCard('4.8', context.tr('Rating', 'التقييم')),
            const SizedBox(width: 9),
            _infoCard(
              isTransport ? '6' : context.tr('Local', 'محلي'),
              isTransport ? context.tr('Seats', 'المقاعد') : context.tr('Food', 'الطعام'),
            ),
            const SizedBox(width: 9),
            _infoCard(jodText(context, '${service.price}'), context.tr('Price', 'السعر')),
          ],
        ),

        const SizedBox(height: 22),

        gpText(context.tr('About this provider', 'عن مقدّم الخدمة'), size: 17, weight: FontWeight.bold),

        const SizedBox(height: 10),

        gpText(
          isTransport
              ? context.tr('Explore Jordan with a local transport provider. Choose a comfortable ride for your trip.',
                  'استكشف الأردن مع مزوّد نقل محلي، واختر رحلة مريحة لمشوارك.')
              : context.tr('Enjoy authentic local food near Wadi Musa. Discover traditional flavors during your trip.',
                  'استمتع بطعام محلي أصيل قرب وادي موسى، واكتشف النكهات التقليدية خلال رحلتك.'),
          size: 12,
          color: gpSoft,
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            gpText(context.tr('Reviews', 'المراجعات'), size: 17, weight: FontWeight.bold),
            const Spacer(),
            TextButton(
              onPressed: () {
                gpOpen(context, const ReviewsScreen());
              },
              child: Text(context.tr('See all', 'عرض الكل'), style: TextStyle(color: gpClay)),
            ),
          ],
        ),

        GpReviewCard(
          name: context.tr('Jan P.', 'جان ب.'),
          comment: isTransport
              ? context.tr('On time, great driver.', 'ملتزم بالمواعيد وسائق ممتاز.')
              : context.tr('Delicious local food and lovely service.', 'طعام محلي لذيذ وخدمة رائعة.'),
        ),

        const SizedBox(height: 15),
      ],
      bottom: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                gpText(context.tr('Price', 'السعر'), size: 10, color: gpSoft),
                const SizedBox(height: 4),
                gpText(
                  jodText(context, '${service.price}'),
                  size: 18,
                  weight: FontWeight.bold,
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: gpButton(context.tr('Add to trip', 'أضف إلى الرحلة'), () {
              addToTripWithFeedback(
                context,
                kind: foodServices.contains(service)
                    ? TripItemKind.food
                    : TripItemKind.transport,
                title: context.tr(service.title, demoProviderAr[service.title]),
                pricePerPerson: service.price,
                detail: context.tr(service.subtitle, demoProviderAr[service.subtitle]),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String value, String label) {
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 78),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: JsPalette.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: gpLine),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: gpText(value, size: 15, weight: FontWeight.bold),
            ),
            const SizedBox(height: 7),
            gpText(label, size: 10, color: gpSoft),
          ],
        ),
      ),
    );
  }
}
