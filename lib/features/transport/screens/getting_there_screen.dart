import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper;
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../profile/screens/profile_settings_screens.dart' show SendFeedbackScreen;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow;
import '../../trips/data/trip_plan_store.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/trip_actions.dart' show planTitle;
import '../data/ride_store.dart';
import '../data/transport_estimator.dart';
import '../models/ride.dart';
import 'ride_screens.dart';
import 'transport_estimator_screen.dart';

// Getting there (Figma V2 · page 52, X1–X4). Prices and times come from the
// sourced estimates in TransportEstimator. What nobody checked says
// "Not verified" instead of a guess. Ride offers exist only in the demo.

void _push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

String townName(BuildContext context, JordanTown t) => context.tr(t.nameEn, t.nameAr);

/// "Amman to Petra" with an arrow-free wording in both languages.
String routeName(BuildContext context, JordanTown from, JordanTown to) =>
    context.tr('${from.nameEn} to ${to.nameEn}', '${from.nameAr} إلى ${to.nameAr}');

String peopleText(BuildContext context, int n) =>
    context.isRtl ? arCount(n, one: 'شخص واحد', two: 'شخصان', few: 'أشخاص', many: 'شخصًا') : '$n ${n == 1 ? 'person' : 'people'}';

/// The town a plan is about, when its region or title names one.
JordanTown? townOfPlan(TripPlan p) {
  final t = '${p.region ?? ''} ${p.title}'.toLowerCase();
  bool has(List<String> words) => words.any(t.contains);
  if (has(['petra', 'wadi musa', 'بترا'])) return JordanTown.wadiMusa;
  if (has(['wadi rum', 'wadirum', 'وادي رم'])) return JordanTown.wadiRum;
  if (has(['dead sea', 'deadsea', 'البحر الميت'])) return JordanTown.deadSea;
  if (has(['aqaba', 'عقبة'])) return JordanTown.aqaba;
  if (has(['jerash', 'جرش'])) return JordanTown.jerash;
  if (has(['ajloun', 'عجلون'])) return JordanTown.ajloun;
  if (has(['madaba', 'مادبا'])) return JordanTown.madaba;
  if (has(['karak', 'كرك'])) return JordanTown.karak;
  if (has(['dana', 'ضانا'])) return JordanTown.dana;
  return null;
}

class GettingThereScreen extends StatefulWidget {
  const GettingThereScreen({super.key, this.to, this.date, this.people = 2});
  final JordanTown? to;
  final DateTime? date;
  final int people;

  @override
  State<GettingThereScreen> createState() => _GettingThereScreenState();
}

