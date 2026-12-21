import 'package:flutter/material.dart';

import '../../../core/widgets/js_components.dart';
import 'place_data.dart';

/// Categories of the Explore page. Selecting one filters the page in place;
/// it never opens another screen.
enum DiscoverCategory {
  hiking('Hiking', 'المشي', Icons.hiking),
  historical('Historical Sites', 'مواقع تاريخية', Icons.account_balance_outlined),
  adventure('Adventure', 'مغامرة', Icons.paragliding_outlined),
  camping('Camping', 'تخييم', Icons.cabin_outlined),
  nature('Nature', 'طبيعة', Icons.eco_outlined),
  cultural('Cultural Experiences', 'تجارب ثقافية', Icons.palette_outlined),
  local('Local Experiences', 'تجارب محلية', Icons.groups_2_outlined),
  religious('Religious & Heritage Sites', 'مواقع دينية وتراثية', Icons.auto_awesome_mosaic_outlined);

  const DiscoverCategory(this.nameEn, this.nameAr, this.icon);
  final String nameEn, nameAr;
  final IconData icon;

  String label(BuildContext context) => context.tr(nameEn, nameAr);
}

/// Jordan's governorates (used as the region of a record).
enum Governorate {
  amman('Amman', 'عمّان'),
  balqa('Balqa', 'البلقاء'),
  zarqa('Zarqa', 'الزرقاء'),
  madaba('Madaba', 'مادبا'),
  irbid('Irbid', 'إربد'),
  ajloun('Ajloun', 'عجلون'),
  jerash('Jerash', 'جرش'),
  mafraq('Mafraq', 'المفرق'),
  karak('Karak', 'الكرك'),
  tafilah('Tafilah', 'الطفيلة'),
  maan('Ma’an', 'معان'),
  aqaba('Aqaba', 'العقبة');

  const Governorate(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

enum Difficulty {
  easy('Easy', 'سهل'),
  moderate('Moderate', 'متوسط'),
  hard('Hard', 'صعب');

  const Difficulty(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
  String label(BuildContext context) => context.tr(nameEn, nameAr);
}

/// When a visit usually works best. General guidance, not opening hours.
enum BestSeason {
  yearRound('All year', 'طوال العام'),
  springAutumn('Spring & autumn', 'الربيع والخريف'),
  spring('Spring', 'الربيع'),
  summer('Warm months', 'الأشهر الدافئة'),
  autumn('Autumn', 'الخريف');

  const BestSeason(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
  String label(BuildContext context) => context.tr(nameEn, nameAr);
}

/// One place or activity on the Explore page. Real places from the server are
/// a `LiveDestination`.
///
/// Extends [PlaceData], so saving, trip planning, search results and the
/// details route accept it unchanged. The places are real; [demoRating],
/// [demoCostJod] and [hours] are DEMO values and the UI must label them so.
class DiscoverItem extends PlaceData {
  const DiscoverItem({
    required String id,
    required String nameEn,
    required this.nameAr,
    required this.type,
    required this.areaEn,
    required this.areaAr,
    required this.governorate,
    required String descriptionEn,
    required this.descriptionAr,
    required this.demoRating,
    required this.hours,
    this.demoCostJod,
    this.difficulty,
    this.season = BestSeason.yearRound,
    this.isActivity = false,
    String photo = '',
  }) : super(id, nameEn, areaEn, '', photo, '', '', descriptionEn);

  final String nameAr, areaEn, areaAr, descriptionAr;
  final DiscoverCategory type;
  final Governorate governorate;

  /// DEMO score out of 5. Not a customer rating: there are no reviews.
  final double demoRating;

  /// DEMO estimate per person in JOD. Null when there is nothing to estimate.
  final int? demoCostJod;

  /// DEMO typical visit length in hours.
  final double hours;
  final Difficulty? difficulty;
  final BestSeason season;

  /// True for things to do, false for places.
  final bool isActivity;

  /// True when the figures of this record are samples and must be labelled.
  bool get isDemo => true;

  /// Whether a photo of this place exists. Never another town's photo.
  bool get hasPhoto => image.isNotEmpty;

  // The older list screens read these as text.
  @override
  String get region => '$areaEn, ${governorate.nameEn}';
  @override
  String get category => type.nameEn;
  @override
  String get price => demoCostJod?.toString() ?? '';
  @override
  String get rating => demoRating.toStringAsFixed(1);

  String nameOf(BuildContext context) => context.tr(name, nameAr);
  String descriptionOf(BuildContext context) => context.tr(description, descriptionAr);

  /// "Wadi Musa, Ma’an", without repeating a town that names its governorate.
  String locationOf(BuildContext context) {
    final area = context.tr(areaEn, areaAr);
    final gov = context.tr(governorate.nameEn, governorate.nameAr);
    return area.contains(gov) ? area : context.tr('$area, $gov', '$area، $gov');
  }

  String durationOf(BuildContext context) {
    if (hours >= 24) {
      final d = (hours / 24).ceil();
      return context.tr('$d days', d == 2 ? 'يومان' : '$d أيام');
    }
    final n = hours % 1 == 0 ? hours.toStringAsFixed(0) : hours.toStringAsFixed(1);
    return context.tr('$n h', '$n س');
  }

  /// Case-insensitive match on both languages, ignoring Arabic diacritics
  /// and letter variants. Every word of [query] must appear.
  bool matches(String query) {
    final words = _normalize(query).split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty) return true;
    final text = _normalize([
      name, nameAr, areaEn, areaAr, governorate.nameEn, governorate.nameAr,
      type.nameEn, type.nameAr, description, descriptionAr,
    ].join(' '));
    return words.every(text.contains);
  }

  // \u0621 is the bare hamza, so البتراء and البترا match.
  static final _marks = RegExp('[\u0621\u064B-\u0652\u0640’‘\']');
  static final _alef = RegExp('[أإآ]');
  static final _gaps = RegExp(r'[\s\-،,]+');

  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(_marks, '')
      .replaceAll(_alef, 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(_gaps, ' ')
      .trim();
}

/// Records of [all] in [category] (null = every category) that match
/// [query]. Returns a new list; [all] is never changed.
List<DiscoverItem> filterDiscover(List<DiscoverItem> all, {DiscoverCategory? category, String query = ''}) =>
    [for (final i in all) if ((category == null || i.type == category) && i.matches(query)) i];
