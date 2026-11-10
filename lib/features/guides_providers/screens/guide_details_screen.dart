import 'package:flutter/material.dart';
import '../models/provider_data.dart';
import '../widgets/guides_widgets.dart';
import 'reviews_screen.dart';
import 'verification_screen.dart';

class GuideDetailsScreen extends StatefulWidget {
  final GuideInfo guide;
  GuideDetailsScreen({super.key, GuideInfo? guide})
    : guide = guide ?? demoGuides.first;
  @override
  State<GuideDetailsScreen> createState() => _GuideDetailsScreenState();
}

class _GuideDetailsScreenState extends State<GuideDetailsScreen> {
  String language = 'Arabic';
  DateTime focused = DateTime(2026, 11);
  DateTime? selected;
  @override
  Widget build(BuildContext context) {
    final g = widget.guide;
    return GpPage(
      title: g.name,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: gpPhoto(g.image, height: 215),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            gpTitle(g.name, size: 23),
            const Spacer(),
            TextButton(
              onPressed: () => gpOpen(context, const VerificationScreen()),
              child: const Text(
                'Verified',
                style: TextStyle(color: gpClay, fontSize: 11),
              ),
            ),
          ],
        ),
        gpText(g.location, color: gpSoft),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final x in ['4.9', '212', '5'])
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      gpText(x, size: 15, weight: FontWeight.bold),
                      gpText(
                        x == '4.9'
                            ? 'Rating'
                            : x == '212'
                            ? 'Trips'
                            : 'Languages',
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
        gpText('Speaks', weight: FontWeight.bold),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          children: ['Arabic', 'English', 'French']
              .map(
                (l) => gpChip(
                  l,
                  selected: language == l,
                  onTap: () => setState(() => language = l),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        gpText('Availability', size: 15, weight: FontWeight.bold),
        gpText('Choose an available date', color: gpSoft, size: 11),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: CalendarDatePicker(
            initialDate: selected ?? DateTime.now(),
            firstDate: DateTime(2025),
            lastDate: DateTime(2029),
            onDateChanged: (d) => setState(() => selected = d),
          ),
        ),
        const SizedBox(height: 12),
        gpButton(
          selected == null
              ? 'Select a date'
              : 'Continue with ${selected!.day}/${selected!.month}/${selected!.year}',
          () => selected == null
              ? gpNotice(context, 'Choose a date first')
              : gpNotice(
                  context,
                  'Booking will be connected to Supabase later',
                ),
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            gpText('Reviews', size: 16, weight: FontWeight.bold),
            const Spacer(),
            TextButton(
              onPressed: () => gpOpen(context, const ReviewsScreen()),
              child: const Text('See all', style: TextStyle(color: gpClay)),
            ),
          ],
        ),
        const GpReviewCard(
          name: 'Lina M.',
          comment: 'Quiet, kind and full of stories.',
        ),
      ],
    );
  }
}
