import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../experience_requests/screens/local_screens.dart' show TravellerRequestsRow;
import '../../planner/demo_listing_text.dart' show listingText;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../data/cook_store.dart';
import '../models/cook.dart';
import '../widgets.dart';
import 'cook_screens.dart';

// Home cook workspace (Figma V5 · C1 to C7). In the demo the visitor plays the
// sample cook "Umm Saeed". With the server an approved food provider opens a
// kitchen page first, then works with real orders.

String _from(BuildContext context, FoodOrder o) =>
    o.forTrip ? (o.byVisitor ? context.tr('Demo guide', 'مرشد تجريبي') : listingText(context, o.person)) : (o.byVisitor ? context.tr('Demo tourist', 'سائح تجريبي') : bidi(o.person));

String _hours(BuildContext context, int n) =>
    context.tr(n == 1 ? '1 hour' : '$n hours', arCount(n, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة'));

/// Reads "5" or "5.5" as a price from half a dinar to 100, or null.
Jod? _parsePrice(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return v == null || v < 0.5 || v > 100 ? null : Jod.fils((v * 1000).round());
}

class CookWorkspaceScreen extends StatefulWidget {
  const CookWorkspaceScreen({super.key});

  @override
  State<CookWorkspaceScreen> createState() => _CookWorkspaceScreenState();
}

class _CookWorkspaceScreenState extends State<CookWorkspaceScreen> {
  final _store = CookStore.instance;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _reading = false;

  /// Reads again when a tab opens or on Refresh, so new requests show.
  Future<void> _reload() async {
    if (_reading) return;
    setState(() => _reading = true);
    await _load();
    if (mounted) setState(() => _reading = false);
  }

  void _openTab(int i) {
    setState(() => _tab = i);
    _reload();
  }

  Future<void> _load() => ServerCalls.source == null ? _store.ensureLoaded() : _store.loadKitchen();

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final tabs = [
      (Icons.wb_sunny_outlined, context.tr('Today', 'اليوم')),
      (Icons.inbox_outlined, context.tr('Requests', 'الطلبات')),
      (Icons.restaurant_menu, context.tr('Dishes', 'الأطباق')),
      (Icons.calendar_month_outlined, context.tr('Calendar', 'التقويم')),
      (Icons.account_balance_wallet_outlined, context.tr('Earnings', 'الأرباح')),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: _tab == 2 ? context.tr('My dishes', 'أطباقي') : tabs[_tab].$2,
        trailing: _tab == 1 ? IconButton(onPressed: _reading ? null : _reload, tooltip: context.tr('Refresh', 'تحديث'), icon: const Icon(Icons.refresh)) : null,
      ),
      body: JsReadableWidth(
        child: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            if (_store.phase == ServicePhase.preview && !DemoMode.isActive) {
              return ListView(padding: const EdgeInsets.all(20), children: [
                JsNotice(
                  tone: JsTone.info,
                  icon: Icons.storefront_outlined,
                  title: context.tr('Your tools are not open yet', 'أدواتك لسا ما فتحت'),
                  text: context.tr('You are approved. Your tools open here as soon as JordanSide turns this service on.', 'أنت معتمد. أدواتك بتفتح هون أول ما JordanSide يشغّل هالخدمة.'),
                ),
              ]);
            }
            final cook = _store.mine;
            if (cook == null && _store.live && _store.kitchenLoaded) return const _OpenKitchen();
            if (cook == null) return ListView(padding: const EdgeInsets.all(20), children: [ServiceLoadState(store: _store, retry: _load, waiting: true)]);
            return RefreshIndicator(onRefresh: _load, child: switch (_tab) {
              0 => _Today(cook: cook, onRequests: () => _openTab(1)),
              // These two read the store themselves: a const page would keep the old list.
              1 => _Requests(store: _store),
              2 => _Dishes(cook: cook),
              3 => _Calendar(cook: cook),
              _ => _Earnings(store: _store),
            });
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBg,
        indicatorColor: c.accent,
        selectedIndex: _tab,
        onDestinationSelected: _openTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => JsType.of(context, JsText.labelM, color: s.contains(WidgetState.selected) ? c.navFg : c.navFgMuted)),
        destinations: [
          for (final (icon, label) in tabs)
            NavigationDestination(icon: Icon(icon, color: c.navFg), selectedIcon: Icon(icon, color: JsColors.basalt), label: label),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, this.actions = false});
  final FoodOrder order;

  /// Shows the next step of an accepted order.
  final bool actions;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = CookStore.instance;
    final now = store.now();
    final o = order;
    return JsCard(
      onTap: () => cookPush<void>(context, CookOrderScreen(orderId: o.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: JsLabel(linesText(context, o), role: JsText.title)),
          const SizedBox(width: 8),
          JsLabel(jod(context, o.total), role: JsText.labelL, color: c.textAccent),
        ]),
        JsLabel(o.forTrip ? context.tr('Trip: ${o.tripEn}', 'رحلة: ${bidi(o.tripAr ?? '')}') : context.tr('Delivery', 'توصيل'), role: JsText.bodyS, color: c.textSecondary),
        JsLabel('${jsDate(context, o.when, time: true)} · ${_from(context, o)}', role: JsText.bodyS, color: c.textSecondary),
        if (o.notes.isNotEmpty) JsLabel(bidi(o.notes), role: JsText.bodyS, color: c.danger),
        const SizedBox(height: 8),
        if (o.isWaiting(now)) JsBadge(context.tr('${o.hoursLeft(now)} h left', 'باقي ${o.hoursLeft(now)} س'), tone: JsTone.warning) else foodBadge(context, o, now),
        if (actions && store.canAdvance(o)) ...[const SizedBox(height: 10), _NextStep(order: o)],
      ]),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({required this.order});
  final FoodOrder order;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: () => tryServer(context, () => CookStore.instance.advance(order.id)),
        child: Text(switch (CookStore.nextStep(order)) {
          FoodStatus.cooked => context.tr('Mark as ready', 'صار جاهز'),
          FoodStatus.onWay => context.tr('It left with the driver', 'طلع مع السائق'),
          _ => context.tr('Delivered', 'وصل'),
        }),
      );
}

