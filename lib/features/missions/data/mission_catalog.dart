import 'package:flutter/material.dart';

import '../../../core/widgets/js_components.dart';
import '../models/discovery_point.dart';

/// A downloadable offline map area. [id] matches the passport region id.
@immutable
class OfflineRegion {
  const OfflineRegion({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
    required this.centerLat,
    required this.centerLng,
    required this.estimatedBytes,
    this.initialZoom = 14,
    this.image,
  });

  final String id, nameEn, nameAr;
  final double south, west, north, east;
  final double centerLat, centerLng;
  final double initialZoom;

  /// Shown until the hosted manifest reports the real size.
  final int estimatedBytes;
  final String? image;

  String name(BuildContext context) => context.tr(nameEn, nameAr);
}

/// Product content for Offline Discovery Missions.
///
/// Coordinates are approximate public locations, good enough for guidance
/// on the device. Survey each point on site before launch and keep
/// `public.discovery_points` (seeded in the missions migration) in sync:
/// the server copy is the one used for verification.
abstract final class MissionCatalog {
  static const List<OfflineRegion> regions = [
    OfflineRegion(
      id: 'petra', nameEn: 'Petra', nameAr: 'البترا',
      south: 30.305, west: 35.420, north: 30.345, east: 35.475,
      centerLat: 30.3240, centerLng: 35.4480, initialZoom: 15,
      estimatedBytes: 142 * _mb, image: 'assets/images/discover/petra_siq.png',
    ),
    OfflineRegion(
      id: 'wadirum', nameEn: 'Wadi Rum', nameAr: 'وادي رم',
      south: 29.480, west: 35.380, north: 29.660, east: 35.520,
      centerLat: 29.5760, centerLng: 35.4200, initialZoom: 12,
      estimatedBytes: 96 * _mb, image: 'assets/images/discover/wadi_rum_camp.png',
    ),
    OfflineRegion(
      id: 'amman', nameEn: 'Amman', nameAr: 'عمّان',
      south: 31.930, west: 35.900, north: 31.975, east: 35.960,
      centerLat: 31.9530, centerLng: 35.9370, initialZoom: 15,
      estimatedBytes: 64 * _mb,
    ),
    OfflineRegion(
      id: 'ajloun', nameEn: 'Ajloun', nameAr: 'عجلون',
      south: 32.300, west: 35.700, north: 32.400, east: 35.790,
      centerLat: 32.3400, centerLng: 35.7450, initialZoom: 13,
      estimatedBytes: 38 * _mb, image: 'assets/images/discover/dana_village.png',
    ),
    OfflineRegion(
      id: 'aqaba', nameEn: 'Aqaba', nameAr: 'العقبة',
      south: 29.380, west: 34.960, north: 29.560, east: 35.040,
      centerLat: 29.5270, centerLng: 35.0000, initialZoom: 13,
      estimatedBytes: 52 * _mb,
    ),
    OfflineRegion(
      id: 'deadsea', nameEn: 'Dead Sea', nameAr: 'البحر الميت',
      south: 31.420, west: 35.540, north: 31.740, east: 35.620,
      centerLat: 31.5500, centerLng: 35.5800, initialZoom: 12,
      estimatedBytes: 52 * _mb, image: 'assets/images/discover/dead_sea.png',
    ),
  ];