class _GettingThereScreenState extends State<GettingThereScreen> {
  JordanTown _from = JordanTown.amman;
  late JordanTown _to = widget.to ?? JordanTown.wadiMusa;
  late DateTime _date;
  late int _people = widget.people.clamp(1, 14);
  final _plans = TripPlanStore.instance;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DemoClock.now());
    final d = widget.date;
    _date = d != null && d.isAfter(today) ? DateUtils.dateOnly(d) : today.add(const Duration(days: 1));
    if (_to == _from) _from = JordanTown.madaba;
    RideStore.instance.ensureLoaded();
    _plans.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _town(String label, JordanTown value, ValueChanged<JordanTown> onChanged) => DropdownButtonFormField<JordanTown>(
        key: ValueKey('$label-${value.name}'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(townName(context, t), overflow: TextOverflow.ellipsis))],
        onChanged: (t) {
          if (t != null) setState(() => onChanged(t));
        },
      );

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final today = DateUtils.dateOnly(DemoClock.now());
    final planned = [
      for (final p in _plans.plans)
        if (townOfPlan(p) case final t?) (p, t),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Getting there', 'كيف أوصل')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: _from == _to ? null : () => _push(context, CompareWaysScreen(from: _from, to: _to, date: _date, people: _people)),
          child: Text(context.tr('Compare ways to get there', 'قارن طرق الوصول')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          JsLabel(context.tr('Where are you going?', 'لوين رايح؟'), role: JsText.h2),
          const SizedBox(height: 14),
          _town(context.tr('From', 'من'), _from, (t) => _from = t),
          const SizedBox(height: 12),
          _town(context.tr('To', 'إلى'), _to, (t) => _to = t),
          if (_from == _to) ...[
            const SizedBox(height: 6),
            JsLabel(context.tr('Pick two different towns.', 'اختر مكانين مختلفين.'), role: JsText.bodyS, color: c.danger),
          ],
          const SizedBox(height: 14),
          MenuRow(
            icon: Icons.calendar_today_outlined,
            title: context.tr('Date', 'التاريخ'),
            subtitle: jsDate(context, _date),
            onTap: () async {
              final d = await pickDay(context: context, initialDate: _date, firstDate: today, lastDate: today.add(const Duration(days: 365)));
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 10),
          JsCard(
            child: Row(children: [
              Expanded(child: JsLabel(context.tr('People', 'عدد الأشخاص'), role: JsText.labelL)),
              CountStepper(value: _people, min: 1, max: 14, onChanged: (v) => setState(() => _people = v)),
            ]),
          ),
          if (planned.isNotEmpty) ...[
            const SizedBox(height: 22),
            JsSectionHeader(title: context.tr('From your plan', 'من خطتك')),
            const SizedBox(height: 8),
            for (final (p, town) in planned.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MenuRow(
                  icon: Icons.route_outlined,
                  title: bidi(planTitle(context, p.title)),
                  subtitle: '${townName(context, town)} · ${p.date == null ? context.tr('Date not set', 'التاريخ غير محدد') : jsDate(context, p.date!)}',
                  onTap: () => setState(() {
                    _to = town;
                    if (_from == town) _from = JordanTown.amman;
                    if (p.date != null && !p.date!.isBefore(today)) _date = DateUtils.dateOnly(p.date!);
                    _people = p.people.clamp(1, 14);
                  }),
                ),
              ),
          ],
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => _push(context, const TransportEstimatorScreen()),
            icon: const Icon(Icons.payments_outlined, size: 18),
            label: Text(context.tr('All fare estimates and sources', 'كل تقديرات الأجرة ومصادرها')),
          ),
        ]),
      ),
    );
  }
}

enum _WayKind { ride, shared, bus, app, taxi }

String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Ride apps reported as licensed in Jordan, with their own sites. Checked by
/// web search on 24 Dec 2026; the regulator's list itself was not opened.
const _rideApps = [('Uber', 'https://www.uber.com'), ('Careem', 'https://www.careem.com')];

/// One way to travel. [total] is for the whole group, in JOD.
class _Way {
  const _Way(this.kind, {this.low, this.high, this.perPerson = false, this.offer, this.estimate});
  final _WayKind kind;
  final double? low, high;
  final bool perPerson;
  final RideOffer? offer;
  final TransportEstimate? estimate;

  double? total(int people) => low == null ? null : low! * (perPerson ? people : 1);
}

/// X2 / X4: the ways side by side.
class CompareWaysScreen extends StatefulWidget {
  const CompareWaysScreen({super.key, required this.from, required this.to, required this.date, required this.people});
  final JordanTown from, to;
  final DateTime date;
  final int people;

  @override
  State<CompareWaysScreen> createState() => _CompareWaysScreenState();
}

class _CompareWaysScreenState extends State<CompareWaysScreen> {
  JordanTown get from => widget.from;
  JordanTown get to => widget.to;
  DateTime get date => widget.date;
  int get people => widget.people;

  /// Cheapest first, or the easiest (door to door in one booking) first.
  /// There is no "fastest": nobody checked travel times.
  bool _byPrice = true;