/// C1.
class _Today extends StatelessWidget {
  const _Today({required this.cook, required this.onRequests});
  final Cook cook;
  final VoidCallback onRequests;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = CookStore.instance;
    final now = store.now();
    final waiting = [for (final o in store.mineOrders) if (o.isWaiting(now)) o];
    final open = [for (final o in store.mineOrders) if (o.isActive && !o.isDone) o]..sort((a, b) => a.when.compareTo(b.when));
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final today = [for (final o in open) if (o.when.isBefore(tomorrow)) o];
    final next = [for (final o in open) if (!o.when.isBefore(tomorrow)) o];
    final hours = waiting.isEmpty ? 0 : waiting.map((o) => o.hoursLeft(now)).reduce((a, b) => a < b ? a : b);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      JsLabel(jsDate(context, now), role: JsText.h2),
      JsLabel(
          store.live
              ? context.tr('Home cook · ${cook.nameEn}', 'طبخ بيتي · ${bidi(cook.nameAr)}')
              : context.tr('Home cook · ${cook.nameEn}, sample', 'طبخ بيتي · ${cook.nameAr}، تجريبي'),
           role: JsText.bodyS, color: c.textTertiary),
      const SizedBox(height: 16),
      if (waiting.isNotEmpty) ...[
        JsNotice(
          tone: JsTone.warning,
          icon: Icons.inbox_outlined,
          title: context.tr(
            waiting.length == 1 ? '1 order waiting' : '${waiting.length} orders waiting',
            arCount(waiting.length, one: 'طلب واحد بالانتظار', two: 'طلبان بالانتظار', few: 'طلبات بالانتظار', many: 'طلبًا بالانتظار'),
          ),
          text: context.tr('Answer the first within ${_hours(context, hours)}', 'ردّ على أول واحد خلال ${_hours(context, hours)}'),
          action: context.tr('Open requests', 'افتح الطلبات'),
          onAction: onRequests,
        ),
        const SizedBox(height: 18),
      ],
      JsSectionHeader(title: context.tr('Cook today', 'طبخ اليوم')),
      const SizedBox(height: 8),
      if (today.isEmpty) StateNotice(icon: Icons.soup_kitchen_outlined, title: context.tr('Nothing to cook today', 'ما في طبخ اليوم')),
      for (final o in today) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OrderCard(order: o, actions: true)),
      if (next.isNotEmpty) ...[
        const SizedBox(height: 10),
        JsSectionHeader(title: context.tr('Next days', 'الأيام الجاية')),
        const SizedBox(height: 8),
        for (final o in next) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OrderCard(order: o, actions: true)),
      ],
    ]);
  }
}

