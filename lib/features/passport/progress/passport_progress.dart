import 'package:flutter/foundation.dart';

import '../data/passport_catalog.dart';
import '../models/passport_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Passport progression: points, levels and challenges.
//
// PROPOSED values from `claude/product-audit-ia-passport-2026-12-01.md` (§G,
// §H, §J). They are not final business decisions.
//
// Everything here is DERIVED from verified stamps. Nothing is stored, so the
// points can never drift from the stamps they come from. The production
// version will compute the same ledger on the server (a points_ledger table
// written by the verification function). Until then this is a PREVIEW
// calculated on the device, and the UI says so.
// ─────────────────────────────────────────────────────────────────────────────

/// Point values (PROPOSED).
abstract final class PointRules {
  /// First verified visit to a destination.
  static const int stamp = 10;

  /// First verified stamp in a region (passport page).
  static const int firstInRegion = 10;

  /// First verified stamp of a kind (heritage, nature, adventure, hidden gem).
  static const int firstOfKind = 5;

  /// Every stamp of one region collected.
  static const int regionComplete = 15;
}

/// Why points were awarded.
enum PointSource { stamp, firstInRegion, firstOfKind, regionComplete, challenge }

/// One line in the points history.
@immutable
class PointEntry {
  const PointEntry({
    required this.source,
    required this.points,
    required this.at,
    required this.refId,
    this.pending = false,
  });

  final PointSource source;
  final int points;
  final DateTime at;

  /// Stamp id, region id, theme name or challenge id, depending on [source].
  final String refId;

  /// Waiting for server verification. Never counts towards the level.
  final bool pending;
}

/// A level (PROPOSED). Levels come from verified lifetime points and never
/// go down; points are never spent.
@immutable
class ExplorerLevel {
  const ExplorerLevel(this.number, this.minPoints, this.nameEn, this.nameAr, this.perkEn, this.perkAr);

  final int number, minPoints;
  final String nameEn, nameAr;

  /// What the level is meant to unlock. Perks are PLANNED: none is live yet.
  final String perkEn, perkAr;
}

abstract final class ExplorerLevels {
  static const List<ExplorerLevel> all = [
    ExplorerLevel(1, 0, 'Visitor', 'زائر', 'Your passport', 'جواز سفرك'),
    ExplorerLevel(2, 50, 'Traveller', 'مسافر', 'Choose your passport seal colour', 'اختيار لون ختم الجواز'),
    ExplorerLevel(3, 150, 'Explorer', 'مستكشف', 'Explorer badge on your profile', 'شارة مستكشف في ملفك'),
    ExplorerLevel(4, 300, 'Pathfinder', 'رحّالة', 'Early access to new collections and challenges', 'وصول مبكر إلى المجموعات والتحديات الجديدة'),
    ExplorerLevel(5, 500, 'Storyteller', 'راوي', 'Priority review of your place suggestions', 'أولوية في مراجعة اقتراحاتك للأماكن'),
    ExplorerLevel(6, 800, 'Ambassador', 'سفير', 'Ambassador badge and passport cover', 'شارة السفير وغلاف خاص للجواز'),
  ];

  static ExplorerLevel forPoints(int points) => all.lastWhere((l) => points >= l.minPoints);

  /// The level after [level], or null at the top.
  static ExplorerLevel? next(ExplorerLevel level) => level.number < all.length ? all[level.number] : null;
}

/// What a challenge counts.
enum ChallengeRule {
  /// Verified stamps anywhere.
  stamps,

  /// Different regions with at least one verified stamp.
  regions,

  /// Different kinds of place (StampTheme) with at least one verified stamp.
  kinds,
}

/// A challenge (PROPOSED). The three starter challenges have no deadline.
/// Seasonal challenges come in a later phase and need server configuration.
@immutable
class PassportChallenge {
  const PassportChallenge({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.goalEn,
    required this.goalAr,
    required this.rule,
    required this.target,
    required this.points,
  });

  final String id, nameEn, nameAr, goalEn, goalAr;
  final ChallengeRule rule;
  final int target, points;
}

abstract final class PassportChallenges {
  static const List<PassportChallenge> starter = [
    PassportChallenge(
      id: 'first-steps',
      nameEn: 'First steps',
      nameAr: 'الخطوات الأولى',
      goalEn: 'Collect 2 verified stamps anywhere in Jordan.',
      goalAr: 'اجمع ختمين مؤكَّدين في أي مكان في الأردن.',
      rule: ChallengeRule.stamps,
      target: 2,
      points: 20,
    ),
    PassportChallenge(
      id: 'beyond-one-city',
      nameEn: 'Beyond one city',
      nameAr: 'أبعد من مدينة واحدة',
      goalEn: 'Collect stamps in 3 different regions.',
      goalAr: 'اجمع أختامًا في 3 مناطق مختلفة.',
      rule: ChallengeRule.regions,
      target: 3,
      points: 30,
    ),
    PassportChallenge(
      id: 'many-sides',
      nameEn: 'Many sides of Jordan',
      nameAr: 'وجوه الأردن المتعددة',
      goalEn: 'Collect stamps of 3 different kinds: heritage, nature, adventure or hidden gem.',
      goalAr: 'اجمع أختامًا من 3 أنواع مختلفة: تراث أو طبيعة أو مغامرة أو جوهرة خفية.',
      rule: ChallengeRule.kinds,
      target: 3,
      points: 30,
    ),
  ];
}

