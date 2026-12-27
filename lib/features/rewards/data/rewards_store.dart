import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';
import '../../../core/data/live_service.dart';
import '../../../core/demo/demo_box.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/booking.dart';
import '../../passport/data/experience_store.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/data/passport_repository.dart';
import '../../passport/progress/passport_progress.dart';
import '../../transport/data/ride_store.dart';
import '../../transport/models/ride.dart';
import '../models/ledger_entry.dart';
import '../models/reward.dart';

/// Why a reward could not be taken.
enum TakeResult { taken, notEnough, levelTooLow, unavailable }

/// Points, balance and vouchers.
///
/// For a signed-in user the server calculates every line ([live]) and checks
/// the balance before a reward is taken. Guests have no points. Without the
/// server function [available] is false and there are samples to look at.
///
/// In the demo nothing can hand out points directly: [sync] looks for
/// activities that are completed AND checked and adds one line for each.
class RewardsStore extends ChangeNotifier with LiveService {
  RewardsStore._() {
    BookingStore.instance.addListener(_onSourceChanged);
    RideStore.instance.addListener(_onSourceChanged);
    PassportStore.instance.addListener(_onSourceChanged);
    ExperienceStore.instance.addListener(_onSourceChanged);
  }

  static final RewardsStore instance = RewardsStore._();
  static const _box = 'rewards_v2';

  List<LedgerEntry> _entries = const [];
  List<Voucher> _vouchers = const [];
  bool _loaded = false;

  // From the server.
  List<Reward> _rewards = const [];
  Map<String, Reward> _taken = const {};

  /// True when this person has a balance: the demo, or a signed-in account.
  bool get available => DemoMode.isActive || (live && signedIn && isOwner);
  bool get isLoaded => available && (live || _loaded);

  /// The rewards that can be taken now, or the samples when nothing is real.
  List<Reward> get catalog => live ? _rewards : (DemoMode.isActive || phase == ServicePhase.preview ? RewardCatalog.all : const []);
  Reward? reward(String id) => live ? _taken[id] ?? _rewards.where((r) => r.id == id).firstOrNull : RewardCatalog.byId(id);

  /// Newest first.
  List<LedgerEntry> get entries =>
      available ? ([..._entries]..sort((a, b) => b.at.compareTo(a.at))) : const [];
  List<Voucher> get vouchers => available ? _vouchers : const [];

  int get balance => available ? ledgerBalance(_entries) : 0;
  int get lifetime => available ? ledgerLifetime(_entries) : 0;
  LevelProgress get level => LevelProgress(lifetime);

  /// The line of one activity (e.g. `trip:<booking id>`), or null.
  LedgerEntry? entryFor(String id) => available ? _entries.where((e) => e.id == id).firstOrNull : null;

  bool owns(String rewardId) => vouchers.any((v) => v.rewardId == rewardId);
  List<Voucher> get ready => [for (final v in vouchers) if (v.isReady(DemoClock.now())) v];

  Future<void> _again() => loadLive(_read, fresh: true);

  Future<void> _read() async {
    // A guest has no balance. The answer still tells whether points work.
    if (!signedIn) {
      try {
        await callServer('my_points');
      } on BackendFailure catch (e) {
        if (e.issue != BackendIssue.notAllowed && e.issue != BackendIssue.signedOut) rethrow;
      }
      _entries = const [];
      _vouchers = const [];
      _rewards = const [];
      return;
    }
    final j = Map<String, Object?>.from(await callServer('my_points') as Map);
    final taken = <String, Reward>{};
    _vouchers = [
      for (final v in jsonRows(j['vouchers']))
        () {
          final r = Reward.fromServer(Map<String, Object?>.from(v['reward']! as Map));
          taken[r.id] = r;
          return Voucher.fromJson({...v, 'reward': r.id});
        }(),
    ];
    _entries = [for (final e in jsonRows(j['entries'])) LedgerEntry.fromJson(e)];
    _rewards = [for (final r in jsonRows(j['rewards'])) Reward.fromServer(r)];
    _taken = taken;
  }

  Future<void> ensureLoaded() async {
    if (ServerCalls.source != null) return loadLive(_read);
    if (!available || _loaded) return;
    // Points follow these, so they come first.
    await Future.wait([
      BookingStore.instance.ensureLoaded(),
      PassportStore.instance.ensureLoaded(),
      ExperienceStore.instance.ensureLoaded(),
      RideStore.instance.ensureLoaded(),
    ]);
    final j = await DemoBox.read(_box);
    if (_loaded) return;
    try {
      _entries = [for (final e in (j?['entries'] as List? ?? const [])) LedgerEntry.fromJson(Map<String, Object?>.from(e as Map))];
      _vouchers = [for (final v in (j?['vouchers'] as List? ?? const [])) Voucher.fromJson(Map<String, Object?>.from(v as Map))];
    } on Object {
      _entries = const [];
      _vouchers = const [];
    }
    _loaded = true;
    await sync();
    notifyListeners();
  }

  Future<void> _save() => DemoBox.write(_box, {
        'entries': [for (final e in _entries) e.toJson()],
        'vouchers': [for (final v in _vouchers) v.toJson()],
      });

  void _onSourceChanged() {
    if (DemoMode.isActive && isLoaded) sync();
  }

  /// Adds a line for every completed and checked activity that has none yet.
  Future<void> sync() async {
    if (live) return _again();
    if (!isLoaded) return;
    final known = {for (final e in _entries) e.id};
    final fresh = [for (final e in _completed()) if (known.add(e.id)) e];
    if (fresh.isEmpty) return;
    _entries = [..._entries, ...fresh];
    notifyListeners();
    await _save();
  }