/// C2.
class _Requests extends StatefulWidget {
  const _Requests({required this.store});
  final CookStore store;

  @override
  State<_Requests> createState() => _RequestsState();
}

class _RequestsState extends State<_Requests> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = store.now();
    final all = [
      for (final o in store.mineOrders)
        if (_filter == 0 || (_filter == 1) == o.forTrip) o,
    ];
    final waiting = [for (final o in all) if (o.isWaiting(now)) o]..sort((a, b) => a.deadline.compareTo(b.deadline));
    final rest = [for (final o in all.reversed) if (!o.isWaiting(now)) o];
    final labels = [context.tr('All', 'الكل'), context.tr('From guides', 'من المرشدين'), context.tr('From people', 'من الناس')];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      const TravellerRequestsRow(padding: EdgeInsets.only(bottom: 14)),
      // Orders for a guide's trip exist in the demo only.
      if (!store.live) ...[
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < 3; i++) JsChip(label: labels[i], selected: _filter == i, onTap: () => setState(() => _filter = i)),
        ]),
        const SizedBox(height: 14),
      ],
      if (waiting.isEmpty) StateNotice(icon: Icons.inbox_outlined, title: context.tr('No orders waiting', 'ما في طلبات بالانتظار')),
      for (final o in waiting) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OrderCard(order: o)),
      if (rest.isNotEmpty) ...[
        const SizedBox(height: 10),
        JsSectionHeader(title: context.tr('Answered', 'اللي ردّيت عليهم')),
        const SizedBox(height: 8),
        for (final o in rest) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OrderCard(order: o)),
      ],
    ]);
  }
}

