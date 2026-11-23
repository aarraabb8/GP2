// GENERATED from tool/brand/stamps.py. Keep in sync with supabase/migrations/*_digital_passport.sql.
part of 'passport_catalog.dart';

const List<PassportRegion> _regions = [
  PassportRegion(id: 'amman', nameEn: 'Amman', nameAr: 'عمّان', inkLight: Color(0xFF141615), inkDark: Color(0xFFF6F4EF)),
  PassportRegion(id: 'ajloun', nameEn: 'Ajloun', nameAr: 'عجلون', inkLight: Color(0xFF2E473B), inkDark: Color(0xFFA9C7B3)),
  PassportRegion(id: 'jerash', nameEn: 'Jerash', nameAr: 'جرش', inkLight: Color(0xFF7E5F33), inkDark: Color(0xFFD8B784)),
  PassportRegion(id: 'petra', nameEn: 'Petra', nameAr: 'البترا', inkLight: Color(0xFFA3392D), inkDark: Color(0xFFEF8E82)),
  PassportRegion(id: 'wadirum', nameEn: 'Wadi Rum', nameAr: 'وادي رم', inkLight: Color(0xFF93600F), inkDark: Color(0xFFE0B160)),
  PassportRegion(id: 'aqaba', nameEn: 'Aqaba', nameAr: 'العقبة', inkLight: Color(0xFF3F6B4C), inkDark: Color(0xFF8CC09B)),
  PassportRegion(id: 'deadsea', nameEn: 'Dead Sea', nameAr: 'البحر الميت', inkLight: Color(0xFF4E524F), inkDark: Color(0xFFC9C6BD)),
  PassportRegion(id: 'more', nameEn: 'More of Jordan', nameAr: 'المزيد من الأردن', inkLight: Color(0xFF7E5F33), inkDark: Color(0xFFD8B784)),
];

const List<PassportStamp> _stamps = [
  PassportStamp(id: 'amman-citadel', regionId: 'amman', nameEn: 'Amman Citadel', nameAr: 'جبل القلعة', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'roman-theatre', regionId: 'amman', nameEn: 'Roman Theatre', nameAr: 'المدرج الروماني', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'rainbow-street', regionId: 'amman', nameEn: 'Rainbow Street', nameAr: 'شارع الرينبو', theme: StampTheme.hidden, placeId: 'rainbow'),
  PassportStamp(id: 'ajloun-castle', regionId: 'ajloun', nameEn: 'Ajloun Castle', nameAr: 'قلعة عجلون', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'ajloun-forest', regionId: 'ajloun', nameEn: 'Ajloun Forest', nameAr: 'غابات عجلون', theme: StampTheme.nature, placeId: 'ajloun'),
  PassportStamp(id: 'oval-plaza', regionId: 'jerash', nameEn: 'Oval Plaza', nameAr: 'الساحة البيضاوية', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'hadrians-arch', regionId: 'jerash', nameEn: 'Hadrian\'s Arch', nameAr: 'قوس هادريان', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'treasury', regionId: 'petra', nameEn: 'The Treasury', nameAr: 'الخزنة', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'monastery', regionId: 'petra', nameEn: 'The Monastery', nameAr: 'الدير', theme: StampTheme.adventure, placeId: null),
  PassportStamp(id: 'petra-siq', regionId: 'petra', nameEn: 'Hidden Siq', nameAr: 'السيق الخفي', theme: StampTheme.hidden, placeId: 'petra'),
  PassportStamp(id: 'royal-tombs', regionId: 'petra', nameEn: 'Royal Tombs', nameAr: 'الأضرحة الملكية', theme: StampTheme.heritage, placeId: null),
  PassportStamp(id: 'high-place', regionId: 'petra', nameEn: 'High Place of Sacrifice', nameAr: 'المذبح', theme: StampTheme.nature, placeId: null),
  PassportStamp(id: 'rum-camp', regionId: 'wadirum', nameEn: 'Desert Camp', nameAr: 'مخيم الصحراء', theme: StampTheme.adventure, placeId: 'rum'),
  PassportStamp(id: 'um-fruth', regionId: 'wadirum', nameEn: 'Um Fruth Arch', nameAr: 'جسر أم فرث', theme: StampTheme.adventure, placeId: null),
  PassportStamp(id: 'aqaba-reef', regionId: 'aqaba', nameEn: 'Coral Reef', nameAr: 'الشعاب المرجانية', theme: StampTheme.nature, placeId: null),
  PassportStamp(id: 'aqaba-gulf', regionId: 'aqaba', nameEn: 'Gulf Shore', nameAr: 'شاطئ الخليج', theme: StampTheme.nature, placeId: null),
  PassportStamp(id: 'deadsea-shore', regionId: 'deadsea', nameEn: 'Salt Shore', nameAr: 'شاطئ الملح', theme: StampTheme.nature, placeId: 'deadsea'),
  PassportStamp(id: 'mujib-siq', regionId: 'deadsea', nameEn: 'Mujib Siq', nameAr: 'سيق الموجب', theme: StampTheme.adventure, placeId: 'mujib'),
  PassportStamp(id: 'dana-village', regionId: 'more', nameEn: 'Dana Village', nameAr: 'قرية ضانا', theme: StampTheme.nature, placeId: 'dana'),
  PassportStamp(id: 'qusayr-amra', regionId: 'more', nameEn: 'Qusayr Amra', nameAr: 'قصير عمرة', theme: StampTheme.hidden, placeId: 'amra'),
  PassportStamp(id: 'salt-old-town', regionId: 'more', nameEn: 'As-Salt Old Town', nameAr: 'السلط القديمة', theme: StampTheme.hidden, placeId: 'touqan'),
];

const List<PassportAchievement> _achievements = [
  PassportAchievement(id: 'first-stamp', nameEn: 'First Destination', nameAr: 'الوجهة الأولى', rule: AchievementRule.anyStamp, threshold: 1),
  PassportAchievement(id: 'first-region', nameEn: 'First Region Completed', nameAr: 'أول منطقة مكتملة', rule: AchievementRule.regionComplete, threshold: 1),
  PassportAchievement(id: 'heritage', nameEn: 'Heritage Explorer', nameAr: 'مستكشف التراث', rule: AchievementRule.heritage, threshold: 3),
  PassportAchievement(id: 'nature', nameEn: 'Nature Explorer', nameAr: 'مستكشف الطبيعة', rule: AchievementRule.nature, threshold: 3),
  PassportAchievement(id: 'adventure', nameEn: 'Adventure Seeker', nameAr: 'باحث عن المغامرة', rule: AchievementRule.adventure, threshold: 3),
  PassportAchievement(id: 'hidden', nameEn: 'Hidden Gems Explorer', nameAr: 'مستكشف الجواهر الخفية', rule: AchievementRule.hidden, threshold: 3),
];
