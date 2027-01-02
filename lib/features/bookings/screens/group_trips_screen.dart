import 'package:flutter/material.dart';

import '../../../core/widgets/backend_state.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/js_image.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../cooks/data/cook_store.dart';
import '../../cooks/screens/cook_screens.dart';
import '../../payments/test_payment_screen.dart';
import '../../planner/demo_listing_text.dart';
import '../../rewards/widgets/reward_widgets.dart' show MenuRow;
import '../data/booking_remote.dart';
import '../../discover/models/place_data.dart';
import '../data/booking_store.dart';
import '../data/place_match.dart';
import '../models/family_suitability.dart';
import '../models/group_trip.dart';
import '../models/money.dart';
import '../models/price_quote.dart';
import '../widgets/booking_widgets.dart';
import 'booking_confirmation_screen.dart';
import 'guide_trips_screen.dart';

/// Organized group trips (Figma page 17, G0–G1): published trips with seats
/// left, family filters and an entry for guides.
class GroupTripsScreen extends StatefulWidget {
  const GroupTripsScreen({super.key, this.store, this.place});
  final BookingStore? store;

  /// Shows only the trips that go to this place.
  final PlaceData? place;

  @override
  State<GroupTripsScreen> createState() => _GroupTripsScreenState();
}

class _GroupTripsScreenState extends State<GroupTripsScreen> {
  late final BookingStore store = widget.store ?? BookingStore.instance;
  late Future<TripList> _future = store.groupTrips();
  FamilyFilter _filter = FamilyFilter.none;
  bool _hideFull = false;

  void _reload() => setState(() {
        _future = store.groupTrips();
      });

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<(FamilyFilter, bool)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.js.surface,
      builder: (_) => _FilterSheet(filter: _filter, hideFull: _hideFull),
    );
    if (result != null) {
      setState(() {
        _filter = result.$1;
        _hideFull = result.$2;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: widget.place == null
            ? context.tr('Group trips', 'الرحلات الجماعية')
            : context.tr('Trips here with a guide', 'رحلات لهون مع مرشد'),
        trailing: IconButton(
          tooltip: context.tr('For guides', 'للمرشدين'),
          icon: Icon(Icons.add_business_outlined, color: c.textPrimary),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GuideTripsScreen(store: store))),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<TripList>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(children: [
                StateMessage(
                  icon: Icons.cloud_off_outlined,
                  title: context.tr('Could not load trips', 'تعذّر تحميل الرحلات'),
                  body: context.tr('Check your connection and try again.', 'تحقّق من الاتصال وحاول مرة أخرى.'),
                  action: context.tr('Try again', 'حاول مجددًا'),
                  onAction: _reload,
                ),
              ]);
            }
            final place = widget.place;
            final all = snap.data!;
            final list = place == null
                ? all
                : TripList([for (final t in all.trips) if (tripVisits(t, place)) t], fromServer: all.fromServer);
            final trips = list.trips
                .where((t) => _filter.matches(t.family))
                .where((t) => !_hideFull || t.availability != SeatAvailability.full)
                .toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                Text(
                  context.tr('Scheduled trips led by local guides. Book a seat and join the group.',
                      'رحلات مجدولة يقودها مرشدون محليون. احجز مقعدك وانضم إلى المجموعة.'),
                  style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                if (!list.fromServer) ...[
                  const DeviceOnlyBanner(
                    en: 'Sample trips. JordanSide can’t be reached or you are in demo mode; bookings made now are saved on this device only.',
                    ar: 'رحلات تجريبية. تعذّر الوصول إلى JordanSide أو أنك في الوضع التجريبي؛ الحجوزات الآن تُحفظ على هذا الجهاز فقط.',
                  ),
                  const SizedBox(height: 12),
                ],
                Row(children: [
                  Expanded(
                    child: Text(
                      trips.length == 1 ? context.tr('1 trip', 'رحلة واحدة') : context.tr('${trips.length} trips', arCount(trips.length, one: 'رحلة واحدة', two: 'رحلتان', few: 'رحلات', many: 'رحلة')),
                      style: JsType.of(context, JsText.labelL, color: c.textSecondary),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune, size: 18),
                    label: Text(_filter.isActive || _hideFull
                        ? context.tr('Filters · on', 'الفلاتر · مفعّلة')
                        : context.tr('Filters', 'الفلاتر')),
                  ),
                ]),
                const SizedBox(height: 8),
                if (trips.isEmpty)
                  StateMessage(
                    icon: Icons.event_busy_outlined,
                    title: list.trips.isEmpty
                        ? context.tr('No trips scheduled yet', 'لا توجد رحلات مجدولة بعد')
                        : context.tr('No trips match your filters', 'لا رحلات تطابق الفلاتر'),
                    action: list.trips.isEmpty ? null : context.tr('Clear filters', 'مسح الفلاتر'),
                    onAction: () => setState(() {
                      _filter = FamilyFilter.none;
                      _hideFull = false;
                    }),
                  ),
                for (final t in trips) ...[
                  GroupTripCard(
                    trip: t,
                    onTap: () async {
                      await Navigator.push(
                          context, MaterialPageRoute<void>(builder: (_) => GroupTripDetailScreen(trip: t, store: store)));
                      _reload();
                    },
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.filter, required this.hideFull});
  final FamilyFilter filter;
  final bool hideFull;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late bool children = widget.filter.isActive;
  late int? age = widget.filter.childAge;
  late bool hideFull = widget.hideFull;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          JsLabel(context.tr('Filters', 'الفلاتر'), role: JsText.h2),
          const SizedBox(height: 8),
          JsKicker(context.tr('CHILDREN', 'الأطفال')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('Trips that suit children', 'رحلات بتناسب الأطفال')),
            subtitle: Text(context.tr('As the guide of each trip decided', 'حسب ما حدّد مرشد كل رحلة')),
            value: children,
            onChanged: (v) => setState(() => children = v),
          ),
          if (children)
            Row(children: [
              Expanded(child: Text(context.tr('Your youngest child', 'أصغر طفل معك'), style: JsType.of(context, JsText.bodyM))),
              DropdownButton<int?>(
                value: age,
                items: [
                  DropdownMenuItem(value: null, child: Text(context.tr('Any age', 'أي عمر'))),
                  for (final a in const [3, 5, 8, 10, 12, 14, 16]) DropdownMenuItem(value: a, child: Text(yearsText(context, a))),
                ],
                onChanged: (v) => setState(() => age = v),
              ),
            ]),
          const SizedBox(height: 6),
          JsKicker(context.tr('SEATS', 'المقاعد')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('Hide fully booked trips', 'إخفاء الرحلات المكتملة')),
            value: hideFull,
            onChanged: (v) => setState(() => hideFull = v),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              (FamilyFilter(childrenAllowedOnly: children, childAge: children ? age : null), hideFull),
            ),
            child: Text(context.tr('Show trips', 'عرض الرحلات')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, (FamilyFilter.none, false)),
            child: Text(context.tr('Clear all', 'مسح الكل'), style: TextStyle(color: c.textSecondary)),
          ),
        ]),
      ),
    );
  }
}