/// Progress on one challenge.
@immutable
class ChallengeProgress {
  const ChallengeProgress({
    required this.challenge,
    required this.value,
    required this.pendingValue,
    this.completedAt,
  });

  final PassportChallenge challenge;

  /// Counted from verified stamps only.
  final int value;

  /// What [value] would be if every pending visit were verified.
  final int pendingValue;
  final DateTime? completedAt;

  bool get completed => completedAt != null;
  double get fraction => (value / challenge.target).clamp(0, 1).toDouble();
}

/// Everything the Passport needs to show progress.
@immutable
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.verifiedEntries,
    required this.pendingEntries,
    required this.challenges,
  });

  /// Newest first.
  final List<PointEntry> verifiedEntries;
  final List<PointEntry> pendingEntries;
  final List<ChallengeProgress> challenges;

  int get points => verifiedEntries.fold(0, (sum, e) => sum + e.points);
  int get pendingPoints => pendingEntries.fold(0, (sum, e) => sum + e.points);

  ExplorerLevel get level => ExplorerLevels.forPoints(points);
  ExplorerLevel? get nextLevel => ExplorerLevels.next(level);

  /// Points still needed for the next level (0 at the top).
  int get toNextLevel => nextLevel == null ? 0 : nextLevel!.minPoints - points;

  /// Progress inside the current level, 0–1 (1 at the top).
  double get levelFraction {
    final n = nextLevel;
    if (n == null) return 1;
    return ((points - level.minPoints) / (n.minPoints - level.minPoints)).clamp(0, 1).toDouble();
  }

  List<ChallengeProgress> get activeChallenges => challenges.where((c) => !c.completed).toList();
  List<ChallengeProgress> get completedChallenges => challenges.where((c) => c.completed).toList();
}

/// Builds the points ledger from verified stamps (in any order) and the ids
/// of stamps whose visits are still waiting for server verification.
///
/// Rules: one award per stamp, region, kind, region completion and challenge
/// for the account's lifetime. Pending visits only show as "+10 pending":
/// bonuses are decided when the visit becomes official.
ProgressSnapshot computeProgress({
  required Iterable<CollectedStamp> verified,
  Iterable<String> pendingStampIds = const [],
  List<PassportChallenge> challenges = PassportChallenges.starter,
}) {
  final ordered = verified.where((s) => PassportCatalog.stamp(s.stampId) != null).toList()
    ..sort((a, b) => a.collectedAt.compareTo(b.collectedAt));

  final entries = <PointEntry>[];
  final seen = <String>{};
  final regions = <String>{};
  final kinds = <StampTheme>{};
  final perRegion = <String, int>{};
  final completedAt = <String, DateTime>{};

  int valueOf(ChallengeRule rule) => switch (rule) {
        ChallengeRule.stamps => seen.length,
        ChallengeRule.regions => regions.length,
        ChallengeRule.kinds => kinds.length,
      };

  for (final s in ordered) {
    if (!seen.add(s.stampId)) continue; // one award per stamp
    final stamp = PassportCatalog.stamp(s.stampId)!;
    final at = s.collectedAt;
    entries.add(PointEntry(source: PointSource.stamp, points: PointRules.stamp, at: at, refId: stamp.id));
    if (regions.add(stamp.regionId)) {
      entries.add(PointEntry(source: PointSource.firstInRegion, points: PointRules.firstInRegion, at: at, refId: stamp.regionId));
    }
    if (kinds.add(stamp.theme)) {
      entries.add(PointEntry(source: PointSource.firstOfKind, points: PointRules.firstOfKind, at: at, refId: stamp.theme.name));
    }
    final count = (perRegion[stamp.regionId] ?? 0) + 1;
    perRegion[stamp.regionId] = count;
    if (count == PassportCatalog.stampsIn(stamp.regionId).length) {
      entries.add(PointEntry(source: PointSource.regionComplete, points: PointRules.regionComplete, at: at, refId: stamp.regionId));
    }
    for (final c in challenges) {
      if (completedAt.containsKey(c.id)) continue;
      if (valueOf(c.rule) >= c.target) {
        completedAt[c.id] = at;
        entries.add(PointEntry(source: PointSource.challenge, points: c.points, at: at, refId: c.id));
      }
    }
  }

  // Pending visits: shown, never counted.
  final pendingIds = pendingStampIds.where((id) => !seen.contains(id) && PassportCatalog.stamp(id) != null).toSet();
  final now = DateTime.now();
  final pending = [
    for (final id in pendingIds) PointEntry(source: PointSource.stamp, points: PointRules.stamp, at: now, refId: id, pending: true),
  ];

  // What challenges would reach if pending visits were verified.
  final pRegions = {...regions, for (final id in pendingIds) PassportCatalog.stamp(id)!.regionId};
  final pKinds = {...kinds, for (final id in pendingIds) PassportCatalog.stamp(id)!.theme};
  int pendingValueOf(ChallengeRule rule) => switch (rule) {
        ChallengeRule.stamps => seen.length + pendingIds.length,
        ChallengeRule.regions => pRegions.length,
        ChallengeRule.kinds => pKinds.length,
      };

  return ProgressSnapshot(
    verifiedEntries: entries.reversed.toList(),
    pendingEntries: pending,
    challenges: [
      for (final c in challenges)
        ChallengeProgress(
          challenge: c,
          value: valueOf(c.rule).clamp(0, c.target),
          pendingValue: pendingValueOf(c.rule).clamp(0, c.target),
          completedAt: completedAt[c.id],
        ),
    ],
  );
}
