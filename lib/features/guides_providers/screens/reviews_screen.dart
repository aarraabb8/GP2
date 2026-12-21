import 'package:flutter/material.dart';
import '../../../core/widgets/js_components.dart';
import '../widgets/guides_widgets.dart';
import '../../../core/theme/js_palette.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

const _reviewAr = {
  'Quiet, kind and full of stories.': 'هادئ ولطيف ومليء بالحكايات.',
  'Knew every hidden corner.': 'يعرف كل زاوية مخفية.',
  'Best sunrise of my trip.': 'أجمل شروق شمس في رحلتي.',
  'Lovely experience and great views.': 'تجربة جميلة ومناظر رائعة.',
  'Lina M.': 'لينا م.',
  'Marco R.': 'ماركو ر.',
  'Sara K.': 'سارة ك.',
  'Rami A.': 'رامي أ.',
  'LM': 'ل م',
  'MR': 'م ر',
  'SK': 'س ك',
  'RA': 'ر أ',
  'Oct 2026': 'أكتوبر 2026',
  'Sep 2026': 'سبتمبر 2026',
};

class _ReviewsScreenState extends State<ReviewsScreen> {
  String selectedFilter = 'All';

  final List<_Review> reviews = [
    _Review(
      name: 'Lina M.',
      initials: 'LM',
      date: 'Oct 2026',
      rating: 5,
      comment: 'Quiet, kind and full of stories.',
      hasPhoto: false,
    ),
    _Review(
      name: 'Marco R.',
      initials: 'MR',
      date: 'Oct 2026',
      rating: 5,
      comment: 'Knew every hidden corner.',
      hasPhoto: false,
    ),
    _Review(
      name: 'Sara K.',
      initials: 'SK',
      date: 'Sep 2026',
      rating: 5,
      comment: 'Best sunrise of my trip.',
      hasPhoto: false,
    ),
    _Review(
      name: 'Rami A.',
      initials: 'RA',
      date: 'Sep 2026',
      rating: 4,
      comment: 'Lovely experience and great views.',
      hasPhoto: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filteredReviews = reviews.where((review) {
      switch (selectedFilter) {
        case '5 ★':
          return review.rating == 5;
        case '4 ★':
          return review.rating == 4;
        case 'With photos':
          return review.hasPhoto;
        default:
          return true;
      }
    }).toList();

    return GpPage(
      title: context.tr('Reviews', 'المراجعات'),
      children: [
        const SizedBox(height: 8),

        // Overall rating
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            gpTitle('4.9', size: 38),
            const SizedBox(width: 10),
            const Icon(Icons.star, color: Color(0xFFC59B5F), size: 27),
          ],
        ),

        const SizedBox(height: 5),

        // Sample screen: it must not claim a real review count.
        gpText(context.tr('Sample reviews · not real', 'مراجعات تجريبية · ليست حقيقية'), color: gpSoft, size: 12),

        const SizedBox(height: 22),

        // Rating distribution
        _ratingBar(5, 0.78),
        _ratingBar(4, 0.14),
        _ratingBar(3, 0.05),
        _ratingBar(2, 0.02),
        _ratingBar(1, 0.01),

        const SizedBox(height: 22),

        // Filters
        Wrap(
          spacing: 7,
          runSpacing: 8,
          children: ['All', '5 ★', '4 ★', 'With photos'].map((filter) {
            return gpChip(
              filter == 'All' ? context.tr('All', 'الكل') : filter == 'With photos' ? context.tr('With photos', 'بالصور') : filter,
              selected: selectedFilter == filter,
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 20),

        // Reviews list
        if (filteredReviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 16),
            decoration: BoxDecoration(
              color: JsPalette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gpLine),
            ),
            child: Column(
              children: [
                Icon(Icons.rate_review_outlined, size: 35, color: gpSoft),
                const SizedBox(height: 10),
                gpText(context.tr('No reviews found for this filter', 'لا توجد مراجعات لهذا التصنيف'), color: gpSoft),
              ],
            ),
          ),

        ...filteredReviews.map((review) => _reviewCard(review)),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _ratingBar(int stars, double value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: Row(
              children: [
                Text(
                  '$stars',
                  style: TextStyle(fontSize: 12, color: gpInk),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.star, color: Color(0xFFC59B5F), size: 13),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: gpLine,
                valueColor: AlwaysStoppedAnimation<Color>(gpClay),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewCard(_Review review) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: JsPalette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gpLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: gpLine,
                child: Text(
                  context.tr(review.initials, _reviewAr[review.initials]),
                  style: TextStyle(
                    color: gpClay,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    gpText(context.tr(review.name, _reviewAr[review.name]), size: 12, weight: FontWeight.bold),
                    const SizedBox(height: 4),
                    gpText(context.tr(review.date, _reviewAr[review.date]), size: 10, color: gpSoft),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, size: 15, color: Color(0xFFC59B5F)),
                  const SizedBox(width: 4),
                  gpText(
                    '${review.rating}.0',
                    size: 12,
                    weight: FontWeight.bold,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          gpText(context.tr(review.comment, _reviewAr[review.comment]), size: 12),
        ],
      ),
    );
  }
}

class _Review {
  final String name;
  final String initials;
  final String date;
  final int rating;
  final String comment;
  final bool hasPhoto;

  const _Review({
    required this.name,
    required this.initials,
    required this.date,
    required this.rating,
    required this.comment,
    required this.hasPhoto,
  });
}