  List<_Way> _ways(RideStore store) {
    final estimates = TransportEstimator.estimate(from, to);
    final offers = [
      // Sample offers never compete with the checked estimates outside the demo.
      for (final o in store.available ? store.offersBetween(from, to) : const <RideOffer>[])
        if (store.seatsLeft(o, date) >= people) o,
    ]..sort((a, b) => a.price.compareTo(b.price));
    final private = offers.where((o) => !o.perPerson).firstOrNull;
    final shared = offers.where((o) => o.perPerson).firstOrNull;
    final bus = estimates.firstWhere((e) => e.mode == TransportMode.jettBus);
    final taxi = estimates.firstWhere((e) => e.mode == TransportMode.taxiMeter);
    final app = estimates.firstWhere((e) => e.mode == TransportMode.rideHailing);
    return [
      if (private != null) _Way(_WayKind.ride, low: private.price.fils / 1000, high: private.price.fils / 1000, offer: private),
      if (shared != null) _Way(_WayKind.shared, low: shared.price.fils / 1000, high: shared.price.fils / 1000, perPerson: true, offer: shared),
      _Way(_WayKind.app, low: app.minJod, high: app.maxJod, estimate: app),
      _Way(_WayKind.bus, low: bus.minJod, high: bus.maxJod, perPerson: true, estimate: bus),
      _Way(_WayKind.taxi, low: taxi.minJod, high: taxi.maxJod, estimate: taxi),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = RideStore.instance;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: routeName(context, from, to)),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final ways = _ways(store);
            final priced = [for (final w in ways) if (w.low != null) w]..sort((a, b) => a.total(people)!.compareTo(b.total(people)!));
            final cheapest = priced.length > 1 ? priced.first : null;
            final checked = ways.any((w) => w.kind != _WayKind.taxi && w.kind != _WayKind.app && w.low != null);
            // Ways with no price go last.
            final shown = _byPrice ? [...priced, for (final w in ways) if (w.low == null) w] : ways;
            return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              JsLabel('${jsDate(context, date)} · ${peopleText(context, people)}', color: c.textSecondary),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                JsChip(label: context.tr('Cheapest', 'الأرخص'), selected: _byPrice, onTap: () => setState(() => _byPrice = true)),
                JsChip(label: context.tr('Easiest', 'الأسهل'), selected: !_byPrice, onTap: () => setState(() => _byPrice = false)),
              ]),
              const SizedBox(height: 14),
              if (!checked) ...[
                JsNotice(
                  tone: JsTone.warning,
                  icon: Icons.help_outline,
                  title: context.tr('We have no checked information for this route', 'ما عنا معلومات مؤكدة عن هالطريق'),
                  text: context.tr('We would rather say so than guess a time or a price.', 'بنفضّل نحكيلك هيك على إنا نخمّن وقت أو سعر.'),
                ),
                const SizedBox(height: 12),
              ],
              for (final w in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _WayCard(way: w, people: people, cheapest: identical(w, cheapest), onTap: () => _open(context, w)),
                ),
              const SizedBox(height: 6),
              if (!store.available) ...[
                JsNotice(
                  title: context.tr('Booking a ride in the app is not active yet', 'حجز المشاوير من التطبيق لسا مش مفعّل'),
                  text: context.tr('You can compare prices here and book with the operator.', 'بتقدر تقارن الأسعار هون وتحجز من الشركة نفسها.'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                  onPressed: () => _push(context, RideOffersScreen(from: from, to: to, date: date, people: people)),
                  icon: const Icon(Icons.directions_car_outlined, size: 18),
                  label: Text(store.available
                      ? context.tr('All ride offers', 'كل عروض المشاوير')
                      : context.tr('See how booking a ride will work', 'شوف كيف رح يكون حجز المشوار')),
                ),
              const SizedBox(height: 14),
              JsLabel(
                context.tr('Estimates checked on ${TransportEstimator.checkedOn}. Confirm the price before you ride.', 'التقديرات تم فحصها بتاريخ ${bidi(TransportEstimator.checkedOn)}. تأكد من السعر قبل ما تركب.'),
                role: JsText.bodyS,
                color: c.textTertiary,
              ),
            ]);
          },
        ),
      ),
    );
  }

  void _open(BuildContext context, _Way w) => _push(
        context,
        w.offer != null
            ? RideOfferScreen(offerId: w.offer!.id, date: date, people: people)
            : RouteStepsScreen(from: from, to: to, estimate: w.estimate!),
      );
}

