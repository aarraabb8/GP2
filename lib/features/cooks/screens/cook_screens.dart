import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/models/money.dart';
import '../../bookings/screens/group_trips_screen.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../../payments/test_payment_screen.dart';
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/cook_store.dart';
import '../models/cook.dart';
import '../widgets.dart';

// The tourist's side of home cooks (Figma V5 · K1 to K5). With the server
// functions the cooks and orders are real and the food is paid on delivery.
// Without them everything can be opened, and nothing is ordered.

/// The home cooks, opened from Home.
class HomeCooksScreen extends StatefulWidget {
  const HomeCooksScreen({super.key});

  @override
  State<HomeCooksScreen> createState() => _HomeCooksScreenState();
}

class _HomeCooksScreenState extends State<HomeCooksScreen> {
  final _store = CookStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Home cooks', 'طبخ بيتي')),
        body: JsReadableWidth(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => RefreshIndicator(
              onRefresh: _store.ensureLoaded,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                if (!_store.available && _store.phase == ServicePhase.preview)
                  NotActiveStrip(text: context.tr('These cooks, dishes and prices are samples, not real people.', 'هالطبّاخين والأطباق والأسعار تجريبية، مش أشخاص حقيقيين.')),
                if (_store.available) ...[
                  JsLabel(context.tr('Jordanian food made at home, brought to you. You pay the cook when it arrives.', 'أكل أردني معمول بالبيت وبيوصلك. بتدفع للطبّاخة لما يوصل.'), color: context.js.textSecondary),
                  const SizedBox(height: 14),
                ],
                ServiceLoadState(store: _store, retry: _store.ensureLoaded),
                if (_store.available && _store.shown.isEmpty)
                  StateNotice(
                    icon: Icons.soup_kitchen_outlined,
                    title: context.tr('No home cooks yet', 'لسا ما في طبخ بيتي'),
                    text: context.tr('Cooks appear here after JordanSide checks their papers.', 'الطبّاخات بيظهروا هون بعد ما نراجع أوراقهم.'),
                  ),
                for (final k in _store.shown)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: CookTile(cook: k, onTap: () => cookPush<void>(context, CookScreen(cookId: k.id)))),
              ]),
            ),
          ),
        ),
      );
}

/// K1: a cook's page. [preview] is the cook looking at her own page.
class CookScreen extends StatefulWidget {
  const CookScreen({super.key, required this.cookId, this.preview = false});
  final String cookId;
  final bool preview;

  @override
  State<CookScreen> createState() => _CookScreenState();
}

