import 'package:flutter/foundation.dart';

import '../../core/demo/demo_box.dart';
import '../../core/demo/demo_clock.dart';
import '../../core/demo/demo_mode.dart';
import '../bookings/models/money.dart';
import '../food/data/restaurant_catalog.dart' show JordanTown;
import 'engine/planner_catalog.dart';
import 'engine/planner_models.dart';

/// What a traveller can ask to change in a finished plan. Read by simple
/// rules when the AI planner is not used or cannot answer.
enum PlanWish {
  lessWalking('Less walking', 'مشي أقل', ['less walking', 'less hiking', 'no hiking', 'walk less', 'مشي أقل', 'مشي اقل', 'بدون مشي', 'تعب']),
  cheaper('Cheaper', 'أرخص', ['cheap', 'budget', 'less money', 'أرخص', 'ارخص', 'توفير', 'أوفر']),
  moreNature('More nature', 'طبيعة أكثر', ['nature', 'forest', 'green', 'طبيعة', 'غابات', 'شجر']),
  localFood('Local food', 'أكل بلدي', ['food', 'eat', 'cook', 'أكل', 'اكل', 'طبخ']),
  slower('Slower', 'أهدأ', ['slow', 'relax', 'calm', 'rest', 'أهدأ', 'اهدأ', 'رواق', 'راحة', 'أبطأ']);

  const PlanWish(this.nameEn, this.nameAr, this.words);
  final String nameEn, nameAr;
  final List<String> words;
}

/// What was understood from free text.
typedef PlanChange = ({Set<PlanWish> wishes, Set<JordanTown> towns});

PlanChange readPlanChange(String text, [Set<PlanWish> chosen = const {}]) {
  final t = ' ${text.toLowerCase()} ';
  // "Without Petra" is not something the rules can do, so it must not be read
  // as "with Petra".
  final negative = const [' no ', 'without', 'remove', 'not ', 'skip', 'بدون', 'شيل', 'بلا ', 'ما بدي', 'مش '].any(t.contains);
  final towns = {
    if (!negative)
      for (final town in PlannerCatalog.route)
        if (t.contains(town.nameEn.split(' (').first.toLowerCase()) || t.contains(town.nameAr.split(' (').first)) town,
  };
  return (
    wishes: {
      ...chosen,
      for (final w in PlanWish.values)
        if (w.words.any(t.contains) && (!negative || w == PlanWish.lessWalking)) w,
    },
    towns: towns,
  );
}

/// [r] with the change applied. [strong] goes further, for when the gentle
/// version leaves the plan as it was.
TripRequest applyPlanChange(TripRequest r, PlanChange change, {required double knownCost, bool strong = false}) {
  final w = change.wishes;
  var interests = {...r.interests};
  if (w.contains(PlanWish.moreNature)) {
    interests = {...interests, Interest.nature, Interest.hiddenGems};
    if (strong) interests.removeAll({Interest.history, Interest.culture});
  }
  if (w.contains(PlanWish.localFood)) interests.add(Interest.food);
  if (w.contains(PlanWish.lessWalking)) interests.remove(Interest.hiking);
  final calmer = w.contains(PlanWish.slower) || w.contains(PlanWish.lessWalking);
  return TripRequest(
    startDate: r.startDate,
    days: r.days,
    arrival: r.arrival,
    adults: r.adults,
    childAges: r.childAges,
    interests: interests,
    budgetTotalJod: w.contains(PlanWish.cheaper) ? (knownCost * (strong ? 0.4 : 0.75)).roundToDouble() : r.budgetTotalJod,
    allergies: r.allergies,
    vegetarian: r.vegetarian,
    pace: !calmer
        ? r.pace
        : strong || r.pace == Pace.balanced
            ? Pace.relaxed
            : (r.pace == Pace.busy ? Pace.balanced : Pace.relaxed),
    maxDriveMinutesPerDay: calmer && strong ? 180 : r.maxDriveMinutesPerDay,
    wantsLocalTrips: r.wantsLocalTrips || w.contains(PlanWish.localFood),
    mustInclude: {...r.mustInclude, ...change.towns},
  );
}

String _shape(Plan p) => [for (final d in p.days) '${d.town.name}:${d.items.map((i) => i.refId).join(',')}'].join('|');

/// Plans again with [change]. Null when nothing was understood or the plan
/// would stay the same, so it does not count and is never paid for.
(TripRequest, Plan)? changePlan(TripRequest r, Plan current, PlanChange change, Plan Function(TripRequest) build) {
  if (change.wishes.isEmpty && change.towns.isEmpty) return null;
  for (final strong in const [false, true]) {
    final next = applyPlanChange(r, change, knownCost: current.knownCostMin, strong: strong);
    final plan = build(next);
    if (_shape(plan) != _shape(current)) return (next, plan);
  }
  return null;
}

/// [p] without one stop.
Plan withoutItem(Plan p, int day, PlanItem item) => Plan(
      days: [
        for (final (i, d) in p.days.indexed)
          i == day ? PlanDay(date: d.date, town: d.town, driveMinutes: d.driveMinutes, items: [for (final x in d.items) if (!identical(x, item)) x]) : d,
      ],
      matches: p.matches,
      knownCostMin: p.knownCostMin - (item.cost.isKnown ? item.cost.minJod! : 0),
      knownCostMax: p.knownCostMax - (item.cost.isKnown ? item.cost.maxJod! : 0),
      warnings: p.warnings,
      unverified: p.unverified,
    );

/// One free plan and one free change a day; after that each request costs
/// half a dinar. DEMO ONLY for now: the normal app has no limit, because it
/// can take no payment and a limit kept on the device would mean nothing.
class PlanAllowance extends ChangeNotifier {
  PlanAllowance._();
  static final PlanAllowance instance = PlanAllowance._();
  static const _box = 'plan_allowance';
  static const price = Jod.fils(500);

  String? _day;
  bool _plan = false, _change = false;

  bool get limited => DemoMode.isActive;

  static String get _today {
    final n = DemoClock.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  bool get planIsFree => !limited || _day != _today || !_plan;
  bool get changeIsFree => !limited || _day != _today || !_change;

  Future<void> load() async {
    if (!limited || _day != null) return;
    final j = await DemoBox.read(_box);
    if (_day != null || j == null) return;
    _day = j['day'] as String?;
    _plan = j['plan'] as bool? ?? false;
    _change = j['change'] as bool? ?? false;
    notifyListeners();
  }

  Future<void> usePlan() => _use(plan: true);
  Future<void> useChange() => _use(change: true);

  Future<void> _use({bool plan = false, bool change = false}) async {
    if (!limited) return;
    if (_day != _today) _plan = _change = false;
    _day = _today;
    _plan |= plan;
    _change |= change;
    notifyListeners();
    await DemoBox.write(_box, {'day': _day, 'plan': _plan, 'change': _change});
  }

  Future<void> reset() async {
    clear();
    await DemoBox.remove(_box);
  }

  void clear() {
    _day = null;
    _plan = _change = false;
  }
}