/// Figma "V3/Group Trip Card".
class GroupTripCard extends StatelessWidget {
  const GroupTripCard({super.key, required this.trip, required this.onTap});
  final GroupTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final full = trip.availability == SeatAvailability.full;
    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 150,
            child: Stack(fit: StackFit.expand, children: [
              _photo(trip.image, c),
              PositionedDirectional(
                top: 10,
                start: 10,
                child: Wrap(spacing: 6, children: [
                  StatusPill(context.tr('Organized group trip', 'رحلة جماعية منظَّمة'), tone: PillTone.brand, icon: Icons.groups_outlined),
                  if (trip.isSample) StatusPill(context.tr('Sample', 'تجريبية'), tone: PillTone.warning),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(context.tr(trip.titleEn, trip.titleAr), role: JsText.h3, maxLines: 2),
              const SizedBox(height: 4),
              Text('${tripDate(context, trip.start)} · ${context.tr(trip.destinationEn, trip.destinationAr)}',
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
              Text(context.tr('with ${trip.guideName}', 'مع ${listingText(context, trip.guideName)}'),
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
              if (trip.foodEn != null) ...[
                const SizedBox(height: 4),
                JsIconLine(Icons.restaurant_outlined, context.tr(trip.foodEn!, trip.foodAr)),
              ],
              const SizedBox(height: 10),
              FamilyTags(trip.family),
              const SizedBox(height: 12),
              CapacityMeter(trip),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(jod(context, trip.pricePerSeat), style: JsType.of(context, JsText.h3)),
                    Text(context.tr('per seat', 'للمقعد'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                  ]),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: full ? null : onTap,
                  child: Text(full ? context.tr('Fully booked', 'مكتملة') : context.tr('Reserve seats', 'احجز مقاعد')),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

Widget _photo(String? path, JsColors c) => path == null
    ? ColoredBox(color: c.oliveTint, child: Icon(Icons.landscape_outlined, color: c.textBrand, size: 40))
    : Image(image: jsImageProvider(path), fit: BoxFit.cover, errorBuilder: (_, __, ___) => ColoredBox(color: c.oliveTint));

/// The refund rule of the demo in one sentence.
String demoRefundText(BuildContext context) => context.tr(
      'Cancel 48 hours or more before and you get all of it back. Between 48 and 24 hours, half. After that, nothing.',
      'إذا لغيت قبل 48 ساعة أو أكثر بترجعلك كل المصاري. بين 48 و24 ساعة النص. وبعدها ما بيرجع إشي.',
    );

/// The food of a trip and, when it is known, the home cook it helps.
class TripFoodCard extends StatelessWidget {
  const TripFoodCard({super.key, required this.trip});
  final GroupTrip trip;

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: CookStore.instance.ensureLoaded(),
        builder: (context, _) {
          final cook = CookStore.instance.cook(trip.cookId);
          return MenuRow(
            icon: Icons.restaurant_outlined,
            title: context.tr(trip.foodEn!, trip.foodAr),
            subtitle: cook == null
                ? context.tr('Included in the price', 'مشمول بالسعر')
                : context.tr('Included. It is brought to the trip, and ${cook.nameEn} is paid for it.', 'مشمول. بيوصل للرحلة، و${cook.nameAr} بتاخذ حقه.'),
            trailing: cook == null ? const SizedBox.shrink() : null,
            onTap: cook == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CookScreen(cookId: cook.id))),
          );
        },
      );
}

/// Trip details (Figma G3): what, when, who it suits, itinerary, seats.
class GroupTripDetailScreen extends StatefulWidget {
  const GroupTripDetailScreen({super.key, required this.trip, required this.store});
  final GroupTrip trip;
  final BookingStore store;

  @override
  State<GroupTripDetailScreen> createState() => _GroupTripDetailScreenState();
}

class _GroupTripDetailScreenState extends State<GroupTripDetailScreen> {
  late GroupTrip trip = widget.trip;
  BookingStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// The list may be minutes old: read the seats again.
  Future<void> _refresh() async {
    final now = await store.latestTrip(trip);
    if (now != null && mounted) setState(() => trip = now);
  }

  Future<void> _reserve() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => GroupBookingScreen(trip: trip, store: store)));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final full = trip.availability == SeatAvailability.full;
    final policy = store.config.cancellationPolicy;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Trip details', 'تفاصيل الرحلة')),
      bottomNavigationBar: JsCtaBar(children: [
        Row(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(jod(context, trip.pricePerSeat), style: JsType.of(context, JsText.h3)),
            Text(context.tr('per seat', 'للمقعد'), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: FilledButton(
              onPressed: full ? null : _reserve,
              child: Text(full ? context.tr('Fully booked', 'مكتملة الحجز') : context.tr('Reserve seats', 'احجز مقاعد')),
            ),
          ),
        ]),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        ClipRRect(borderRadius: BorderRadius.circular(JsRadius.xl), child: SizedBox(height: 190, child: _photo(trip.image, c))),
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 6, children: [
          StatusPill(context.tr('Organized group trip', 'رحلة جماعية منظَّمة'), tone: PillTone.brand),
          if (trip.isSample) StatusPill(context.tr('Sample content', 'محتوى تجريبي'), tone: PillTone.warning),
        ]),
        const SizedBox(height: 8),
        JsLabel(context.tr(trip.titleEn, trip.titleAr), role: JsText.h1),
        const SizedBox(height: 4),
        Text(context.tr('Organized by ${trip.guideName}', 'ينظّمها ${listingText(context, trip.guideName)}'),
            style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
        if (trip.descriptionEn.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(context.tr(trip.descriptionEn, trip.descriptionAr), style: JsType.of(context, JsText.bodyM)),
        ],
        if (trip.foodEn != null) ...[
          const SizedBox(height: 14),
          TripFoodCard(trip: trip),
        ],
        const SizedBox(height: 16),
        SectionCard(children: [
          KeyValueRow(context.tr('Date', 'التاريخ'), tripDate(context, trip.start, time: false)),
          if (DateUtils.isSameDay(trip.start, trip.end))
            KeyValueRow(context.tr('Time', 'الوقت'),
                '${tripDate(context, trip.start).split('· ').last} – ${tripDate(context, trip.end).split('· ').last}')
          else ...[
            KeyValueRow(context.tr('Starts', 'البداية'), tripDate(context, trip.start)),
            KeyValueRow(context.tr('Ends', 'النهاية'), tripDate(context, trip.end)),
          ],
          KeyValueRow(context.tr('Meeting point', 'نقطة اللقاء'), context.tr(trip.meetingPointEn, trip.meetingPointAr)),
          KeyValueRow(context.tr('Group size', 'حجم المجموعة'), context.tr('Up to ${trip.capacity} people', 'حتى ${trip.capacity} شخصًا')),
        ]),
        const SizedBox(height: 12),
        SectionCard(title: context.tr('Seats', 'المقاعد'), children: [
          CapacityMeter(trip),
          const SizedBox(height: 8),
          Text(
            context.tr('Seats are checked again when you book. If they run out, nothing is booked.',
                'يُعاد التحقق من المقاعد عند الحجز. إذا نفدت لا يتم أي حجز.'),
            style: JsType.of(context, JsText.bodyS, color: c.textSecondary),
          ),
        ]),
        const SizedBox(height: 12),
        ChildrenCard(trip.family),
        if (trip.itinerary.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(title: context.tr('Itinerary', 'خط سير الرحلة'), children: [
            for (final (time, title) in trip.itinerary)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.radio_button_checked, size: 14, color: c.accent),
                  const SizedBox(width: 10),
                  SizedBox(width: 52, child: Text(time, style: JsType.of(context, JsText.labelM, color: c.textSecondary))),
                  Expanded(child: Text(title, style: JsType.of(context, JsText.bodyM))),
                ]),
              ),
          ]),
        ],
        if (trip.services.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: context.tr('Optional services', 'خدمات اختيارية'),
            trailing: StatusPill(context.tr('Optional', 'اختياري')),
            children: [
              for (final s in trip.services)
                KeyValueRow(context.tr(s.titleEn, s.titleAr), '',
                    valueWidget: s.price == null
                        ? ConfigTag(context.tr('Set by provider', 'يحدّده المزوّد'))
                        : Text(jod(context, s.price!), style: JsType.of(context, JsText.labelL))),
              Text(context.tr('Choose them in the next step — nothing is added unless you select it.',
                  'اخترها في الخطوة التالية — لا يُضاف شيء ما لم تختره.'),
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
            ],
          ),
        ],
        const SizedBox(height: 12),
        SectionCard(
          title: context.tr('Cancellation & refunds', 'الإلغاء والاسترداد'),
          trailing: policy.isConfigured ? null : ConfigTag(context.tr('Policy to be configured', 'السياسة قيد الإعداد')),
          children: [
            Text(
              DemoMode.isActive
                  ? demoRefundText(context)
                  : policy.isConfigured
                  ? context.tr('Cancellation fees depend on how early you cancel. You will see the exact refund before you confirm.',
                      'تعتمد رسوم الإلغاء على وقت الإلغاء. سترى مبلغ الاسترداد الدقيق قبل التأكيد.')
                  : context.tr('Cancellation fees apply. The exact fee is confirmed by JordanSide when you request a cancellation.',
                      'تُطبَّق رسوم إلغاء. تؤكّد JordanSide الرسوم الدقيقة عند طلب الإلغاء.'),
              style: JsType.of(context, JsText.bodyM, color: c.textSecondary),
            ),
          ],
        ),
      ]),
    );
  }
}