class _CookScreenState extends State<CookScreen> {
  final _store = CookStore.instance;
  final Map<String, int> _counts = {};
  List<GroupTrip> _trips = const [];

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    await _store.ensureLoaded();
    // A trip that names its cook exists in the samples only.
    if (_store.live) return;
    final list = await BookingStore.instance.groupTrips();
    if (mounted) setState(() => _trips = [for (final t in list.trips) if (t.cookId == widget.cookId) t]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final cook = _store.cook(widget.cookId);
          if (cook == null) {
            return Scaffold(
              backgroundColor: c.canvas,
              appBar: JsTopBar(title: context.tr('Home cook', 'طبخ بيتي')),
              body: _store.available || _store.phase == ServicePhase.preview
                  ? StateNotice(icon: Icons.restaurant_outlined, title: context.tr('This cook is not available', 'هالطبّاخة مش متاحة'))
                  : ServiceLoadState(store: _store, retry: _store.ensureLoaded),
            );
          }
          final name = context.tr(cook.nameEn, cook.nameAr);
          final menu = cook.menu;
          final chosen = menu.any((d) => (_counts[d.id] ?? 0) > 0);
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Home cook', 'طبخ بيتي')),
            bottomNavigationBar: widget.preview || !cook.delivers || menu.isEmpty
                ? null
                : JsCtaBar(children: [
                    FilledButton(
                      onPressed: chosen
                          ? () async {
                              final sent = await cookPush<bool>(context, FoodOrderScreen(cookId: cook.id, counts: {..._counts}));
                              // Sent: empty the basket, so Back cannot order the same again.
                              if (sent == true && mounted) setState(_counts.clear);
                            }
                          : null,
                      child: Text(context.tr('Order for delivery', 'اطلب توصيل')),
                    ),
                  ]),
            body: JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
                if (!_store.available) const NotActiveStrip(),
                Row(children: [
                  JsAvatar(name, size: 72),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      JsLabel(name, role: JsText.h1),
                      JsLabel('${context.tr('Home cook', 'طبخ بيتي')} · ${townOf(context, cook)}', role: JsText.bodyS, color: c.textSecondary),
                      if (cook.sample && !_store.live) ...[
                        const SizedBox(height: 6),
                        JsBadge(context.tr('Sample profile, not checked', 'ملف تجريبي، غير مُتحقَّق منه'), tone: JsTone.warning),
                      ] else if (!cook.sample) ...[
                        const SizedBox(height: 6),
                        JsBadge(context.tr('Papers checked by JordanSide', 'JordanSide راجع أوراقها'), tone: JsTone.success),
                      ],
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                if (cook.wordsEn.isNotEmpty) JsLabel(context.tr(cook.wordsEn, cook.wordsAr)),
                const SizedBox(height: 20),
                JsSectionHeader(title: context.tr('Dishes', 'الأطباق')),
                const SizedBox(height: 8),
                if (menu.isEmpty) StateNotice(icon: Icons.restaurant_outlined, title: context.tr('No dishes right now', 'ما في أطباق هلأ')),
                for (final d in menu)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: JsCard(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            JsLabel(context.tr(d.nameEn, d.nameAr), role: JsText.title),
                            if (d.aboutEn.isNotEmpty) JsLabel(context.tr(d.aboutEn, d.aboutAr), role: JsText.bodyS, color: c.textSecondary),
                            JsLabel('${context.tr('Has', 'فيه')}: ${factsText(context, d)}', role: JsText.bodyS, color: c.textTertiary),
                            const SizedBox(height: 4),
                            JsLabel(jod(context, d.price), role: JsText.labelL, color: c.textAccent),
                          ]),
                        ),
                        if (cook.delivers && !widget.preview) DishCounter(dish: d, value: _counts[d.id] ?? 0, onChanged: (v) => setState(() => _counts[d.id] = v)),
                      ]),
                    ),
                  ),
                const SizedBox(height: 6),
                JsNotice(
                  tone: JsTone.brand,
                  icon: Icons.delivery_dining_outlined,
                  title: cook.delivers ? context.tr('Delivery in ${cook.town.nameEn}', 'توصيل داخل ${cook.town.nameAr}') : context.tr('Only on trips with a guide', 'بس مع رحلات المرشدين'),
                  text: cook.delivers
                      ? '${context.tr('Delivery ${jod(context, cook.deliveryFee)}', 'التوصيل ${jod(context, cook.deliveryFee)}')}. ${issueText(context, FoodIssue.tooLate, cook)}'
                      : context.tr('The food is brought to the place where the trip eats.', 'الأكل بيوصل للمكان اللي بتوكل فيه الرحلة.'),
                ),
                if (_trips.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  JsSectionHeader(title: context.tr('Trips with this food', 'رحلات فيها هالأكل')),
                  const SizedBox(height: 8),
                  for (final t in _trips)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: MenuRow(
                        icon: Icons.hiking,
                        title: context.tr(t.titleEn, t.titleAr),
                        subtitle: '${jsDate(context, t.start)} · ${jod(context, t.pricePerSeat)}',
                        onTap: widget.preview ? null : () => cookPush<void>(context, GroupTripDetailScreen(trip: t, store: BookingStore.instance)),
                      ),
                    ),
                ],
              ]),
            ),
          );
        },
      );
}

