import '../../food/data/restaurant_catalog.dart' show JordanTown;
import 'planner_models.dart';

part 'planner_places.g.dart';

/// Places the planner may schedule. The first ones use the Digital Passport
/// stamp ids, so a planned visit can become a stamp.
///
/// The list comes from the server's `planner_places` table when it answers
/// (see PlannerPlaceSource), otherwise from the copy in the app. Both are made
/// by `tool/planner/build_places.js`, which holds the source of each place.
///
/// Interests are an editorial classification for matching. Visit times are
/// estimates. Entry fees are left unknown until a source is recorded.
abstract final class PlannerCatalog {
  static List<PlannerPlace>? _live;
  static List<PlannerPlace> get places => _live ?? _bundled;

  /// The copy that comes with the app.
  static List<PlannerPlace> get bundled => _bundled;

  /// Uses the server's places; null or an empty list goes back to the copy.
  static void useLive(List<PlannerPlace>? list) => _live = list == null || list.isEmpty ? null : List.unmodifiable(list);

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
