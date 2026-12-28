import '../../../core/data/live_service.dart' show isTestId;
import '../../activities/data/activity_store.dart';
import '../../activities/models/activity.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../cooks/data/cook_store.dart';
import '../../cooks/models/cook.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../planner/engine/planner_models.dart';
import '../engine/suggestion_model.dart';
import '../engine/trip_brief.dart';
import 'search_model.dart';
import 'taste.dart';

/// Something that can be booked or joined now, with what the model sees of it.
class Suggestion {
  Suggestion({required this.id, required this.titleEn, required this.titleAr, required this.item, this.when, this.left, this.from = false, this.test = false, required this.source});
  final String id, titleEn, titleAr;
  final SuggestionItem item;
  final DateTime? when;

  /// Places left, when known.
  final int? left;

  /// The price is where it starts, such as the cheapest dish.
  final bool from;
  final bool test;

  /// A [GroupTrip], [Activity] or [Cook].
  final Object source;
}

/// Finds trips, activities and home cooking that fit the days, the group and
/// the budget, and puts the best first.
abstract final class Suggestions {
  static Suggestion? ofTrip(GroupTrip t) {
    final town = TripBrief.townsIn(SearchModel.normalise('${t.destinationEn} ${t.titleEn}')).firstOrNull;
    if (town == null) return null; // not a place the planner knows
    return Suggestion(
      id: t.id, titleEn: t.titleEn, titleAr: t.titleAr, when: t.start, left: t.seatsKnown ? t.seatsLeft : null, test: isTestId(t.guideId), source: t,
      item: SuggestionItem(kind: SuggestionKind.trip, town: town, tags: _tags('${t.titleEn} ${t.destinationEn} ${t.descriptionEn}', town), hours: _hours(t.start, t.end), price: t.pricePerSeat.fils / 1000), //
    );
  }

  static Suggestion ofActivity(Activity a) {
    final tags = switch (a.kind) {
      ActivityKind.hike => {Interest.hiking, Interest.nature},
      ActivityKind.walk || ActivityKind.bike => {Interest.hiking},
      ActivityKind.camping => {Interest.nature, if (a.town == JordanTown.wadiRum) Interest.desert},
      ActivityKind.evening => {Interest.culture, Interest.relaxation},
      ActivityKind.other => <Interest>{},
    };
    return Suggestion(
      id: a.id, titleEn: a.titleEn, titleAr: a.titleAr, when: a.starts, left: a.left, test: isTestId(a.id), source: a,
      item: SuggestionItem(kind: SuggestionKind.activity, town: a.town, tags: {...tags, ..._tags('${a.titleEn} ${a.aboutEn}', null)}, hours: _hours(a.starts, a.ends), price: a.price.fils / 1000, hard: a.difficulty == Difficulty.hard), //
    );
  }

  static Suggestion? ofCook(Cook c) {
    final prices = [for (final d in c.dishes) if (d.available) d.price.fils / 1000]..sort();
    if (prices.isEmpty) return null;
    return Suggestion(
      id: c.id, titleEn: c.nameEn, titleAr: c.nameAr, from: true, test: isTestId(c.id), source: c,
      item: SuggestionItem(kind: SuggestionKind.food, town: c.town, tags: const {Interest.food, Interest.culture}, hours: 1, price: prices.first), //
    );
  }

  static double _hours(DateTime a, DateTime b) => (b.difference(a).inMinutes / 60).clamp(.5, 240).toDouble();

  /// What the words say; a text without any gets nothing made up beyond its town.
  static Set<Interest> _tags(String text, JordanTown? town) {
    final said = TripBrief.read(text).interests;
    return said.isNotEmpty || town == null ? said : switch (town) {
      JordanTown.wadiRum => {Interest.desert},
      JordanTown.wadiMusa || JordanTown.jerash || JordanTown.karak => {Interest.history},
      JordanTown.aqaba => {Interest.beaches},
      JordanTown.dana || JordanTown.ajloun => {Interest.nature},
      _ => said,
    };
  }

