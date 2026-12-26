import '../../food/data/restaurant_catalog.dart' show JordanTown;
import 'planner_models.dart';

/// Places the planner may schedule. Ids match the Digital Passport stamp ids
/// so a planned visit can become a stamp.
///
/// Interests are an editorial classification for matching. Visit times are
/// estimates. Entry fees are left unknown until a source is recorded.
/// Stamps without a town the app models (Qusayr Amra, As-Salt) are left out
/// rather than guessed.
abstract final class PlannerCatalog {
  static const List<PlannerPlace> places = [
    PlannerPlace(id: 'amman-citadel', nameEn: 'Amman Citadel', nameAr: 'جبل القلعة', town: JordanTown.amman, interests: {Interest.history, Interest.photography}, visitMinutesEstimate: 90),
    PlannerPlace(id: 'roman-theatre', nameEn: 'Roman Theatre', nameAr: 'المدرج الروماني', town: JordanTown.amman, interests: {Interest.history}, visitMinutesEstimate: 60),
    PlannerPlace(id: 'rainbow-street', nameEn: 'Rainbow Street', nameAr: 'شارع الرينبو', town: JordanTown.amman, interests: {Interest.culture, Interest.food, Interest.hiddenGems}, visitMinutesEstimate: 90, lessVisited: true),
    PlannerPlace(id: 'ajloun-castle', nameEn: 'Ajloun Castle', nameAr: 'قلعة عجلون', town: JordanTown.ajloun, interests: {Interest.history, Interest.photography}, visitMinutesEstimate: 90),
    PlannerPlace(id: 'ajloun-forest', nameEn: 'Ajloun Forest Reserve', nameAr: 'محمية غابات عجلون', town: JordanTown.ajloun, interests: {Interest.nature, Interest.hiking}, visitMinutesEstimate: 180, lessVisited: true),
    PlannerPlace(id: 'oval-plaza', nameEn: 'Jerash · Oval Plaza', nameAr: 'جرش · الساحة البيضاوية', town: JordanTown.jerash, interests: {Interest.history, Interest.photography}, visitMinutesEstimate: 120),
    PlannerPlace(id: 'hadrians-arch', nameEn: 'Hadrian’s Arch', nameAr: 'قوس هادريان', town: JordanTown.jerash, interests: {Interest.history}, visitMinutesEstimate: 30),
    PlannerPlace(id: 'treasury', nameEn: 'Petra · The Treasury', nameAr: 'البترا · الخزنة', town: JordanTown.wadiMusa, interests: {Interest.history, Interest.photography}, visitMinutesEstimate: 180),
    PlannerPlace(id: 'monastery', nameEn: 'Petra · The Monastery', nameAr: 'البترا · الدير', town: JordanTown.wadiMusa, interests: {Interest.history, Interest.hiking}, visitMinutesEstimate: 240),
    PlannerPlace(id: 'petra-siq', nameEn: 'Petra · The Siq', nameAr: 'البترا · السيق', town: JordanTown.wadiMusa, interests: {Interest.history, Interest.hiddenGems}, visitMinutesEstimate: 60),
    PlannerPlace(id: 'royal-tombs', nameEn: 'Petra · Royal Tombs', nameAr: 'البترا · الأضرحة الملكية', town: JordanTown.wadiMusa, interests: {Interest.history}, visitMinutesEstimate: 90),
    PlannerPlace(id: 'high-place', nameEn: 'Petra · High Place of Sacrifice', nameAr: 'البترا · المذبح', town: JordanTown.wadiMusa, interests: {Interest.hiking, Interest.nature}, visitMinutesEstimate: 150, lessVisited: true),
    PlannerPlace(id: 'rum-camp', nameEn: 'Wadi Rum desert evening', nameAr: 'أمسية في صحراء وادي رم', town: JordanTown.wadiRum, interests: {Interest.desert, Interest.relaxation}, visitMinutesEstimate: 180),
    PlannerPlace(id: 'um-fruth', nameEn: 'Um Fruth Arch', nameAr: 'قوس أم فروث', town: JordanTown.wadiRum, interests: {Interest.desert, Interest.hiking, Interest.photography}, visitMinutesEstimate: 90),
    PlannerPlace(id: 'aqaba-reef', nameEn: 'Aqaba coral reef', nameAr: 'الشعاب المرجانية في العقبة', town: JordanTown.aqaba, interests: {Interest.beaches, Interest.nature}, visitMinutesEstimate: 180),
    PlannerPlace(id: 'aqaba-gulf', nameEn: 'Aqaba Gulf shore', nameAr: 'شاطئ خليج العقبة', town: JordanTown.aqaba, interests: {Interest.beaches, Interest.relaxation}, visitMinutesEstimate: 120),
    PlannerPlace(id: 'deadsea-shore', nameEn: 'Dead Sea shore', nameAr: 'شاطئ البحر الميت', town: JordanTown.deadSea, interests: {Interest.relaxation, Interest.nature}, visitMinutesEstimate: 180),
    PlannerPlace(id: 'mujib-siq', nameEn: 'Wadi Mujib Siq', nameAr: 'سيق وادي الموجب', town: JordanTown.deadSea, interests: {Interest.hiking, Interest.nature}, visitMinutesEstimate: 180, lessVisited: true),
    PlannerPlace(id: 'dana-village', nameEn: 'Dana Village', nameAr: 'قرية ضانا', town: JordanTown.dana, interests: {Interest.nature, Interest.hiking, Interest.culture, Interest.hiddenGems}, visitMinutesEstimate: 150, lessVisited: true),
  ];

  /// Petra has one way in: the Siq comes first, then the Treasury, then the
  /// sites behind it.
  static const petraWalk = ['petra-siq', 'treasury', 'royal-tombs', 'high-place', 'monastery'];

  static PlannerPlace? byId(String id) => places.where((p) => p.id == id).firstOrNull;
  static List<PlannerPlace> inTown(JordanTown t) => places.where((p) => p.town == t).toList();

  /// North → south order used to build a route without back-tracking.
  static const route = [
    JordanTown.jerash, JordanTown.ajloun, JordanTown.amman, JordanTown.madaba, JordanTown.deadSea,
    JordanTown.karak, JordanTown.dana, JordanTown.wadiMusa, JordanTown.wadiRum, JordanTown.aqaba,
  ];
}