/// C3: one order.
class CookOrderScreen extends StatelessWidget {
  const CookOrderScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _decline(BuildContext context, FoodOrder o) async {
    final reasons = [
      context.tr('Not cooking on this day', 'ما بطبخ بهاليوم'),
      context.tr('Too many portions', 'الكمية كبيرة'),
      context.tr('Missing ingredients', 'ناقصني أغراض'),
      context.tr('Another reason', 'سبب ثاني'),
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('Why can’t you make it?', 'ليش ما بتقدر تعمله؟')),
        children: [for (final t in reasons) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, t), child: Text(t))],
      ),
    );
    if (reason != null && context.mounted) await tryServer(context, () => CookStore.instance.decline(o.id, reason: reason));
  }

  @override
  Widget build(BuildContext context) {
    final store = CookStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final o = store.order(orderId);
        if (o == null) return Scaffold(appBar: JsTopBar(title: context.tr('Order', 'الطلب')), body: const SizedBox.shrink());
        final now = store.now();
        final waiting = o.isWaiting(now);
        return Scaffold(
          backgroundColor: context.js.canvas,
          appBar: JsTopBar(title: context.tr('Order', 'الطلب')),
          bottomNavigationBar: waiting
              ? JsCtaBar(children: [
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => _decline(context, o), child: Text(context.tr('Decline', 'رفض')))),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton(onPressed: () => tryServer(context, () => store.accept(o.id)), child: Text(context.tr('Accept', 'قبول')))),
                  ]),
                ])
              : store.canAdvance(o)
                  ? JsCtaBar(children: [_NextStep(order: o)])
                  : null,
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: waiting ? JsBadge(context.tr('${o.hoursLeft(now)} h left to answer', 'باقي ${o.hoursLeft(now)} س للرد'), tone: JsTone.warning) : foodBadge(context, o, now),
              ),
              const SizedBox(height: 8),
              JsLabel(linesText(context, o), role: JsText.h2),
              const SizedBox(height: 14),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  JsKeyValue(context.tr('From', 'من'), _from(context, o)),
                  if (o.forTrip) JsKeyValue(context.tr('Trip', 'الرحلة'), bidi(context.tr(o.tripEn!, o.tripAr))),
                  JsKeyValue(context.tr('Ready by', 'يكون جاهز'), jsDate(context, o.when, time: true)),
                  JsKeyValue(o.forTrip ? context.tr('Eaten at', 'وين بنوكل') : context.tr('Deliver to', 'التوصيل على'),
                      o.place.isNotEmpty || !store.live ? bidi(o.place) : (waiting ? context.tr('Shown after you accept', 'بيظهر بعد ما تقبلي') : context.tr('Removed', 'انحذف'))),
                  if (o.phone.isNotEmpty) JsKeyValue(context.tr('Phone', 'التلفون'), bidi(o.phone)),
                  JsKeyValue(store.live ? context.tr('You collect on delivery', 'بتستلمي عند التوصيل') : context.tr('You earn', 'بتاخذ'), jod(context, o.total), divider: false),
                ]),
              ),
              if (o.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                JsNotice(tone: JsTone.warning, icon: Icons.notes, title: context.tr('Allergies or notes', 'حساسية أو ملاحظات'), text: bidi(o.notes)),
              ],
              if (o.problem != null) ...[
                const SizedBox(height: 12),
                JsNotice(tone: JsTone.warning, icon: Icons.report_outlined, title: context.tr('A problem was reported', 'في مشكلة انبلّغ عنها'), text: bidi(o.problem!)),
              ],
              const SizedBox(height: 12),
              JsNotice(
                tone: JsTone.neutral,
                icon: Icons.home_outlined,
                title: context.tr('Your address is never shown in the app', 'عنوانك ما بيظهر بالتطبيق أبدًا'),
                text: o.forTrip ? context.tr('The guide brings the food to the trip.', 'المرشد بياخذ الأكل على الرحلة.') : context.tr('You arrange the driver. Guests do not come to your home.', 'أنت بتدبّر السائق. الضيوف ما بيجوا على بيتك.'),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// C4.
class _Dishes extends StatelessWidget {
  const _Dishes({required this.cook});
  final Cook cook;

  Future<void> _editPrice(BuildContext context, String title, Jod now, Future<void> Function(Jod) save) async {
    final v = await showDialog<Jod>(context: context, builder: (_) => _PriceDialog(title: title, initial: now));
    if (v != null && context.mounted) await tryServer(context, () => save(v));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = CookStore.instance;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      for (final d in cook.dishes)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: JsCard(
            onTap: () => _editPrice(context, context.tr('Price of ${d.nameEn}', 'سعر ${d.nameAr}'), d.price, (p) => store.setDish(d.copyWith(price: p))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr(d.nameEn, d.nameAr), role: JsText.title),
                  JsLabel('${jod(context, d.price)} · ${d.available ? context.tr('Available', 'متاح') : context.tr('Paused', 'موقوف')}', role: JsText.bodyS, color: c.textSecondary),
                ]),
              ),
              Semantics(
                label: context.tr('${d.nameEn} available', '${d.nameAr} متاح'),
                child: Switch(value: d.available, onChanged: (v) => tryServer(context, () => store.setDish(d.copyWith(available: v)))),
              ),
            ]),
          ),
        ),
      FilledButton.icon(
        onPressed: () => cookPush<void>(context, const AddDishScreen()),
        icon: const Icon(Icons.add),
        label: Text(context.tr('Add a dish', 'أضف طبق')),
      ),
      const SizedBox(height: 22),
      JsSectionHeader(title: context.tr('Delivery', 'التوصيل')),
      const SizedBox(height: 8),
      JsCard(
        child: Column(children: [
          Row(children: [
            Expanded(child: JsLabel(context.tr('Take delivery orders', 'استقبال طلبات توصيل'), role: JsText.labelL)),
            Semantics(label: context.tr('Take delivery orders', 'استقبال طلبات توصيل'), child: Switch(value: cook.delivers, onChanged: (v) => tryServer(context, () => store.setDelivery(delivers: v)))),
          ]),
          if (cook.delivers) ...[
            JsKeyValue(context.tr('Area', 'المنطقة'), townOf(context, cook)),
            Row(children: [
              Expanded(child: JsLabel(context.tr('Order before (days)', 'الطلب قبل (أيام)'))),
              CountStepper(value: cook.daysBefore, min: 1, max: 7, onChanged: (v) => tryServer(context, () => store.setDelivery(daysBefore: v))),
            ]),
          ],
        ]),
      ),
      if (cook.delivers) ...[
        const SizedBox(height: 10),
        MenuRow(
          icon: Icons.delivery_dining_outlined,
          title: context.tr('Delivery price', 'سعر التوصيل'),
          subtitle: jod(context, cook.deliveryFee),
          onTap: () => _editPrice(context, context.tr('Delivery price', 'سعر التوصيل'), cook.deliveryFee, (p) => store.setDelivery(fee: p)),
        ),
      ],
      const SizedBox(height: 10),
      MenuRow(
        icon: Icons.visibility_outlined,
        title: context.tr('See my page as others do', 'شوف صفحتي مثل ما بيشوفوها'),
        onTap: () => cookPush<void>(context, CookScreen(cookId: cook.id, preview: true)),
      ),
    ]);
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.title, required this.initial});
  final String title;
  final Jod initial;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _text = TextEditingController(text: widget.initial.amount);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _parsePrice(_text.text);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: context.tr('Price (JOD)', 'السعر (د.أ)'), errorText: v == null ? context.tr('From 0.5 to 100', 'من 0.5 إلى 100') : null),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel', 'إلغاء'))),
        FilledButton(onPressed: v == null ? null : () => Navigator.pop(context, v), child: Text(context.tr('Save', 'حفظ'))),
      ],
    );
  }
}

