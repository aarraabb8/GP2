import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Real restaurants researched on 2026-12-01 from public sources (see
// `sources` on each entry). Rules followed:
//  * Only dishes that a cited source names are listed. The full menu is NOT
//    verified for any restaurant.
//  * No menu prices are invented. `priceLevel` is set only when a source gives
//    a price band; otherwise it is null and the UI says "not verified".
//  * Locations are town-level (`JordanTown`). Exact pins were NOT verified, so
//    the map groups restaurants by town and "Directions" opens a map search.
//  * Opening hours and phone numbers are "as reported" by the cited source and
//    may be out of date.
// JordanSide has no partnership with any of these businesses.
// ─────────────────────────────────────────────────────────────────────────────

/// Towns used to place restaurants and transport hubs. Coordinates are
/// town centres (approximate).
enum JordanTown {
  amman('Amman', 'عمّان', 31.9539, 35.9106),
  madaba('Madaba', 'مادبا', 31.7167, 35.7939),
  jerash('Jerash', 'جرش', 32.2803, 35.8993),
  ajloun('Ajloun', 'عجلون', 32.3326, 35.7517),
  deadSea('Dead Sea (Sweimeh)', 'البحر الميت (سويمة)', 31.7190, 35.5930),
  karak('Karak', 'الكرك', 31.1853, 35.7048),
  dana('Dana', 'ضانا', 30.6747, 35.6130),
  wadiMusa('Petra (Wadi Musa)', 'البترا (وادي موسى)', 30.3216, 35.4794),
  wadiRum('Wadi Rum Village', 'قرية وادي رم', 29.5760, 35.4200),
  aqaba('Aqaba', 'العقبة', 29.5320, 35.0063);

  const JordanTown(this.nameEn, this.nameAr, this.lat, this.lng);
  final String nameEn, nameAr;
  final double lat, lng;
}

enum FoodKind { restaurant, streetFood, sweets, cafe, cookingClass }

/// Price band from a cited source: 1 = budget, 2 = mid-range, 3 = high-end.
typedef PriceLevel = int;

@immutable
class SourceRef {
  const SourceRef(this.title, this.url);
  final String title, url;
}

@immutable
class Restaurant {
  const Restaurant({
    required this.id,
    required this.nameEn,
    this.nameAr,
    required this.town,
    required this.addressEn,
    required this.kind,
    required this.cuisineEn,
    required this.cuisineAr,
    required this.aboutEn,
    required this.aboutAr,
    required this.dishesEn,
    required this.dishesAr,
    required this.sources,
    this.priceLevel,
    this.priceNoteEn,
    this.hoursReported,
    this.phoneReported,
    this.website,
    this.vegetarianFriendly = false,
    this.nearEn,
    this.nearAr,
  });

  final String id, nameEn, addressEn, cuisineEn, cuisineAr, aboutEn, aboutAr;
  final String? nameAr;
  final JordanTown town;
  final FoodKind kind;

  /// Only dishes named by a cited source. Not a full menu.
  final List<String> dishesEn, dishesAr;
  final PriceLevel? priceLevel;
  final String? priceNoteEn;
  final String? hoursReported, phoneReported, website;
  final bool vegetarianFriendly;

  /// Nearby attraction, when a source mentions it.
  final String? nearEn, nearAr;
  final List<SourceRef> sources;

  static const String verifiedOn = '2026-12-01';
}

abstract final class RestaurantCatalog {
  static List<Restaurant> get all => _all;
  static List<Restaurant> inTown(JordanTown t) => _all.where((r) => r.town == t).toList();
  static Restaurant? byId(String id) => _all.where((r) => r.id == id).firstOrNull;
  static Set<JordanTown> get towns => {for (final r in _all) r.town};
}

const _wb = 'The World\'s 50 Best (Discovery)';
const _lp = 'Lonely Planet';
const _ct = 'Culture Trip';

const List<Restaurant> _all = [
  // ─────────────────────────────── Amman
  Restaurant(
    id: 'hashem', nameEn: 'Hashem Restaurant', town: JordanTown.amman,
    addressEn: 'Al-Amir Mohammed Street, Downtown Amman', kind: FoodKind.streetFood,
    cuisineEn: 'Jordanian street food · vegetarian', cuisineAr: 'أكلات شعبية أردنية · نباتي',
    aboutEn: 'A downtown institution serving falafel and hummus since the 1950s, mostly open-air seating between old buildings.',
    aboutAr: 'معلم في وسط البلد يقدّم الفلافل والحمص منذ خمسينيات القرن الماضي، وأغلب جلساته في الهواء الطلق.',
    dishesEn: ['Falafel', 'Hummus', 'Ful medames', 'Moutabel', 'Fattet hummus'],
    dishesAr: ['فلافل', 'حمص', 'فول مدمس', 'متبّل', 'فتة حمص'],
    priceLevel: 1, priceNoteEn: 'Budget (travel guides describe it as one of the cheapest places to eat in Amman).',
    hoursReported: 'Open 24 hours', phoneReported: '+962 7 9600 6648', vegetarianFriendly: true,
    nearEn: 'Roman Theatre & downtown souks', nearAr: 'المدرج الروماني وأسواق وسط البلد',
    sources: [
      SourceRef(_wb, 'https://www.theworlds50best.com/discovery/Establishments/Jordan/Amman/Hashem-Restaurant.html'),
      SourceRef('Migrationology', 'https://migrationology.com/hashem-restaurant-amman/'),
      SourceRef('Saveur', 'https://www.saveur.com/hashem-restaurant-jordan'),
    ],
  ),
  Restaurant(
    id: 'sufra', nameEn: 'Sufra Restaurant', town: JordanTown.amman,
    addressEn: 'Al Rainbow Street 26, Jabal Amman', kind: FoodKind.restaurant,
    cuisineEn: 'Traditional Jordanian', cuisineAr: 'أردني تقليدي',
    aboutEn: 'Jordanian home cooking in an early-20th-century villa with a garden terrace; listed among MENA\'s 50 Best Restaurants (No. 20 in 2025).',
    aboutAr: 'طبخ بيتي أردني في فيلا من أوائل القرن العشرين مع حديقة؛ ضمن قائمة أفضل 50 مطعمًا في الشرق الأوسط وشمال أفريقيا (المرتبة 20 لعام 2025).',
    dishesEn: ['Mansaf', 'Clay-pot dishes', 'Mezze', 'Fresh-baked bread'],
    dishesAr: ['منسف', 'أطباق الفخّار', 'مقبلات', 'خبز طازج'],
    priceLevel: 2, priceNoteEn: 'Mid-range ("\$30 and under" per person on OpenTable).',
    phoneReported: '+962 6 461 1468',
    nearEn: 'Rainbow Street', nearAr: 'شارع الرينبو',
    sources: [
      SourceRef(_wb, 'https://theworlds50best.com/discovery/Establishments/Jordan/Amman/Sufra.html'),
      SourceRef('AFAR', 'https://www.afar.com/places/sufra'),
      SourceRef('OpenTable', 'https://opentable.ae/r/sufra-restaurant-amman'),
    ],
  ),
  Restaurant(
    id: 'habibah', nameEn: 'Habibah Sweets (downtown)', nameAr: 'حلويات حبيبة', town: JordanTown.amman,
    addressEn: 'Downtown Amman, near the Arab Bank', kind: FoodKind.sweets,
    cuisineEn: 'Arabic sweets', cuisineAr: 'حلويات عربية',
    aboutEn: 'Family sweet shop founded in 1951, best known for knafeh eaten standing in the downtown lane.',
    aboutAr: 'محل حلويات عائلي تأسّس عام 1951، أشهر ما فيه الكنافة التي تؤكل وقوفًا في ممرّ وسط البلد.',
    dishesEn: ['Knafeh', 'Baklava'], dishesAr: ['كنافة', 'بقلاوة'],
    nearEn: 'Hashem Restaurant (a short walk)', nearAr: 'مطعم هاشم (مشي قصير)',
    sources: [
      SourceRef(_lp, 'https://www.lonelyplanet.com/articles/best-kunafeh-amman'),
      SourceRef(_ct, 'https://theculturetrip.com/middle-east/jordan/articles/the-5-best-restaurants-in-downtown-amman'),
    ],
  ),
  Restaurant(
    id: 'al-quds-downtown', nameEn: 'Al Quds Restaurant', nameAr: 'مطعم القدس', town: JordanTown.amman,
    addressEn: 'King Hussein Street, Downtown Amman', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian · Bedouin dishes', cuisineAr: 'أردني · أطباق بدوية',
    aboutEn: 'Long-running downtown restaurant known for mansaf, including a chicken mansaf.',
    aboutAr: 'مطعم عريق في وسط البلد يشتهر بالمنسف، ومنه منسف الدجاج.',
    dishesEn: ['Mansaf', 'Chicken mansaf', 'Maqluba', 'Grilled meats', 'Layali Lubnan (dessert)'],
    dishesAr: ['منسف', 'منسف دجاج', 'مقلوبة', 'مشاوي', 'ليالي لبنان (حلوى)'],
    priceLevel: 2, priceNoteEn: 'Moderate (World Travel Guide).',
    phoneReported: '+962 6 463 0168',
    sources: [
      SourceRef('Marriott Traveler', 'https://traveler.marriott.com/jordan/jordanian-food-to-try/'),
      SourceRef('World Travel Guide', 'https://worldtravelguide.net/guides/middle-east/jordan/amman/restaurants'),
    ],
  ),
  Restaurant(
    id: 'falafel-al-quds', nameEn: 'Falafel Al Quds', town: JordanTown.amman,
    addressEn: 'Rainbow Street, Jabal Amman', kind: FoodKind.streetFood,
    cuisineEn: 'Falafel sandwiches', cuisineAr: 'سندويشات فلافل',
    aboutEn: 'Street window on Rainbow Street serving herb-green falafel in sesame bread.',
    aboutAr: 'شبّاك على شارع الرينبو يقدّم فلافل خضراء بالأعشاب في خبز السمسم.',
    dishesEn: ['Falafel sandwich (tomato, pickles, tahini, sesame bread)'],
    dishesAr: ['سندويشة فلافل (بندورة، مخلل، طحينة، خبز سمسم)'],
    priceLevel: 1, priceNoteEn: 'Budget (described as cheap by kimkim).', vegetarianFriendly: true,
    nearEn: 'Rainbow Street', nearAr: 'شارع الرينبو',
    sources: [
      SourceRef('National Geographic', 'https://www.nationalgeographic.com/travel/article/paid-content-culinary-guide-to-amman-jordan-the-historic-capital-shaking-up-its-food-scene'),
      SourceRef('kimkim', 'https://www.kimkim.com/c/what-to-eat-in-jordan-and-where-to-eat-it'),
    ],
  ),
  Restaurant(
    id: 'tawaheen-al-hawa', nameEn: 'Tawaheen Al Hawa', town: JordanTown.amman,
    addressEn: 'Wasfi Al Tal Street, Amman', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian · grills', cuisineAr: 'أردني · مشاوي',
    aboutEn: 'Large traditional restaurant with a courtyard fountain, popular for mansaf and grilled meats.',
    aboutAr: 'مطعم تقليدي واسع بنافورة في الساحة، مشهور بالمنسف والمشاوي.',
    dishesEn: ['Mansaf', 'Grilled meats', 'Shish kebab', 'Home-baked bread'],
    dishesAr: ['منسف', 'مشاوي', 'شيش كباب', 'خبز بيتي'],
    sources: [
      SourceRef('Marriott Traveler', 'https://traveler.marriott.com/jordan/jordanian-food-to-try/'),
      SourceRef('Arrival Guides', 'https://www.arrivalguides.com/en/Travelguide/AMMAN/dining/tawaheen-al-hawa-122812'),
    ],
  ),
  Restaurant(
    id: 'reem-shawarma', nameEn: 'Shawarma Al Reem', town: JordanTown.amman,
    addressEn: '2nd Circle, Jabal Amman', kind: FoodKind.streetFood,
    cuisineEn: 'Shawarma', cuisineAr: 'شاورما',
    aboutEn: 'One of Amman\'s oldest shawarma stands; order at the counter and eat on the street.',
    aboutAr: 'من أقدم محلات الشاورما في عمّان؛ تطلب من الشبّاك وتأكل في الشارع.',
    dishesEn: ['Shawarma'], dishesAr: ['شاورما'],
    sources: [SourceRef('Umniah guide', 'https://www.umniah.com/?p=41141')],
  ),
  Restaurant(
    id: 'wild-jordan', nameEn: 'Wild Jordan Center café', town: JordanTown.amman,
    addressEn: 'Othman Bin Affan Street, Jabal Amman', kind: FoodKind.cafe,
    cuisineEn: 'Healthy café', cuisineAr: 'مقهى صحي',
    aboutEn: 'Café of the Royal Society for the Conservation of Nature (RSCN) with views over downtown; supports communities around RSCN reserves.',
    aboutAr: 'مقهى الجمعية الملكية لحماية الطبيعة بإطلالة على وسط البلد؛ يدعم المجتمعات حول محميات الجمعية.',
    dishesEn: ['Salads', 'Sandwiches', 'Wraps', 'Smoothies'], dishesAr: ['سلطات', 'سندويشات', 'لفائف', 'عصائر'],
    vegetarianFriendly: true,
    sources: [
      SourceRef('Indagare', 'https://indagare.com/restaurant/wild-jordan'),
      SourceRef('AFAR', 'https://www.afar.com/places/wild-jordan-cafe-amman'),
    ],
  ),
  Restaurant(
    id: 'jafra', nameEn: 'Jafra Restaurant', town: JordanTown.amman,
    addressEn: 'Al-Amir Mohammad Street, Downtown Amman', kind: FoodKind.restaurant,
    cuisineEn: 'Middle Eastern', cuisineAr: 'شرق أوسطي',
    aboutEn: 'Lively downtown restaurant tucked in the backstreets; known for freshly baked bread and labneh.',
    aboutAr: 'مطعم حيوي في أزقّة وسط البلد؛ معروف بالخبز الطازج واللبنة.',
    dishesEn: ['Fresh bread', 'Labneh'], dishesAr: ['خبز طازج', 'لبنة'],
    phoneReported: '+962 6 462 2551',
    sources: [SourceRef(_ct, 'https://theculturetrip.com/middle-east/jordan/articles/the-5-best-restaurants-in-downtown-amman')],
  ),
  Restaurant(
    id: 'tannoureen', nameEn: 'Tannoureen Restaurant', town: JordanTown.amman,
    addressEn: 'Shatt Al-Arab Street, near Sixth Circle', kind: FoodKind.restaurant,
    cuisineEn: 'Lebanese', cuisineAr: 'لبناني',
    aboutEn: 'Lebanese restaurant with an outdoor terrace; booking advised.',
    aboutAr: 'مطعم لبناني بتراس خارجي؛ يُنصح بالحجز.',
    dishesEn: [], dishesAr: [],
    priceLevel: 2, priceNoteEn: 'Moderate (travel guide).', phoneReported: '+962 6 551 5987',
    sources: [SourceRef('World Travel Guide', 'https://worldtravelguide.net/guides/middle-east/jordan/amman/restaurants')],
  ),
  // ─────────────────────────────── Madaba
  Restaurant(
    id: 'haret-jdoudna', nameEn: 'Haret Jdoudna', nameAr: 'مطعم حارة جدودنا', town: JordanTown.madaba,
    addressEn: 'King Talal Street, Madaba (short walk from St George\'s Church)', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian · mezze', cuisineAr: 'أردني · مقبلات',
    aboutEn: 'Restaurant in a restored early-1900s house with a courtyard, small souk and occasional live music.',
    aboutAr: 'مطعم في بيت قديم مرمَّم من أوائل القرن العشرين بساحة داخلية وسوق صغير وموسيقى أحيانًا.',
    dishesEn: ['Mezze', 'Oven-baked dishes', 'Home-style meals'], dishesAr: ['مقبلات', 'أطباق فرن', 'طبخ بيتي'],
    priceLevel: 2, priceNoteEn: 'Mid-range (\$\$, Rexby).',
    hoursReported: '10:00–01:30 daily (AFAR; may be outdated)', phoneReported: '+962 5 324 8650',
    website: 'http://www.haretjdoudna.com',
    nearEn: 'St George\'s Church (Madaba Mosaic Map)', nearAr: 'كنيسة القديس جاورجيوس (خريطة الفسيفساء)',
    sources: [
      SourceRef('Indagare', 'https://indagare.com/restaurant/haret-jdoudna'),
      SourceRef('AFAR', 'https://www.afar.com/places/haret-jdoudna-mdb'),
      SourceRef('Rexby', 'https://www.rexby.com/da/hamjana/ttd/historic-courtyard-dining'),
    ],
  ),
  // ─────────────────────────────── Jerash
  Restaurant(
    id: 'lebanese-house', nameEn: 'Lebanese House (Um Khalil)', town: JordanTown.jerash,
    addressEn: 'Bab Amman area, Jerash (about 10 minutes\' walk from the centre)', kind: FoodKind.restaurant,
    cuisineEn: 'Lebanese · mezze', cuisineAr: 'لبناني · مقبلات',
    aboutEn: 'Rambling restaurant open since 1977, popular with families after visiting the Jerash ruins.',
    aboutAr: 'مطعم واسع مفتوح منذ 1977، شائع لدى العائلات بعد زيارة آثار جرش.',
    dishesEn: ['Mezze'], dishesAr: ['مقبلات'],
    priceNoteEn: 'Sources disagree on price level (budget vs expensive) — not verified.',
    phoneReported: '+962 7 7999 9400',
    nearEn: 'Hadrian\'s Arch & Jerash ruins', nearAr: 'قوس هادريان وآثار جرش',
    sources: [
      SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/jerash-and-the-north/jerash/restaurants'),
      SourceRef('Fodor\'s', 'https://www.fodors.com/world/africa-and-middle-east/jordan/side-trips-from-amman/places/jerash/restaurants'),
    ],
  ),
  // ─────────────────────────────── Ajloun
  Restaurant(
    id: 'ajloun-reserve-rooftop', nameEn: 'Ajloun Forest Reserve rooftop restaurant (RSCN)', town: JordanTown.ajloun,
    addressEn: 'Ajloun Forest Reserve', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian', cuisineAr: 'أردني',
    aboutEn: 'Tented rooftop restaurant at the RSCN reserve with views over the hills; meals need advance notice.',
    aboutAr: 'مطعم على السطح بخيمة في محمية الجمعية الملكية بإطلالة على التلال؛ الوجبات بحجز مسبق.',
    dishesEn: [], dishesAr: [],
    sources: [SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/restaurants?page=2')],
  ),
  // ─────────────────────────────── Karak
  Restaurant(
    id: 'kir-heres', nameEn: 'Kir Heres Restaurant', town: JordanTown.karak,
    addressEn: 'Near Karak Castle', kind: FoodKind.restaurant,
    cuisineEn: 'Middle Eastern', cuisineAr: 'شرق أوسطي',
    aboutEn: 'Small restaurant near the castle with vegetarian options.',
    aboutAr: 'مطعم صغير قرب القلعة فيه خيارات نباتية.',
    dishesEn: ['Eggplant tahini salad', 'Lemon-mint juice'], dishesAr: ['سلطة باذنجان بالطحينة', 'ليمون بالنعناع'],
    vegetarianFriendly: true,
    nearEn: 'Karak Castle', nearAr: 'قلعة الكرك',
    sources: [
      SourceRef('HappyCow', 'https://happycow.net/reviews/kir-heres-karak-129700'),
      SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/kings-highway/karak/restaurants'),
    ],
  ),
  // ─────────────────────────────── Dana
  Restaurant(
    id: 'dana-al-salam', nameEn: 'Al Salam Restaurant', town: JordanTown.dana,
    addressEn: 'Dana (Qadisiyya road area)', kind: FoodKind.restaurant,
    cuisineEn: 'Arabic grills', cuisineAr: 'مشاوي عربية',
    aboutEn: 'Described by Lonely Planet as the best place nearby for cheap Arabic food.',
    aboutAr: 'تصفه لونلي بلانيت بأفضل مكان قريب للطعام العربي الرخيص.',
    dishesEn: ['Shish kebab', 'Grills'], dishesAr: ['شيش كباب', 'مشاوي'],
    priceLevel: 1, priceNoteEn: 'Budget (Lonely Planet).',
    nearEn: 'Dana Biosphere Reserve', nearAr: 'محمية ضانا',
    sources: [SourceRef(_lp, 'https://www.lonelyplanet.com/pois/1073958')],
  ),
  // ─────────────────────────────── Petra / Wadi Musa
  Restaurant(
    id: 'petra-kitchen', nameEn: 'Petra Kitchen', town: JordanTown.wadiMusa,
    addressEn: 'Wadi Musa (near the Petra Visitor Centre)', kind: FoodKind.cookingClass,
    cuisineEn: 'Cooking class + dinner', cuisineAr: 'درس طبخ + عشاء',
    aboutEn: 'Evening cooking class where you prepare mezze, soup and a main course with local cooks, then eat together.',
    aboutAr: 'درس طبخ مسائي تحضّر فيه المقبلات والشوربة والطبق الرئيسي مع طهاة محليين ثم تتناولونه معًا.',
    dishesEn: ['Mezze', 'Soup', 'Musakhan'], dishesAr: ['مقبلات', 'شوربة', 'مسخّن'],
    priceNoteEn: 'Current price not verified.', hoursReported: 'Classes reported at 18:30',
    website: 'https://petrakitchen.com',
    nearEn: 'Petra main gate', nearAr: 'البوابة الرئيسية للبترا',
    sources: [
      SourceRef('Scott Dunn', 'https://www.scottdunn.com/us/jordan/things-to-do/petra-kitchen'),
      SourceRef('Calgary Herald (PressReader)', 'https://www.pressreader.com/canada/calgary-herald/20181006/283308933430926'),
    ],
  ),
  Restaurant(
    id: 'red-cave', nameEn: 'Red Cave Restaurant', town: JordanTown.wadiMusa,
    addressEn: 'Tourism Street, near Petra main gate', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian', cuisineAr: 'أردني',
    aboutEn: 'Popular lunch stop a short walk from the Petra Visitor Centre, with an outdoor terrace.',
    aboutAr: 'محطة غداء شائعة على بعد خطوات من مركز زوار البترا، مع تراس خارجي.',
    dishesEn: ['Mixed grills', 'Salads', 'Mezze'], dishesAr: ['مشاوي مشكّلة', 'سلطات', 'مقبلات'],
    phoneReported: '+962 7 9512 0869',
    nearEn: 'Petra Visitor Centre', nearAr: 'مركز زوار البترا',
    sources: [
      SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/petra/restaurants'),
      SourceRef('Wanderlog', 'https://wanderlog.com/place/details/1178854/red-cave-restaurant'),
    ],
  ),
  Restaurant(
    id: 'al-qantarah', nameEn: 'Al Qantarah', town: JordanTown.wadiMusa,
    addressEn: 'Main street, Wadi Musa', kind: FoodKind.restaurant,
    cuisineEn: 'Jordanian · grills · buffet', cuisineAr: 'أردني · مشاوي · بوفيه',
    aboutEn: 'Main-street favourite with an outdoor terrace serving grills and Jordanian dishes; also runs a buffet.',
    aboutAr: 'مطعم معروف على الشارع الرئيسي بتراس خارجي يقدّم المشاوي والأطباق الأردنية وبوفيه.',
    dishesEn: ['Mansaf', 'Grills', 'Buffet'], dishesAr: ['منسف', 'مشاوي', 'بوفيه'],
    sources: [
      SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/petra/restaurants'),
      SourceRef('Wanderlog', 'https://wanderlog.com/place/details/791576'),
    ],
  ),
  Restaurant(
    id: 'sajiat-al-janoob', nameEn: 'Sajiat Al Janoob', town: JordanTown.wadiMusa,
    addressEn: 'Wadi Musa', kind: FoodKind.restaurant,
    cuisineEn: 'Home-style Jordanian', cuisineAr: 'طبخ بيتي أردني',
    aboutEn: 'Small local eatery praised in visitor reviews for home-style dishes of the day.',
    aboutAr: 'مطعم محلي صغير يمدحه الزوار على أطباق اليوم البيتية.',
    dishesEn: ['Maqluba with chicken (dish of the day, per visitor reviews)', 'Grilled chicken'],
    dishesAr: ['مقلوبة بالدجاج (طبق اليوم حسب مراجعات الزوار)', 'دجاج مشوي'],
    phoneReported: '+962 7 7953 5040',
    sources: [SourceRef('Wanderlog (Google reviews)', 'https://wanderlog.com/list/geoCategory/208795/restaurants')],
  ),
  // ─────────────────────────────── Aqaba
  Restaurant(
    id: 'captains', nameEn: 'Captain\'s Restaurant', town: JordanTown.aqaba,
    addressEn: 'About 200 m from downtown Aqaba', kind: FoodKind.restaurant,
    cuisineEn: 'Seafood · Middle Eastern', cuisineAr: 'مأكولات بحرية · شرق أوسطي',
    aboutEn: 'Serving Aqaba since 1981; known for fresh seafood and generous platters.',
    aboutAr: 'يخدم العقبة منذ 1981؛ معروف بالمأكولات البحرية الطازجة والأطباق الكبيرة.',
    dishesEn: ['Grilled fish', 'Seafood platter', 'Seafood soup', 'Fried calamari', 'Grilled shrimp', 'Mezze'],
    dishesAr: ['سمك مشوي', 'طبق مأكولات بحرية', 'شوربة مأكولات بحرية', 'كاليماري مقلي', 'روبيان مشوي', 'مقبلات'],
    nearEn: 'Ayla archaeological site', nearAr: 'موقع أيلة الأثري',
    sources: [
      SourceRef('Tripadvisor', 'https://www.tripadvisor.com/--d1745488.html'),
      SourceRef(_lp, 'https://www-lonelyplanet-com-57e2.imagizer.com/pois/1443202'),
    ],
  ),
  Restaurant(
    id: 'ali-baba-aqaba', nameEn: 'Ali Baba Restaurant', nameAr: 'مطعم علي بابا', town: JordanTown.aqaba,
    addressEn: 'Al-Raghadan / Al Hammamat At Tunisyya Street, Aqaba', kind: FoodKind.restaurant,
    cuisineEn: 'Seafood · grills', cuisineAr: 'مأكولات بحرية · مشاوي',
    aboutEn: 'Long-standing tourist favourite with sidewalk seating.',
    aboutAr: 'مطعم قديم يفضّله السياح مع جلسات على الرصيف.',
    dishesEn: ['Mixed seafood grill'], dishesAr: ['مشاوي مأكولات بحرية مشكّلة'],
    phoneReported: '+962 3 201 3901',
    sources: [
      SourceRef(_ct, 'https://theculturetrip.com/middle-east/jordan/articles/the-10-best-restaurants-in-aqaba-jordan'),
      SourceRef('Jordan e-Government open data (PDF)', 'https://portal.jordan.gov.jo/OD/files/6277.pdf'),
      SourceRef('WOW Jordan', 'https://wowjordan.com/2025/08/05/top-restaurants-in-aqaba/'),
    ],
  ),
  Restaurant(
    id: 'al-shami-aqaba', nameEn: 'Al Shami Restaurant', town: JordanTown.aqaba,
    addressEn: 'Old town market, behind Al-Sharif Al-Hussein bin Ali Mosque', kind: FoodKind.restaurant,
    cuisineEn: 'Syrian · Jordanian', cuisineAr: 'سوري · أردني',
    aboutEn: 'Busy old-town restaurant for Syrian and Jordanian dishes including grilled meat and fish.',
    aboutAr: 'مطعم مزدحم في البلدة القديمة لأطباق سورية وأردنية منها المشاوي والسمك.',
    dishesEn: ['Grilled meat', 'Grilled fish'], dishesAr: ['لحوم مشوية', 'سمك مشوي'],
    sources: [
      SourceRef(_ct, 'https://www.theculturetrip.com/articles/the-10-best-restaurants-in-aqaba-jordan'),
      SourceRef(_lp, 'https://www.lonelyplanet.com/jordan/petra-and-the-south/aqaba/restaurants'),
    ],
  ),
];
