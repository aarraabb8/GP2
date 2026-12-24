import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../data/cook_store.dart';
import '../models/cook.dart';
import '../widgets.dart';

// A guide adds food by a home cook to a trip (Figma V5 · G1 to G4). DEMO ONLY.

/// The cook and the dishes a guide chose. Every traveller gets one portion of
/// each dish.
@immutable
class FoodChoice {
  const FoodChoice(this.cook, this.dishIds);
  final Cook cook;
  final Set<String> dishIds;

  List<CookDish> get dishes => [for (final d in cook.menu) if (dishIds.contains(d.id)) d];
  Jod get perPerson => dishes.fold(Jod.zero, (sum, d) => sum + d.price);
  Map<String, int> counts(int people) => {for (final d in dishes) d.id: people};
  String get en => '${dishes.map((d) => d.nameEn).join(' and ')} by ${cook.nameEn}';
  String get ar => '${dishes.map((d) => d.nameAr).join(' و')} من ${cook.nameAr}';

  /// Why this cook cannot make it, or null.
  FoodIssue? issue(int people, DateTime when) => CookStore.instance.check(cook, counts(people), when);
}

/// Cook list, dishes and price. Null means no food.
class FoodPicker extends StatelessWidget {
  const FoodPicker({super.key, required this.value, required this.onChanged, required this.people, required this.when, this.allowNone = true});
  final FoodChoice? value;
  final ValueChanged<FoodChoice?> onChanged;
  final int people;
  final DateTime when;
  final bool allowNone;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: CookStore.instance,
        builder: (context, _) {
          final c = context.js;
          final v = value;
          final issue = v?.issue(people, when);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(context.tr('Food by a home cook', 'أكل من طبخ بيتي'), role: JsText.title),
            JsLabel(
              context.tr('The cook is paid for it, and travellers see who made it.', 'الطبّاخة بتاخذ حقها، والمسافرين بيشوفوا مين عمله.'),
              role: JsText.bodyS,
              color: c.textSecondary,
            ),
            const SizedBox(height: 10),
            if (allowNone)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: JsChip(label: context.tr('No food', 'بدون أكل'), selected: v == null, onTap: () => onChanged(null)),
              ),
            if (allowNone) const SizedBox(height: 10),
            for (final k in CookStore.instance.cooks)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CookTile(cook: k, selected: v?.cook.id == k.id, onTap: () => onChanged(FoodChoice(k, {if (k.menu.isNotEmpty) k.menu.first.id}))),
              ),
            if (v != null) ...[
              const SizedBox(height: 4),
              JsLabel(context.tr('Dishes', 'الأطباق'), role: JsText.title),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final d in v.cook.menu)
                  JsChip(
                    label: '${context.tr(d.nameEn, d.nameAr)} · ${jod(context, d.price)}',
                    selected: v.dishIds.contains(d.id),
                    onTap: () => onChanged(FoodChoice(v.cook, v.dishIds.contains(d.id) ? ({...v.dishIds}..remove(d.id)) : {...v.dishIds, d.id})),
                  ),
              ]),
              const SizedBox(height: 12),
              if (issue != null)
                JsNotice(tone: JsTone.warning, title: issueText(context, issue, v.cook))
              else
                JsCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(children: [
                    JsKeyValue(context.tr('Food for $people', 'أكل لـ $people'), jod(context, v.perPerson * people)),
                    JsKeyValue(context.tr('Added per person', 'بينضاف على الشخص'), jod(context, v.perPerson), divider: false),
                  ]),
                ),
            ],
          ]);
        },
      );
}

/// The place where the trip eats.
class EatingPlaceField extends StatelessWidget {
  const EatingPlaceField({super.key, required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        key: const ValueKey('eating-place'),
        controller: controller,
        maxLength: 120,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: context.tr('Eaten at', 'وين بتوكلوا'),
          helperText: context.tr('Outdoors or a public place, not at the cook’s home.', 'بالطبيعة أو مكان عام، مش ببيت الطبّاخة.'),
          helperMaxLines: 2,
        ),
      );
}

/// Asks [choice].cook to cook for [trip].
Future<FoodIssue?> askCook(GroupTrip trip, FoodChoice choice, String place) async {
  final (issue, _) = await CookStore.instance.placeOrder(
    cook: choice.cook,
    counts: choice.counts(trip.capacity),
    when: trip.start,
    place: place,
    tripId: trip.id,
    tripEn: trip.titleEn,
    tripAr: trip.titleAr,
  );
  return issue;
}

/// The food of a trip on the guide's side: waiting, accepted, or what to do
/// when the cook cannot make it.
class TripFoodPanel extends StatelessWidget {
  const TripFoodPanel({super.key, required this.trip, required this.store});
  final GroupTrip trip;
  final BookingStore store;