/// C5.
class AddDishScreen extends StatefulWidget {
  const AddDishScreen({super.key});

  @override
  State<AddDishScreen> createState() => _AddDishScreenState();
}

class _AddDishScreenState extends State<AddDishScreen> {
  final _name = TextEditingController();
  final _about = TextEditingController();
  final _price = TextEditingController();
  final _facts = <DishFact>{};
  int _max = 20;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    _price.dispose();
    super.dispose();
  }

  void _toggle(DishFact f) => setState(() {
        if (!_facts.remove(f)) _facts.add(f);
        // A dish cannot be both.
        if (_facts.contains(f)) {
          if (f == DishFact.vegetarian) _facts.remove(DishFact.meat);
          if (f == DishFact.meat) _facts.remove(DishFact.vegetarian);
        }
      });

  Future<void> _save(Jod price) async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(context, () => CookStore.instance.addDish(name: _name.text, about: _about.text, price: price, facts: {..._facts}, maxPerDay: _max));
    if (ok) return navigator.pop();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final price = _parsePrice(_price.text);
    final ready = _name.text.trim().length >= 2 && price != null && !_busy;
    return Scaffold(
      backgroundColor: context.js.canvas,
      appBar: JsTopBar(title: context.tr('Add a dish', 'أضف طبق')),
      bottomNavigationBar: JsCtaBar(children: [FilledButton(onPressed: ready ? () => _save(price) : null, child: Text(context.tr('Save dish', 'احفظ الطبق')))]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          TextField(controller: _name, maxLength: 60, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Dish name', 'اسم الطبق'))),
          const SizedBox(height: 8),
          TextField(controller: _about, maxLength: 120, decoration: InputDecoration(labelText: context.tr('One line about it', 'سطر واحد عنه'))),
          const SizedBox(height: 8),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr('Price for one portion (JOD)', 'سعر الحصة (د.أ)'),
              errorText: _price.text.isNotEmpty && price == null ? context.tr('From 0.5 to 100', 'من 0.5 إلى 100') : null,
            ),
          ),
          const SizedBox(height: 18),
          JsLabel(context.tr('What’s in it', 'شو فيه'), role: JsText.title),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in DishFact.values) JsChip(label: context.tr(f.nameEn, f.nameAr), selected: _facts.contains(f), onTap: () => _toggle(f)),
          ]),
          const SizedBox(height: 18),
          JsCard(
            child: Row(children: [
              Expanded(child: JsLabel(context.tr('Most portions in one day', 'أكثر عدد حصص باليوم'), role: JsText.labelL)),
              CountStepper(value: _max, min: 1, max: 100, onChanged: (v) => setState(() => _max = v)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// C6.
class _Calendar extends StatefulWidget {
  const _Calendar({required this.cook});
  final Cook cook;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  bool _marking = false;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = CookStore.instance;
    final now = store.now();
    final today = DateUtils.dateOnly(now);
    // Weeks start on Saturday, as in Jordan.
    final start = DateTime(today.year, today.month, today.day - (today.weekday + 1) % 7);
    final heads = context.isRtl ? ['سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'] : ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    final upcoming = [for (final o in store.mineOrders) if ((o.isActive || o.isWaiting(now)) && !o.when.isBefore(today)) o]..sort((a, b) => a.when.compareTo(b.when));
    Widget legend(Color color, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(child: JsLabel(text, role: JsText.bodyS)),
        ]);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Row(children: [
        for (final h in heads) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: JsLabel(h, role: JsText.bodyS, color: c.textTertiary))),
      ]),
      const SizedBox(height: 6),
      for (var w = 0; w < 5; w++)
        Row(children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(builder: (context) {
                final d = DateTime(start.year, start.month, start.day + w * 7 + i);
                final past = d.isBefore(today);
                final order = upcoming.any((o) => o.isActive && DateUtils.isSameDay(o.when, d));
                final request = upcoming.any((o) => o.isWaiting(now) && DateUtils.isSameDay(o.when, d));
                final off = store.isDayOff(widget.cook, d);
                final canMark = _marking && !past && !order;
                return Semantics(
                  button: canMark,
                  label: '${jsDate(context, d)}${order ? ', ${context.tr('Order', 'طلب مقبول')}' : ''}${request ? ', ${context.tr('Waiting', 'بالانتظار')}' : ''}${off ? ', ${context.tr('Day off', 'عطلة')}' : ''}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: canMark ? () => tryServer(context, () => store.toggleDayOff(d)) : null,
                    child: Container(
                      height: 48,
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: off ? c.surfaceAlt : c.surface,
                        borderRadius: BorderRadius.circular(JsRadius.sm),
                        border: Border.all(color: d == today ? c.primary : c.border),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        JsLabel('${d.day}', role: JsText.labelM, color: past || off ? c.textDisabled : c.textPrimary),
                        const SizedBox(height: 3),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (final color in [if (order) c.success, if (request) c.warning, if (off) c.textTertiary])
                            Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
            ),
        ]),
      const SizedBox(height: 10),
      Wrap(spacing: 14, runSpacing: 6, children: [
        legend(c.success, context.tr('Orders', 'طلبات مقبولة')),
        legend(c.warning, context.tr('Waiting', 'بالانتظار')),
        legend(c.textTertiary, context.tr('Day off', 'عطلة')),
      ]),
      const SizedBox(height: 14),
      if (_marking) ...[
        JsLabel(context.tr('Tap a day to mark or free it. Days with an accepted order stay open.', 'اكبس على اليوم عشان تحدده أو تفتحه. الأيام اللي فيها طلب مقبول بتضل مفتوحة.'), role: JsText.bodyS, color: c.textSecondary),
        const SizedBox(height: 8),
      ],
      OutlinedButton(
        onPressed: () => setState(() => _marking = !_marking),
        child: Text(_marking ? context.tr('Done', 'تم') : context.tr('Take a day off', 'خذ يوم عطلة')),
      ),
      const SizedBox(height: 18),
      for (final o in upcoming)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MenuRow(
            icon: o.isActive ? Icons.restaurant_outlined : Icons.inbox_outlined,
            title: linesText(context, o),
            subtitle: jsDate(context, o.when, time: true),
            onTap: () => cookPush<void>(context, CookOrderScreen(orderId: o.id)),
          ),
        ),
    ]);
  }
}

