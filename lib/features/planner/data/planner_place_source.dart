import '../../../core/data/backend.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../engine/planner_catalog.dart';
import '../engine/planner_models.dart';

/// The planner's places from the server's `planner_places` table, so a place
/// added there is planned without a new version of the app. When the server
/// does not answer, the copy in the app stays in use.
abstract final class PlannerPlaceSource {
  static const _columns = 'id, name_en, name_ar, town, interests, visit_minutes, road_minutes, highlight, less_visited, walk, guide_needed, closed_months, min_age';

  static Future<void> refresh() async {
    if (Backend.publicClient == null) return;
    try {
      final rows = await Backend.read((db) => db.from('planner_places').select(_columns).eq('is_active', true).order('position', ascending: true));
      PlannerCatalog.useLive([for (final r in rows) ?read(r)]);
    } on BackendFailure {
      // Offline, or the table is not on this server yet.
    }
  }

  /// A row as a place, or null when the app does not know its town or a value.
  static PlannerPlace? read(Map<String, dynamic> r) {
    try {
      final minutes = r['visit_minutes'] as int, road = r['road_minutes'] as int;
      if (minutes < 15 || minutes > 600 || road < 0 || road >= minutes) return null;
      return PlannerPlace(
        id: r['id'] as String,
        nameEn: r['name_en'] as String,
        nameAr: r['name_ar'] as String,
        town: JordanTown.values.byName(r['town'] as String),
        interests: {for (final i in r['interests'] as List) Interest.values.byName(i as String)},
        visitMinutesEstimate: minutes,
        roadMinutes: road,
        highlight: r['highlight'] as bool,
        lessVisited: r['less_visited'] as bool,
        walk: Walk.values.byName(r['walk'] as String),
        guideNeeded: r['guide_needed'] as bool,
        closedMonths: {for (final m in r['closed_months'] as List) m as int},
        minAge: r['min_age'] as int? ?? 0,
      );
    } on Object {
      return null;
    }
  }
}