  Iterable<LedgerEntry> _completed() sync* {
    final now = DemoClock.now();
    for (final b in BookingStore.instance.demoBookings) {
      if (b.status != BookingStatus.completed || b.guideMark != GuideMark.present) continue;
      final private = b.model == BookingModel.privateGuide;
      yield LedgerEntry(
        id: 'trip:${b.id}',
        kind: private ? PointKind.privateGuide : PointKind.groupTrip,
        points: private ? CompletionPoints.privateGuide : CompletionPoints.groupTrip,
        at: b.start.isBefore(now) ? b.start : now,
        titleEn: b.titleEn,
        titleAr: b.titleAr,
      );
    }
    for (final r in RideStore.instance.rides) {
      if (r.status != RideStatus.completed || !r.byVisitor) continue;
      yield LedgerEntry(
        id: 'ride:${r.id}',
        kind: PointKind.ride,
        points: CompletionPoints.ride,
        at: r.start.isBefore(now) ? r.start : now,
        titleEn: 'Ride, ${r.from.nameEn} to ${r.to.nameEn}',
        titleAr: 'مشوار ${r.from.nameAr} إلى ${r.to.nameAr}',
      );
    }
    for (final x in ExperienceStore.instance.records) {
      if (x.status != ExperienceStatus.added) continue;
      yield LedgerEntry(
        id: 'experience:${x.id}',
        kind: PointKind.experience,
        points: CompletionPoints.experience,
        at: x.date.isBefore(now) ? x.date : now,
        titleEn: x.titleEn,
        titleAr: x.titleAr,
      );
    }
    for (final e in PassportStore.instance.progressSnapshot.verifiedEntries) {
      final (kind, en, ar) = switch (e.source) {
        PointSource.stamp => (PointKind.stamp, PassportCatalog.stamp(e.refId)!.nameEn, PassportCatalog.stamp(e.refId)!.nameAr),
        PointSource.firstInRegion => (PointKind.firstInRegion, PassportCatalog.region(e.refId).nameEn, PassportCatalog.region(e.refId).nameAr),
        PointSource.regionComplete => (PointKind.regionComplete, PassportCatalog.region(e.refId).nameEn, PassportCatalog.region(e.refId).nameAr),
        PointSource.challenge => (
            PointKind.challenge,
            PassportChallenges.byId(e.refId)?.nameEn ?? e.refId,
            PassportChallenges.byId(e.refId)?.nameAr ?? e.refId,
          ),
      };
      yield LedgerEntry(id: '${e.source.name}:${e.refId}', kind: kind, points: e.points, at: e.at, titleEn: en, titleAr: ar);
    }
  }

  /// Why [reward] cannot be taken now, or null when it can.
  TakeResult? blocker(Reward reward) {
    if (!isLoaded) return TakeResult.unavailable;
    if (level.level.number < reward.level) return TakeResult.levelTooLow;
    if (balance < reward.cost) return TakeResult.notEnough;
    // The cover is on the passport already: there is nothing to take twice.
    if (reward.kind == RewardKind.inApp && owns(reward.id)) return TakeResult.unavailable;
    return null;
  }

  /// Exchanges points for [reward]. The spending line and the voucher are
  /// added in one step, so a second tap sees the lower balance.
  Future<(TakeResult, Voucher?)> take(Reward reward) async {
    final no = blocker(reward);
    if (no != null) return (no, null);
    if (live) {
      final id = await callServer('take_reward', {'p_reward': reward.id});
      await _again();
      return (TakeResult.taken, vouchers.where((v) => v.id == id).firstOrNull);
    }
    final now = DemoClock.now();
    final n = _vouchers.length + 1;
    final voucher = Voucher(
      id: 'v$n-${now.microsecondsSinceEpoch}',
      rewardId: reward.id,
      code: 'DEMO-${4416 + n}',
      cost: reward.cost,
      takenAt: now,
      until: now.add(Duration(days: reward.days)),
    );
    _entries = [
      ..._entries,
      LedgerEntry(id: 'spent:${voucher.id}', kind: PointKind.spent, points: -reward.cost, at: now, titleEn: reward.titleEn, titleAr: reward.titleAr),
    ];
    _vouchers = [voucher, ..._vouchers];
    notifyListeners();
    await _save();
    return (TakeResult.taken, voucher);
  }

  /// The partner used the code. In the demo the visitor plays that part.
  Future<void> markUsed(String voucherId) async {
    if (live) {
      await callServer('use_voucher', {'p_voucher': voucherId});
      return _again();
    }
    final now = DemoClock.now();
    if (!vouchers.any((v) => v.id == voucherId && v.isReady(now))) return;
    _vouchers = [for (final v in _vouchers) v.id == voucherId ? v.used(now) : v];
    notifyListeners();
    await _save();
  }

  /// Starts a fresh demo with [vouchers] already taken (and paid for).
  Future<void> demoSeed(List<Voucher> vouchers) async {
    if (!available) return;
    _vouchers = [...vouchers];
    _entries = [
      for (final v in vouchers)
        LedgerEntry(
          id: 'spent:${v.id}',
          kind: PointKind.spent,
          points: -v.cost,
          at: v.takenAt,
          titleEn: RewardCatalog.byId(v.rewardId)!.titleEn,
          titleAr: RewardCatalog.byId(v.rewardId)!.titleAr,
        ),
    ];
    _loaded = true;
    await sync();
    await _save();
    notifyListeners();
  }

  void clear() {
    forgetLive();
    _rewards = const [];
    _taken = const {};
    _entries = const [];
    _vouchers = const [];
    _loaded = false;
  }
}
