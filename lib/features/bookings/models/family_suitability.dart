import 'package:flutter/foundation.dart';

/// What people meet on a trip. The guide ticks what is true; the screens show
/// it as the reason why the trip suits children or not.
///
/// [suggestedAge] is our own suggestion to the guide, never a rule: the guide
/// decides. Null for the things that make a trip easier with children.
enum TripTrait {
  longWalk('long_walk', 8),
  stairs('stairs', 6),
  highEdges('high_edges', 10),
  water('water', 12),
  dark('dark', 6),
  nightOut('night_out', 4),
  bumpyRide('bumpy_ride', 4),
  pushchair('pushchair', null),
  playSpace('play_space', null),
  toilets('toilets', null);

  const TripTrait(this.key, this.suggestedAge);

  /// The name in the saved data.
  final String key;
  final int? suggestedAge;

  bool get helps => suggestedAge == null;

  static TripTrait? byKey(Object? key) {
    for (final t in values) {
      if (t.key == key) return t;
    }
    return null;
  }

  /// The age we suggest for a trip with [traits], and the trait behind it.
  static (int age, TripTrait? because) suggest(Iterable<TripTrait> traits) {
    (int, TripTrait?) best = (0, null);
    for (final t in traits) {
      final a = t.suggestedAge;
      if (a != null && a > best.$1) best = (a, t);
    }
    return best;
  }
}

/// Who a trip suits. Set by the guide when publishing a trip.
@immutable
class FamilySuitability {
  const FamilySuitability({
    required this.childrenAllowed,
    required this.familyFriendly,
    this.minimumAge,
    this.recommendedMinAge,
    this.recommendedMaxAge,
    this.safetyNote,
    this.traits = const {},
  });

  /// What a guide decides in the trip form: [adultsOnly], or children from
  /// [fromAge] (0 is every age), because of [traits].
  factory FamilySuitability.decided({
    required bool adultsOnly,
    int fromAge = 0,
    Set<TripTrait> traits = const {},
    String? safetyNote,
  }) =>
      FamilySuitability(
        childrenAllowed: !adultsOnly,
        familyFriendly: !adultsOnly && fromAge <= 8,
        minimumAge: adultsOnly ? 18 : (fromAge > 0 ? fromAge : null),
        safetyNote: safetyNote,
        traits: traits,
      );

  /// What the trip is like, chosen by the guide. Empty on older trips.
  final Set<TripTrait> traits;

  final bool childrenAllowed;
  final bool familyFriendly;

  /// Youngest age allowed, if any.
  final int? minimumAge;

  /// Recommended age range, either end may be open.
  final int? recommendedMinAge;
  final int? recommendedMaxAge;

  /// Special restrictions and safety notes, shown as written by the guide.
  final String? safetyNote;

  /// "8–65", "8+", "up to 12" or null.
  String? get ageRange {
    final lo = recommendedMinAge, hi = recommendedMaxAge;
    if (lo != null && hi != null) return '$lo–$hi';
    if (lo != null) return '$lo+';
    if (hi != null) return '0–$hi';
    return null;
  }

  /// Whether a child of [age] may join.
  bool allowsAge(int age) {
    if (age < 18 && !childrenAllowed) return false;
    final min = minimumAge;
    return min == null || age >= min;
  }

  factory FamilySuitability.fromJson(Map<String, Object?> j) => FamilySuitability(
        childrenAllowed: j['children_allowed'] as bool? ?? false,
        familyFriendly: j['family_friendly'] as bool? ?? false,
        minimumAge: (j['minimum_age'] as num?)?.toInt(),
        recommendedMinAge: (j['recommended_min_age'] as num?)?.toInt(),
        recommendedMaxAge: (j['recommended_max_age'] as num?)?.toInt(),
        safetyNote: j['safety_note'] as String?,
        traits: {for (final t in (j['traits'] as List? ?? const [])) ?TripTrait.byKey(t)},
      );

  Map<String, Object?> toJson() => {
        'children_allowed': childrenAllowed,
        'family_friendly': familyFriendly,
        'minimum_age': minimumAge,
        'recommended_min_age': recommendedMinAge,
        'recommended_max_age': recommendedMaxAge,
        'safety_note': safetyNote,
        if (traits.isNotEmpty) 'traits': [for (final t in traits) t.key],
      };
}

/// Family filters on trip lists.
@immutable
class FamilyFilter {
  const FamilyFilter({this.familyFriendlyOnly = false, this.childrenAllowedOnly = false, this.childAge});

  static const none = FamilyFilter();

  final bool familyFriendlyOnly;
  final bool childrenAllowedOnly;

  /// Show only trips a child of this age may join.
  final int? childAge;

  bool get isActive => familyFriendlyOnly || childrenAllowedOnly || childAge != null;

  bool matches(FamilySuitability s) {
    if (familyFriendlyOnly && !s.familyFriendly) return false;
    if (childrenAllowedOnly && !s.childrenAllowed) return false;
    final age = childAge;
    if (age != null && !s.allowsAge(age)) return false;
    return true;
  }
}
