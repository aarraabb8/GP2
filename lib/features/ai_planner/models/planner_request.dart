import 'package:flutter/material.dart';

import '../../discover/models/place_data.dart';

enum TripPace { relaxed, balanced, packed }

/// What the traveller asked the planner for (Figma K1).
class PlannerRequest {
  const PlannerRequest({
    required this.dates,
    required this.travellers,
    required this.interests,
    required this.pace,
    required this.budget,
    this.notes = '',
  });

  final DateTimeRange dates;
  final int travellers;
  final Set<String> interests;
  final TripPace pace;
  final RangeValues budget;
  final String notes;

  int get days => dates.duration.inDays + 1;
}

/// One stop of a drafted day.
class PlanStop {
  const PlanStop(this.time, this.place);

  final String time;
  final PlaceData place;

  int get price => int.tryParse(place.price) ?? 0;
}

/// Planner interests shown as chips, mapped to the onboarding interests
/// already used by [recommendedPlaces].
const plannerInterests = <String, String>{
  'Heritage': 'History & Heritage',
  'Local food': 'Local Food',
  'Nature': 'Hiking & Nature',
  'Adventure': 'Adventure',
  'Desert': 'Desert Experiences',
  'Hidden gems': 'Hidden Gems',
};

/// Builds a day-by-day draft from the on-device catalogue.
///
/// IMPORTANT: there is no AI service behind this yet. The draft is a
/// deterministic arrangement of demo places matching the chosen interests,
/// clearly labelled as such in the UI.
List<List<PlanStop>> draftPlan(PlannerRequest r) {
  final ranked = recommendedPlaces(
    r.interests.map((i) => plannerInterests[i] ?? i).toList(),
  );
  final pool = ranked.isEmpty ? demoPlaces : ranked;
  final perDay = switch (r.pace) {
    TripPace.relaxed => 2,
    TripPace.balanced => 3,
    TripPace.packed => 4,
  };
  const times = ['09:00', '12:30', '15:00', '18:30'];
  var cursor = 0;
  return List.generate(r.days.clamp(1, 7), (_) {
    return List.generate(perDay, (s) {
      final place = pool[cursor % pool.length];
      cursor++;
      return PlanStop(times[s], place);
    });
  });
}
