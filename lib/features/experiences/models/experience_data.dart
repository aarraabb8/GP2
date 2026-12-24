/// A bookable local experience (Figma K4 "Experiences").
///
/// Demo catalogue, like `demoPlaces`: prices and ratings are placeholders
/// until experiences are served from Supabase.
class ExperienceData {
  const ExperienceData({
    required this.id,
    required this.title,
    required this.region,
    required this.meta,
    required this.category,
    required this.badge,
    required this.image,
    required this.pricePerPerson,
    required this.rating,
  });

  final String id;
  final String title;
  final String region;
  final String meta;
  final String category;
  final String badge;
  final String image;
  final int pricePerPerson;
  final String rating;
}

const experienceCategories = ['All', 'Food', 'Heritage', 'Outdoors', 'Crafts'];

const demoExperiences = <ExperienceData>[
  ExperienceData(
    id: 'maqluba',
    title: 'Old Salt walk with maqluba by Um Khaled',
    region: 'As-Salt',
    meta: '3 h · up to 6',
    category: 'Food',
    badge: 'Family-run',
    image: 'assets/images/discover/jordan_food.png',
    pricePerPerson: 25,
    rating: '4.9',
  ),
  ExperienceData(
    id: 'dana-walk',
    title: 'Dana village walk & sage tea',
    region: 'Dana',
    meta: '4 h · easy',
    category: 'Heritage',
    badge: 'Guide included',
    image: 'assets/images/discover/dana_village.png',
    pricePerPerson: 30,
    rating: '4.8',
  ),
  ExperienceData(
    id: 'rum-night',
    title: 'Desert night & stargazing',
    region: 'Wadi Rum',
    meta: 'overnight',
    category: 'Outdoors',
    badge: 'Free cancel 48 h',
    image: 'assets/images/discover/wadi_rum_camp.png',
    pricePerPerson: 55,
    rating: '4.9',
  ),
  ExperienceData(
    id: 'ajloun-honey',
    title: 'Ajloun forest & honey farm',
    region: 'Ajloun',
    meta: '5 h · moderate',
    category: 'Outdoors',
    badge: 'Family-friendly',
    image: 'assets/images/discover/ajloun_forest.png',
    pricePerPerson: 35,
    rating: '4.7',
  ),
];

/// Arabic for the demo text above, for display only.
const Map<String, String> experienceAr = {
  'All': 'الكل',
  'Food': 'طعام',
  'Heritage': 'تراث',
  'Outdoors': 'في الطبيعة',
  'Crafts': 'حِرف',
  'Old Salt walk with maqluba by Um Khaled': 'جولة السلط القديمة مع مقلوبة أم خالد',
  'Dana village walk & sage tea': 'جولة في قرية ضانا وشاي بالمرمية',
  'Desert night & stargazing': 'ليلة في الصحراء ومراقبة النجوم',
  'Ajloun forest & honey farm': 'غابات عجلون ومزرعة العسل',
  'As-Salt': 'السلط',
  'Dana': 'ضانا',
  'Wadi Rum': 'وادي رم',
  'Ajloun': 'عجلون',
  '3 h · up to 6': '3 ساعات · حتى 6 أشخاص',
  '4 h · easy': '4 ساعات · سهل',
  'overnight': 'مبيت ليلة',
  '5 h · moderate': '5 ساعات · متوسط',
  'Family-run': 'مشروع عائلي',
  'Guide included': 'يشمل مرشدًا',
  'Free cancel 48 h': 'إلغاء مجاني قبل 48 ساعة',
  'Family-friendly': 'مناسب للعائلات',
};