  static const List<DiscoveryPoint> points = [
    // ── Petra (Figma B1: The Siq · Treasury · Royal Tombs · High Place · Monastery)
    DiscoveryPoint(
      id: 'petra-siq-walk', regionId: 'petra', stampId: 'petra-siq',
      nameEn: 'The Siq', nameAr: 'السيق',
      placeEn: 'Petra · As-Siq', placeAr: 'البترا · السيق',
      descriptionEn: 'A 1.2 km gorge of rose sandstone that leads into the Nabataean city.',
      descriptionAr: 'ممر صخري وردي بطول 1.2 كم يقود إلى مدينة الأنباط.',
      promptEn: 'Look up — frame the narrow strip of sky between the canyon walls',
      promptAr: 'انظر إلى الأعلى — اجعل شريط السماء بين جدران السيق في الإطار',
      mapLabelEn: 'The Siq', mapLabelAr: 'السيق',
      latitude: 30.3227, longitude: 35.4560, type: MissionType.hidden,
    ),
    DiscoveryPoint(
      id: 'treasury-viewpoint', regionId: 'petra', stampId: 'treasury',
      nameEn: 'Treasury Viewpoint', nameAr: 'إطلالة الخزنة',
      placeEn: 'Petra · Al-Khazneh', placeAr: 'البترا · الخزنة',
      descriptionEn:
          'The first sight of the Treasury through the last bend of the Siq — carved by the Nabataeans in the 1st century.',
      descriptionAr: 'أول إطلالة على الخزنة من آخر منعطف في السيق — نحتها الأنباط في القرن الأول.',
      promptEn: 'Frame the Treasury façade through the end of the Siq',
      promptAr: 'اجعل واجهة الخزنة في الإطار من نهاية السيق',
      mapLabelEn: 'Treasury', mapLabelAr: 'الخزنة',
      latitude: 30.3222, longitude: 35.4516, type: MissionType.scenic,
    ),
    DiscoveryPoint(
      id: 'royal-tombs', regionId: 'petra', stampId: 'royal-tombs',
      nameEn: 'Royal Tombs', nameAr: 'الأضرحة الملكية',
      placeEn: 'Petra · Al-Khubtha cliff', placeAr: 'البترا · جبل الخبثة',
      descriptionEn: 'Four monumental tomb façades cut side by side into the face of Jabal al-Khubtha.',
      descriptionAr: 'أربع واجهات أضرحة ضخمة منحوتة جنباً إلى جنب في جبل الخبثة.',
      promptEn: 'Capture the row of tomb façades from the colonnaded street',
      promptAr: 'التقط صف واجهات الأضرحة من الشارع المعمّد',
      mapLabelEn: 'Royal Tombs', mapLabelAr: 'الأضرحة الملكية',
      latitude: 30.3247, longitude: 35.4470, type: MissionType.heritage,
    ),
    DiscoveryPoint(
      id: 'high-place', regionId: 'petra', stampId: 'high-place',
      nameEn: 'High Place of Sacrifice', nameAr: 'المذبح',
      placeEn: 'Petra · Jabal al-Madhbah', placeAr: 'البترا · جبل المذبح',
      descriptionEn: 'An open-air altar on the summit above the city, reached by ancient rock-cut stairs.',
      descriptionAr: 'مذبح مكشوف على قمة تطل على المدينة، يُصعد إليه بدرج منحوت في الصخر.',
      promptEn: 'Frame the altar and the obelisks against the valley',
      promptAr: 'اجعل المذبح والمسلّتين في الإطار أمام الوادي',
      mapLabelEn: 'High Place', mapLabelAr: 'المذبح',
      latitude: 30.3193, longitude: 35.4483, type: MissionType.nature,
    ),
    DiscoveryPoint(
      id: 'monastery-viewpoint', regionId: 'petra', stampId: 'monastery',
      nameEn: 'Monastery Viewpoint', nameAr: 'إطلالة الدير',
      placeEn: 'Petra · Ad-Deir', placeAr: 'البترا · الدير',
      descriptionEn: 'After 800 steps, the largest façade in Petra opens up on a mountain plateau.',
      descriptionAr: 'بعد 800 درجة تنكشف أكبر واجهة في البترا على هضبة جبلية.',
      promptEn: 'Capture the whole Monastery façade from the plateau',
      promptAr: 'التقط واجهة الدير كاملة من الهضبة',
      mapLabelEn: 'Monastery', mapLabelAr: 'الدير',
      latitude: 30.3365, longitude: 35.4319, type: MissionType.heritage,
    ),
    // ── Wadi Rum
    DiscoveryPoint(
      id: 'um-fruth-arch', regionId: 'wadirum', stampId: 'um-fruth',
      nameEn: 'Um Fruth Arch', nameAr: 'جسر أم فرث',
      placeEn: 'Wadi Rum · rock bridge', placeAr: 'وادي رم · جسر صخري',
      descriptionEn: 'A natural sandstone bridge about 15 m above the desert floor.',
      descriptionAr: 'جسر طبيعي من الحجر الرملي يرتفع نحو 15 م عن أرض الصحراء.',
      promptEn: 'Frame the arch against the open sky',
      promptAr: 'اجعل الجسر في الإطار أمام السماء المفتوحة',
      mapLabelEn: 'Um Fruth', mapLabelAr: 'أم فرث',
      latitude: 29.5262, longitude: 35.4630, type: MissionType.nature,
    ),
    DiscoveryPoint(
      id: 'rum-village-camp', regionId: 'wadirum', stampId: 'rum-camp',
      nameEn: 'Desert Camp', nameAr: 'مخيم الصحراء',
      placeEn: 'Wadi Rum · Rum Village', placeAr: 'وادي رم · قرية رم',
      descriptionEn: 'The gateway to the protected area, below the cliffs of Jabal Rum.',
      descriptionAr: 'بوابة المحمية، عند سفوح جبل رم.',
      promptEn: 'Capture the camp with the cliffs of Jabal Rum behind it',
      promptAr: 'التقط المخيم وخلفه منحدرات جبل رم',
      mapLabelEn: 'Rum Village', mapLabelAr: 'قرية رم',
      latitude: 29.5762, longitude: 35.4199, type: MissionType.scenic,
    ),
    // ── Amman
    DiscoveryPoint(
      id: 'citadel-hill', regionId: 'amman', stampId: 'amman-citadel',
      nameEn: 'Amman Citadel', nameAr: 'جبل القلعة',
      placeEn: 'Amman · Jabal al-Qal\'a', placeAr: 'عمّان · جبل القلعة',
      descriptionEn: 'The Temple of Hercules columns above downtown Amman.',
      descriptionAr: 'أعمدة معبد هرقل فوق وسط عمّان.',
      promptEn: 'Frame the Temple of Hercules columns',
      promptAr: 'اجعل أعمدة معبد هرقل في الإطار',
      mapLabelEn: 'Citadel', mapLabelAr: 'القلعة',
      latitude: 31.9545, longitude: 35.9349, type: MissionType.heritage,
    ),
    DiscoveryPoint(
      id: 'roman-theatre-steps', regionId: 'amman', stampId: 'roman-theatre',
      nameEn: 'Roman Theatre', nameAr: 'المدرج الروماني',
      placeEn: 'Amman · Downtown', placeAr: 'عمّان · وسط البلد',
      descriptionEn: 'A 6,000-seat theatre cut into the hillside in the 2nd century.',
      descriptionAr: 'مدرج يتسع لستة آلاف متفرج نُحت في التلة في القرن الثاني.',
      promptEn: 'Capture the tiers of the theatre from the stage',
      promptAr: 'التقط مدرجات المسرح من الخشبة',
      mapLabelEn: 'Theatre', mapLabelAr: 'المدرج',
      latitude: 31.9517, longitude: 35.9393, type: MissionType.heritage,
    ),
    // ── Ajloun
    DiscoveryPoint(
      id: 'ajloun-castle-walls', regionId: 'ajloun', stampId: 'ajloun-castle',
      nameEn: 'Ajloun Castle', nameAr: 'قلعة عجلون',
      placeEn: 'Ajloun · Qal\'at ar-Rabad', placeAr: 'عجلون · قلعة الربض',
      descriptionEn: 'A 12th-century Ayyubid castle watching over the Jordan Valley.',
      descriptionAr: 'قلعة أيوبية من القرن الثاني عشر تطل على وادي الأردن.',
      promptEn: 'Frame the castle towers from the approach',
      promptAr: 'اجعل أبراج القلعة في الإطار من الطريق إليها',
      mapLabelEn: 'Castle', mapLabelAr: 'القلعة',
      latitude: 32.3255, longitude: 35.7272, type: MissionType.heritage,
    ),
    DiscoveryPoint(
      id: 'ajloun-forest-trail', regionId: 'ajloun', stampId: 'ajloun-forest',
      nameEn: 'Ajloun Forest', nameAr: 'غابات عجلون',
      placeEn: 'Ajloun · Forest Reserve', placeAr: 'عجلون · محمية الغابات',
      descriptionEn: 'Evergreen oak and strawberry-tree woodland in the northern highlands.',
      descriptionAr: 'غابات البلوط دائم الخضرة والقيقب في المرتفعات الشمالية.',
      promptEn: 'Capture the oak woodland along the trail',
      promptAr: 'التقط غابة البلوط على طول المسار',
      mapLabelEn: 'Forest', mapLabelAr: 'الغابة',
      latitude: 32.3797, longitude: 35.7676, type: MissionType.nature,
    ),
    // ── Dead Sea
    DiscoveryPoint(
      id: 'mujib-siq-entrance', regionId: 'deadsea', stampId: 'mujib-siq',
      nameEn: 'Mujib Siq', nameAr: 'سيق الموجب',
      placeEn: 'Dead Sea · Wadi Mujib', placeAr: 'البحر الميت · وادي الموجب',
      descriptionEn: 'A river gorge that opens onto the Dead Sea shore.',
      descriptionAr: 'وادٍ نهري ينفتح على شاطئ البحر الميت.',
      promptEn: 'Frame the gorge where the river meets the light',
      promptAr: 'اجعل الوادي في الإطار حيث يلتقي النهر بالضوء',
      mapLabelEn: 'Mujib', mapLabelAr: 'الموجب',
      latitude: 31.4672, longitude: 35.5685, type: MissionType.nature,
    ),
  ];

  static OfflineRegion? region(String id) {
    for (final r in regions) {
      if (r.id == id) return r;
    }
    return null;
  }

  static DiscoveryPoint? point(String id) {
    for (final p in points) {
      if (p.id == id) return p;
    }
    return null;
  }

  static DiscoveryPoint? pointForStamp(String stampId) {
    for (final p in points) {
      if (p.stampId == stampId) return p;
    }
    return null;
  }

  static List<DiscoveryPoint> pointsIn(String regionId) =>
      points.where((p) => p.regionId == regionId).toList();
}

const int _mb = 1024 * 1024;
