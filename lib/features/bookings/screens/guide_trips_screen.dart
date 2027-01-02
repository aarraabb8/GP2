import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../cooks/data/cook_store.dart';
import '../../cooks/screens/guide_food.dart';
import '../data/booking_remote.dart';
import '../data/booking_store.dart';
import '../data/place_match.dart' show placeAge;
import '../data/booking_support.dart';
import '../models/family_suitability.dart';
import '../models/group_trip.dart';
import '../models/money.dart';
import '../models/price_quote.dart';
import '../widgets/booking_widgets.dart';
import 'booking_messages_screens.dart';
import 'booking_support_screens.dart';
import 'check_in_screen.dart';

/// Guide side (Figma page 20): the guide's published trips and an entry to
/// publish a new one.
class GuideTripsScreen extends StatefulWidget {
  const GuideTripsScreen({super.key, required this.store});
  final BookingStore store;

  @override
  State<GuideTripsScreen> createState() => _GuideTripsScreenState();
}

class _GuideTripsScreenState extends State<GuideTripsScreen> {
  late Future<TripList> _future = widget.store.myGuideTrips();
  void _reload() => setState(() {
        _future = widget.store.myGuideTrips();
      });

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: context.tr('My group trips', 'رحلاتي الجماعية'),
        trailing: switch (BookingHelpDesk.support) {
          null => null,
          final support => IconButton(
              tooltip: context.tr('Private requests', 'الطلبات الخاصة'),
              icon: Icon(Icons.inbox_outlined, color: c.textPrimary),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (ctx) => Scaffold(
                    backgroundColor: ctx.js.canvas,
                    appBar: JsTopBar(title: ctx.tr('Private requests', 'الطلبات الخاصة')),
                    body: GuideRequestList(support: support),
                  ),
                ),
              ),
            ),
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CreateGroupTripScreen(store: widget.store)));
          _reload();
        },
        icon: const Icon(Icons.add),
        label: Text(context.tr('New trip', 'رحلة جديدة')),
      ),
      body: FutureBuilder<TripList>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            return StateMessage(
              icon: Icons.error_outline,
              title: context.tr('Could not load your trips', 'تعذّر تحميل رحلاتك'),
              action: context.tr('Try again', 'حاول مجددًا'),
              onAction: _reload,
            );
          }
          final list = snap.data!;
          return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 96), children: [
            if (!list.fromServer) ...[
              const DeviceOnlyBanner(
                en: 'Guide publishing needs the booking service. Until it is connected, trips you create are saved on this device and shown only here and in the sample list.',
                ar: 'يتطلّب النشر للمرشدين خدمة الحجز. إلى أن تُربط، تُحفظ الرحلات التي تنشئها على هذا الجهاز وتظهر هنا وفي القائمة التجريبية فقط.',
              ),
              const SizedBox(height: 12),
            ],
            if (list.trips.isEmpty)
              StateMessage(
                icon: Icons.route_outlined,
                title: context.tr('No trips yet', 'لا رحلات بعد'),
                body: context.tr('Publish a scheduled trip with a fixed number of seats.', 'انشر رحلة مجدولة بعدد مقاعد محدد.'),
              ),
            for (final t in list.trips) ...[
              Material(
                color: c.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(JsRadius.xl),
                  onTap: () async {
                    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ManageTripScreen(trip: t, store: widget.store)));
                    _reload();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(context.tr(t.titleEn, t.titleAr), style: JsType.of(context, JsText.title))),
                        tripStatePill(context, t),
                      ]),
                      if (t.reviewStatus == TripReview.rejected && t.reviewNote != null)
                        Text(context.tr('JordanSide: ${t.reviewNote}', 'JordanSide: ${t.reviewNote}'),
                            style: JsType.of(context, JsText.bodyS, color: c.danger)),
                      Text(tripDate(context, t.start), style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
                      const SizedBox(height: 10),
                      CapacityMeter(t),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ]);
        },
      ),
    );
  }
}

