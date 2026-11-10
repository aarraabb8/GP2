import 'package:flutter/material.dart';
import '../widgets/guides_widgets.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  String filter = 'All';
  @override
  Widget build(BuildContext context) => GpPage(
    title: 'Reviews',
    children: [
      gpTitle('4.9  ★', size: 32),
      gpText('Based on 212 reviews', color: gpSoft),
      const SizedBox(height: 15),
      ...List.generate(
        5,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(width: 30, child: gpText('${5 - i} ★')),
              Expanded(
                child: LinearProgressIndicator(
                  value: [.78, .14, .05, .02, .01][i],
                  minHeight: 6,
                  color: gpClay,
                  backgroundColor: gpLine,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 17),
      Wrap(
        spacing: 7,
        children: ['All', '5 ★', '4 ★', 'With photos']
            .map(
              (x) => gpChip(
                x,
                selected: filter == x,
                onTap: () => setState(() => filter = x),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 14),
      if (filter != '4 ★') ...const [
        GpReviewCard(
          name: 'Lina M.',
          comment: 'Quiet, kind and full of stories.',
        ),
        GpReviewCard(name: 'Marco R.', comment: 'Knew every hidden corner.'),
        GpReviewCard(name: 'Sara K.', comment: 'Best sunrise of my trip.'),
      ],
      if (filter == '4 ★')
        const GpReviewCard(
          name: 'Rami A.',
          comment: 'Lovely experience and great views.',
        ),
    ],
  );
}
