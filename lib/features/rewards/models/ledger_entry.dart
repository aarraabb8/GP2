import 'package:flutter/foundation.dart';

/// Why a line is in the points history.
enum PointKind { groupTrip, privateGuide, ride, activity, stamp, firstInRegion, regionComplete, challenge, experience, spent, correction }

/// Points for finished and checked activities (approved 22 Dec 2026). Stamp,
/// region and challenge values are in `PointRules` and `PassportChallenges`.
///
/// Screens never show these numbers before the activity is completed.
abstract final class CompletionPoints {
  static const int groupTrip = 100, privateGuide = 150, ride = 50, activity = 50, experience = 30;
}

/// One line of the points history. Lines are only ever added: a mistake is
/// fixed with a new [PointKind.correction] line, never by editing.
@immutable
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.kind,
    required this.points,
    required this.at,
    required this.titleEn,
    required this.titleAr,
  });

  /// Names the activity (e.g. `ride:<id>`), so one activity can never be
  /// counted twice.
  final String id;
  final PointKind kind;

  /// Negative for spending and for corrections that remove points.
  final int points;
  final DateTime at;
  final String titleEn, titleAr;

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'points': points,
        'at': at.toUtc().toIso8601String(),
        'title_en': titleEn,
        'title_ar': titleAr,
      };

  static LedgerEntry fromJson(Map<String, Object?> j) => LedgerEntry(
        id: j['id']! as String,
        kind: PointKind.values.byName(j['kind']! as String),
        points: (j['points']! as num).toInt(),
        at: DateTime.parse(j['at']! as String).toLocal(),
        titleEn: j['title_en']! as String,
        titleAr: j['title_ar']! as String,
      );
}

/// Points that can be spent now: every line added up.
int ledgerBalance(Iterable<LedgerEntry> entries) => entries.fold(0, (sum, e) => sum + e.points);

/// Everything ever earned. Spending does not lower it, corrections do.
int ledgerLifetime(Iterable<LedgerEntry> entries) =>
    entries.where((e) => e.kind != PointKind.spent).fold(0, (sum, e) => sum + e.points);