/// Whether travellers can see [t]: it needs JordanSide's approval and must
/// not be hidden by the guide.
StatusPill tripStatePill(BuildContext context, GroupTrip t) => switch (t.reviewStatus) {
      TripReview.pending => StatusPill(context.tr('Waiting for approval', 'بانتظار الموافقة'), tone: PillTone.warning),
      TripReview.rejected => StatusPill(context.tr('Not approved', 'لم تتم الموافقة'), tone: PillTone.danger),
      _ when t.food == TripFood.waiting => StatusPill(context.tr('Waiting for the cook', 'بانتظار الطبّاخة'), tone: PillTone.warning),
      _ when t.food == TripFood.declined => StatusPill(context.tr('Food needs you', 'الأكل بدّه قرارك'), tone: PillTone.danger),
      _ when t.published => StatusPill(context.tr('Published', 'منشورة'), tone: PillTone.success),
      _ => StatusPill(context.tr('Hidden', 'مخفية')),
    };

/// Participants and visibility for one trip (Figma GD8).
class ManageTripScreen extends StatefulWidget {
  const ManageTripScreen({super.key, required this.trip, required this.store});
  final GroupTrip trip;
  final BookingStore store;

  @override
  State<ManageTripScreen> createState() => _ManageTripScreenState();
}

class _ManageTripScreenState extends State<ManageTripScreen> {
  late bool published = widget.trip.published;
  late final Future<List<Participant>> _participants = widget.store.participants(widget.trip);

  @override
  void initState() {
    super.initState();
    CookStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.store, CookStore.instance]),
        builder: (context, _) => _page(context),
      );

  Widget _page(BuildContext context) {
    final c = context.js;
    // Demo trips change while this screen is open: the cook answers.
    final live = widget.store.demoGuideTrip(widget.trip.id);
    final t = live ?? widget.trip;
    final foodOpen = t.food == TripFood.waiting || t.food == TripFood.declined;
    if (live != null) published = live.published;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Manage trip', 'إدارة الرحلة')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        JsLabel(context.tr(t.titleEn, t.titleAr), role: JsText.h2),
        Text(tripDate(context, t.start), style: JsType.of(context, JsText.bodyM, color: c.textSecondary)),
        const SizedBox(height: 12),
        SectionCard(children: [CapacityMeter(t)]),
        const SizedBox(height: 12),
        if (live != null) TripFoodPanel(trip: t, store: widget.store),
        SwitchListTile(
          tileColor: c.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
          title: Text(context.tr('Visible to travellers', 'ظاهرة للمسافرين')),
          subtitle: Text(context.tr('Hiding a trip stops new bookings; existing seats stay booked.',
              'إخفاء الرحلة يوقف الحجوزات الجديدة؛ وتبقى المقاعد المحجوزة.')),
          value: published,
          onChanged: foodOpen ? null : (v) async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              await widget.store.setTripPublished(t, v);
              setState(() => published = v);
            } on Object catch (e) {
              if (context.mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
            }
          },
        ),
        const SizedBox(height: 16),
        CheckInEntry(tripId: t.id),
        JsSectionHeader(title: context.tr('Participants', 'المشاركون')),
        const SizedBox(height: 8),
        FutureBuilder<List<Participant>>(
          future: _participants,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) {
              return Text(context.tr('Participants could not be loaded.', 'تعذّر تحميل المشاركين.'),
                  style: JsType.of(context, JsText.bodyM, color: c.danger));
            }
            final list = snap.data!;
            if (list.isEmpty) {
              return StateMessage(icon: Icons.people_outline, title: context.tr('No bookings yet', 'لا حجوزات بعد'));
            }
            return Column(children: [
              for (final p in list)
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                  title: Text(p.name),
                  subtitle: Text(context.tr(p.seats == 1 ? '1 seat' : '${p.seats} seats', arCount(p.seats, one: 'مقعد واحد', two: 'مقعدان', few: 'مقاعد', many: 'مقعدًا'))),
                  trailing: StatusPill(
                    p.status.name == 'cancelled' ? context.tr('Cancelled', 'ملغى') : context.tr('Booked', 'محجوز'),
                    tone: p.status.name == 'cancelled' ? PillTone.danger : PillTone.success,
                  ),
                ),
            ]);
          },
        ),
        if (live == null) ...[const SizedBox(height: 12), ConversationLinks(tripId: t.id)],
      ]),
    );
  }
}