/// K2: how many, when and where.
class FoodOrderScreen extends StatefulWidget {
  const FoodOrderScreen({super.key, required this.cookId, required this.counts});
  final String cookId;
  final Map<String, int> counts;

  @override
  State<FoodOrderScreen> createState() => _FoodOrderScreenState();
}

class _FoodOrderScreenState extends State<FoodOrderScreen> {
  final _store = CookStore.instance;
  late final Map<String, int> _counts = {...widget.counts};
  final _place = TextEditingController();
  final _notes = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _day;
  int _hour = 13;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _place.addListener(() => setState(() {}));
    _phone.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _place.dispose();
    _notes.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// On the server: no payment in the app, the cook is paid on delivery.
  Future<void> _send(Cook cook, DateTime when) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FoodOrder? order;
    var refused = false;
    final ok = await tryServer(context, () async {
      final (issue, made) = await _store.placeOrder(cook: cook, counts: _counts, when: when, place: _place.text, phone: _phone.text, notes: _notes.text);
      order = made;
      refused = issue != null;
      if (issue != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(issueText(context, issue, cook))));
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && order != null) await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => FoodOrderStatusScreen(orderId: order!.id)), result: true);
    if (ok && order == null && !refused && mounted) {
      // Sent, but the list could not be read again: do not leave the form open.
      messenger.showSnackBar(SnackBar(content: Text(context.tr('Your order was sent. Find it in Bookings.', 'انبعث طلبك. بتلاقيه بحجوزاتي.'))));
      navigator.pop(true);
    }
  }

  Future<void> _pay(Cook cook, DateTime when, Jod food) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final card = await openTestPayment(
      context,
      title: context.tr('Food from ${cook.nameEn}', 'أكل من ${cook.nameAr}'),
      lines: [(context.tr('Food', 'الأكل'), food), (context.tr('Delivery', 'التوصيل'), cook.deliveryFee)],
      note: context.tr('If ${cook.nameEn} can’t take the order, you get all of it back.', 'إذا ${cook.nameAr} ما قدرت تاخذ الطلب، بترجعلك كل المصاري.'),
    );
    if (!mounted) return;
    if (card == null) {
      setState(() => _busy = false);
      return;
    }
    final (issue, order) = await _store.placeOrder(cook: cook, counts: _counts, when: when, place: _place.text, notes: _notes.text, card: card);
    if (!mounted) return;
    setState(() => _busy = false);
    if (order == null) {
      messenger.showSnackBar(SnackBar(content: Text(issueText(context, issue!, cook))));
      return;
    }
    await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => FoodOrderStatusScreen(orderId: order.id)), result: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final cook = _store.cook(widget.cookId);
          if (cook == null) return Scaffold(appBar: JsTopBar(title: context.tr('Your order', 'طلبك')), body: const SizedBox.shrink());
          final first = _store.firstDay(cook);
          final day = _day ?? first;
          final when = DateTime(day.year, day.month, day.day, _hour);
          final issue = _store.problemWith(cook, _counts, when, delivery: true);
          final food = cook.menu.fold(Jod.zero, (sum, d) => sum + d.price * (_counts[d.id] ?? 0));
          final total = food + cook.deliveryFee;
          final guest = _store.live && !_store.signedIn;
          final ready = !guest && issue == null && _place.text.trim().length >= 3 && !_busy && (!_store.live || phoneLooksRight(_phone.text));
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Your order', 'طلبك')),
            bottomNavigationBar: JsCtaBar(children: [
              if (food > Jod.zero) ...[
                JsLabel(
                  context.tr('Food ${jod(context, food)} + delivery ${jod(context, cook.deliveryFee)}', 'الأكل ${jod(context, food)} + التوصيل ${jod(context, cook.deliveryFee)}'),
                  role: JsText.bodyS,
                  color: c.textSecondary,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                onPressed: ready ? () => _store.live ? _send(cook, when) : _pay(cook, when, food) : null,
                child: Text(_store.live
                    ? context.tr('Send the order · ${jod(context, total)}', 'ابعث الطلب · ${jod(context, total)}')
                    : context.tr('Continue · ${jod(context, total)}', 'كمّل · ${jod(context, total)}')),
              ),
            ]),
            body: JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
                if (!_store.available) const NotActiveStrip(),
                if (guest) ...[const SignInToUse(), const SizedBox(height: 14)],
                JsLabel(context.tr('From ${cook.nameEn}', 'من ${cook.nameAr}'), role: JsText.h2),
                const SizedBox(height: 12),
                JsCard(
                  child: Column(children: [
                    for (final d in cook.menu)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              JsLabel(context.tr(d.nameEn, d.nameAr), role: JsText.labelL),
                              JsLabel(jod(context, d.price), role: JsText.bodyS, color: c.textSecondary),
                            ]),
                          ),
                          DishCounter(dish: d, value: _counts[d.id] ?? 0, onChanged: (v) => setState(() => _counts[d.id] = v)),
                        ]),
                      ),
                  ]),
                ),
                const SizedBox(height: 18),
                JsLabel(context.tr('When', 'متى'), role: JsText.title),
                const SizedBox(height: 8),
                MenuRow(
                  icon: Icons.calendar_today_outlined,
                  title: jsDate(context, day),
                  subtitle: context.tr('Change the day', 'غيّر اليوم'),
                  onTap: () async {
                    final d = await pickDay(context: context, initialDate: day, firstDate: first, lastDate: first.add(const Duration(days: 60)));
                    if (d != null) setState(() => _day = d);
                  },
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  JsChip(label: context.tr('Lunch, 13:00', 'غدا، 13:00'), selected: _hour == 13, onTap: () => setState(() => _hour = 13)),
                  JsChip(label: context.tr('Dinner, 19:00', 'عشا، 19:00'), selected: _hour == 19, onTap: () => setState(() => _hour = 19)),
                ]),
                const SizedBox(height: 18),
                TextField(
                  key: const ValueKey('food-place'),
                  controller: _place,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: context.tr('Deliver to', 'وين نوصّله'),
                    hintText: context.tr('Hotel name or street', 'اسم الفندق أو الشارع'),
                    helperText: _store.live
                        ? context.tr('${cook.nameEn} sees this only after accepting. It is removed when the order ends.', '${cook.nameAr} بتشوفه بس بعد ما تقبل الطلب، وبنحذفه لما يخلص الطلب.')
                        : context.tr('Only your driver and ${cook.nameEn} see this.', 'بس السائق و${cook.nameAr} بيشوفوا هالإشي.'),
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 8),
                if (_store.live) ...[PhoneField(controller: _phone), const SizedBox(height: 8)],
                TextField(
                  controller: _notes,
                  maxLines: 2,
                  maxLength: 300,
                  decoration: InputDecoration(labelText: context.tr('Allergies or notes', 'حساسية أو ملاحظات')),
                ),
                if (issue != null) ...[
                  JsNotice(tone: JsTone.warning, title: issueText(context, issue, cook)),
                  const SizedBox(height: 12),
                ],
                JsCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(children: [
                    JsKeyValue(context.tr('Food', 'الأكل'), jod(context, food)),
                    JsKeyValue(context.tr('Delivery', 'التوصيل'), jod(context, cook.deliveryFee)),
                    JsKeyValue(context.tr('Total', 'المجموع'), jod(context, total), divider: false),
                  ]),
                ),
                if (_store.live) ...[const SizedBox(height: 12), PayDirectNotice(who: context.tr(cook.nameEn, cook.nameAr), arrival: true)],
              ]),
            ),
          );
        },
      );
}

