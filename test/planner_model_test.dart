import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/assistant/engine/suggestion_model.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';

/// The planner with the trained model: every rule still holds, and what the
/// traveller asked for is not lost.
void main() {
  tearDown(() => SuggestionModel.instance = null);

  test('300 plans keep every rule and the wishes', () {
    final model = SuggestionModel.parse(File('assets/ai/suggestion_model.json').readAsStringSync()), rng = Random(5);
    var before = 0, after = 0, stopsBefore = 0, stopsAfter = 0;
    for (var n = 0; n < 300; n++) {
      final r = TripRequest(
        startDate: DateTime(2027, 1 + rng.nextInt(12), 1 + rng.nextInt(27)),
        days: 1 + rng.nextInt(10),
        arrival: rng.nextInt(4) == 0 ? JordanTown.aqaba : JordanTown.amman,
        adults: 1 + rng.nextInt(5),
        childAges: rng.nextInt(3) == 0 ? [3 + rng.nextInt(12)] : const [],
        interests: ([...Interest.values]..shuffle(rng)).take(1 + rng.nextInt(3)).toSet(),
        budgetTotalJod: rng.nextBool() ? 100.0 + rng.nextInt(900) : null,
        pace: Pace.values[rng.nextInt(3)],
      );
      (int, int) fit(Plan p) {
        final places = [for (final d in p.days) for (final i in d.items) if (i.kind == ItemKind.place) PlannerCatalog.byId(i.refId)!];
        return (places.where((p) => p.interests.intersection(r.interests).isNotEmpty).length, places.length);
      }

      SuggestionModel.instance = null;
      final old = fit(TripPlannerEngine().plan(r));
      SuggestionModel.instance = model;
      final plan = TripPlannerEngine().plan(r), now = fit(plan);
      expect(PlanChecker.check(plan, r, const []), isEmpty, reason: '$n');
      before += old.$1;
      stopsBefore += old.$2;
      after += now.$1;
      stopsAfter += now.$2;
    }
    // ignore: avoid_print
    print('stops that match a wish: rule $before of $stopsBefore, model $after of $stopsAfter');
    expect(after / stopsAfter, greaterThan(before / stopsBefore - .05));
  });
}
