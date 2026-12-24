import 'package:flutter/foundation.dart';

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
/// DEMO ONLY today. A real balance must be calculated and stored on the
/// server, so for real accounts and guests [available] is false, everything
/// is empty and the screens say that rewards are not open yet.
///
/// In the demo nothing can hand out points directly: [sync] looks for
/// activities that are completed AND checked and adds one line for each.
class RewardsStore extends ChangeNotifier {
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

  bool get available => DemoMode.isActive;
  bool get isLoaded => _loaded && available;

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

  Future<void> ensureLoaded() async {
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
    if (isLoaded) sync();
  }

  /// Adds a line for every completed and checked activity that has none yet.
  Future<void> sync() async {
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
    _entries = const [];
    _vouchers = const [];
    _loaded = false;
  }
}
