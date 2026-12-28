import 'dart:math' as math;

import '../../assistant/engine/suggestion_model.dart';
import '../../food/data/restaurant_catalog.dart';
import '../../transport/data/transport_estimator.dart';
import 'planner_catalog.dart';
import 'planner_models.dart';

/// Scores candidates for a traveller. Pure and deterministic.
///
/// Weights follow docs/ai_system_architecture.md §5. Listings are scored
/// from [ListingFeatures], which deliberately has no commission field.
abstract final class Ranker {
  static double interestMatch(Set<Interest> wanted, Set<Interest> offered) {
    if (wanted.isEmpty) return 0.5;
    final hit = wanted.intersection(offered).length;
    if (hit == 0) return 0;
    return math.min(1, 0.5 + 0.5 * hit / wanted.length);
  }

  static double place(PlannerPlace p, TripRequest r) {
    final novelty = r.interests.contains(Interest.hiddenGems) && p.lessVisited ? 1.0 : 0.0;
    return 0.40 * interestMatch(r.interests, p.interests) + 0.20 + 0.15 + 0.10 + 0.10 * 0.5 + 0.05 * novelty + (p.highlight ? 0.15 : 0);
  }

  /// How much a stated interest adds to the model, which only saw where people
  /// went. Chosen so that plans keep about as many wished-for stops as before.
  static const _wish = 2.0;

  /// Puts the places of one town in order, best first. With the trained model
  /// loaded it decides: on real trips it found the visited places of a town
  /// more often than [place] (ai/suggestions/README.md). Hidden gems stay with
  /// [place], because photos of visitors lead to the busy sites.
  static void sortInTown(List<PlannerPlace> places, TripRequest r, Iterable<JordanTown> route) {
    final model = SuggestionModel.instance;
    if (model == null || r.interests.contains(Interest.hiddenGems)) {
      places.sort((a, b) => place(b, r).compareTo(place(a, r)));
      return;
    }
    final trip = SuggestionTrip(days: r.days, month: r.startDate.month, people: r.people, kids: r.childAges.isNotEmpty, budget: r.budgetTotalJod, interests: r.interests, arrival: r.arrival, route: route.toSet());
    final score = {
      for (final p in places)
        p.id: _wish * interestMatch(r.interests, p.interests) + model.score(trip, SuggestionItem(kind: SuggestionKind.place, town: p.town, tags: p.interests, hours: p.visitMinutesEstimate / 60, hard: p.walk == Walk.hard, pop: model.popOf(p.id))),
    };
    places.sort((a, b) => score[b.id]!.compareTo(score[a.id]!));
  }

  static double listing(ListingFeatures f, TripRequest r, {double? remainingBudgetJod}) {
    final total = f.pricePerPersonJod * r.people;
    final budgetFit = remainingBudgetJod == null
        ? 1.0
        : total <= remainingBudgetJod
            ? 1.0
            : math.max(0.0, 1 - (total - remainingBudgetJod) / math.max(1, remainingBudgetJod));
    return 0.40 * interestMatch(r.interests, f.interests) + 0.20 * budgetFit + 0.15 + 0.10 + 0.10 * 0.5;
  }
}

/// Why a listing can or cannot be offered for this request.
abstract final class Eligibility {
  static String? reasonExcluded(Listing l, TripRequest r, {DateTime? onDate}) {
    if (!l.providerApproved) return 'provider not approved';
    if (r.childAges.any((a) => a < l.minAge)) return 'age limit ${l.minAge}+';
    if (r.allergies.isNotEmpty) {
      final c = l.cannotAccommodate;
      if (c == null) return 'organizer has not declared allergy handling';
      if (c.intersection(r.allergies).isNotEmpty) return 'organizer cannot accommodate your allergy';
    }
    final sessions = l.sessions.where((s) => _inTrip(s.date, r) && (onDate == null || _sameDay(s.date, onDate)) && s.seatsLeft >= r.people);
    if (sessions.isEmpty) return 'no session with enough seats on your dates';
    return null;
  }

  static ListingSession? sessionOn(Listing l, TripRequest r, DateTime day) =>
      l.sessions.where((s) => _sameDay(s.date, day) && s.seatsLeft >= r.people).firstOrNull;