/// K4 and K5: where the order stands, or what to do when it cannot be made.
class FoodOrderStatusScreen extends StatelessWidget {
  const FoodOrderStatusScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _report(BuildContext context, FoodOrder o) async {
    final text = await askText(context, title: context.tr('What went wrong?', 'شو صار غلط؟'), action: context.tr('Report', 'بلّغ'));
    if (text != null && context.mounted) await tryServer(context, () => CookStore.instance.reportProblem(o.id, text));
  }

  @override
  Widget build(BuildContext context) {
    final store = CookStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final c = context.js;
        final o = store.order(orderId);
        final cook = store.cook(o?.cookId);
        // A cook can leave the list while the order stays.
        if (o == null || (cook == null && !store.live)) return Scaffold(appBar: JsTopBar(title: context.tr('Food order', 'طلب أكل')), body: const SizedBox.shrink());
        final now = store.now();
        final live = store.live;
        final name = cook == null ? bidi(o.cookName) : context.tr(cook.nameEn, cook.nameAr);
        final failed = o.status == FoodStatus.declined || o.isEnded(now);
        final others = [for (final x in store.cooks) if (x.id != o.cookId && x.delivers) x];
        int rank(FoodStatus s) => switch (s) { FoodStatus.accepted => 1, FoodStatus.cooked => 2, FoodStatus.onWay => 3, FoodStatus.delivered => 4, _ => 0 };
        final at = rank(o.status);
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(title: context.tr('Food order', 'طلب أكل')),
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              Align(alignment: AlignmentDirectional.centerStart, child: foodBadge(context, o, now)),
              const SizedBox(height: 8),
              JsLabel(failed ? context.tr('$name can’t cook this order', '$name ما بتقدر تعمل هالطلب') : context.tr('Order from $name', 'طلبك من $name'), role: JsText.h2),
              JsLabel('${bidi(o.number)} · ${jsDate(context, o.when, time: true)}', role: JsText.bodyS, color: c.textSecondary),
              const SizedBox(height: 16),
              if (failed) ...[
                if (live)
                  JsNotice(
                    tone: JsTone.warning,
                    icon: Icons.info_outline,
                    title: context.tr('You pay nothing for this order', 'ما بتدفع إشي على هالطلب'),
                    text: o.reason == null || o.reason!.isEmpty ? null : bidi(o.reason!),
                  )
                else
                JsNotice(
                  tone: JsTone.success,
                  icon: Icons.currency_exchange,
                  title: context.tr('${jod(context, o.total)} goes back to you', '${jod(context, o.total)} بترجعلك'),
                  text: '${o.reason == null || o.reason!.isEmpty ? '' : '${bidi(o.reason!)}\n'}${context.tr('Test mode, no real money moved.', 'وضع تجريبي، ما تحركت مصاري حقيقية.')}',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => CookScreen(cookId: o.cookId))),
                  child: Text(context.tr('Choose another day', 'اختر يوم ثاني')),
                ),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  JsSectionHeader(title: context.tr('Other cooks', 'طبّاخات ثانيين')),
                  const SizedBox(height: 8),
                  for (final x in others)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CookTile(cook: x, onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => CookScreen(cookId: x.id)))),
                    ),
                ],
              ] else if (o.status == FoodStatus.cancelled)
                JsNotice(tone: JsTone.neutral, title: context.tr('You cancelled this order', 'أنت لغيت هالطلب'), text: live ? context.tr('You pay nothing for it.', 'ما بتدفع عليه إشي.') : context.tr('All of it goes back to you. Test mode, no real money moved.', 'بترجعلك كل المصاري. وضع تجريبي، ما تحركت مصاري حقيقية.'))
              else
                JsCard(
                  child: Column(children: [
                    StepLine(title: live ? context.tr('Order sent', 'انبعث الطلب') : context.tr('Paid', 'مدفوع'), done: true),
                    StepLine(
                      title: context.tr('$name accepted', '$name قبلت'),
                      text: at == 0 ? context.tr('The answer comes within ${o.hoursLeft(now)} hours', 'الرد خلال ${o.hoursLeft(now)} ساعة') : null,
                      done: at >= 1,
                    ),
                    StepLine(title: context.tr('Cooked', 'جاهز'), done: at >= 2),
                    StepLine(title: context.tr('On its way', 'بالطريق'), done: at >= 3),
                    StepLine(title: context.tr('Delivered', 'وصل'), done: at >= 4, last: true),
                  ]),
                ),
              const SizedBox(height: 16),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  for (final l in o.lines) JsKeyValue('${l.count} × ${context.tr(l.nameEn, l.nameAr)}', jod(context, l.total)),
                  JsKeyValue(context.tr('Delivery', 'التوصيل'), jod(context, o.delivery)),
                  JsKeyValue(context.tr('Total', 'المجموع'), jod(context, o.total)),
                  if (o.card != null) JsKeyValue(context.tr('Paid, test', 'مدفوع، تجريبي'), cardLabel(context, o.card!)),
                  if (live) JsKeyValue(context.tr('Payment', 'الدفع'), context.tr('To the cook, on delivery', 'للطبّاخة عند الاستلام')),
                  // The address is removed when the order ends.
                  JsKeyValue(context.tr('Deliver to', 'وين نوصّله'), o.place.isEmpty ? context.tr('Removed', 'انحذف') : bidi(o.place), divider: false),
                ]),
              ),
              if (o.problem != null) ...[
                const SizedBox(height: 12),
                JsNotice(tone: JsTone.warning, icon: Icons.report_outlined, title: context.tr('You reported a problem', 'بلّغت عن مشكلة'), text: bidi(o.problem!)),
              ],
              const SizedBox(height: 16),
              // Nobody plays the other cooks, so the visitor answers for them.
              if (!live && cook != null && !cook.mine && (o.isWaiting(now) || store.canAdvance(o)))
                TextButton(
                  onPressed: () => o.isWaiting(now) ? store.accept(o.id) : store.advance(o.id),
                  child: Text(context.tr('Demo: next step as the cook', 'تجربة: الخطوة الجاية كأنك الطبّاخة')),
                ),
              if (o.isWaiting(now))
                OutlinedButton(onPressed: () => tryServer(context, () => store.cancel(o.id)), child: Text(context.tr('Cancel the order', 'إلغاء الطلب')))
              else if ((o.isActive || o.status == FoodStatus.delivered) && o.problem == null)
                OutlinedButton(onPressed: () => _report(context, o), child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة'))),
            ]),
          ),
        );
      },
    );
  }
}

