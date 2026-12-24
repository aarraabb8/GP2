import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../missions/models/mission_visit.dart';
import '../../missions/services/mission_visit_store.dart';
import '../models/passport_models.dart';
import '../progress/passport_progress.dart';
import 'passport_catalog.dart';
import 'supabase_passport_repository.dart';

/// Where passport data comes from.
///
/// Signed-in users get [SupabasePassportRepository], where the server function
/// `verify_check_in` decides. Guests get [PendingBackendPassportRepository],
/// which never awards a stamp.
abstract interface class PassportRepository {
  /// Whether visits can be verified right now.
  bool get canVerify;

  Future<List<CollectedStamp>> load();

  /// Verifies a visit and, only if the proof is accepted, adds the stamp.
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code});

  Future<void> saveMemory(String stampId, String? memory);
}

/// Guests, and builds without a server: the passport is shown with every
/// stamp locked, and check-in asks the traveller to sign in.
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

  /// Sample visits for demos. Dates are spread over the last weeks so the
  /// history and challenges read naturally: two challenges completed and one
  /// in progress.
  static const List<String> sampleStampIds = [
    'amman-citadel',
    'roman-theatre',
    'oval-plaza',
    'hadrians-arch',
    'treasury',
    'ajloun-forest',
  ];

  /// Replaces the demo passport with [sampleStampIds]. Demo only.
  Future<List<CollectedStamp>> seedSample() async {
    final now = _clock();
    final list = [
      for (var i = 0; i < sampleStampIds.length; i++)
        CollectedStamp(
          stampId: sampleStampIds[i],
          collectedAt: now.subtract(Duration(days: 3 * (sampleStampIds.length - i))),
          method: CheckInMethod.demo,
        ),
    ];
    await _save(list);
    return list;
  }

  /// Empties the demo passport. Demo only.
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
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
  PassportStore._() {
    // Mission visits change on capture and when the server decides.
    MissionVisitStore.instance.addListener(notifyListeners);
  }

  static final PassportStore instance = PassportStore._();

  /// Test hook: replaces the repository chosen for the current account.
  @visibleForTesting
  static PassportRepository? debugRepository;

  PassportRepository get repository =>
      debugRepository ??
      (DemoMode.isActive
          ? DemoPassportRepository(clock: DemoClock.now)
          : Backend.isSignedIn
              ? SupabasePassportRepository()
              : const PendingBackendPassportRepository());

  String? _loadedFor;
  Map<String, CollectedStamp> _collected = {};
  bool _loading = false, _loadFailed = false;

  bool get isLoading => _loading;

  /// The stamps could not be read from the server. They are tried again the
  /// next time a page asks for them.
  bool get loadFailed => _loadFailed;
  bool get canVerify => repository.canVerify;

  static String get _owner => DemoMode.isActive ? 'demo' : (DemoMode.currentUserId() ?? 'guest');

  /// Account key used for per-account local state (e.g. seen celebrations).
  static String get ownerKey => _owner;

  Future<void> ensureLoaded({bool force = false}) async {
    final owner = _owner;
    if (!force && _loadedFor == owner) return;
    _loading = true;
    try {
      final list = await repository.load();
      _collected = {for (final s in list) s.stampId: s};
      _loadedFor = owner;
      _loadFailed = false;
    } on BackendFailure {
      // Never show one account's stamps to another.
      if (_loadedFor != owner) _collected = {};
      _loadedFor = null;
      _loadFailed = true;
    }
    _loading = false;
    notifyListeners();
  }

  /// Stamps made official by the server through a photo mission. The
  /// client only mirrors the server's decision; it never sets it.
  Map<String, CollectedStamp> get _missionOfficial {
    final out = <String, CollectedStamp>{};
    try {
      for (final v in MissionVisitStore.instance.visits) {
        if (v.verification != VerificationState.official) continue;
        if (PassportCatalog.stamp(v.stampId) == null) continue;
        out.putIfAbsent(
          v.stampId,
          () => CollectedStamp(
            stampId: v.stampId,
            collectedAt: (v.verifiedAt ?? v.capturedAt).toLocal(),
            method: CheckInMethod.photoMission,
          ),
        );
      }
    } catch (_) {
      // Mission store not available (e.g. some widget tests).
    }
    return out;
  }

  Map<String, CollectedStamp> get _all => {..._missionOfficial, ..._collected};

  /// Mission status for a stamp that is not otherwise collected
  /// (pending / rejected / official), or null when there is no visit.
  MissionStampStatus? missionStatus(String stampId) {
    try {
      return MissionVisitStore.instance.visitForStamp(stampId)?.stampStatus;
    } catch (_) {
      return null;
    }
  }

  /// Stamps whose mission visit is still waiting for the server.
  List<String> get pendingStampIds {
    try {
      return [
        for (final v in MissionVisitStore.instance.visits)
          if (v.stampStatus == MissionStampStatus.pending && !isCollected(v.stampId)) v.stampId,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Points, level and challenges derived from verified stamps (PREVIEW,
  /// calculated on the device until the points service exists).
  ProgressSnapshot get progressSnapshot =>
      computeProgress(verified: _all.values, pendingStampIds: pendingStampIds);

  /// Collected stamps, newest first.
  List<CollectedStamp> get collected =>
      _all.values.toList()..sort((a, b) => b.collectedAt.compareTo(a.collectedAt));

  int get count => _all.length;
  int get total => PassportCatalog.stamps.length;

  CollectedStamp? collectedFor(String stampId) => _all[stampId];
  bool isCollected(String stampId) => _all.containsKey(stampId);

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
      _all.keys.where((id) => PassportCatalog.stamp(id)?.theme == t).length;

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

  /// Whether the demo passport tools (sample data, reset) are available.
  bool get canUseDemoTools => DemoMode.isActive && repository is DemoPassportRepository;

  /// Whether points, levels and challenges are shown. Demo accounts always;
  /// real accounts only once they have a verified stamp.
  bool get showsProgress => DemoMode.isActive || count > 0;

  /// DEMO ONLY: fills the demo passport with sample visits.
  Future<void> loadDemoSample() async {
    final repo = repository;
    if (!DemoMode.isActive || repo is! DemoPassportRepository) return;
    final list = await repo.seedSample();
    _collected = {for (final s in list) s.stampId: s};
    notifyListeners();
  }

  /// DEMO ONLY: empties the demo passport.
  Future<void> resetDemo() async {
    final repo = repository;
    if (!DemoMode.isActive || repo is! DemoPassportRepository) return;
    await repo.reset();
    _collected = {};
    notifyListeners();
  }

  @visibleForTesting
  void debugReset() {
    _loadedFor = null;
    _collected = {};
  }
}