/// C7.
class _Earnings extends StatelessWidget {
  const _Earnings({required this.store});
  final CookStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final now = store.now();
    final done = [for (final o in store.mineOrders) if (o.isDone) o]..sort((a, b) => b.when.compareTo(a.when));
    Jod sum(Iterable<FoodOrder> list) => list.fold(Jod.zero, (s, o) => s + o.total);
    final month = [for (final o in done) if (o.when.year == now.year && o.when.month == now.month) o];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      if (store.live)
        JsNotice(
          tone: JsTone.brand,
          icon: Icons.payments_outlined,
          title: context.tr('People pay you directly', 'الناس بتدفعلك مباشرة'),
          text: context.tr('JordanSide takes nothing. This is the total of the orders you marked as delivered.', 'JordanSide ما بياخذ إشي. هاد مجموع الطلبات اللي سجّلتيها كموصّلة.'),
        )
      else
      JsNotice(
        tone: JsTone.warning,
        icon: Icons.science_outlined,
        title: context.tr('Test mode, no real money', 'وضع تجريبي، بدون مصاري حقيقية'),
        text: context.tr('These amounts are samples.', 'هالمبالغ للتجربة بس.'),
      ),
      const SizedBox(height: 16),
      JsLabel(context.tr('This month', 'هالشهر'), color: c.textSecondary),
      JsLabel(jod(context, sum(month)), role: JsText.h1),