/// A small dialog with one text field. Null when closed or left empty.
Future<String?> askText(BuildContext context, {required String title, required String action}) => showDialog<String>(context: context, builder: (_) => _AskText(title: title, action: action));

class _AskText extends StatefulWidget {
  const _AskText({required this.title, required this.action});
  final String title, action;

  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: TextField(controller: _text, autofocus: true, maxLines: 3, maxLength: 300, onChanged: (_) => setState(() {})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel', 'إلغاء'))),
          FilledButton(onPressed: _text.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text.trim()), child: Text(widget.action)),
        ],
      );
}

/// A food order in the Trips tab.
class FoodOrderTile extends StatelessWidget {
  const FoodOrderTile({super.key, required this.order});
  final FoodOrder order;

  @override
  Widget build(BuildContext context) {
    final cook = CookStore.instance.cook(order.cookId);
    if (cook == null && order.cookName.isEmpty) return const SizedBox.shrink();
    return JsCard(
      onTap: () => cookPush<void>(context, FoodOrderStatusScreen(orderId: order.id)),
      child: Row(children: [
        Icon(Icons.restaurant_outlined, color: context.js.textBrand),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(cook == null ? context.tr('Food from ${order.cookName}', 'أكل من ${bidi(order.cookName)}') : context.tr('Food from ${cook.nameEn}', 'أكل من ${cook.nameAr}'), role: JsText.labelL),
            JsLabel('${linesText(context, order)} · ${jsDate(context, order.when, time: true)}', role: JsText.bodyS, color: context.js.textSecondary),
            const SizedBox(height: 6),
            foodBadge(context, order, CookStore.instance.now()),
          ]),
        ),
      ]),
    );
  }
}
