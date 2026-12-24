import 'package:flutter/foundation.dart';

import '../data/passport_catalog.dart';
import '../models/passport_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Passport progression: points, levels and challenges.
//
// Values approved by the owner on 22 Dec 2026 (docs/handoff/DECISIONS.md).
//
// Everything here is DERIVED from verified stamps. Nothing is stored, so the
// points can never drift from the stamps they come from. The production
// version will compute the same ledger on the server (a points_ledger table
// written by the verification function). Until then this is a PREVIEW
// calculated on the device, and the UI says so.
// ─────────────────────────────────────────────────────────────────────────────

/// Point values for passport activity.
abstract final class PointRules {
  /// First verified visit to a destination.
  static const int stamp = 10;

  /// First verified stamp in a region (passport page).
  static const int firstInRegion = 10;


  /// Every stamp of one region collected.
  static const int regionComplete = 15;
}

/// Why points were awarded.
enum PointSource { stamp, firstInRegion, regionComplete, challenge }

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

  /// Stamp id, region id or challenge id, depending on [source].
  final String refId;

  /// Waiting for server verification. Never counts towards the level.
  final bool pending;
}

/// A level. Levels follow the lifetime total and never go down: spending
/// points lowers the balance, not the lifetime total.
@immutable
class ExplorerLevel {
  const ExplorerLevel(this.number, this.minPoints, this.nameEn, this.nameAr, this.perks);

  final int number, minPoints;
  final String nameEn, nameAr;

  /// What the level opens, as (English, Arabic) pairs.
  final List<(String, String)> perks;
}

abstract final class ExplorerLevels {
  static const List<ExplorerLevel> all = [
    ExplorerLevel(1, 0, 'Bronze', 'برونزي', [
      ('Ride and delivery codes', 'أكواد مشاوير وتوصيل'),
      ('Restaurant discounts', 'خصومات مطاعم'),
    ]),
    ExplorerLevel(2, 300, 'Silver', 'فضي', [
      ('Trip discounts and gifts', 'خصومات رحلات وهدايا'),
      ('Silver badge on your passport', 'شارة فضية على جوازك'),
    ]),
    ExplorerLevel(3, 800, 'Gold', 'ذهبي', [
      ('All rewards', 'كل المكافآت'),
      ('See new group trips a day early', 'بتشوف الرحلات الجديدة قبل بيوم'),
      ('Gold passport cover', 'غلاف جواز ذهبي'),
    ]),
  ];

  static ExplorerLevel forPoints(int points) => all.lastWhere((l) => points >= l.minPoints);

  /// The level after [level], or null at the top.
  static ExplorerLevel? next(ExplorerLevel level) => level.number < all.length ? all[level.number] : null;
}

/// Level of a lifetime total and the way to the next one.
@immutable
class LevelProgress {
  const LevelProgress(this.points);
  final int points;

  ExplorerLevel get level => ExplorerLevels.forPoints(points);
  ExplorerLevel? get next => ExplorerLevels.next(level);

  /// Points still needed for the next level (0 at the top).
  int get toNext => next == null ? 0 : next!.minPoints - points;

  /// Progress inside the current level, 0–1 (1 at the top).
  double get fraction {
    final n = next;
    if (n == null) return 1;
    return ((points - level.minPoints) / (n.minPoints - level.minPoints)).clamp(0, 1).toDouble();
  }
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
  static PassportChallenge? byId(String id) => starter.where((c) => c.id == id).firstOrNull;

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

  LevelProgress get levelProgress => LevelProgress(points);
  ExplorerLevel get level => levelProgress.level;
  ExplorerLevel? get nextLevel => levelProgress.next;
  int get toNextLevel => levelProgress.toNext;
  double get levelFraction => levelProgress.fraction;

  List<ChallengeProgress> get activeChallenges => challenges.where((c) => !c.completed).toList();
  List<ChallengeProgress> get completedChallenges => challenges.where((c) => c.completed).toList();
}

/// Builds the points ledger from verified stamps (in any order) and the ids
/// of stamps whose visits are still waiting for server verification.
///
/// Rules: one award per stamp, region, region completion and challenge for
/// the account's lifetime. Pending visits never count: everything is decided
/// when the visit becomes official.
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
    kinds.add(stamp.theme);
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