class _WayCard extends StatelessWidget {
  const _WayCard({required this.way, required this.people, required this.cheapest, required this.onTap});
  final _Way way;
  final int people;
  final bool cheapest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final (icon, name, text) = switch (way.kind) {
      _WayKind.ride => (Icons.directions_car_outlined, context.tr('Private ride', 'مشوار خاص'), context.tr('Door to door, booked in the app', 'من الباب للباب، بتحجزه من التطبيق')),
      _WayKind.shared => (Icons.airport_shuttle_outlined, context.tr('Shared minibus', 'ميني باص مشترك'), context.tr('Fixed time, booked in the app', 'موعد ثابت، بتحجزه من التطبيق')),
      _WayKind.bus => (Icons.directions_bus_outlined, context.tr('Bus', 'باص'), way.low == null ? context.tr('Ask before you go', 'اسأل قبل ما تروح') : context.tr('JETT tourist bus', 'باص جت السياحي')),
      _WayKind.app => (Icons.phone_android_outlined, context.tr('Ride app', 'تطبيق توصيل'), context.tr('Uber or Careem. The real price is the one in their app.', 'أوبر أو كريم. السعر الحقيقي هو اللي بتطبيقهم.')),
      _WayKind.taxi => (Icons.local_taxi_outlined, context.tr('Taxi', 'تاكسي'), context.tr('Estimate from the meter tariff', 'تقدير من تعرفة العداد')),
    };
    final price = way.low == null
        ? context.tr('Not verified', 'غير مؤكد')
        : jodText(context, '${way.offer == null ? '≈ ' : ''}${_n(way.low!)}${way.high == way.low ? '' : '–${_n(way.high!)}'}');
    return JsCard(
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: c.textBrand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(name, role: JsText.title),
            JsLabel(text, role: JsText.bodyS, color: c.textSecondary),
            if (cheapest || way.kind == _WayKind.ride || way.offer != null) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (way.kind == _WayKind.ride) JsBadge(context.tr('Easiest', 'الأسهل'), tone: JsTone.brand),
                if (cheapest) JsBadge(context.tr('Cheapest', 'الأرخص'), tone: JsTone.success),
                if ((way.offer?.sample ?? false) && !RideStore.instance.live) JsBadge(context.tr('Sample offer', 'عرض تجريبي'), tone: JsTone.info),
              ]),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          JsLabel(price, role: JsText.labelL, color: way.low == null ? c.textTertiary : c.textAccent),
          if (way.low != null)
            JsLabel(way.perPerson ? context.tr('Per person', 'للشخص') : context.tr('For the car', 'للسيارة'), role: JsText.bodyS, color: c.textTertiary),
        ]),
      ]),
    );
  }
}