/// Five-step trip creation (Figma GD1–GD6): basics · date & place · seats
/// & price · family & safety · services & itinerary, then review.
class CreateGroupTripScreen extends StatefulWidget {
  const CreateGroupTripScreen({super.key, required this.store, this.meetingPoint = ''});
  final BookingStore store;

  /// Name chosen on the meeting-point step before this form.
  final String meetingPoint;

  @override
  State<CreateGroupTripScreen> createState() => _CreateGroupTripScreenState();
}

class _CreateGroupTripScreenState extends State<CreateGroupTripScreen> {
  int step = 1;
  final title = TextEditingController();
  final destination = TextEditingController();
  final description = TextEditingController();
  late final meeting = TextEditingController(text: widget.meetingPoint);
  final price = TextEditingController(text: '20');
  final safety = TextEditingController();
  final itinerary = TextEditingController();
  DateTime? date;
  TimeOfDay startTime = const TimeOfDay(hour: 8, minute: 0);
  int durationHours = 8;
  int capacity = 25;

  /// What the trip is like, ticked by the guide.
  final traits = <TripTrait>{};

  /// Who can come: 0 every age, 18 adults only, otherwise children from this
  /// age. Null until the guide decides.
  int? fromAge;

  /// Our suggestion to the guide: the highest age the ticked things or the
  /// place itself ask for.
  (int, String) _suggestedAge(BuildContext context) {
    final (byTrait, trait) = TripTrait.suggest(traits);
    final (byPlace, place) = placeAge([title.text, destination.text]);
    if (byPlace > byTrait) return (byPlace, context.tr(place!.nameEn, place.nameAr));
    return (byTrait, trait == null ? '' : traitText(context, trait));
  }
  bool transport = false, food = false;
  bool busy = false;

  /// Demo only: food by a home cook, and where the trip eats it.
  FoodChoice? cookFood;
  final eatingPlace = TextEditingController();

  @override
  void initState() {
    super.initState();
    CookStore.instance.ensureLoaded();
  }

  DateTime get _start => DateTime(date!.year, date!.month, date!.day, startTime.hour, startTime.minute);

  @override
  void dispose() {
    for (final c in [title, destination, description, meeting, price, safety, itinerary, eatingPlace]) {
      c.dispose();
    }
    super.dispose();
  }

  Jod? get _price {
    final v = double.tryParse(price.text.trim().replaceAll(',', '.'));
    if (v == null) return null;
    return Jod.fils((v * 1000).round());
  }

  String? get _error => switch (step) {
        1 when title.text.trim().length < 4 => 'title',
        1 when destination.text.trim().isEmpty => 'destination',
        2 when date == null => 'date',
        2 when !_start.isAfter(widget.store.now()) => 'past',
        2 when meeting.text.trim().isEmpty => 'meeting',
        3 when _price == null || _price! < widget.store.config.minimumGuideFee => 'price',
        4 when fromAge == null => 'who',
        5 when cookFood != null && (cookFood!.issue(capacity, _start) != null || eatingPlace.text.trim().length < 3) => 'food',
        _ => null,
      };

