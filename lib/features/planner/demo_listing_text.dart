import 'package:flutter/widgets.dart';

import '../../core/theme/js_colors.dart';
import '../../core/widgets/js_components.dart';
import '../../core/widgets/v5_kit.dart';

/// Arabic for the DEMO marketplace titles and sample provider names, for
/// display only. The planner engine keeps its English text (tests pin it).
/// Titles written by real providers are shown as they wrote them.
const Map<String, String> _demoListingAr = {
  'Sunrise walk: the Siq & Little Petra (DEMO)': 'جولة الشروق: السيق والبترا الصغيرة (تجريبي)',
  'Madaba old town walk with home-cooked food (DEMO)': 'جولة مادبا القديمة مع أكل بيتي (تجريبي)',
  'Wadi Rum jeep & sunset (DEMO)': 'جولة جيب وغروب في وادي رم (تجريبي)',
  'Sample organizer A': 'منظّم تجريبي أ',
  'Sample host B': 'مضيف تجريبي ب',
  'Sample camp C': 'مخيّم تجريبي ج',
  'Hamza Al-Zawahra': 'حمزة الزواهرة',
  'Yazan Aldeen': 'يزن الدين',
  'Salma Odeh': 'سلمى عودة',
};

/// A listing title or provider name in the app language.
String listingText(BuildContext context, String en) {
  final ar = _demoListingAr[en];
  return ar != null ? context.tr(en, ar) : (context.isRtl ? bidi(en) : en);
}

/// The Arabic of a DEMO listing text, or null for text a provider wrote.
String? demoListingAr(String en) => _demoListingAr[en];