  /// Whether [s] is possible at all: dates, places left, ages and money.
  static bool possible(Suggestion s, TripRequest r, {required bool datesKnown, required DateTime now, Set<JordanTown> avoid = const {}}) {
    if (avoid.contains(s.item.town) || (s.left != null && s.left! < r.people)) return false;
    if (r.budgetTotalJod != null && s.item.price != null && s.item.price! * r.people > r.budgetTotalJod!) return false;
    if (s.when != null) {
      if (!s.when!.isAfter(now)) return false;
      final from = DateTime(r.startDate.year, r.startDate.month, r.startDate.day), to = from.add(Duration(days: r.days));
      if (datesKnown && (s.when!.isBefore(from) || s.when!.add(Duration(minutes: (s.item.hours * 60).round())).isAfter(to))) return false;
      if (s.item.hours > r.days * 24) return false;
    }
    return switch (s.source) {
      final GroupTrip t => r.childAges.every(t.family.allowsAge),
      final Activity a => !a.isCancelled && r.childAges.every((age) => age >= (a.minAge ?? 0) && !(age < PlannerPlace.hardWalkAge && s.item.hard)),
      _ => true,
    };
  }

  static SuggestionTrip context(TripRequest r, {required bool datesKnown, Set<JordanTown> route = const {}}) => SuggestionTrip(
        days: r.days, month: datesKnown ? r.startDate.month : 0, people: r.people, kids: r.childAges.isNotEmpty, budget: r.budgetTotalJod, interests: r.interests, arrival: r.arrival, route: route, //
      );

  /// The best [count], at most two of one kind and one kitchen when there are others.
  static List<Suggestion> best(List<Suggestion> all, SuggestionTrip trip, {int count = 4, TasteStore? taste}) {
    final model = SuggestionModel.instance;
    double score(Suggestion s) => (model?.score(trip, s.item) ?? trip.interests.intersection(s.item.tags).length.toDouble()) + (taste?.bonus(trip, s.item) ?? 0);
    final ranked = [for (final s in all) if (!(taste?.hides(s.id) ?? false)) (s, score(s))]..sort((a, b) => b.$2.compareTo(a.$2));
    final out = <Suggestion>[], kinds = <SuggestionKind, int>{};
    for (final (s, _) in ranked) {
      if (out.length == count) break;
      if ((kinds[s.item.kind] ?? 0) >= (s.item.kind == SuggestionKind.food ? 1 : 2)) continue;
      kinds[s.item.kind] = (kinds[s.item.kind] ?? 0) + 1;
      out.add(s);
    }
    for (final (s, _) in ranked) {
      if (out.length == count) break;
      if (!out.contains(s)) out.add(s);
    }
    return out;
  }

  /// Everything open now. A service that does not answer is left out.
  static Future<List<Suggestion>> open() async {
    Future<List<Suggestion>> safe(Future<List<Suggestion>> Function() f) async {
      try {
        return await f();
      } on Object {
        return const [];
      }
    }

    final parts = await Future.wait([
      safe(() async => [for (final t in (await BookingStore.instance.groupTrips()).trips) ?ofTrip(t)]),
      safe(() async {
        await ActivityStore.instance.ensureLoaded();
        // Samples are only to look at; nobody can join them.
        return [if (ActivityStore.instance.live) for (final a in ActivityStore.instance.open) ofActivity(a)];
      }),
      safe(() async {
        await CookStore.instance.ensureLoaded();
        return [if (CookStore.instance.live) for (final c in CookStore.instance.cooks) ?ofCook(c)];
      }),
    ]);
    return [for (final p in parts) ...p];
  }

  /// Short true reasons, English and Arabic.
  static List<(String, String)> reasons(Suggestion s, SuggestionTrip t) => [
        if (t.route.contains(s.item.town)) ('on your route', 'على طريقك'),
        if (s.left != null && s.left! <= 6) (s.left == 1 ? '1 place left' : '${s.left} places left', s.left == 1 ? 'ضل مكان واحد' : s.left == 2 ? 'ضل مكانين' : 'ضل ${s.left} أماكن'),
      ];
}