/// "1 seat" / "3 seats" / "مقعدين" / "3 مقاعد".
String _seatsText(BuildContext context, int n) =>
    context.tr(n == 1 ? '1 seat' : '$n seats', arCount(n, one: 'مقعد واحد', two: 'مقعدين', few: 'مقاعد', many: 'مقعد'));

/// Seats + optional services + price (Figma G5–G6; V5, page 56, S1).
class GroupBookingScreen extends StatefulWidget {
  const GroupBookingScreen({super.key, required this.trip, required this.store});
  final GroupTrip trip;
  final BookingStore store;

  @override
  State<GroupBookingScreen> createState() => _GroupBookingScreenState();
}

class _GroupBookingScreenState extends State<GroupBookingScreen> {
  int seats = 1;
  final selected = <String>{};
  final notes = TextEditingController();
  bool busy = false;

  /// The trip as last read: the seats left can change while the page is open.
  late GroupTrip trip = widget.trip;

  @override
  void initState() {
    super.initState();
    _refreshSeats();
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  /// Reads the seats left again, and lowers the number chosen when fewer are
  /// left than that.
  Future<void> _refreshSeats() async {
    final now = await widget.store.latestTrip(trip);
    if (now == null || !mounted) return;
    setState(() {
      trip = now;
      seats = seats.clamp(1, _maxSeats);
    });
  }

  /// Every seat that is left can be booked. A guest does not see the number.
  int get _maxSeats => trip.seatsLeft < 1 ? 1 : trip.seatsLeft;

  List<OptionalService> get _services => [for (final s in trip.services) if (selected.contains(s.id)) s];

  /// What the guide decided about children, as a line to agree with.
  String? _ageRule(BuildContext context) {
    final f = trip.family, min = f.minimumAge;
    if (!f.childrenAllowed) return context.tr('This trip is for adults only (18+).', 'الرحلة للكبار بس (18+).');
    if (min != null && min > 0) return context.tr('The guide takes children from ${yearsText(context, min)}.', 'المرشد بياخذ الأطفال من عمر ${yearsText(context, min)}.');
    return null;
  }

  /// Demo: pay with a test card, then the seats are booked at once.
  Future<void> _payAndBook(PriceQuote quote) async {
    final card = await openTestPayment(
      context,
      title: context.tr(trip.titleEn, trip.titleAr),
      lines: [for (final l in quote.lines) (context.tr(l.labelEn, l.labelAr), l.amount ?? Jod.zero)],
      note: demoRefundText(context),
    );
    if (card == null || !mounted) return;
    await _save(card);
  }

  Future<void> _book() async {
    final quote = PriceQuote.groupTrip(pricePerSeat: trip.pricePerSeat, seats: seats, selected: _services);
    if (DemoMode.isActive && quote.isComplete) return _payAndBook(quote);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Reserve ${_seatsText(ctx, seats)}?', 'حجز ${_seatsText(ctx, seats)}؟')),
        content: Text([
          ctx.tr(
            'Total ${quote.isComplete ? '' : 'from '}${jod(ctx, quote.total)}. No payment is taken in the app.',
            'الإجمالي ${quote.isComplete ? '' : 'من '}${jod(ctx, quote.total)}. لا يتم أي دفع داخل التطبيق.',
          ),
          ?_ageRule(ctx),
        ].join('\n\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Back', 'رجوع'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Reserve', 'احجز'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _save(null);
  }

  Future<void> _save(String? testCard) async {
    setState(() => busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final seatsGone = context.tr('Not enough seats left. Nothing was booked.', 'لا توجد مقاعد كافية. لم يتم أي حجز.');
    final tooLate = context.tr('Booking for this trip has closed.', 'أُغلق الحجز لهذه الرحلة.');
    final signIn = context.tr('Sign in to reserve a seat. Nothing was booked.', 'سجّل الدخول لحجز مقعد. لم يتم أي حجز.');
    final offline = context.tr('Can’t reach JordanSide. Nothing was booked.', 'تعذّر الوصول إلى JordanSide. لم يتم أي حجز.');
    final unsure = context.tr('No answer from JordanSide, so this booking is not certain. Look in your bookings before you try again.',
        'ما وصل رد من JordanSide، فالحجز مش أكيد. شوف حجوزاتك قبل ما تجرّب مرة ثانية.');
    final notAllowed = context.tr('You can’t book this trip with this account.', 'لا يمكنك حجز هذه الرحلة بهذا الحساب.');
    try {
      final booking = await widget.store.bookGroupTrip(
        trip: trip,
        seats: seats,
        services: _services,
        notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
        testCard: testCard,
      );
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => BookingConfirmationScreen(booking: booking)));
    } on BookingRejected catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(jsMessage(
        context,
        switch (e.code) {
          'cutoff_passed' || 'trip_unavailable' => tooLate,
          'sign_in_required' => signIn,
          'server_unavailable' => offline,
          'no_answer' => unsure,
          'not_allowed' => notAllowed,
          _ => seatsGone,
        },
      ));
      if (mounted) await _refreshSeats();
    } on Object catch (e) {
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final t = trip;
    final ageRule = _ageRule(context);
    final quote = PriceQuote.groupTrip(pricePerSeat: t.pricePerSeat, seats: seats, selected: _services);
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Reserve seats', 'احجز مقاعد')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: busy || !t.canBook(seats) ? null : _book,
          child: busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(DemoMode.isActive && quote.isComplete
                  ? context.tr('Continue to payment · ${jod(context, quote.total)}', 'كمّل للدفع · ${jod(context, quote.total)}')
                  : context.tr('Reserve · ${quote.isComplete ? '' : 'from '}${jod(context, quote.total)}',
                  'احجز · ${quote.isComplete ? '' : 'من '}${jod(context, quote.total)}')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        JsLabel(context.tr(t.titleEn, t.titleAr), role: JsText.h2),
        Text(tripDate(context, t.start), style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
        const SizedBox(height: 16),
        SectionCard(title: context.tr('Seats', 'المقاعد'), children: [
          Row(children: [
            Expanded(
              child: Text(
                  t.seatsKnown
                      ? context.tr(t.seatsLeft == 1 ? '1 seat left' : '${t.seatsLeft} seats left', arCount(t.seatsLeft, one: 'مقعد واحد متاح', two: 'مقعدان متاحان', few: 'مقاعد متاحة', many: 'مقعدًا متاحًا'))
                      : context.tr('Sign in to reserve', 'سجّل الدخول للحجز'),
                  style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
            ),
            CountStepper(value: seats, min: 1, max: _maxSeats, onChanged: (v) => setState(() => seats = v)),
          ]),
          // Why the plus is grey.
          if (t.seatsKnown && seats >= t.seatsLeft)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                t.seatsLeft < 1
                    ? context.tr('This trip is fully booked.', 'الرحلة انحجزت كلها.')
                    : context.tr('That is all that is left.', 'هاد كل اللي باقي.'),
                style: JsType.of(context, JsText.bodyS, color: c.warning),
              ),
            ),
        ]),
        if (ageRule != null) ...[
          const SizedBox(height: 12),
          JsNotice(
            tone: JsTone.neutral,
            icon: Icons.family_restroom,
            title: ageRule,
            text: t.family.traits.where((x) => !x.helps).isEmpty
                ? context.tr('Everyone you book for must be that age or older.', 'كل اللي بتحجزلهم لازم يكونوا بهالعمر أو أكبر.')
                : [for (final x in t.family.traits) if (!x.helps) traitText(context, x)].join(' · '),
          ),
        ],
        if (t.services.isNotEmpty) ...[
          const SizedBox(height: 16),
          JsSectionHeader(title: context.tr('Optional services', 'خدمات اختيارية')),
          const SizedBox(height: 4),
          Text(context.tr('Add if you need them — nothing is pre-selected.', 'أضِفها إن احتجتها — لا شيء محدد مسبقًا.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          const SizedBox(height: 8),
          for (final s in t.services) ...[
            ServiceOptionTile(
              service: s,
              selected: selected.contains(s.id),
              onChanged: (v) => setState(() => v ? selected.add(s.id) : selected.remove(s.id)),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 8),
        TextField(
          controller: notes,
          maxLines: 2,
          maxLength: 300,
          decoration: InputDecoration(labelText: context.tr('Note for the guide (optional)', 'ملاحظة للمرشد (اختياري)')),
        ),
        const SizedBox(height: 8),
        PriceBreakdown(quote),
        if (!DemoMode.isActive) ...[
          const SizedBox(height: 16),
          JsSectionHeader(title: context.tr('How you pay', 'طريقة الدفع')),
          const SizedBox(height: 8),
          MenuRow(
            icon: Icons.payments_outlined,
            title: context.tr('To the guide, on the day', 'للمرشد يوم الرحلة'),
            subtitle: context.tr('This is how you pay now', 'هيك الدفع حاليًا'),
            trailing: Icon(Icons.check_circle, color: c.success),
            onTap: null,
          ),
          const SizedBox(height: 8),
          MenuRow(
            icon: Icons.credit_card,
            title: context.tr('By card in the app', 'بالبطاقة من التطبيق'),
            subtitle: context.tr('Not active yet. See how it will work', 'لسا مش مفعّل. شوف كيف رح يشتغل'),
            onTap: () => openTestPayment(
              context,
              title: context.tr(t.titleEn, t.titleAr),
              lines: [for (final l in quote.lines) (context.tr(l.labelEn, l.labelAr), l.amount ?? Jod.zero)],
            ),
          ),
        ],
        if (DemoMode.isActive) ...[
          const SizedBox(height: 12),
          JsNotice(
            tone: JsTone.brand,
            icon: Icons.event_available_outlined,
            title: context.tr('Booked as soon as you pay', 'بتنحجز أول ما تدفع'),
            text: demoRefundText(context),
          ),
        ],
      ]),
    );
  }
}
