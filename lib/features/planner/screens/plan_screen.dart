import 'package:flutter/material.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/models/live_destination.dart';
import '../../discover/models/place_data.dart';
import '../../assistant/engine/suggestion_model.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown, RestaurantCatalog;
import '../../missions/services/geo.dart' show distanceMeters;
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/screens/group_trips_screen.dart' show GroupTripCard, GroupTripDetailScreen;
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../../marketplace/listing_detail_screen.dart';
import '../../payments/test_payment_screen.dart';
import '../../trips/data/trip_plan_store.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/screens/trip_details_screen.dart';
import '../engine/demo_marketplace.dart';
import '../engine/planner_catalog.dart';
import '../engine/planner_models.dart';
import '../engine/trip_planner_engine.dart';
import '../../assistant/screens/assistant_screen.dart';
import '../../map/widgets/plan_route_map.dart';
import '../data/ai_planner.dart';
import '../data/planner_place_source.dart';
import '../demo_listing_text.dart';
import '../plan_change.dart';
import 'change_plan_screen.dart';

String interestLabel(BuildContext c, Interest i) => switch (i) {
      Interest.history => c.tr('History', 'التاريخ'),
      Interest.nature => c.tr('Nature', 'الطبيعة'),
      Interest.hiking => c.tr('Hiking', 'المشي'),
      Interest.food => c.tr('Food', 'الأكل'),
      Interest.culture => c.tr('Local culture', 'الثقافة المحلية'),
      Interest.desert => c.tr('Desert', 'الصحراء'),
      Interest.hiddenGems => c.tr('Hidden gems', 'جواهر خفية'),
      Interest.beaches => c.tr('Beaches', 'البحر'),
      Interest.photography => c.tr('Photography', 'التصوير'),
      Interest.relaxation => c.tr('Relaxation', 'الاسترخاء'),
    };

String allergenLabel(BuildContext c, Allergen a) => switch (a) {
      Allergen.nuts => c.tr('Nuts', 'مكسرات'),
      Allergen.sesame => c.tr('Sesame', 'سمسم'),
      Allergen.gluten => c.tr('Gluten', 'غلوتين'),
      Allergen.dairy => c.tr('Dairy', 'ألبان'),
      Allergen.eggs => c.tr('Eggs', 'بيض'),
      Allergen.shellfish => c.tr('Shellfish', 'قشريات'),
    };


String _townAr(String en) {
  for (final t in JordanTown.values) {
    if (t.nameEn == en) return t.nameAr;
  }
  return en;
}

