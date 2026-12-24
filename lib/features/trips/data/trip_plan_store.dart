import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/demo/demo_mode.dart';
import '../models/trip_plan.dart';

/// Trip plans saved on this device (local only — no server, no booking).
///
/// Plans are stored per account: the real Supabase user, the local demo
/// user, or "guest" when nobody is signed in. Demo plans therefore never mix
/// with a real user's plans.
class TripPlanStore extends ChangeNotifier {
  TripPlanStore._();

  /// The app-wide store.
  static final TripPlanStore instance = TripPlanStore._();

  List<TripPlan> _plans = const [];
  String? _loadedFor;
  String? _activePlanId;
  int _idCounter = 0;

  /// Plans for the current account, newest first.
  List<TripPlan> get plans => _plans;

  /// The plan that "Add to trip" adds to: the one last opened, else newest.
  TripPlan? get activePlan {
    for (final plan in _plans) {
      if (plan.id == _activePlanId) return plan;
    }
    return _plans.isEmpty ? null : _plans.first;
  }

  /// Finds a plan by id.
  TripPlan? byId(String id) {
    for (final plan in _plans) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  static String get _owner => DemoMode.onboardingUserId() ?? 'guest';
  static String _key(String owner) => 'trip_plans_$owner';

  /// Loads the current account's plans if not already loaded.
  Future<void> ensureLoaded() async {
    final owner = _owner;
    if (_loadedFor == owner) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(owner));
    var loaded = <TripPlan>[];
    if (raw != null) {
      try {
        loaded = (jsonDecode(raw) as List)
            .map((e) => TripPlan.fromJson(Map<String, Object?>.from(e as Map)))
            .toList();
      } on FormatException {
        // Corrupt local data: start with an empty list rather than crash.
        loaded = [];
      }
    }
    _plans = loaded;
    _loadedFor = owner;
    _activePlanId = null;
    notifyListeners();
  }

  /// Marks [planId] as the plan "Add to trip" should use.
  void setActive(String planId) => _activePlanId = planId;

  /// Whether the traveller has opened or created a plan in this session, so
  /// "Add to trip" knows which plan they mean without asking.
  bool get hasChosenPlan => _plans.any((p) => p.id == _activePlanId);

  /// Creates a new plan and makes it active.
  Future<TripPlan> createPlan({
    required String title,
    String? region,
    String? image,
  }) async {
    await ensureLoaded();
    final plan = TripPlan(
      id: _newId('trip'),
      title: title,
      region: region,
      image: image,
      createdAt: DateTime.now(),
    );
    _plans = [plan, ..._plans];
    _activePlanId = plan.id;
    await _persist();
    return plan;
  }

  /// Adds [item] to the active plan (creating "My Jordan trip" if none) and
  /// returns the plan it was added to. Adding the same service twice replaces
  /// the earlier line instead of duplicating it.
  Future<TripPlan> addItem({
    required TripItemKind kind,
    required String title,
    required int pricePerPerson,
    String? detail,
  }) async {
    await ensureLoaded();
    final target = activePlan ?? await createPlan(title: 'My Jordan trip');
    final item = TripItem(
      id: _newId('item'),
      kind: kind,
      title: title,
      detail: detail,
      pricePerPerson: pricePerPerson,
    );
    final items = [
      ...target.items.where((i) => !(i.kind == kind && i.title == title)),
      item,
    ];
    final updated = target.copyWith(items: items);
    await _replace(updated);
    _activePlanId = updated.id;
    return updated;
  }

  /// Saves changes to an existing plan.
  Future<void> update(TripPlan plan) => _replace(plan);

  /// Removes one line from a plan.
  Future<void> removeItem(String planId, String itemId) async {
    final plan = byId(planId);
    if (plan == null) return;
    await _replace(
      plan.copyWith(items: plan.items.where((i) => i.id != itemId).toList()),
    );
  }

  /// Deletes a plan.
  Future<void> delete(String planId) async {
    _plans = _plans.where((p) => p.id != planId).toList();
    if (_activePlanId == planId) _activePlanId = null;
    await _persist();
  }

  Future<void> _replace(TripPlan plan) async {
    _plans = [for (final p in _plans) p.id == plan.id ? plan : p];
    await _persist();
  }

  Future<void> _persist() async {
    final owner = _loadedFor ?? _owner;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(owner),
      jsonEncode(_plans.map((p) => p.toJson()).toList()),
    );
    notifyListeners();
  }

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  /// DEMO ONLY: deletes the demo visitor's plans.
  Future<void> resetDemo() async {
    if (!DemoMode.isActive) return;
    _plans = const [];
    _activePlanId = null;
    _loadedFor = _owner;
    await _persist();
  }

  /// Clears in-memory state (tests, account switch).
  @visibleForTesting
  void debugReset() {
    _plans = const [];
    _loadedFor = null;
    _activePlanId = null;
  }
}