/// X3: step by step for a bus or taxi, with the source and the check date.
class RouteStepsScreen extends StatelessWidget {
  const RouteStepsScreen({super.key, required this.from, required this.to, required this.estimate});
  final JordanTown from, to;
  final TransportEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final e = estimate;
    final bus = e.mode == TransportMode.jettBus;
    final app = e.mode == TransportMode.rideHailing;
    final name = bus ? context.tr('Bus', 'باص') : app ? context.tr('Ride app', 'تطبيق توصيل') : context.tr('Taxi', 'تاكسي');
    final steps = <(String, String)>[
      if (!e.hasPrice)
        (context.tr('Ask before you go', 'اسأل قبل ما تروح'), context.tr(e.noteEn, e.noteAr))
      else if (bus) ...[
        (context.tr('Book the day before', 'احجز قبل بيوم'), context.tr('Seats can run out', 'المقاعد ممكن تخلص')),
        (context.tr('Bring your ID or passport', 'خذ معك هويتك أو جوازك'), context.tr('You may be asked for it when you board', 'ممكن يطلبوها وأنت طالع')),
        (context.tr('Times and price', 'المواعيد والسعر'), context.tr(e.noteEn, e.noteAr)),
      ] else if (app) ...[
        (context.tr('Usual price ≈ ${jodText(context, '${_n(e.minJod!)}–${_n(e.maxJod!)}')}', 'السعر المعتاد ≈ ${jodText(context, '${_n(e.minJod!)}–${_n(e.maxJod!)}')}'), context.tr(e.noteEn, e.noteAr)),
        (context.tr('Compare both apps', 'قارن بين التطبيقين'), context.tr('Write the same trip in each one and look at the price before you confirm', 'اكتب نفس المشوار بكل واحد وشوف السعر قبل ما تأكد')),
        (context.tr('Book and pay in the app itself', 'احجز وادفع من التطبيق نفسه'), context.tr('Long trips may have no driver. Have a second way ready.', 'المشاوير الطويلة ممكن ما يكون إلها سائق. خلّي عندك طريقة ثانية.')),
      ] else ...[
        (context.tr('Agree on the price first', 'اتفق على السعر أولًا'), context.tr(e.noteEn, e.noteAr)),
        (context.tr('Share your trip', 'شارك رحلتك'), context.tr('Send the car number to someone you know', 'ابعث رقم السيارة لحدا بتعرفه')),
      ],
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: name),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          JsLabel(routeName(context, from, to), role: JsText.h2),
          const SizedBox(height: 14),
          JsLabel(context.tr('Step by step', 'خطوة بخطوة'), role: JsText.title),
          const SizedBox(height: 8),
          JsCard(
            child: Column(children: [
              for (final (i, (title, text)) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(radius: 13, backgroundColor: c.oliveTint, child: JsLabel('${i + 1}', role: JsText.labelM, color: c.textBrand)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        JsLabel(title, role: JsText.labelL),
                        JsLabel(text, role: JsText.bodyS, color: c.textSecondary),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
          if (app) ...[
            const SizedBox(height: 12),
            for (final (title, url) in _rideApps)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(context.tr('Open $title', 'افتح $title')),
                ),
              ),
          ],
          const SizedBox(height: 14),
          JsLabel(context.tr('Sources, checked ${TransportEstimator.checkedOn}', 'المصادر، تم الفحص ${bidi(TransportEstimator.checkedOn)}'), role: JsText.bodyS, color: c.textSecondary),
          for (final s in e.sources)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => launchUrl(Uri.parse(s.url), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.link, size: 16),
                label: Text(s.title, overflow: TextOverflow.ellipsis),
              ),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final done = context.tr('Added to your plan', 'انضافت لخطتك');
              await TripPlanStore.instance.addItem(
                kind: TripItemKind.transport,
                title: '${bus ? 'Bus' : app ? 'Ride app' : 'Taxi'}, ${from.nameEn} to ${to.nameEn}',
                pricePerPerson: bus ? (e.minJod ?? 0).round() : 0,
                detail: bus || !e.hasPrice ? null : 'About JOD ${_n(e.minJod!)}–${_n(e.maxJod!)} for the car',
              );
              messenger.showSnackBar(SnackBar(content: Text(done)));
            },
            child: Text(context.tr('Add to my plan', 'أضف لخطتي')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _push(context, const SendFeedbackScreen()),
            child: Text(context.tr('Price is different? Tell us', 'السعر مختلف؟ خبّرنا')),
          ),
        ]),
      ),
    );
  }
}
