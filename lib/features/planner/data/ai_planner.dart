import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import '../../../core/data/backend.dart';
import '../engine/planner_catalog.dart';
import '../engine/planner_models.dart';
import '../engine/trip_planner_engine.dart';
import '../plan_change.dart' show PlanWish;

/// Why the plan on screen was not made by the AI.
enum AiIssue { limit, busy, notReady, offline, failed }

/// A plan whose towns and places the AI chose. Times, transport and costs are
/// always the engine's.
class AiPlan {
  const AiPlan({required this.plan, required this.whys, required this.note});
  final Plan plan;

  /// One sentence for each day, or an empty string.
  final List<String> whys;

  /// What the AI could not do, or an empty string.
  final String note;
}

/// The `plan-trip` server function. The server holds the key, the limits and
/// the checks; the answer is checked again here before it is shown.
abstract final class AiPlanner {
  static const maxText = 400;

  /// Longer than the server's own limit for one answer.
  static const _limit = Duration(seconds: 130);

  /// Replaces the server in tests.
  static Future<Map<String, dynamic>> Function(Map<String, dynamic> body)? testCall;

  /// Only signed-in users: each request costs money and is counted.
  static bool get available => testCall != null || Backend.isSignedIn;

  static Future<(AiPlan?, AiIssue?)> ask(
    TripRequest r, {
    required bool arabic,
    required List<Listing> listings,
    String text = '',
    Set<PlanWish> wishes = const {},
    Plan? current,
  }) async {
    if (!available) return (null, null);
    final body = <String, dynamic>{
      'kind': current == null ? 'plan' : 'change',
      'lang': arabic ? 'ar' : 'en',
      'start': r.startDate.toIso8601String().substring(0, 10),
      'days': r.days,
      'arrival': r.arrival.name,
      'adults': r.adults,
      'children': r.childAges.length,
      'youngest': r.childAges.isEmpty ? null : r.childAges.reduce((a, b) => a < b ? a : b),
      'interests': [for (final i in r.interests) i.name],
      'pace': r.pace.name,
      'budget': r.budgetTotalJod,
      'max_drive': r.maxDriveMinutesPerDay,
      'must_include': [for (final t in r.mustInclude) t.name],
      'wishes': [for (final w in wishes) w.name],
      'text': text.trim().length > maxText ? text.trim().substring(0, maxText) : text.trim(),
      'current': [
        for (final d in current?.days ?? const <PlanDay>[])
          {
            'town': d.town.name,
            'places': [for (final i in d.items) if (i.kind == ItemKind.place) i.refId],
          },
      ],
    };
    final Map<String, dynamic> answer;
    try {
      answer = await (testCall ?? _call)(body);
    } on FunctionException catch (e) {
      final details = e.details;
      return (
        null,
        switch (e.status) {
          429 => details is Map && details['reason'] == 'total' ? AiIssue.busy : AiIssue.limit,
          404 || 503 => AiIssue.notReady,
          _ => AiIssue.failed,
        }
      );
    } on BackendFailure catch (e) {
      return (null, e.issue == BackendIssue.offline ? AiIssue.offline : AiIssue.failed);
    }
    final made = read(answer, r, listings);
    return (made, made == null ? AiIssue.failed : null);
  }

  static Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    FunctionException? refused;
    final data = await Backend.asUser((db) async {
      try {
        return (await db.functions.invoke('plan-trip', body: body)).data;
      } on FunctionException catch (e) {
        refused = e; // Backend would report it as "offline".
        return null;
      }
    }, limit: _limit);
    if (refused != null) throw refused!;
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// The server's answer as a plan, or null when anything in it is unknown to
  /// the app or breaks a rule of the request.
  static AiPlan? read(Map<String, dynamic> answer, TripRequest r, List<Listing> listings) {
    final days = answer['days'];
    if (days is! List || days.length != r.days) return null;
    final choice = <DayChoice>[];
    final whys = <String>[];
    final seen = <String>{};
    for (final d in days) {
      if (d is! Map) return null;
      final town = PlannerCatalog.route.where((t) => t.name == d['town']).firstOrNull;
      final places = d['places'];
      if (town == null || places is! List) return null;
      final chosen = <PlannerPlace>[];
      for (final id in places) {
        final p = id is String ? PlannerCatalog.byId(id) : null;
        if (p == null || p.town != town || !seen.add(p.id)) return null;
        chosen.add(p);
      }
      choice.add((town: town, places: chosen));
      whys.add(d['why'] is String ? d['why'] as String : '');
    }
    final towns = {for (final c in choice) c.town};
    if (r.mustInclude.length <= r.days && !towns.containsAll(r.mustInclude)) return null;
    final plan = TripPlannerEngine(listings: listings).plan(r, choice: choice);
    if (PlanChecker.check(plan, r, listings).isNotEmpty) return null;
    return AiPlan(plan: plan, whys: whys, note: answer['note'] is String ? answer['note'] as String : '');
  }
}