/// The planning engine speaks English (its tests pin that text); this shows
/// its reasons and warnings in Arabic when the app is in Arabic.
String planText(BuildContext c, String s) {
  if (!c.isRtl) return s;
  const guide = 'Only with a guide: ask the site before you go · ';
  if (s.startsWith(guide)) return 'فقط مع دليل: اسأل الموقع قبل ما تروح · ${planText(c, s.substring(guide.length))}';
  const fixed = {
    'Accommodation is not planned or priced': 'الإقامة غير مخططة وغير مسعّرة',
    'Meal prices': 'أسعار الوجبات',
    'on your dates': 'في تواريخك',
    'Visit time is an estimate': 'وقت الزيارة تقديري',
    'Time is an estimate, with the road there and back': 'الوقت تقديري، ومعه الطريق ذهاباً وإياباً',
    'DEMO listing': 'عرض تجريبي',
    'Prices not verified · allergen information not verified — confirm with the restaurant':
        'الأسعار غير متحقق منها · معلومات الحساسية غير متحقق منها — تأكد مع المطعم',
    'within budget': 'ضمن الميزانية',
    'over remaining budget': 'فوق الميزانية المتبقية',
    'approved provider': 'مزوّد معتمد',
    'starts before you can arrive': 'تبدأ قبل أن تتمكن من الوصول',
    'in a town not on this route': 'في بلدة ليست على هذا المسار',
    'provider not approved': 'المزوّد غير معتمد',
    'organizer has not declared allergy handling': 'لم يصرّح المنظّم عن التعامل مع الحساسية',
    'organizer cannot accommodate your allergy': 'لا يستطيع المنظّم مراعاة حساسيتك',
    'no session with enough seats on your dates': 'لا يوجد موعد بمقاعد كافية في تواريخك',
    'No bookable local trip matched your dates and needs; this plan is fully independent.':
        'لم تطابق أي رحلة محلية قابلة للحجز تواريخك واحتياجاتك؛ هذه الخطة مستقلة بالكامل.',
  };
  final hit = fixed[s];
  if (hit != null) return hit;
  RegExpMatch? m;
  if ((m = RegExp(r'^Entry fee for (.+)$').firstMatch(s)) != null) {
    final place = PlannerCatalog.places.where((p) => p.nameEn == m!.group(1)).firstOrNull;
    return 'رسوم الدخول: ${place?.nameAr ?? bidi(m!.group(1)!)}';
  }
  if ((m = RegExp(r'^Transport to (.+)$').firstMatch(s)) != null) {
    final place = PlannerCatalog.places.where((p) => p.nameEn == m!.group(1)).firstOrNull;
    return 'المواصلات إلى: ${place?.nameAr ?? bidi(m!.group(1)!)}';
  }
  if ((m = RegExp(r'^matches (.+)$').firstMatch(s)) != null) {
    final names = m!.group(1)!.split(', ').map((n) {
      final i = Interest.values.where((v) => v.name == n);
      return i.isEmpty ? n : interestLabel(c, i.first);
    });
    return 'تناسب اهتمامك: ${names.join('، ')}';
  }
  if ((m = RegExp(r'^Taxi meter estimate × (\d+) car\(s\) · confirm price before riding$').firstMatch(s)) != null) {
    return 'تقدير عدّاد التاكسي × ${m!.group(1)} سيارة · تأكد من السعر قبل الركوب';
  }
  if ((m = RegExp(r'^JETT bus · reported fare per person × (\d+)$').firstMatch(s)) != null) {
    return 'باص جت · أجرة منشورة للشخص × ${m!.group(1)}';
  }
  if ((m = RegExp(r'^Lunch · (.+)$').firstMatch(s)) != null) return 'غداء · ${m!.group(1)}';
  if ((m = RegExp(r'^(.+) → (.+)$').firstMatch(s)) != null) return '${_townAr(m!.group(1)!)} ← ${_townAr(m.group(2)!)}';
  if ((m = RegExp(r'^Too many required places for (\d+) day\(s\); kept the first \d+\.$').firstMatch(s)) != null) {
    return 'أماكن مطلوبة أكثر مما تتسع له ${m!.group(1)} أيام؛ أبقينا الأولى فقط.';
  }
  if ((m = RegExp(r'^Reaching (.+) needs about (\d+) min of driving, more than your limit of (\d+) min\.$').firstMatch(s)) != null) {
    return 'الوصول إلى ${_townAr(m!.group(1)!)} يحتاج نحو ${m.group(2)} دقيقة قيادة، أكثر من حدّك البالغ ${m.group(3)} دقيقة.';
  }
  if ((m = RegExp(r'^Skipped (.+): about (\d+) min of driving exceeds your daily limit\.$').firstMatch(s)) != null) {
    return 'تخطّينا ${_townAr(m!.group(1)!)}: نحو ${m.group(2)} دقيقة قيادة تتجاوز حدّك اليومي.';
  }
  if ((m = RegExp(r'^Day (\d+) in (.+) has free time — no more catalogue places here\.$').firstMatch(s)) != null) {
    return 'في اليوم ${m!.group(1)} في ${_townAr(m.group(2)!)} وقت حر — لا أماكن أخرى في الكتالوج هنا.';
  }
  if ((m = RegExp(r'^Over budget: known costs start at JOD (\d+), above your JOD (\d+)\.$').firstMatch(s)) != null) {
    return 'فوق الميزانية: التكاليف المعروفة تبدأ من ${m!.group(1)} د.أ، أعلى من ميزانيتك ${m.group(2)} د.أ.';
  }
  if ((m = RegExp(r'^(.+) did not fit on day (\d+)\.$').firstMatch(s)) != null) {
    final place = PlannerCatalog.places.where((p) => p.nameEn == m!.group(1)).firstOrNull;
    return '${place?.nameAr ?? bidi(m!.group(1)!)}: ما وسعها اليوم ${m!.group(2)}.';
  }
  return s;
}

/// Why this plan was not made by the AI.
String aiIssueText(BuildContext c, AiIssue i) => switch (i) {
      AiIssue.limit => c.tr('You have used today’s AI request. This plan follows our own planning rules.', 'استخدمت طلب الذكاء الاصطناعي لليوم. هالخطة مبنية على قواعد التخطيط عنا.'),
      AiIssue.busy => c.tr('The AI planner reached its limit for today. This plan follows our own planning rules.', 'مخطط الذكاء الاصطناعي وصل حدّه لليوم. هالخطة مبنية على قواعد التخطيط عنا.'),
      AiIssue.notReady => c.tr('The AI planner is not available yet. This plan follows our own planning rules.', 'مخطط الذكاء الاصطناعي مش متاح لسا. هالخطة مبنية على قواعد التخطيط عنا.'),
      AiIssue.offline => c.tr('We could not reach the AI planner. This plan follows our own planning rules.', 'ما قدرنا نوصل لمخطط الذكاء الاصطناعي. هالخطة مبنية على قواعد التخطيط عنا.'),
      AiIssue.failed => c.tr('The AI planner could not make a good plan this time. This plan follows our own planning rules.', 'مخطط الذكاء الاصطناعي ما قدر يعمل خطة منيحة هالمرة. هالخطة مبنية على قواعد التخطيط عنا.'),
    };

/// Told before anything is sent.
String aiPrivacyText(BuildContext c) => c.tr(
    'Your answers and what you write go to Google’s Gemini AI to choose places. Google may use them to improve its products, and people there may read them. Your name, email and allergies are not sent. Do not write private details.',
    'إجاباتك واللي بتكتبه بينبعتوا لذكاء Gemini من Google عشان يختار الأماكن. ممكن Google تستخدمهم لتحسين منتجاتها، وممكن ناس عندها يقرؤوهم. اسمك وإيميلك وحساسيتك ما بينبعتوا. لا تكتب معلومات خاصة.');