      const SizedBox(height: 20),
      JsSectionHeader(title: context.tr('Finished orders', 'الطلبات المنتهية')),
      const SizedBox(height: 8),
      if (done.isEmpty) StateNotice(icon: Icons.account_balance_wallet_outlined, title: context.tr('No finished orders yet', 'لسا ما في طلبات منتهية')),
      for (final o in done) Padding(padding: const EdgeInsets.only(bottom: 10), child: _OrderCard(order: o)),
    ]);
  }
}

/// First visit of an approved cook: the kitchen page, before any dish.
class _OpenKitchen extends StatefulWidget {
  const _OpenKitchen();

  @override
  State<_OpenKitchen> createState() => _OpenKitchenState();
}

class _OpenKitchenState extends State<_OpenKitchen> {
  final _words = TextEditingController();
  final _fee = TextEditingController(text: '2');
  JordanTown _town = JordanTown.amman;
  int _days = 1;
  bool _busy = false;

  @override
  void dispose() {
    _words.dispose();
    _fee.dispose();
    super.dispose();
  }

  Future<void> _save(Jod fee) async {
    setState(() => _busy = true);
    await tryServer(context, () => CookStore.instance.saveKitchen(town: _town, words: _words.text, delivers: true, fee: fee, daysBefore: _days));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final fee = _parsePrice(_fee.text);
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      JsLabel(context.tr('Open your kitchen page', 'افتحي صفحة مطبخك'), role: JsText.h2),
      const SizedBox(height: 6),
      JsLabel(
        context.tr('People see your name, town and dishes. Your address is never asked for or shown.', 'الناس بتشوف اسمك ومدينتك وأطباقك. عنوانك ما بنطلبه ولا بنعرضه.'),
        color: context.js.textSecondary,
      ),
      const SizedBox(height: 18),
      DropdownButtonFormField<JordanTown>(
        initialValue: _town,
        isExpanded: true,
        decoration: InputDecoration(labelText: context.tr('You deliver in', 'بتوصّلي داخل')),
        items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(context.tr(t.nameEn, t.nameAr)))],
        onChanged: (t) => setState(() => _town = t ?? _town),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _words,
        maxLines: 3,
        maxLength: 200, // The server's limit.
        decoration: InputDecoration(labelText: context.tr('A few words about your cooking', 'كم كلمة عن طبخك')),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _fee,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: context.tr('Delivery price (JOD)', 'سعر التوصيل (د.أ)'),
          errorText: fee == null ? context.tr('From 0.5 to 100', 'من 0.5 إلى 100') : null,
        ),
      ),
      const SizedBox(height: 12),
      JsCard(
        child: Row(children: [
          Expanded(child: JsLabel(context.tr('Order before (days)', 'الطلب قبل (أيام)'), role: JsText.labelL)),
          CountStepper(value: _days, min: 1, max: 7, onChanged: (v) => setState(() => _days = v)),
        ]),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: fee == null || _busy ? null : () => _save(fee),
        child: Text(context.tr('Open my kitchen', 'افتحي مطبخي')),
      ),
    ]);
  }
}