  Jod _withoutFood(FoodOrder? o) => o == null ? trip.pricePerSeat : trip.pricePerSeat - o.lines.fold(Jod.zero, (sum, l) => sum + l.price);

  @override
  Widget build(BuildContext context) {
    final cooks = CookStore.instance;
    final order = cooks.orderOfTrip(trip.id);
    final cook = cooks.cook(trip.cookId);
    if (trip.food == TripFood.none || cook == null) return const SizedBox.shrink();
    final name = context.tr(cook.nameEn, cook.nameAr);
    final now = cooks.now();
    final failed = trip.food == TripFood.declined || (order?.isEnded(now) ?? false);
    final food = context.tr(trip.foodEn ?? '', trip.foodAr);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (failed) ...[
        JsNotice(
          tone: JsTone.warning,
          icon: Icons.no_food_outlined,
          title: context.tr('$name can’t make it', '$name ما بتقدر تعمله'),
          text: '${order?.reason == null ? '' : '${bidi(order!.reason!)}\n'}${context.tr('The trip takes no new bookings until you choose. Travellers who booked are told, and can cancel and get all of it back.', 'الرحلة ما بتاخذ حجوزات جديدة لحد ما تختار. واللي حجزوا بنخبّرهم، وبيقدروا يلغوا وبترجعلهم كل المصاري.')}',
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => cookPush<void>(context, ChooseCookScreen(trip: trip, store: store, guiding: _withoutFood(order))),
          child: Text(context.tr('Choose another cook', 'اختر طبّاخة ثانية')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => store.demoDropFood(trip.id, pricePerSeat: _withoutFood(order)),
          child: Text(context.tr('Run the trip without food · ${jod(context, _withoutFood(order))}', 'كمّل الرحلة بدون أكل · ${jod(context, _withoutFood(order))}')),
        ),
      ] else if (trip.food == TripFood.waiting) ...[
        JsNotice(
          tone: JsTone.warning,
          icon: Icons.hourglass_empty,
          title: context.tr('Waiting for $name', 'بانتظار $name'),
          text: context.tr('$food. The trip opens for travellers once the cook accepts.', '$food. الرحلة بتفتح للمسافرين أول ما ينقبل الطلب.'),
        ),
        if (order != null && !cook.mine)
          TextButton(onPressed: () => cooks.accept(order.id), child: Text(context.tr('Demo: accept as the cook', 'تجربة: اقبل كأنك الطبّاخة'))),
      ] else
        JsNotice(
          tone: JsTone.success,
          icon: Icons.restaurant_outlined,
          title: food,
          text: order?.status == FoodStatus.cooked ? context.tr('The food is ready.', 'الأكل جاهز.') : context.tr('$name accepted.', '$name قبلت.'),
        ),
      const SizedBox(height: 12),
    ]);
  }
}

/// G4: the guide asks another cook.
class ChooseCookScreen extends StatefulWidget {
  const ChooseCookScreen({super.key, required this.trip, required this.store, required this.guiding});
  final GroupTrip trip;
  final BookingStore store;

  /// Price per person without food.
  final Jod guiding;

  @override
  State<ChooseCookScreen> createState() => _ChooseCookScreenState();
}

class _ChooseCookScreenState extends State<ChooseCookScreen> {
  FoodChoice? _choice;
  bool _busy = false;
  late final _place = TextEditingController(text: CookStore.instance.orderOfTrip(widget.trip.id)?.place);

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final choice = _choice!;
    final issue = await askCook(widget.trip, choice, _place.text);
    if (issue == null) {
      await widget.store.demoChangeFood(widget.trip.id, cookId: choice.cook.id, en: choice.en, ar: choice.ar, pricePerSeat: widget.guiding + choice.perPerson);
      navigator.pop();
    } else if (mounted) {
      messenger.showSnackBar(SnackBar(content: Text(issueText(context, issue, choice.cook))));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _choice;
    final ready = v != null && v.issue(widget.trip.capacity, widget.trip.start) == null && _place.text.trim().length >= 3 && !_busy;
    return Scaffold(
      backgroundColor: context.js.canvas,
      appBar: JsTopBar(title: context.tr('Choose a cook', 'اختر طبّاخة')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(onPressed: ready ? _send : null, child: Text(context.tr('Ask this cook', 'اطلب من هالطبّاخة'))),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
          FoodPicker(value: v, onChanged: (x) => setState(() => _choice = x), people: widget.trip.capacity, when: widget.trip.start, allowNone: false),
          const SizedBox(height: 14),
          EatingPlaceField(controller: _place, onChanged: () => setState(() {})),
        ]),
      ),
    );
  }
}
