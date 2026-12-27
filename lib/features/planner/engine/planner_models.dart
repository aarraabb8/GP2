import 'package:flutter/foundation.dart';

import '../../food/data/restaurant_catalog.dart' show JordanTown;

/// Interests a traveller can pick in the questionnaire.
enum Interest { history, nature, hiking, food, culture, desert, hiddenGems, beaches, photography, relaxation }

/// Allergens handled as hard constraints.
enum Allergen { nuts, sesame, gluten, dairy, eggs, shellfish }

enum Pace { relaxed, balanced, busy }

extension PaceStops on Pace {
  /// Independent stops per full day (a matched listing replaces several).
  int get stopsPerDay => switch (this) { Pace.relaxed => 2, Pace.balanced => 3, Pace.busy => 4 };
}

/// How trustworthy a number is. Shown to the user next to every cost.
enum CostBasis { listingPrice, publishedFare, tariffEstimate, sourceRange, unknown }

@immutable
class Cost {
  const Cost(this.minJod, this.maxJod, this.basis);
  const Cost.unknown() : minJod = null, maxJod = null, basis = CostBasis.unknown;
  final double? minJod, maxJod;
  final CostBasis basis;
  bool get isKnown => minJod != null;
  Cost times(int n) => isKnown ? Cost(minJod! * n, maxJod! * n, basis) : this;
}

/// How much walking a place asks for. Our reading of the sources.
enum Walk { easy, moderate, hard }

/// A place a traveller can visit independently.
@immutable
class PlannerPlace {
  const PlannerPlace({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.town,
    required this.interests,
    required this.visitMinutesEstimate,
    this.fee = const Cost.unknown(),
    this.lessVisited = false,
    this.highlight = false,
    this.roadMinutes = 0,
    this.walk = Walk.easy,
    this.guideNeeded = false,
    this.closedMonths = const {},
    this.minAge = 0,
  });

  final String id, nameEn, nameAr;
  final JordanTown town;

  /// Editorial classification (not a factual claim) used for matching.
  final Set<Interest> interests;

  /// Estimated time on site, with [roadMinutes] for the way there and back
  /// when it is outside its town. Always labelled as an estimate in the UI.
  final int visitMinutesEstimate;

  /// Entry fee. Unknown unless a source is recorded.
  final Cost fee;
  final bool lessVisited;

  /// One of the sites most visitors come for. Editorial, never paid for.
  final bool highlight;
  final int roadMinutes;
  final Walk walk;

  /// The place is visited only with a guide of the site or the reserve.
  final bool guideNeeded;

  /// Months (1 to 12) when the planner leaves it out, such as the flood season
  /// in the water valleys.
  final Set<int> closedMonths;
  final int minAge;

  /// Children under this age are not sent on hard walks.
  static const hardWalkAge = 10;

  /// Whether this place is a safe choice on [day] for these children.
  bool suits(DateTime day, List<int> childAges) =>
      !closedMonths.contains(day.month) && childAges.every((a) => a >= minAge && (walk != Walk.hard || a >= hardWalkAge));
}

enum ListingType { groupTrip, privateTour, experience }

@immutable
class ListingSession {
  const ListingSession({required this.date, required this.startMinute, required this.seatsLeft});
  final DateTime date;

  /// Minutes after midnight, local time.
  final int startMinute;
  final int seatsLeft;
}

/// A bookable offer published by a provider.
///
/// [commissionBps] is stored for accounting only. The ranker receives a
/// [ListingFeatures] view that does not contain it, so commission cannot
/// influence recommendations.
@immutable
class Listing {
  const Listing({
    required this.id,
    required this.titleEn,
    required this.providerName,
    required this.providerApproved,
    required this.type,
    required this.town,
    required this.interests,
    required this.sessions,
    required this.pricePerPersonJod,
    required this.durationMinutes,
    this.minAge = 0,
    this.cannotAccommodate,
    this.commissionBps = 0,
    this.isDemo = false,
  });

  final String id, titleEn, providerName;

  /// True only after a JordanSide admin approved the provider's documents.
  final bool providerApproved;
  final ListingType type;
  final JordanTown town;
  final Set<Interest> interests;
  final List<ListingSession> sessions;
  final double pricePerPersonJod;
  final int durationMinutes;
  final int minAge;

  /// Allergens the organizer says they cannot accommodate.
  /// `null` = the organizer has not declared anything (unknown).
  final Set<Allergen>? cannotAccommodate;
  final int commissionBps;
  final bool isDemo;
}

/// What the ranker is allowed to see about a listing. No commission.
@immutable
class ListingFeatures {
  ListingFeatures.of(Listing l)
      : id = l.id,
        interests = l.interests,
        town = l.town,
        pricePerPersonJod = l.pricePerPersonJod;
  final String id;
  final Set<Interest> interests;
  final JordanTown town;
  final double pricePerPersonJod;
}

@immutable
class TripRequest {
  const TripRequest({
    required this.startDate,
    required this.days,
    required this.arrival,
    this.adults = 1,
    this.childAges = const [],
    this.interests = const {},
    this.budgetTotalJod,
    this.allergies = const {},
    this.vegetarian = false,
    this.pace = Pace.balanced,
    this.maxDriveMinutesPerDay = 300,
    this.wantsLocalTrips = true,
    this.mustInclude = const {},
  });

  final DateTime startDate;
  final int days;
  final JordanTown arrival;
  final int adults;
  final List<int> childAges;
  final Set<Interest> interests;
  final double? budgetTotalJod;
  final Set<Allergen> allergies;
  final bool vegetarian;
  final Pace pace;
  final int maxDriveMinutesPerDay;
  final bool wantsLocalTrips;

  /// Towns the traveller insists on.
  final Set<JordanTown> mustInclude;

  int get people => adults + childAges.length;
}

enum ItemKind { leg, place, listing, meal }

@immutable
class PlanItem {
  const PlanItem({
    required this.kind,
    required this.refId,
    required this.titleEn,
    required this.startMinute,
    required this.endMinute,
    this.cost = const Cost.unknown(),
    this.note,
  });

  final ItemKind kind;

  /// Catalogue id: place id, listing id, restaurant id, or `leg:from>to`.
  final String refId;
  final String titleEn;
  final int startMinute, endMinute;
  final Cost cost;
  final String? note;
}

@immutable
class PlanDay {
  const PlanDay({required this.date, required this.town, required this.items, this.driveMinutes = 0});
  final DateTime date;
  final JordanTown town;
  final List<PlanItem> items;
  final int driveMinutes;
}

@immutable
class ListingMatch {
  const ListingMatch({required this.listingId, required this.score, required this.reasons, required this.includedInPlan});
  final String listingId;
  final double score;
  final List<String> reasons;
  final bool includedInPlan;
}

@immutable
class Plan {
  const Plan({
    required this.days,
    required this.matches,
    required this.knownCostMin,
    required this.knownCostMax,
    required this.warnings,
    required this.unverified,
  });

  final List<PlanDay> days;
  final List<ListingMatch> matches;

  /// Sum of costs whose basis is known (listing prices, fares, estimates).
  final double knownCostMin, knownCostMax;
  final List<String> warnings;

  /// Things the plan could not price or verify (entry fees, meals, hotels…).
  final List<String> unverified;

  Iterable<PlanItem> get items => days.expand((d) => d.items);
}
