import 'package:flutter/material.dart';

part 'passport_catalog.g.dart';

/// What kind of place a stamp belongs to; drives the optional achievements.
enum StampTheme { heritage, nature, adventure, hidden }

/// How an achievement is earned.
enum AchievementRule { anyStamp, regionComplete, heritage, nature, adventure, hidden }

/// One passport page: a governorate or curated destination cluster.
@immutable
class PassportRegion {
  const PassportRegion({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.inkLight,
    required this.inkDark,
  });

  final String id, nameEn, nameAr;

  /// Region ink in light / dark mode (Figma passport/ink-* variables).
  final Color inkLight, inkDark;

  Color ink(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? inkDark : inkLight;

  String name(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? nameAr : nameEn;
}

/// A collectible destination stamp. [id] also selects its illustration.
@immutable
class PassportStamp {
  const PassportStamp({
    required this.id,
    required this.regionId,
    required this.nameEn,
    required this.nameAr,
    required this.theme,
    this.placeId,
  });

  final String id, regionId, nameEn, nameAr;
  final StampTheme theme;

  /// Matching place in the app's place data, when there is one.
  final String? placeId;

  String name(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? nameAr : nameEn;
}

/// Optional extra reward. Never required for destination stamps.
@immutable
class PassportAchievement {
  const PassportAchievement({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.rule,
    required this.threshold,
  });

  final String id, nameEn, nameAr;
  final AchievementRule rule;
  final int threshold;

  String name(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? nameAr : nameEn;
}

/// Static catalog of regions, stamps and achievements.
///
/// This is product content, not user data. It mirrors the seed rows in
/// `supabase/migrations/20261119000000_digital_passport.sql`; once that
/// migration is applied the catalog can be read from the `destinations` and
/// `stamps` tables instead.
abstract final class PassportCatalog {
  static List<PassportRegion> get regions => _regions;
  static List<PassportStamp> get stamps => _stamps;
  static List<PassportAchievement> get achievements => _achievements;

  static PassportRegion region(String id) => _regions.firstWhere((r) => r.id == id);
  static PassportStamp? stamp(String id) {
    for (final s in _stamps) {
      if (s.id == id) return s;
    }
    return null;
  }

  static List<PassportStamp> stampsIn(String regionId) =>
      _stamps.where((s) => s.regionId == regionId).toList();
}