String _hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

String costText(BuildContext c, Cost cost) {
  if (!cost.isKnown) return c.tr('Price not verified', 'السعر غير متحقق منه');
  String f(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
  final range = cost.minJod == cost.maxJod ? f(cost.minJod!) : '${f(cost.minJod!)}–${f(cost.maxJod!)}';
  final basis = switch (cost.basis) {
    CostBasis.listingPrice => c.tr('organizer price', 'سعر المنظّم'),
    CostBasis.publishedFare => c.tr('reported fare', 'أجرة منشورة'),
    CostBasis.tariffEstimate => c.tr('estimate', 'تقدير'),
    CostBasis.sourceRange => c.tr('source range', 'نطاق من مصدر'),
    CostBasis.unknown => '',
  };
  return '${jodText(c, range)} · $basis';
}

/// Plan tab: short questionnaire → planning engine → plan with honest labels.
/// The town of the place a traveller asked a plan for. The planner includes
/// it, then clears it.
abstract final class PlannerSeed {
  static final town = ValueNotifier<JordanTown?>(null);

  /// A whole trip the traveller described in the assistant. The planner fills
  /// its answers with it, then clears it.
  static final trip = ValueNotifier<TripRequest?>(null);

  /// The planner's town for [place], or null when it is far from all of them.
  static JordanTown? townOf(PlaceData place) {
    if (place is! LiveDestination || place.latitude == null || place.longitude == null) return null;
    double km(JordanTown t) => distanceMeters(place.latitude!, place.longitude!, t.lat, t.lng) / 1000;
    final nearest = JordanTown.values.reduce((a, b) => km(a) <= km(b) ? a : b);
    return km(nearest) <= 30 ? nearest : null;
  }
}

class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({super.key});

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  int step = 0;
  DateTime start = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 14));
  int days = 4, adults = 2, children = 0, youngest = 8;
  JordanTown arrival = JordanTown.amman;
  final interests = <Interest>{Interest.history, Interest.food};
  final allergies = <Allergen>{};
  final mustInclude = <JordanTown>{};
  bool vegetarian = false, wantsLocal = true;
  Pace pace = Pace.balanced;
  int maxDrive = 300;
  final budget = TextEditingController(), wish = TextEditingController();
  Plan? plan;
  TripRequest? request;
  List<Listing> listings = const [];
  bool saving = false, changed = false, making = false;

  /// Set when the AI chose the towns and places of [plan].
  AiPlan? ai;
  AiIssue? aiIssue;

  /// Approved trips by guides that start on the plan's dates, from the server.
  List<GroupTrip> guideTrips = const [];

  Future<void> _loadGuideTrips(TripRequest r) async {
    if (DemoMode.isActive || !r.wantsLocalTrips) return;
    try {
      final store = BookingStore.instance;
      final list = await store.groupTrips();
      if (!mounted || !list.fromServer || request != r) return;
      final end = r.startDate.add(Duration(days: r.days));
      setState(() => guideTrips = [
            for (final t in list.trips)
              if (!t.start.isBefore(r.startDate) && t.start.isBefore(end) && t.start.isAfter(store.now()) && t.seatsLeft >= r.people) t,
          ]);
    } on Object {
      // The plan stands on its own; the trips are an extra.
    }
  }

  @override
  void initState() {
    super.initState();
    PlanAllowance.instance.load();
    PlannerPlaceSource.refresh();
    SuggestionModel.load();
    PlannerSeed.town.addListener(_takeSeed);
    PlannerSeed.trip.addListener(_takeTrip);
    _takeSeed();
    _takeTrip();
  }

  void _takeSeed() {
    final t = PlannerSeed.town.value;
    if (t == null) return;
    mustInclude.add(t);
    step = 0; // a new plan, not the one on screen
    PlannerSeed.town.value = null;
    if (mounted) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() {}) : null);
  }

  void _takeTrip() {
    final t = PlannerSeed.trip.value;
    if (t == null) return;
    step = 0;
    start = t.startDate;
    days = t.days;
    adults = t.adults;
    children = t.childAges.length;
    if (t.childAges.isNotEmpty) youngest = t.childAges.reduce((a, b) => a < b ? a : b);
    arrival = t.arrival;
    interests
      ..clear()
      ..addAll(t.interests);
    mustInclude
      ..clear()
      ..addAll(t.mustInclude);
    vegetarian = t.vegetarian;
    pace = t.pace;
    budget.text = t.budgetTotalJod == null ? '' : t.budgetTotalJod!.round().toString();
    PlannerSeed.trip.value = null;
    if (mounted) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    PlannerSeed.town.removeListener(_takeSeed);
    PlannerSeed.trip.removeListener(_takeTrip);
    budget.dispose();
    wish.dispose();
    super.dispose();
  }

  Plan _planFor(TripRequest r) => TripPlannerEngine(listings: listings).plan(r);

  /// AI1: changes the finished plan.
  Future<void> _change() async {
    final r = request!, p = plan!, arabic = context.isRtl;
    AiPlan? made;
    AiIssue? issue;
    final result = await Navigator.of(context).push(MaterialPageRoute<(TripRequest, Plan)>(
      builder: (_) => ChangePlanScreen(
        request: r,
        plan: p,
        build: _planFor,
        aiChange: !AiPlanner.available
            ? null
            : (wishes, text) async {
                (made, issue) = await AiPlanner.ask(r, arabic: arabic, listings: listings, wishes: wishes, text: text, current: p);
                return made == null ? null : (r, made!.plan);
              },
      ),
    ));
    if (result == null || !mounted) return;
    setState(() {
      ai = identical(made?.plan, result.$2) ? made : null;
      aiIssue = ai == null ? issue : null;
      request = result.$1;
      plan = result.$2;
      changed = true;
    });
  }

  Future<void> _build() async {
    if (!PlanAllowance.instance.planIsFree) {
      final card = await openTestPayment(
        context,
        title: context.tr('Another plan today', 'خطة ثانية اليوم'),
        lines: [(context.tr('1 request', 'طلب واحد'), PlanAllowance.price)],
      );
      if (card == null || !mounted) return;
    }
    await PlanAllowance.instance.usePlan();
    if (!mounted) return;
    final r = TripRequest(
      startDate: start,
      days: days,
      arrival: arrival,
      adults: adults,
      childAges: List.filled(children, youngest),
      interests: interests.toSet(),
      budgetTotalJod: double.tryParse(budget.text.trim()),
      allergies: allergies.toSet(),
      vegetarian: vegetarian,
      pace: pace,
      maxDriveMinutesPerDay: maxDrive,
      wantsLocalTrips: wantsLocal,
      mustInclude: mustInclude.toSet(),
    );
    // The engine ranks listings with full diet and difficulty data, which
    // the server's trips do not have. Those are shown next to the plan by
    // date instead. Demo mode uses clearly labelled DEMO inventory.
    listings = DemoMode.isActive ? DemoMarketplace.listings(from: DemoClock.now()) : const [];
    final arabic = context.isRtl, asksAi = AiPlanner.available;
    setState(() {
      request = r;
      making = asksAi;
    });
    final (made, issue) = await AiPlanner.ask(r, arabic: arabic, listings: listings, text: wish.text);
    // Skipped, or another plan was started meanwhile.
    if (!mounted || request != r || (asksAi && !making)) return;
    _show(r, made, issue);
  }

  void _show(TripRequest r, AiPlan? made, AiIssue? issue) {
    setState(() {
      making = false;
      ai = made;
      aiIssue = issue;
      plan = made?.plan ?? _planFor(r);
      changed = false;
      guideTrips = const [];
      step = 2;
    });
    _loadGuideTrips(r);
  }

  Future<void> _save() async {
    final p = plan, r = request;
    if (p == null || r == null) return;
    setState(() => saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final store = TripPlanStore.instance;
    // With the towns in the name, several saved plans can be told apart.
    final towns = [for (final t in {for (final d in p.days) d.town}.take(3)) context.tr(t.nameEn, t.nameAr)].join(context.tr(', ', '، '));
    final title = context.tr('$days-day plan: $towns', 'خطة ${arCount(days, one: 'يوم', two: 'يومين', few: 'أيام', many: 'يوم')}: $towns');
    final created = await store.createPlan(title: title, region: p.days.first.town.nameEn);
    await store.update(created.copyWith(date: r.startDate, people: r.people));
    for (var i = 0; i < p.days.length; i++) {
      for (final it in p.days[i].items) {
        final perPerson = it.kind == ItemKind.listing && it.cost.isKnown ? (it.cost.minJod! / r.people).round() : 0;
        await store.addItem(
          kind: switch (it.kind) {
            ItemKind.leg => TripItemKind.transport,
            ItemKind.meal => TripItemKind.food,
            ItemKind.listing => TripItemKind.package,
            ItemKind.place => TripItemKind.activity,
          },
          title: it.titleEn,
          pricePerPerson: perPerson,
          detail: 'Day ${i + 1} · ${_hm(it.startMinute)}${it.kind == ItemKind.listing ? ' · request to book' : ''}',
        );
      }
    }
    if (!mounted) return;
    setState(() => saving = false);
    messenger.showSnackBar(SnackBar(content: Text(context.tr('Saved. Find it in Bookings › Plans', 'انحفظت. بتلاقيها في حجوزاتي › الخطط'))));
    navigator.push(MaterialPageRoute<void>(builder: (_) => TripDetailsScreen(planId: created.id)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: step == 2 ? context.tr('Your plan', 'خطتك') : context.tr('Plan your trip', 'خطّط رحلتك'),
        onBack: step == 0 || making ? null : () => setState(() => step = step == 2 ? 1 : 0),
      ),
      body: making ? _makingPlan(context) : switch (step) { 0 => _essentials(context), 1 => _optional(context), _ => _result(context) },
    );
  }

  Widget _makingPlan(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 44, height: 44, child: CircularProgressIndicator()),
            const SizedBox(height: 18),
            JsLabel(context.tr('Choosing places for you', 'عم نختارلك الأماكن'), role: JsText.h2, align: TextAlign.center),
            const SizedBox(height: 6),
            JsLabel(context.tr('This can take up to a minute.', 'ممكن ياخذ لحد دقيقة.'), color: context.js.textSecondary, align: TextAlign.center),
            const SizedBox(height: 18),
            OutlinedButton(onPressed: () => _show(request!, null, null), child: Text(context.tr('Skip and use the quick plan', 'تخطّى واعمل الخطة السريعة'))),
          ]),
        ),
      );

  Widget _section(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: JsLabel(t, role: JsText.h3));

  Widget _counter(String label, int value, int min, int max, ValueChanged<int> on) => Row(children: [
        Expanded(child: JsLabel(label, role: JsText.labelL)),
        IconButton(onPressed: value > min ? () => on(value - 1) : null, icon: const Icon(Icons.remove_circle_outline), tooltip: context.tr('Fewer: $label', 'أقل: $label')),
        JsLabel('$value', role: JsText.labelL),
        IconButton(onPressed: value < max ? () => on(value + 1) : null, icon: const Icon(Icons.add_circle_outline), tooltip: context.tr('More: $label', 'أكثر: $label')),
      ]);

  Widget _bottom(String label, VoidCallback onTap) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(width: double.infinity, child: ElevatedButton(onPressed: onTap, child: Text(label))),
        ),
      );

  Widget _essentials(BuildContext context) {
    final c = context.js;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          JsLabel(context.tr('Step 1 of 2 · five quick answers. Everything else is optional.', 'الخطوة 1 من 2 · خمس إجابات سريعة. الباقي اختياري.'),
              role: JsText.bodyM, color: c.textSecondary),
          const SizedBox(height: 12),
          JsNotice(
            tone: JsTone.brand,
            icon: Icons.forum_outlined,
            title: context.tr('Not sure yet? Ask first', 'لسا محتار؟ اسأل أول'),
            text: context.tr('Describe your trip, or ask about places, food and transport. Works without internet.', 'احكي عن رحلتك، أو اسأل عن الأماكن والأكل والمواصلات. بيشتغل بدون إنترنت.'),
            action: context.tr('Ask the trip assistant', 'اسأل مساعد الرحلة'),
            onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AssistantScreen())),
          ),
          if (mustInclude.isNotEmpty) ...[
            _section(context.tr('Your plan will include', 'خطتك رح تشمل')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in mustInclude.toList())
                InputChip(
                  label: Text(context.tr(t.nameEn, t.nameAr)),
                  deleteButtonTooltipMessage: context.tr('Remove', 'إزالة'),
                  onDeleted: () => setState(() => mustInclude.remove(t)),
                ),
            ]),
          ],
          _section(context.tr('When?', 'متى؟')),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(jsDate(context, start)),
            onPressed: () async {
              final picked = await pickDay(
                  context: context, initialDate: start, firstDate: DateUtils.dateOnly(DateTime.now()), lastDate: DateTime.now().add(const Duration(days: 730)));
              if (picked != null && mounted) setState(() => start = picked);
            },
          ),
          _counter(context.tr('Days', 'الأيام'), days, 1, 10, (v) => setState(() => days = v)),
          _section(context.tr('Arriving in', 'الوصول إلى')),
          Wrap(spacing: 8, children: [
            for (final t in [JordanTown.amman, JordanTown.aqaba])
              ChoiceChip(label: Text(context.tr(t.nameEn, t.nameAr)), selected: arrival == t, onSelected: (_) => setState(() => arrival = t)),
          ]),
          _section(context.tr('Who’s coming?', 'مين جاي؟')),
          _counter(context.tr('Adults', 'بالغون'), adults, 1, 12, (v) => setState(() => adults = v)),
          _counter(context.tr('Children', 'أطفال'), children, 0, 8, (v) => setState(() => children = v)),
          if (children > 0) _counter(context.tr('Youngest child’s age', 'عمر أصغر طفل'), youngest, 0, 17, (v) => setState(() => youngest = v)),
          _section(context.tr('Interests', 'الاهتمامات')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final i in Interest.values)
              FilterChip(
                label: Text(interestLabel(context, i)),
                selected: interests.contains(i),
                onSelected: (v) => setState(() => v ? interests.add(i) : interests.remove(i)),
              ),
          ]),
          _section(context.tr('Budget (optional)', 'الميزانية (اختياري)')),
          TextField(
            controller: budget,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: context.tr('Total for the group, JOD', 'المجموع للمجموعة، دينار')),
          ),
        ]),
      ),
      _bottom(context.tr('Next: optional details', 'التالي: تفاصيل اختيارية'), () => setState(() => step = 1)),
    ]);
  }

  Widget _optional(BuildContext context) {
    final c = context.js;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
          JsLabel(context.tr('Step 2 of 2 · skip anything. Private answers are used only to plan.', 'الخطوة 2 من 2 · تجاوز ما تريد. الإجابات الخاصة تُستخدم للتخطيط فقط.'),
              role: JsText.bodyM, color: c.textSecondary),
          if (AiPlanner.available) ...[
            _section(context.tr('Say it in your words', 'احكيها بكلامك')),
            TextField(
              key: const ValueKey('plan-wish'),
              controller: wish,
              maxLines: 3,
              maxLength: AiPlanner.maxText,
              decoration: InputDecoration(
                labelText: context.tr('What do you want from this trip?', 'شو بدك من هالرحلة؟'),
                hintText: context.tr('For example: a calm trip with my parents, little walking', 'مثلًا: رحلة هادية مع أهلي ومشي قليل'),
              ),
            ),
            JsLabel(aiPrivacyText(context), role: JsText.bodyS, color: c.textSecondary),
          ],
          _section(context.tr('Allergies — strict rules', 'الحساسية — قواعد صارمة')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in Allergen.values)
              FilterChip(label: Text(allergenLabel(context, a)), selected: allergies.contains(a), onSelected: (v) => setState(() => v ? allergies.add(a) : allergies.remove(a))),
          ]),
          const SizedBox(height: 6),
          JsLabel(
            context.tr('Local trips whose organizer hasn’t confirmed they can accommodate your allergy are left out. Restaurant allergen information is not verified — always confirm with them.',
                'الرحلات التي لم يؤكد منظّمها قدرته على مراعاة حساسيتك تُستبعد. معلومات الحساسية في المطاعم غير متحقق منها — تأكد منهم دائمًا.'),
            role: JsText.bodyS,
            color: c.textSecondary,
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: vegetarian, onChanged: (v) => setState(() => vegetarian = v), title: Text(context.tr('Vegetarian', 'نباتي'))),
          _section(context.tr('Pace', 'الوتيرة')),
          Wrap(spacing: 8, children: [
            for (final p in Pace.values)
              ChoiceChip(
                label: Text(switch (p) { Pace.relaxed => context.tr('Relaxed', 'هادئة'), Pace.balanced => context.tr('Balanced', 'متوازنة'), Pace.busy => context.tr('Busy', 'مزدحمة') }),
                selected: pace == p,
                onSelected: (_) => setState(() => pace = p),
              ),
          ]),
          _section(context.tr('Longest drive in a day', 'أطول مسافة قيادة في اليوم')),
          Wrap(spacing: 8, children: [
            for (final m in [120, 180, 240, 300])
              ChoiceChip(label: Text(context.tr('${m ~/ 60} h', '${m ~/ 60} س')), selected: maxDrive == m, onSelected: (_) => setState(() => maxDrive = m)),
          ]),
          _section(context.tr('Must include (optional)', 'أماكن لازم تكون (اختياري)')),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in PlannerCatalog.route)
              FilterChip(label: Text(context.tr(t.nameEn, t.nameAr)), selected: mustInclude.contains(t), onSelected: (v) => setState(() => v ? mustInclude.add(t) : mustInclude.remove(t))),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: wantsLocal,
            onChanged: (v) => setState(() => wantsLocal = v),
            title: Text(context.tr('Suggest local trips that fit', 'اقترح رحلات محلية مناسبة')),
            subtitle: Text(context.tr('Ranked by fit only — never by commission.', 'مرتبة حسب الملاءمة فقط — وليس العمولة أبدًا.')),
          ),
        ]),
      ),
      ListenableBuilder(
        listenable: PlanAllowance.instance,
        builder: (context, _) => _bottom(
          PlanAllowance.instance.planIsFree
              ? context.tr('Build my plan', 'ابنِ خطتي')
              : context.tr('Build another plan · ${jod(context, PlanAllowance.price)}', 'ابنِ خطة ثانية · ${jod(context, PlanAllowance.price)}'),
          _build,
        ),
      ),
    ]);
  }

  Widget _result(BuildContext context) {
    final c = context.js;
    final p = plan!, r = request!;
    final byId = {for (final l in listings) l.id: l};
    final top = p.matches.where((m) => byId.containsKey(m.listingId)).toList();
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          if (changed) ...[
            JsNotice(
              tone: JsTone.success,
              icon: Icons.check_circle_outline,
              title: context.tr('Your plan is changed', 'تغيّرت خطتك'),
              text: PlanAllowance.instance.limited ? context.tr('The next change today is ${jod(context, PlanAllowance.price)}.', 'التغيير الجاي اليوم بـ ${jod(context, PlanAllowance.price)}.') : null,
            ),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
            child: JsLabel(
              ai != null
                  ? context.tr(
                      'AI chose the towns and places from JordanSide’s catalogue. It can be wrong, so check before you go. Times and transport costs are our own estimates; unverified items are listed below.',
                      'الذكاء الاصطناعي اختار البلدات والأماكن من كتالوج جوردن سايد. ممكن يغلط، فتأكد قبل ما تروح. الأوقات وتكاليف التنقّل تقديراتنا، والعناصر غير المتحقق منها مذكورة أدناه.',
                    )
                  : context.tr(
                      'Built by JordanSide’s planning engine from catalogue data, without AI. Times and transport costs are estimates; unverified items are listed below.',
                      'بُنيت بمحرّك التخطيط في جوردن سايد من بيانات الكتالوج، بدون ذكاء اصطناعي. الأوقات وتكاليف التنقّل تقديرية، والعناصر غير المتحقق منها مذكورة أدناه.',
                    ),
              role: JsText.bodyS,
            ),
          ),
          if (aiIssue != null) ...[const SizedBox(height: 12), JsNotice(tone: JsTone.warning, title: aiIssueText(context, aiIssue!))],
          if (ai != null && ai!.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            JsNotice(tone: JsTone.brand, icon: Icons.info_outline, title: context.tr('What the plan leaves out', 'شو ما دخل بالخطة'), text: ai!.note),
          ],
          const SizedBox(height: 12),
          JsLabel(
            '${context.tr('Known costs', 'التكاليف المعروفة')}: ${jodText(context, '${p.knownCostMin.toStringAsFixed(0)}–${p.knownCostMax.toStringAsFixed(0)}')}'
            '${r.budgetTotalJod == null ? '' : ' · ${context.tr('budget', 'الميزانية')} ${r.budgetTotalJod!.toStringAsFixed(0)}'}',
            role: JsText.labelL,
          ),
          for (final w in p.warnings)
            // The engine does not know the guides' trips shown below.
            if (guideTrips.isEmpty || !w.startsWith('No bookable local trip matched')) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline, size: 18, color: c.textSecondary),
                const SizedBox(width: 8),
                Expanded(child: JsLabel(planText(context, w), role: JsText.bodyS, color: c.textSecondary)),
              ]),
            ),
          if (guideTrips.isNotEmpty) ...[
            const SizedBox(height: 16),
            JsLabel(context.tr('Guides’ trips on your dates', 'رحلات المرشدين في تواريخك'), role: JsText.h3),
            JsLabel(
                context.tr('Not part of the plan yet. Check diet and difficulty with the guide before you book.',
                    'ليست ضمن الخطة بعد. اسأل المرشد عن الطعام والصعوبة قبل الحجز.'),
                role: JsText.bodyS,
                color: c.textSecondary),
            const SizedBox(height: 8),
            for (final t in guideTrips.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GroupTripCard(trip: t, onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GroupTripDetailScreen(trip: t, store: BookingStore.instance)))),
              ),
          ] else if (listings.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: JsLabel(
                context.tr('No guide has a trip on these dates. You can ask a guide for a private trip.', 'لا توجد رحلة لمرشد في هذه التواريخ. يمكنك طلب رحلة خاصة من مرشد.'),
                role: JsText.bodyS,
                color: c.textTertiary,
              ),
            ),
          if (top.isNotEmpty) ...[
            const SizedBox(height: 16),
            JsLabel(
              p.matches.any((m) => m.includedInPlan)
                  ? context.tr('Local trips in your plan & other options', 'رحلات محلية ضمن خطتك وخيارات أخرى')
                  : context.tr('Other local trips on your dates', 'رحلات محلية أخرى في تواريخك'),
              role: JsText.h3,
            ),
            for (final m in top.take(3))
              _MatchCard(listing: byId[m.listingId]!, match: m, people: r.people, onOpen: () => _openListing(byId[m.listingId]!), onCompare: () => _compare(context, byId[m.listingId]!, m)),
          ],
          PlanRouteMap(days: p.days, listings: listings),
          for (var i = 0; i < p.days.length; i++) _DayCard(index: i, day: p.days[i], why: ai?.whys.elementAtOrNull(i) ?? '', onRemove: (it) => setState(() => plan = withoutItem(p, i, it))),
          if (p.unverified.isNotEmpty) ...[
            const SizedBox(height: 12),
            JsLabel(context.tr('Not verified / not included', 'غير متحقق منه / غير مشمول'), role: JsText.h3),
            for (final u in p.unverified) JsLabel('• ${planText(context, u)}', role: JsText.bodyS, color: c.textSecondary),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(onPressed: _change, icon: const Icon(Icons.edit_outlined), label: Text(context.tr('Change something', 'غيّر إشي بالخطة'))),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => setState(() => step = 0), icon: const Icon(Icons.tune), label: Text(context.tr('Change answers', 'غيّر الإجابات'))),
        ]),
      ),
      _bottom(saving ? context.tr('Saving…', 'جارٍ الحفظ…') : context.tr('Save to my plans', 'احفظها بخططي'), saving ? () {} : _save),
    ]);
  }

  void _openListing(Listing l) {
    final navigator = Navigator.of(context);
    navigator.push(MaterialPageRoute<void>(builder: (_) => ListingDetailScreen(listing: l, onSeeInPlan: navigator.pop)));
  }

  void _compare(BuildContext context, Listing l, ListingMatch m) {
    final r = request!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(ctx.tr('Compare', 'قارن'), role: JsText.h2),
            const SizedBox(height: 12),
            JsLabel(ctx.tr('A · Join the local trip', 'أ · انضم للرحلة المحلية'), role: JsText.labelL),
            JsLabel('${listingText(ctx, l.titleEn)} · ${listingText(ctx, l.providerName)}', role: JsText.bodyS),
            JsLabel('${jodText(ctx, (l.pricePerPersonJod * r.people).toStringAsFixed(0))} ${ctx.tr('total · organizer price', 'المجموع · سعر المنظّم')}', role: JsText.bodyS),
            JsLabel('${ctx.tr('Fits because', 'مناسبة لأن')}: ${m.reasons.map((x) => planText(ctx, x)).join(' · ')}', role: JsText.bodyS),
            JsLabel(ctx.tr('Trade-off: fixed start time; book with the organizer.', 'المقابل: موعد ثابت؛ الحجز مع المنظّم.'), role: JsText.bodyS),
            const Divider(height: 24),
            JsLabel(ctx.tr('B · Do it independently', 'ب · بشكل مستقل'), role: JsText.labelL),
            JsLabel(ctx.tr('Your own pace with the plan’s stops. Transport costs are estimates; entry fees not verified.', 'على راحتك مع محطات الخطة. تكاليف التنقّل تقديرية، ورسوم الدخول غير متحقق منها.'), role: JsText.bodyS),
            const SizedBox(height: 12),
            JsLabel(
              ctx.tr('JordanSide earns a commission only if you book A. It never affects the ranking.', 'تحصل جوردن سايد على عمولة فقط إذا حجزت (أ)، ولا تؤثر على الترتيب أبدًا.'),
              role: JsText.bodyS,
              color: ctx.js.textTertiary,
            ),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('Close', 'إغلاق')))),
          ]),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.listing, required this.match, required this.people, required this.onCompare, required this.onOpen});
  final Listing listing;
  final ListingMatch match;
  final int people;
  final VoidCallback onCompare, onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(JsRadius.xl), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: JsLabel(listingText(context, listing.titleEn), role: JsText.labelL)),
          if (listing.isDemo) JsLabel(context.tr('DEMO', 'تجريبي'), role: JsText.caps, color: c.textAccent),
        ]),
        JsLabel('${listingText(context, listing.providerName)} · ${context.tr(listing.town.nameEn, listing.town.nameAr)}', role: JsText.bodyS, color: c.textSecondary),
        JsLabel('${jodText(context, (listing.pricePerPersonJod * people).toStringAsFixed(0))} · ${match.includedInPlan ? context.tr('in your plan', 'ضمن خطتك') : context.tr('option', 'خيار')}',
            role: JsText.bodyS),
        JsLabel(match.reasons.map((x) => planText(context, x)).join(' · '), role: JsText.bodyS, color: c.textTertiary),
        Wrap(alignment: WrapAlignment.end, children: [
          TextButton(onPressed: onCompare, child: Text(context.tr('Compare', 'قارن'))),
          TextButton(onPressed: onOpen, child: Text(context.tr('Details', 'التفاصيل'))),
        ]),
      ]),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.index, required this.day, required this.why, required this.onRemove});

  /// The AI's reason for this day, or an empty string.
  final String why;
  final ValueChanged<PlanItem> onRemove;
  final int index;
  final PlanDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final date = jsDate(context, day.date);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(JsRadius.xl), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel('${context.tr('Day', 'اليوم')} ${index + 1} · $date · ${context.tr(day.town.nameEn, day.town.nameAr)}', role: JsText.h3),
        if (why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: JsLabel(why, role: JsText.bodyM)),
        if (day.driveMinutes > 0)
          JsLabel(context.tr('About ${day.driveMinutes} min on the road (estimate)', 'حوالي ${day.driveMinutes} دقيقة على الطريق (تقدير)'), role: JsText.bodyS, color: c.textSecondary),
        for (final it in day.items)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 48, child: JsLabel(_hm(it.startMinute), role: JsText.labelM)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(_title(context, it), role: JsText.labelL),
                  JsLabel(
                    '${switch (it.kind) {
                      ItemKind.listing => context.tr('Bookable local trip', 'رحلة محلية قابلة للحجز'),
                      ItemKind.place => context.tr('Suggested place', 'مكان مقترح'),
                      ItemKind.meal => context.tr('Meal', 'وجبة'),
                      ItemKind.leg => context.tr('Travel', 'تنقّل'),
                    }} · ${costText(context, it.cost)}',
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                  if (it.note != null) JsLabel(planText(context, it.note!), role: JsText.bodyS, color: c.textTertiary),
                ]),
              ),
              // Travel between towns holds the day together, so it stays.
              if (it.kind != ItemKind.leg)
                IconButton(
                  tooltip: context.tr('Remove ${_title(context, it)}', 'شيل ${_title(context, it)}'),
                  onPressed: () => onRemove(it),
                  icon: Icon(Icons.close, size: 18, color: c.textTertiary),
                ),
            ]),
          ),
      ]),
    );
  }

  String _title(BuildContext context, PlanItem it) {
    if (it.kind == ItemKind.place) {
      final p = PlannerCatalog.byId(it.refId);
      if (p != null) return context.tr(p.nameEn, p.nameAr);
    }
    if (it.kind == ItemKind.meal) {
      final r = RestaurantCatalog.byId(it.refId);
      if (r != null) return context.tr('Lunch · ${r.nameEn}', 'غداء · ${r.nameAr ?? r.nameEn}');
    }
    return it.kind == ItemKind.listing ? bidi(it.titleEn) : planText(context, it.titleEn);
  }
}