  static String _guideName() {
    // The sample guide the demo visitor plays.
    if (DemoMode.isActive) return 'Hamza Al-Zawahra';
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final meta = user?.userMetadata ?? const {};
      final name = '${meta['first_name'] ?? ''} ${meta['last_name'] ?? ''}'.trim();
      if (name.isNotEmpty) return name;
      return user?.email?.split('@').first ?? 'Guide';
    } catch (_) {
      return 'Guide';
    }
  }

  GroupTrip _build() {
    final start = _start;
    final f = cookFood;
    return GroupTrip(
      cookId: f?.cook.id,
      foodEn: f?.en,
      foodAr: f?.ar,
      food: f == null ? TripFood.none : TripFood.waiting,
      id: 'draft',
      titleEn: title.text.trim(),
      titleAr: title.text.trim(),
      destinationEn: destination.text.trim(),
      destinationAr: destination.text.trim(),
      guideName: _guideName(),
      start: start,
      end: start.add(Duration(hours: durationHours)),
      meetingPointEn: meeting.text.trim(),
      meetingPointAr: meeting.text.trim(),
      capacity: capacity,
      bookedSeats: 0,
      pricePerSeat: f == null ? _price! : _price! + f.perPerson,
      descriptionEn: description.text.trim(),
      descriptionAr: description.text.trim(),
      family: FamilySuitability.decided(
        adultsOnly: fromAge == 18,
        fromAge: fromAge ?? 0,
        traits: {for (final t in TripTrait.values) if (traits.contains(t)) t},
        safetyNote: safety.text.trim().isEmpty ? null : safety.text.trim(),
      ),
      itinerary: [
        for (final line in itinerary.text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty))
          line.contains(' ') && RegExp(r'^\d{1,2}:\d{2}').hasMatch(line)
              ? (line.substring(0, line.indexOf(' ')), line.substring(line.indexOf(' ') + 1))
              : ('', line),
      ],
      services: [
        if (transport)
          const OptionalService(id: 'svc-transport', kind: ServiceKind.transport, titleEn: 'Transportation', titleAr: 'المواصلات'),
        if (food)
          const OptionalService(id: 'svc-food', kind: ServiceKind.food, titleEn: 'Food & restaurant', titleAr: 'الطعام والمطاعم', perPerson: true),
      ],
    );
  }

  Future<void> _publish() async {
    setState(() => busy = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final onServer = context.tr('Sent to JordanSide. Travellers see the trip after approval.', 'أُرسلت إلى JordanSide. يراها المسافرون بعد الموافقة.');
    final askedCook = context.tr('Sent to the cook. The trip opens for travellers once the cook accepts.', 'انبعت للطبّاخة. الرحلة بتفتح للمسافرين أول ما ينقبل الطلب.');
    final notGuide = context.tr('Only approved guides can publish trips.', 'النشر متاح للمرشدين المعتمدين فقط.');
    final onDevice = context.tr('Saved on this device only — not visible to other travellers yet.',
        'حُفظت على هذا الجهاز فقط — غير ظاهرة للمسافرين الآخرين بعد.');
    try {
      final (trip, server) = await widget.store.publishTrip(_build());
      if (cookFood != null) await askCook(trip, cookFood!, eatingPlace.text);
      messenger.showSnackBar(SnackBar(content: Text(cookFood != null ? askedCook : server ? onServer : onDevice)));
      nav.pop();
    } on BookingRejected catch (e) {
      if (mounted) messenger.showSnackBar(jsMessage(context, e.code == 'not_allowed' ? notGuide : e.message ?? e.code));
    } on Object catch (e) {
      if (mounted) messenger.showSnackBar(jsMessage(context, backendMessage(context, e)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Step 4 (Figma V5, page 56, C1): the guide says what the trip is like,
  /// then decides who can come.
  List<Widget> _childrenStep(BuildContext context) {
    final c = context.js;
    final (age, because) = _suggestedAge(context);
    final from = fromAge != null && fromAge! > 0 && fromAge! < 18;
    Widget choice(String label, bool on, VoidCallback onTap, {Widget? below}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            selected: on,
            child: Material(
              color: on ? c.oliveTint : c.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                side: BorderSide(color: on ? c.primary : c.border, width: on ? 1.5 : 1),
              ),
              child: Column(children: [
                ListTile(
                  title: Text(label),
                  trailing: Icon(on ? Icons.check_circle : Icons.circle_outlined, color: on ? c.primary : c.textTertiary),
                  onTap: onTap,
                ),
                ?below,
              ]),
            ),
          ),
        );
    return [
      JsLabel(context.tr('What is the trip like?', 'كيف هي الرحلة؟'), role: JsText.title),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final t in TripTrait.values)
          JsChip(
            label: traitText(context, t),
            selected: traits.contains(t),
            onTap: () => setState(() => traits.contains(t) ? traits.remove(t) : traits.add(t)),
          ),
      ]),
      if (age > 0) ...[
        const SizedBox(height: 12),
        JsNotice(
          tone: JsTone.neutral,
          icon: Icons.info_outline,
          title: age >= 18
              ? context.tr('Our suggestion: adults only', 'اقتراحنا: للكبار بس')
              : context.tr('Our suggestion: from ${yearsText(context, age)}', 'اقتراحنا: من عمر ${yearsText(context, age)}'),
          text: context.tr('Because of: $because. You decide.', 'السبب: $because. القرار إلك.'),
        ),
      ],
      const SizedBox(height: 16),
      JsLabel(context.tr('Who can come?', 'مين بقدر ييجي؟'), role: JsText.title),
      const SizedBox(height: 8),
      choice(context.tr('All ages', 'كل الأعمار'), fromAge == 0, () => setState(() => fromAge = 0)),
      choice(
        context.tr('Children from an age', 'الأطفال من عمر معيّن'),
        from,
        () => setState(() => fromAge = from ? fromAge : (age > 0 && age < 18 ? age : 6)),
        below: !from
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 12),
                child: Row(children: [
                  Expanded(child: Text(context.tr('From ${yearsText(context, fromAge!)}', 'من عمر ${yearsText(context, fromAge!)}'))),
                  CountStepper(value: fromAge!, min: 1, max: 17, onChanged: (v) => setState(() => fromAge = v)),
                ]),
              ),
      ),
      choice(context.tr('Adults only (18+)', 'للكبار بس (18+)'), fromAge == 18, () => setState(() => fromAge = 18)),
      const SizedBox(height: 8),
      TextField(
        controller: safety,
        maxLines: 3,
        maxLength: 300,
        decoration: InputDecoration(labelText: context.tr('Anything parents should know?', 'في إشي لازم الأهل يعرفوه؟')),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final titles = [
      context.tr('Trip basics', 'أساسيات الرحلة'),
      context.tr('Date & meeting point', 'الموعد ونقطة اللقاء'),
      context.tr('Seats & price', 'المقاعد والسعر'),
      context.tr('Children & safety', 'الأطفال والسلامة'),
      context.tr('Services & itinerary', 'الخدمات وخط السير'),
      context.tr('Review & publish', 'المراجعة والنشر'),
    ];
    final err = _error;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(
        title: context.tr('New group trip', 'رحلة جماعية جديدة'),
        onBack: () => step == 1 ? Navigator.pop(context) : setState(() => step--),
      ),
      bottomNavigationBar: JsCtaBar(children: [
        if (err == 'who') ...[
          Text(context.tr('Choose who can come to continue.', 'اختار مين بقدر ييجي عشان تكمّل.'),
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          const SizedBox(height: 8),
        ],
        FilledButton(
          onPressed: err != null || busy ? null : (step < 6 ? () => setState(() => step++) : _publish),
          child: Text(step < 6 ? context.tr('Continue', 'متابعة') : context.tr('Publish trip', 'نشر الرحلة')),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
        if (step <= 5) StepHeader(step: step, count: 5, title: titles[step - 1]) else JsLabel(titles[5], role: JsText.h2),
        const SizedBox(height: 16),
        ...switch (step) {
          1 => [
              TextField(controller: title, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Trip title', 'عنوان الرحلة'))),
              const SizedBox(height: 12),
              TextField(controller: destination, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Destination', 'الوجهة'))),
              const SizedBox(height: 12),
              TextField(controller: description, maxLines: 4, decoration: InputDecoration(labelText: context.tr('Description', 'الوصف'))),
            ],
          2 => [
              ListTile(
                tileColor: c.surface,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(date == null ? context.tr('Choose a date', 'اختر تاريخًا') : tripDate(context, date!, time: false)),
                onTap: () async {
                  final now = widget.store.now();
                  final d = await pickDay(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: date ?? now.add(const Duration(days: 7)));
                  if (d != null) setState(() => date = d);
                },
              ),
              ListTile(
                tileColor: c.surface,
                leading: const Icon(Icons.schedule),
                title: Text(context.tr('Starts ${startTime.format(context)}', 'تبدأ ${startTime.format(context)}')),
                onTap: () async {
                  final t = await showTimePicker(context: context, initialTime: startTime);
                  if (t != null) setState(() => startTime = t);
                },
              ),
              if (err == 'past')
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(context.tr('This time has already passed. Choose a later one.', 'هذا الوقت مضى. اختر وقتًا لاحقًا.'),
                      style: JsType.of(context, JsText.bodyS, color: c.danger)),
                ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: Text(context.tr('Duration (hours)', 'المدة (ساعات)'))),
                CountStepper(value: durationHours, min: 1, max: 48, onChanged: (v) => setState(() => durationHours = v)),
              ]),
              const SizedBox(height: 12),
              TextField(controller: meeting, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: context.tr('Meeting point', 'نقطة اللقاء'))),
            ],
          3 => [
              Row(children: [
                Expanded(child: Text(context.tr('Capacity (seats)', 'السعة (مقاعد)'))),
                CountStepper(value: capacity, min: 2, max: 60, onChanged: (v) => setState(() => capacity = v)),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: context.tr('Price per seat (JOD)', 'سعر المقعد (د.أ)'),
                  helperText: context.tr('At least ${jod(context, widget.store.config.minimumGuideFee)}',
                      'على الأقل ${jod(context, widget.store.config.minimumGuideFee)}'),
                  errorText: err == 'price' ? context.tr('Enter at least ${jod(context, widget.store.config.minimumGuideFee)}', 'أدخل ${jod(context, widget.store.config.minimumGuideFee)} على الأقل') : null,
                ),
              ),
            ],
          4 => _childrenStep(context),
          5 => [
              if (DemoMode.isActive) ...[
                FoodPicker(value: cookFood, onChanged: (v) => setState(() => cookFood = v), people: capacity, when: _start),
                if (cookFood != null) ...[
                  const SizedBox(height: 14),
                  EatingPlaceField(controller: eatingPlace, onChanged: () => setState(() {})),
                ],
              ] else ...[
              Text(context.tr('Optional services travellers may add. Their prices are set by the provider.',
                  'خدمات اختيارية يمكن للمسافرين إضافتها. يحدّد المزوّد أسعارها.'),
                  style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
              CheckboxListTile(value: transport, onChanged: (v) => setState(() => transport = v ?? false), title: Text(context.tr('Transportation', 'المواصلات'))),
              CheckboxListTile(value: food, onChanged: (v) => setState(() => food = v ?? false), title: Text(context.tr('Food & restaurant', 'الطعام والمطاعم'))),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: itinerary,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: context.tr('Itinerary (one stop per line, e.g. "08:00 Meet at the gate")', 'خط السير (محطة في كل سطر، مثل "08:00 اللقاء عند البوابة")'),
                ),
              ),
            ],
          _ => [
              Builder(builder: (context) {
                final t = _build();
                return SectionCard(children: [
                  KeyValueRow(context.tr('Title', 'العنوان'), t.titleEn),
                  KeyValueRow(context.tr('When', 'الموعد'), tripDate(context, t.start)),
                  KeyValueRow(context.tr('Meeting point', 'نقطة اللقاء'), t.meetingPointEn),
                  KeyValueRow(context.tr('Seats', 'المقاعد'), '${t.capacity}'),
                  if (cookFood != null) ...[
                    KeyValueRow(context.tr('Your guiding', 'أجرك كمرشد'), jod(context, _price!)),
                    KeyValueRow(context.tr(t.foodEn!, t.foodAr), jod(context, cookFood!.perPerson)),
                  ],
                  KeyValueRow(context.tr('Price per seat', 'سعر المقعد'), jod(context, t.pricePerSeat)),
                  const SizedBox(height: 6),
                  FamilyTags(t.family),
                ]);
              }),
              if (cookFood != null) ...[
                const SizedBox(height: 12),
                JsNotice(
                  tone: JsTone.brand,
                  icon: Icons.restaurant_outlined,
                  title: context.tr('What happens next', 'شو بيصير بعدها'),
                  text: context.tr('The cook has 24 hours to accept. In the demo the trip opens right after that. In the real app JordanSide checks it first.', 'الطبّاخة عندها 24 ساعة تقبل. بالتجربة الرحلة بتفتح بعدها على طول. بالتطبيق الحقيقي JordanSide بتراجعها أول.'),
                ),
              ],
            ],
        },
      ]),
    );
  }
}
