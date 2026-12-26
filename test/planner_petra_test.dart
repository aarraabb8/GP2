import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';

void main() {
  test('Petra sites are visited in walking order, the Siq never last', () {
    var petraDays = 0;
    for (final pace in Pace.values) {
      for (final days in [1, 2, 3, 4, 6, 8]) {
        for (final interests in [<Interest>{}, {Interest.history}, {Interest.hiking}, {Interest.hiddenGems}, {Interest.history, Interest.food}]) {
          final plan = TripPlannerEngine(listings: const []).plan(TripRequest(
            startDate: DateTime(2027, 1, 9),
            days: days,
            arrival: JordanTown.amman,
            adults: 2,
            pace: pace,
            interests: interests,
            mustInclude: const {JordanTown.wadiMusa},
          ));
          final seen = <String>[];
          for (final d in plan.days) {
            final walk = <String>[for (final i in d.items) if (PlannerCatalog.petraWalk.contains(i.refId)) i.refId];
            if (walk.isEmpty) continue;
            petraDays++;
            final order = walk.map((id) => PlannerCatalog.petraWalk.indexOf(id)).toList();
            expect(order, [...order]..sort(), reason: '$pace, $days days: $walk');
            if (seen.isNotEmpty) expect(walk, isNot(contains('petra-siq')));
            seen.addAll(walk);
          }
          expect(seen.toSet().length, seen.length, reason: 'no site twice');
        }
      }
    }
    expect(petraDays, greaterThan(20));
  });
}
