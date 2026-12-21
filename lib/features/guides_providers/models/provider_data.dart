class GuideInfo {
  final String name, location, image, languages;
  final double rating;
  final int reviews;
  /// Demo price per person for a day with this guide, in JOD (not a quote).
  final int price;
  const GuideInfo(this.name, this.location, this.image, this.languages, this.rating, this.reviews, [this.price = 30]);
}
const demoGuides = [
  GuideInfo('Hamza Al-Zawahra','Petra & Wadi Musa','assets/images/discover/guide.png','Arabic · English',5.0,96),
  GuideInfo('Omar Khalil','Amman · Downtown & Citadel','assets/images/discover/ajloun_forest.png','Arabic · English',4.9,212),
  GuideInfo('Salma Odeh','Dana & Ajloun','assets/images/discover/dana_village.png','Arabic · English · German',4.9,121),
  GuideInfo('Yazan Aldeen','Wadi Rum','assets/images/discover/wadi_rum_camp.png','Arabic · English',4.9,123),
];
class TripPackage {
 final String title, duration, image, category;
 final int price;
 const TripPackage(this.title,this.duration,this.image,this.category,this.price);
}
const demoPackages = [
 TripPackage('Dana Village Day','8 hrs · 6 left','assets/images/discover/dana_village.png','Culture',43),
 TripPackage('Wadi Rum Sunset','6 hrs · 4 left','assets/images/discover/wadi_rum_dunes.png','Camping',38),
 TripPackage('Petra Hidden Paths','5 hrs · 8 left','assets/images/discover/petra_siq.png','Hiking',45),
];
class LocalService {
 final String title, subtitle;
 /// Photo of this provider, or null when no real photo is available.
 final String? image;
 final int price;
 const LocalService(this.title,this.subtitle,this.image,this.price);
}
const transportServices = [
 LocalService('Rum Desert Jeeps','4x4 · 6 seats · JOD 12','assets/images/discover/desert_safari.png',12),
 LocalService('Petra Taxi Co.','Sedan · 4 seats · JOD 8',null,8),
 LocalService('Wadi Musa Shuttle','Van · 12 seats · JOD 5',null,5),
];
const foodServices = [
 LocalService('Um Khaled Kitchen','Mansaf · home cooked · JOD 8','assets/images/discover/jordan_food.png',8),
 LocalService('Bait Al-Zaatar','Lunch box · JOD 6',null,6),
 LocalService('Siq Café','Tea & snacks · JOD 4',null,4),
];

/// Arabic for the demo text above, for display only (the English text stays
/// the saved value). Unknown text is shown as it is.
const Map<String, String> demoProviderAr = {
  'Hamza Al-Zawahra': 'حمزة الزواهرة',
  'Omar Khalil': 'عمر خليل',
  'Salma Odeh': 'سلمى عودة',
  'Yazan Aldeen': 'يزن الدين',
  'Petra & Wadi Musa': 'البترا ووادي موسى',
  'Amman · Downtown & Citadel': 'عمّان · وسط البلد والقلعة',
  'Dana & Ajloun': 'ضانا وعجلون',
  'Wadi Rum': 'وادي رم',
  'Arabic · English': 'العربية · الإنجليزية',
  'Arabic · English · German': 'العربية · الإنجليزية · الألمانية',
  'Arabic · English · French': 'العربية · الإنجليزية · الفرنسية',
  'Arabic': 'العربية',
  'English': 'الإنجليزية',
  'French': 'الفرنسية',
  'German': 'الألمانية',
  'Dana Village Day': 'يوم في قرية ضانا',
  'Wadi Rum Sunset': 'غروب وادي رم',
  'Petra Hidden Paths': 'مسارات البترا الخفية',
  '8 hrs · 6 left': '8 ساعات · تبقّى 6',
  '6 hrs · 4 left': '6 ساعات · تبقّى 4',
  '5 hrs · 8 left': '5 ساعات · تبقّى 8',
  'Rum Desert Jeeps': 'سيارات جيب صحراء رم',
  'Petra Taxi Co.': 'شركة تاكسي البترا',
  'Wadi Musa Shuttle': 'حافلة وادي موسى',
  '4x4 · 6 seats · JOD 12': 'دفع رباعي · 6 مقاعد · 12 د.أ',
  'Sedan · 4 seats · JOD 8': 'سيدان · 4 مقاعد · 8 د.أ',
  'Van · 12 seats · JOD 5': 'فان · 12 مقعدًا · 5 د.أ',
  'Um Khaled Kitchen': 'مطبخ أم خالد',
  'Bait Al-Zaatar': 'بيت الزعتر',
  'Siq Café': 'مقهى السيق',
  'Mansaf · home cooked · JOD 8': 'منسف · طبخ منزلي · 8 د.أ',
  'Lunch box · JOD 6': 'وجبة غداء · 6 د.أ',
  'Tea & snacks · JOD 4': 'شاي ووجبات خفيفة · 4 د.أ',
};
