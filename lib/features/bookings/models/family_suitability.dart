import 'package:flutter/foundation.dart';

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
  });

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
      );

  Map<String, Object?> toJson() => {
        'children_allowed': childrenAllowed,
        'family_friendly': familyFriendly,
        'minimum_age': minimumAge,
        'recommended_min_age': recommendedMinAge,
        'recommended_max_age': recommendedMaxAge,
        'safety_note': safetyNote,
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
