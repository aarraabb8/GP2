import 'package:flutter/material.dart';

import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'reviews_screen.dart';

class ProviderDetailsScreen extends StatelessWidget {
  final LocalService service;

  ProviderDetailsScreen({super.key, LocalService? service})
    : service = service ?? transportServices.first;

  @override
  Widget build(BuildContext context) {
    return GpPage(
      title: service.title,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: gpPhoto(service.image, height: 240),
        ),
        const SizedBox(height: 12),
        gpChip('Verified'),
        const SizedBox(height: 9),
        gpTitle(service.title),
        gpText(service.subtitle, color: gpSoft),
        const SizedBox(height: 15),
        Row(
          children: [
            for (final x in ['4.8', '6', 'JOD ${service.price}'])
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Column(
                    children: [
                      gpText(x, weight: FontWeight.bold),
                      gpText(
                        x == '4.8'
                            ? 'Rating'
                            : x == '6'
                            ? 'Seats'
                            : 'Per person',
                        size: 10,
                        color: gpSoft,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            gpText('Reviews', weight: FontWeight.bold, size: 16),
            const Spacer(),
            TextButton(
              onPressed: () => gpOpen(context, const ReviewsScreen()),
              child: const Text('See all', style: TextStyle(color: gpClay)),
            ),
          ],
        ),
        const GpReviewCard(name: 'Jan P.', comment: 'On time, great driver.'),
      ],
      bottom: Row(
        children: [
          Expanded(
            child: gpText(
              'JOD ${service.price}',
              size: 16,
              weight: FontWeight.bold,
            ),
          ),
          Expanded(
            flex: 2,
            child: gpButton(
              'Add to trip',
              () => gpNotice(
                context,
                'Trip saving will be connected to Supabase later',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
