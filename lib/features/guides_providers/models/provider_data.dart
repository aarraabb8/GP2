class GuideInfo {
  final String name, location, image, languages;
  final double rating;
  final int reviews;
  const GuideInfo(
    this.name,
    this.location,
    this.image,
    this.languages,
    this.rating,
    this.reviews,
  );
}

const demoGuides = [
  GuideInfo(
    'Hamza Al-Zawahra',
    'Petra & Wadi Musa',
    'assets/images/discover/guide.png',
    'Arabic · English',
    5.0,
    96,
  ),
  GuideInfo(
    'Omar Khalil',
    'Amman · English',
    'assets/images/discover/ajloun_forest.png',
    'Arabic · English',
    4.9,
    212,
  ),
  GuideInfo(
    'Salma Odeh',
    'Arabic · English · German',
    'assets/images/discover/dana_village.png',
    'Arabic · English · German',
    4.9,
    121,
  ),
  GuideInfo(
    'Yazan Aldeen',
    'Arabic · English',
    'assets/images/discover/wadi_rum_camp.png',
    'Arabic · English',
    4.9,
    123,
  ),
];

class TripPackage {
  final String title, duration, image, category;
  final int price;
  const TripPackage(
    this.title,
    this.duration,
    this.image,
    this.category,
    this.price,
  );
}

const demoPackages = [
  TripPackage(
    'Dana Village Day',
    '8 hrs · 6 left',
    'assets/images/discover/dana_village.png',
    'Culture',
    43,
  ),
  TripPackage(
    'Wadi Rum Sunset',
    '6 hrs · 4 left',
    'assets/images/discover/wadi_rum_dunes.png',
    'Camping',
    38,
  ),
  TripPackage(
    'Petra Hidden Paths',
    '5 hrs · 8 left',
    'assets/images/discover/petra_siq.png',
    'Hiking',
    45,
  ),
];

class LocalService {
  final String title, subtitle, image;
  final int price;
  const LocalService(this.title, this.subtitle, this.image, this.price);
}

const transportServices = [
  LocalService(
    'Rum Desert Jeeps',
    '4x4 · 6 seats · JOD 12',
    'assets/images/discover/desert_safari.png',
    12,
  ),
  LocalService(
    'Petra Taxi Co.',
    'Sedan · 4 seats · JOD 8',
    'assets/images/discover/petra_siq.png',
    8,
  ),
  LocalService(
    'Wadi Musa Shuttle',
    'Van · 12 seats · JOD 5',
    'assets/images/discover/dana_village.png',
    5,
  ),
];
const foodServices = [
  LocalService(
    'Um Khaled Kitchen',
    'Mansaf · home cooked · JOD 8',
    'assets/images/discover/jordan_food.png',
    8,
  ),
  LocalService(
    'Bait Al-Zaatar',
    'Lunch box · JOD 6',
    'assets/images/discover/jordan_food.png',
    6,
  ),
  LocalService(
    'Siq Café',
    'Tea & snacks · JOD 4',
    'assets/images/discover/jordan_food.png',
    4,
  ),
];