  static bool _inTrip(DateTime d, TripRequest r) {
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    final end = start.add(Duration(days: r.days));
    return !d.isBefore(start) && d.isBefore(end);
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

/// The town and places someone else (the AI) chose for one day.
typedef DayChoice = ({JordanTown town, List<PlannerPlace> places});

/// Builds a feasible day-by-day plan from the catalogue and the listings.
class TripPlannerEngine {
  TripPlannerEngine({List<Listing> listings = const []}) : _listings = listings;
  final List<Listing> _listings;

  static const _dayStart = 9 * 60, _dayEnd = 20 * 60, _buffer = 30, _lunchAfter = 12 * 60 + 30;
  static const _kmh = 70.0;

  /// Sunset in Amman in the middle of each month, in minutes (UTC+3 all year).
  static const _sunset = [1077, 1107, 1127, 1145, 1167, 1185, 1182, 1158, 1121, 1084, 1057, 1057];

  /// The desert camp evening is planned from here, not in the morning.
  static const _eveningId = 'rum-camp', _evening = 17 * 60;

  static int driveMinutes(JordanTown a, JordanTown b) =>
      a == b ? 0 : (TransportEstimator.roadKm(a, b) / _kmh * 60).round();

  /// With [choice], one entry for each day, the engine keeps those towns and
  /// places and only works out times, transport, meals and costs.
  Plan plan(TripRequest r, {List<DayChoice>? choice}) {
    final warnings = <String>[];
    final unverified = <String>{'Accommodation is not planned or priced'};
    final days = math.max(1, r.days);

    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    // Closed months and age limits: [day] null means on any day of the trip.
    List<PlannerPlace> open(JordanTown t, [DateTime? day]) => [
          for (final p in PlannerCatalog.inTown(t))
            if (day != null ? p.suits(day, r.childAges) : [for (var i = 0; i < days; i++) start.add(Duration(days: i))].any((d) => p.suits(d, r.childAges))) p,
        ];

    // 1. Town scores from places (and listing interest, never commission).
    final eligibleListings = [for (final l in _listings) if (Eligibility.reasonExcluded(l, r) == null) l];
    final townScore = <JordanTown, double>{};
    for (final t in PlannerCatalog.route) {
      final ps = open(t).map((p) => Ranker.place(p, r)).toList()..sort((a, b) => b.compareTo(a));
      final ls = eligibleListings.where((l) => l.town == t).map((l) => Ranker.listing(ListingFeatures.of(l), r));
      final placePart = ps.take(r.pace.stopsPerDay).fold<double>(0, (s, v) => s + v);
      final listingPart = ls.isEmpty ? 0.0 : ls.reduce(math.max);
      if (ps.isEmpty && ls.isEmpty) continue;
      // Interest-weighted: a town with no matching interest scores low.
      final relevance = open(t).any((p) => Ranker.interestMatch(r.interests, p.interests) > 0) || ls.isNotEmpty;
      townScore[t] = (placePart + listingPart) * (relevance ? 1 : 0.3);
    }

    // 2. Choose towns.
    final perTown = switch (r.pace) { Pace.relaxed => 2.0, Pace.balanced => 1.5, Pace.busy => 1.0 };
    final k = math.max(1, math.min(townScore.length, (days / perTown).ceil()));
    final chosen = <JordanTown>[];
    for (final t in r.mustInclude) {
      if (!chosen.contains(t)) chosen.add(t);
    }
    if (townScore.containsKey(r.arrival) && !chosen.contains(r.arrival)) chosen.add(r.arrival);
    final ranked = townScore.keys.toList()..sort((a, b) => townScore[b]!.compareTo(townScore[a]!));
    for (final t in ranked) {
      if (chosen.length >= math.max(k, r.mustInclude.length)) break;
      if (!chosen.contains(t)) chosen.add(t);
    }
    // Something asked for that none of these towns has, such as a beach: its
    // best town takes the place of the weakest one the traveller did not name.
    bool has(JordanTown t, Interest i) => open(t).any((p) => p.interests.contains(i));
    for (final i in r.interests) {
      if (chosen.any((t) => has(t, i))) continue;
      final best = ranked.where((t) => has(t, i) && chosen.any((o) => driveMinutes(o, t) <= r.maxDriveMinutesPerDay)).firstOrNull;
      if (best == null) continue;
      final weakest = ranked.reversed.where((t) => chosen.contains(t) && t != r.arrival && !r.mustInclude.contains(t) && !r.interests.any((j) => has(t, j) && !chosen.any((o) => o != t && has(o, j)))).firstOrNull;
      if (chosen.length >= math.min(k, days)) {
        if (weakest == null) continue;
        chosen.remove(weakest);
      }
      chosen.add(best);
    }
    if (chosen.length > days) {
      warnings.add('Too many required places for $days day(s); kept the first $days.');
      chosen.removeRange(days, chosen.length);
    }

    // 3. Order: start at the arrival town (or the town nearest to it), then
    // always move to the nearest remaining town. Avoids going out and coming
    // straight back to the arrival town.
    final pool = chosen.toList();
    final ordered = <JordanTown>[];
    var cur = r.arrival;
    while (pool.isNotEmpty) {
      final from = cur;
      pool.sort((a, b) => driveMinutes(from, a).compareTo(driveMinutes(from, b)));
      cur = pool.removeAt(0);
      ordered.add(cur);
    }
    chosen
      ..clear()
      ..addAll(ordered);

    // 4. Drop towns whose hop exceeds the daily drive limit (unless required).
    final route = <JordanTown>[];
    var prev = r.arrival;
    for (final t in chosen) {
      final m = driveMinutes(prev, t);
      if (m > r.maxDriveMinutesPerDay) {
        if (r.mustInclude.contains(t)) {
          warnings.add('Reaching ${t.nameEn} needs about $m min of driving, more than your limit of ${r.maxDriveMinutesPerDay} min.');
        } else {
          warnings.add('Skipped ${t.nameEn}: about $m min of driving exceeds your daily limit.');
          continue;
        }
      }
      route.add(t);
      prev = t;
    }
    if (route.isEmpty) route.add(r.arrival);

    // 5. Allocate days.
    final alloc = {for (final t in route) t: 1};
    var left = days - route.length;
    final byScore = route.toList()..sort((a, b) => (townScore[b] ?? 0).compareTo(townScore[a] ?? 0));
    var guard = 0;
    while (left > 0 && guard++ < 100) {
      for (final t in byScore) {
        if (left == 0) break;
        final cap = (open(t).length / r.pace.stopsPerDay).ceil() + 1;
        if (alloc[t]! < cap || byScore.every((x) => alloc[x]! >= (open(x).length / r.pace.stopsPerDay).ceil() + 1)) {
          alloc[t] = alloc[t]! + 1;
          left--;
        }
      }
    }

    // 6. Schedule each day.
    final usedPlaces = <String>{};
    final usedListings = <String>{};
    final planDays = <PlanDay>[];
    final matches = <String, ListingMatch>{};
    var knownMin = 0.0, knownMax = 0.0;
    var where = r.arrival;
    var dayIndex = 0;

    final towns = choice != null ? [for (final d in choice) d.town] : [for (final t in route) for (var n = 0; n < alloc[t]!; n++) t];
    if (choice != null) warnings.clear(); // They were about the engine's own route.
    for (final t in towns) {
      final picked = choice?[dayIndex].places;
      final date = start.add(Duration(days: dayIndex++));
      final items = <PlanItem>[];
      var cursor = _dayStart;
      var drive = 0;
      if (where != t) {
        drive = driveMinutes(where, t);
        final c = _legCost(where, t, r);
        items.add(PlanItem(kind: ItemKind.leg, refId: 'leg:${where.name}>${t.name}', titleEn: '${where.nameEn} → ${t.nameEn}', startMinute: 8 * 60, endMinute: 8 * 60 + drive, cost: c.$1, note: c.$2));
        if (c.$1.isKnown) {
          knownMin += c.$1.minJod!;
          knownMax += c.$1.maxJod!;
        }
        cursor = math.max(cursor, 8 * 60 + drive + 15);
        if (choice != null && drive > r.maxDriveMinutesPerDay) {
          warnings.add('Reaching ${t.nameEn} needs about $drive min of driving, more than your limit of ${r.maxDriveMinutesPerDay} min.');
        }
        where = t;
      }

      // Candidate places ranked for this traveller.
      final places = (picked ?? open(t, date)).where((p) => !usedPlaces.contains(p.id)).toList();
      if (picked == null) Ranker.sortInTown(places, r, towns);
      final bestPlace = places.fold(0.0, (best, p) => math.max(best, Ranker.place(p, r)));

      final stops = picked == null ? r.pace.stopsPerDay : PlannerCatalog.places.length;
      if (picked == null || t == JordanTown.wadiMusa) _orderPetra(places, usedPlaces, stops);
      final camp = places.indexWhere((p) => p.id == _eveningId);
      if (camp >= 0 && camp < stops) places.insert(math.min(stops, places.length) - 1, places.removeAt(camp));

      // Listing that fits this town and date?
      ({int start, int end})? fixed;
      final remaining = r.budgetTotalJod == null ? null : r.budgetTotalJod! - knownMin;
      final candidates = [
        for (final l in eligibleListings)
          if (l.town == t && !usedListings.contains(l.id) && Eligibility.sessionOn(l, r, date) != null) l
      ]..sort((a, b) => Ranker.listing(ListingFeatures.of(b), r, remainingBudgetJod: remaining)
          .compareTo(Ranker.listing(ListingFeatures.of(a), r, remainingBudgetJod: remaining)));
      for (final l in candidates) {
        final s = Ranker.listing(ListingFeatures.of(l), r, remainingBudgetJod: remaining);
        final total = l.pricePerPersonJod * r.people;
        final fitsBudget = remaining == null || total <= remaining;
        final sess = Eligibility.sessionOn(l, r, date)!;
        final reachable = items.isEmpty || cursor <= sess.startMinute;
        final relevant = r.interests.isEmpty || Ranker.interestMatch(r.interests, l.interests) > 0;
        final include = r.wantsLocalTrips && fixed == null && relevant && fitsBudget && reachable && s >= bestPlace - 0.05;
        final reasons = <String>[
          if (Ranker.interestMatch(r.interests, l.interests) > 0) 'matches ${r.interests.intersection(l.interests).map((i) => i.name).join(', ')}',
          'on your dates',
          fitsBudget ? 'within budget' : 'over remaining budget',
          'approved provider',
          if (!reachable) 'starts before you can arrive',
        ];
        matches[l.id] = ListingMatch(listingId: l.id, score: s, reasons: reasons, includedInPlan: include);
        if (include) {
          fixed = (start: sess.startMinute, end: sess.startMinute + l.durationMinutes);
          items.add(PlanItem(kind: ItemKind.listing, refId: l.id, titleEn: l.titleEn, startMinute: fixed.start, endMinute: fixed.end, cost: Cost(total, total, CostBasis.listingPrice), note: l.isDemo ? 'DEMO listing' : null));
          knownMin += total;
          knownMax += total;
          usedListings.add(l.id);
        }
      }

      // Fill with places around the fixed listing; add lunch.
      final fx = fixed;
      var lunch = false;
      var count = fx == null ? 0 : 2;
      PlanItem? meal() {
        final rs = RestaurantCatalog.inTown(t).where((x) => !r.vegetarian || x.vegetarianFriendly).toList();
        if (rs.isEmpty) return null;
        final pick = rs[(dayIndex + t.index) % rs.length];
        return PlanItem(kind: ItemKind.meal, refId: pick.id, titleEn: 'Lunch · ${pick.nameEn}', startMinute: 0, endMinute: 0, note: 'Prices not verified · allergen information not verified — confirm with the restaurant');
      }

      void place(int s, int e, PlanItem it) => items.add(PlanItem(kind: it.kind, refId: it.refId, titleEn: it.titleEn, startMinute: s, endMinute: e, cost: it.cost, note: it.note));
      bool overlapsFixed(int s, int e) => fx != null && s < fx.end && e > fx.start;

      var guided = false;
      for (final p in places) {
        if (count >= stops) break;
        // One guided visit a day is enough to arrange, unless the AI chose more.
        if (picked == null && p.guideNeeded && guided) continue;
        // No walking back: a Petra site before one already on this day.
        final walk = PlannerCatalog.petraWalk.indexOf(p.id);
        if (walk >= 0 && items.any((i) => PlannerCatalog.petraWalk.indexOf(i.refId) > walk)) continue;
        if (!lunch && cursor >= _lunchAfter) {
          final m = meal();
          if (m != null) {
            if (overlapsFixed(cursor, cursor + 60)) cursor = fx!.end + _buffer;
            place(cursor, cursor + 60, m);
            cursor += 60 + _buffer;
          }
          lunch = true;
        }
        var s = p.id == _eveningId ? math.max(cursor, _evening) : cursor, e = s + p.visitMinutesEstimate;
        if (overlapsFixed(s, e)) {
          s = fx!.end + _buffer;
          e = s + p.visitMinutesEstimate;
        }
        if (e > _dayEnd) continue;
        // Sights are for daylight; food streets and the camp are not.
        if (picked == null && e > _sunset[date.month - 1] && p.id != _eveningId && !p.interests.contains(Interest.food)) continue;
        items.add(PlanItem(kind: ItemKind.place, refId: p.id, titleEn: p.nameEn, startMinute: s, endMinute: e, cost: p.fee.times(r.people), note: [
          if (p.guideNeeded) 'Only with a guide: ask the site before you go',
          p.roadMinutes > 0 ? 'Time is an estimate, with the road there and back' : 'Visit time is an estimate',
        ].join(' · ')));
        if (!p.fee.isKnown) unverified.add('Entry fee for ${p.nameEn}');
        if (p.roadMinutes > 0) unverified.add('Transport to ${p.nameEn}');
        usedPlaces.add(p.id);
        guided |= p.guideNeeded;
        cursor = e + _buffer;
        count++;
      }
      if (!lunch) {
        final m = meal();
        if (m != null) {
          var s = math.max(cursor, 13 * 60);
          if (overlapsFixed(s, s + 60)) s = fx!.end + _buffer;
          if (s + 60 <= 21 * 60) place(s, s + 60, m);
        }
      }
      for (final p in picked ?? const <PlannerPlace>[]) {
        if (!usedPlaces.contains(p.id) && p.id != PlannerCatalog.petraWalk.first) warnings.add('${p.nameEn} did not fit on day $dayIndex.');
      }
      if (items.every((i) => i.kind == ItemKind.leg)) {
        warnings.add('Day $dayIndex in ${t.nameEn} has free time — no more catalogue places here.');
      }
      items.sort((a, b) => a.startMinute.compareTo(b.startMinute));
      if (items.any((i) => i.kind == ItemKind.meal)) unverified.add('Meal prices');
      planDays.add(PlanDay(date: date, town: t, items: items, driveMinutes: drive));
    }

    // Listings that matched but were not on a planned day still appear as options.
    for (final l in eligibleListings) {
      matches.putIfAbsent(l.id, () => ListingMatch(listingId: l.id, score: Ranker.listing(ListingFeatures.of(l), r), reasons: const ['on your dates', 'in a town not on this route'], includedInPlan: false));
    }

    final budget = r.budgetTotalJod;
    if (budget != null && knownMin > budget) {
      warnings.add('Over budget: known costs start at JOD ${knownMin.toStringAsFixed(0)}, above your JOD ${budget.toStringAsFixed(0)}.');
    }
    if (r.wantsLocalTrips && !matches.values.any((m) => m.includedInPlan)) {
      warnings.add('No bookable local trip matched your dates and needs; this plan is fully independent.');
    }

    final sortedMatches = matches.values.toList()..sort((a, b) => b.score.compareTo(a.score));
    return Plan(days: planDays, matches: sortedMatches, knownCostMin: knownMin, knownCostMax: knownMax, warnings: warnings, unverified: unverified.toList()..sort());
  }

  /// Puts the Petra sites chosen for a day in walking order. The Siq is not
  /// scheduled on its own after the sites behind it: they were reached
  /// through it.
  static void _orderPetra(List<PlannerPlace> places, Set<String> used, int stops) {
    int at(PlannerPlace p) => PlannerCatalog.petraWalk.indexOf(p.id);
    if (used.any(PlannerCatalog.petraWalk.contains)) {
      places.removeWhere((p) => p.id == 'petra-siq');
    } else {
      // Everyone passes the Treasury on the first day: it is always a stop.
      final i = places.indexWhere((p) => p.id == 'treasury');
      if (i >= stops) places.insert(math.max(stops - 1, 0), places.removeAt(i));
    }
    final chosen = places.take(stops).where((p) => at(p) >= 0).toList()..sort((a, b) => at(a).compareTo(at(b)));
    if (chosen.isEmpty) return;
    if (chosen.first.id != 'petra-siq') places.removeWhere((p) => p.id == 'petra-siq');
    var next = 0;
    for (var i = 0; i < places.length && next < chosen.length; i++) {
      if (at(places[i]) >= 0) places[i] = chosen[next++];
    }
  }

  /// Cheapest cost with a known basis for one leg, for the whole party.
  (Cost, String) _legCost(JordanTown a, JordanTown b, TripRequest r) {
    final est = TransportEstimator.estimate(a, b);
    final jett = est.where((e) => e.mode == TransportMode.jettBus && e.hasPrice).firstOrNull;
    if (jett != null) {
      return (Cost(jett.minJod! * r.people, jett.maxJod! * r.people, CostBasis.publishedFare), 'JETT bus · reported fare per person × ${r.people}');
    }
    final taxi = est.firstWhere((e) => e.mode == TransportMode.taxiMeter);
    final cars = (r.people / 4).ceil();
    return (Cost(taxi.minJod! * cars, taxi.maxJod! * cars, CostBasis.tariffEstimate), 'Taxi meter estimate × $cars car(s) · confirm price before riding');
  }
}

/// Independent check of a plan's hard constraints. Every message is a violation.
abstract final class PlanChecker {
  static List<String> check(Plan p, TripRequest r, List<Listing> listings) {
    final v = <String>[];
    if (p.days.length != r.days) v.add('day count ${p.days.length} != ${r.days}');
    final start = DateTime(r.startDate.year, r.startDate.month, r.startDate.day);
    for (var i = 0; i < p.days.length; i++) {
      final d = p.days[i];
      if (d.date != start.add(Duration(days: i))) v.add('day $i date out of sequence');
      final legLimited = d.driveMinutes > r.maxDriveMinutesPerDay && !r.mustInclude.contains(d.town);
      if (legLimited) v.add('day $i drive ${d.driveMinutes} > ${r.maxDriveMinutesPerDay}');
      final its = d.items.toList()..sort((a, b) => a.startMinute.compareTo(b.startMinute));
      for (var j = 1; j < its.length; j++) {
        if (its[j].startMinute < its[j - 1].endMinute) v.add('day $i overlap: ${its[j - 1].refId} / ${its[j].refId}');
      }
      for (final it in its) {
        if (it.endMinute > 22 * 60) v.add('day $i ends too late: ${it.refId}');
        switch (it.kind) {
          case ItemKind.place:
            final p = PlannerCatalog.byId(it.refId);
            if (p == null) v.add('unknown place ${it.refId}');
            if (p != null && !p.suits(d.date, r.childAges)) v.add('day $i place not suitable: ${it.refId}');
          case ItemKind.meal:
            final rest = RestaurantCatalog.byId(it.refId);
            if (rest == null) v.add('unknown restaurant ${it.refId}');
            if (rest != null && r.vegetarian && !rest.vegetarianFriendly) v.add('non-vegetarian restaurant ${it.refId}');
            if (it.cost.isKnown) v.add('invented meal price ${it.refId}');
          case ItemKind.listing:
            final l = listings.where((x) => x.id == it.refId).firstOrNull;
            if (l == null) {
              v.add('unknown listing ${it.refId}');
            } else {
              final why = Eligibility.reasonExcluded(l, r, onDate: d.date);
              if (why != null) v.add('ineligible listing ${l.id}: $why');
              if (it.cost.minJod != l.pricePerPersonJod * r.people) v.add('listing price mismatch ${l.id}');
            }
          case ItemKind.leg:
            if (it.cost.isKnown && it.cost.basis == CostBasis.unknown) v.add('leg cost without basis');
        }
        if (it.cost.isKnown && it.cost.basis == CostBasis.unknown) v.add('cost without basis ${it.refId}');
      }
    }
    final budget = r.budgetTotalJod;
    if (budget != null && p.knownCostMin > budget && !p.warnings.any((w) => w.startsWith('Over budget'))) {
      v.add('over budget without disclosure');
    }
    return v;
  }
}
