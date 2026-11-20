import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/demo/demo_mode.dart';
import '../models/passport_models.dart';
import 'passport_catalog.dart';

/// Where passport data comes from.
///
/// The production implementation will call the Supabase function
/// `verify_check_in` from `supabase/migrations/20261119000000_digital_passport.sql`.
/// That migration has NOT been applied, so real accounts use
/// [PendingBackendPassportRepository], which never awards a stamp.
abstract interface class PassportRepository {
  /// Whether visits can be verified right now.
  bool get canVerify;

  Future<List<CollectedStamp>> load();

  /// Verifies a visit and, only if the proof is accepted, adds the stamp.
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code});

  Future<void> saveMemory(String stampId, String? memory);
}

/// Real accounts until the passport backend exists: the passport is shown
/// with every stamp locked, and check-in explains that it is not live yet.
/// Nothing is faked and nothing is stored.
class PendingBackendPassportRepository implements PassportRepository {
  const PendingBackendPassportRepository();

  @override
  bool get canVerify => false;

  @override
  Future<List<CollectedStamp>> load() async => const [];

  @override
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code}) async =>
      const CheckInUnavailable();

  @override
  Future<void> saveMemory(String stampId, String? memory) async {}
}

/// LOCAL DEMO ONLY. Stores the demo explorer's passport on this device so the
/// flow can be walked through end to end. Check-ins are labelled "demo"
/// ([CheckInMethod.demo]) and never reach Supabase.
class DemoPassportRepository implements PassportRepository {
  DemoPassportRepository({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  static String get _key => 'passport_${DemoMode.demoUserId}';

  @override
  bool get canVerify => true;

  @override
  Future<List<CollectedStamp>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => CollectedStamp.fromJson(Map<String, Object?>.from(e as Map)))
          .where((s) => PassportCatalog.stamp(s.stampId) != null)
          .toList();
    } on FormatException {
      return [];
    }
  }

  Future<void> _save(List<CollectedStamp> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode([for (final s in all) s.toJson()]));
  }

  @override
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code}) async {
    final all = await load();
    if (all.any((s) => s.stampId == stampId)) return const CheckInAlreadyCollected();
    final stamp = CollectedStamp(
      stampId: stampId,
      collectedAt: _clock(),
      method: CheckInMethod.demo,
    );
    await _save([...all, stamp]);
    return CheckInCollected(stamp);
  }

  @override
  Future<void> saveMemory(String stampId, String? memory) async {
    final all = await load();
    await _save([
      for (final s in all)
        if (s.stampId == stampId)
          CollectedStamp(
            stampId: s.stampId,
            collectedAt: s.collectedAt,
            method: s.method,
            memory: (memory == null || memory.trim().isEmpty) ? null : memory.trim(),
          )
        else
          s,
    ]);
  }
}

/// Progress of one region page.
@immutable
class RegionProgress {
  const RegionProgress(this.collected, this.total);
  final int collected, total;
  bool get isComplete => total > 0 && collected == total;
  double get fraction => total == 0 ? 0 : collected / total;
}

/// Progress towards one achievement.
@immutable
class AchievementProgress {
  const AchievementProgress(this.achievement, this.value, this.earned);
  final PassportAchievement achievement;
  final int value;
  final bool earned;
}

/// The signed-in traveller's passport, shared by Home and the Passport tab.
class PassportStore extends ChangeNotifier {
  PassportStore._();

  static final PassportStore instance = PassportStore._();

  /// Test hook: replaces the repository chosen for the current account.
  @visibleForTesting
  static PassportRepository? debugRepository;

  PassportRepository get repository =>
      debugRepository ??
      (DemoMode.isActive ? DemoPassportRepository() : const PendingBackendPassportRepository());

  String? _loadedFor;
  Map<String, CollectedStamp> _collected = {};
  bool _loading = false;

  bool get isLoading => _loading;
  bool get canVerify => repository.canVerify;

  static String get _owner => DemoMode.isActive ? 'demo' : (DemoMode.realUserId() ?? 'guest');

  Future<void> ensureLoaded({bool force = false}) async {
    final owner = _owner;
    if (!force && _loadedFor == owner) return;
    _loading = true;
    final list = await repository.load();
    _collected = {for (final s in list) s.stampId: s};
    _loadedFor = owner;
    _loading = false;
    notifyListeners();
  }

  /// Collected stamps, newest first.
  List<CollectedStamp> get collected =>
      _collected.values.toList()..sort((a, b) => b.collectedAt.compareTo(a.collectedAt));

  int get count => _collected.length;
  int get total => PassportCatalog.stamps.length;

  CollectedStamp? collectedFor(String stampId) => _collected[stampId];
  bool isCollected(String stampId) => _collected.containsKey(stampId);

  RegionProgress progress(String regionId) {
    final all = PassportCatalog.stampsIn(regionId);
    return RegionProgress(all.where((s) => isCollected(s.id)).length, all.length);
  }

  int get regionsStarted =>
      PassportCatalog.regions.where((r) => progress(r.id).collected > 0).length;

  /// The calmest useful nudge: the region closest to completion.
  ({PassportRegion region, RegionProgress progress})? get nextMilestone {
    ({PassportRegion region, RegionProgress progress})? best;
    for (final r in PassportCatalog.regions) {
      final p = progress(r.id);
      if (p.collected == 0 || p.isComplete) continue;
      final left = p.total - p.collected;
      if (best == null || left < best.progress.total - best.progress.collected) {
        best = (region: r, progress: p);
      }
    }
    return best;
  }

  List<AchievementProgress> get achievements => [
        for (final a in PassportCatalog.achievements)
          () {
            final value = switch (a.rule) {
              AchievementRule.anyStamp => count,
              AchievementRule.regionComplete =>
                PassportCatalog.regions.where((r) => progress(r.id).isComplete).length,
              AchievementRule.heritage => _themed(StampTheme.heritage),
              AchievementRule.nature => _themed(StampTheme.nature),
              AchievementRule.adventure => _themed(StampTheme.adventure),
              AchievementRule.hidden => _themed(StampTheme.hidden),
            };
            return AchievementProgress(a, value, value >= a.threshold);
          }(),
      ];

  int _themed(StampTheme t) =>
      _collected.keys.where((id) => PassportCatalog.stamp(id)?.theme == t).length;

  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code}) async {
    final result = await repository.checkIn(stampId, method, code: code);
    if (result case CheckInCollected(:final stamp)) {
      _collected = {..._collected, stamp.stampId: stamp};
      notifyListeners();
    }
    return result;
  }

  Future<void> saveMemory(String stampId, String? memory) async {
    final s = _collected[stampId];
    if (s == null) return;
    await repository.saveMemory(stampId, memory);
    final clean = (memory == null || memory.trim().isEmpty) ? null : memory.trim();
    _collected = {
      ..._collected,
      stampId: CollectedStamp(stampId: s.stampId, collectedAt: s.collectedAt, method: s.method, memory: clean),
    };
    notifyListeners();
  }

  @visibleForTesting
  void debugReset() {
    _loadedFor = null;
    _collected = {};
  }
}
