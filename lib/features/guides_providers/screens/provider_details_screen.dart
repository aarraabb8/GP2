import 'package:flutter/material.dart';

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
      title: service.title,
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
              child: gpText('DEMO listing', size: 11, color: gpInk),
            ),
          ],
        ),

        const SizedBox(height: 12),

        gpTitle(service.title, size: 24),

        const SizedBox(height: 7),

        gpText(service.subtitle, color: gpSoft),

        const SizedBox(height: 18),

        Row(
          children: [
            _infoCard('4.8', 'Rating'),
            const SizedBox(width: 9),
            _infoCard(
              isTransport ? '6' : 'Local',
              isTransport ? 'Seats' : 'Food',
            ),
            const SizedBox(width: 9),
            _infoCard('JOD ${service.price}', 'Price'),
          ],
        ),

        const SizedBox(height: 22),

        gpText('About this provider', size: 17, weight: FontWeight.bold),

        const SizedBox(height: 10),

        gpText(
          isTransport
              ? 'Explore Jordan with a local transport provider. '
                    'Choose a comfortable ride for your trip.'
              : 'Enjoy authentic local food near Wadi Musa. '
                    'Discover traditional flavors during your trip.',
          size: 12,
          color: gpSoft,
        ),

        const SizedBox(height: 22),

        Row(
          children: [
            gpText('Reviews', size: 17, weight: FontWeight.bold),
            const Spacer(),
            TextButton(
              onPressed: () {
                gpOpen(context, const ReviewsScreen());
              },
              child: Text('See all', style: TextStyle(color: gpClay)),
            ),
          ],
        ),

        GpReviewCard(
          name: 'Jan P.',
          comment: isTransport
              ? 'On time, great driver.'
              : 'Delicious local food and lovely service.',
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
                gpText('Price', size: 10, color: gpSoft),
                const SizedBox(height: 4),
                gpText(
                  'JOD ${service.price}',
                  size: 18,
                  weight: FontWeight.bold,
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: gpButton('Add to trip', () {
              addToTripWithFeedback(
                context,
                kind: foodServices.contains(service)
                    ? TripItemKind.food
                    : TripItemKind.transport,
                title: service.title,
                pricePerPerson: service.price,
                detail: service.subtitle,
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
        height: 78,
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
