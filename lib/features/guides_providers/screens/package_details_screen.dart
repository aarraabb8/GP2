import 'package:flutter/material.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'transport_screen.dart';

class PackageDetailsScreen extends StatelessWidget {
  final TripPackage package;
  PackageDetailsScreen({super.key, TripPackage? package})
    : package = package ?? demoPackages.first;
  @override
  Widget build(BuildContext context) => GpPage(
    title: package.title,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: gpPhoto(package.image, height: 225),
      ),
      const SizedBox(height: 12),
      gpChip('Package'),
      const SizedBox(height: 8),
      gpTitle(package.title),
      gpText('Tafila Â· ${package.duration}', color: gpSoft),
      const SizedBox(height: 18),
      gpText('Included', size: 16, weight: FontWeight.bold),
      const SizedBox(height: 12),
      ...[
        'Local guide',
        'Transport',
        'Village lunch',
        'Entry fees',
      ].asMap().entries.map(
        (e) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline, size: 18, color: gpClay),
              const SizedBox(width: 10),
              Expanded(child: gpText(e.value)),
              gpText(
                'JOD ${[20, 12, 8, 3][e.key]}',
                size: 11,
                weight: FontWeight.bold,
              ),
            ],
          ),
        ),
      ),
      const Divider(),
      Row(
        children: [
          gpText('Package total', weight: FontWeight.bold),
          const Spacer(),
          gpText('JOD ${package.price}', weight: FontWeight.bold),
        ],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: gpGreen,
          borderRadius: BorderRadius.circular(9),
        ),
        child: gpText('âœ“ Free cancellation 48h before', size: 11),
      ),
    ],
    bottom: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              gpText('Total', size: 10, color: gpSoft),
              gpText('JOD ${package.price}', size: 15, weight: FontWeight.bold),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: gpButton(
            'Book package',
            () => gpOpen(context, const TransportScreen()),
          ),
        ),
      ],
    ),
  );
}
