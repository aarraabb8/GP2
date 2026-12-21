import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../discover/models/place_data.dart';
import '../../guides_providers/data/guide_directory.dart';
import '../../guides_providers/models/guide_profile.dart';
import '../../guides_providers/models/provider_data.dart';
import '../../guides_providers/screens/live_guides_view.dart';
import '../data/booking_remote.dart';
import '../data/booking_store.dart';
import '../models/price_quote.dart';
import '../widgets/booking_widgets.dart';
import 'booking_confirmation_screen.dart';

/// A guide that can be picked: a real profile, keyed by account id, or a
/// sample guide, keyed by name.
@immutable
class _Choice {
  const _Choice({required this.key, required this.name, required this.detail, this.image});

  factory _Choice.sample(GuideInfo g) =>
      _Choice(key: g.name, name: g.name, detail: '${g.location} · ${g.languages} · ★ ${g.rating}', image: g.image);

  factory _Choice.profile(GuideProfile g) => _Choice(
        key: g.id,
        name: g.name,
        detail: [g.regions.join(', '), g.languages.join(', '), if (g.hasRating) '★ ${g.averageRating.toStringAsFixed(1)}']
            .where((s) => s.isNotEmpty)
            .join(' · '),
        image: g.photo,
      );

  final String key, name, detail;
  final String? image;
}

/// Private guide booking (Figma page 18): guide & destination → date, time
/// and people with an availability check → optional services → review.
class PrivateGuideScreen extends StatefulWidget {
  const PrivateGuideScreen({super.key, this.initialGuide, this.initialProfile, this.store});

  /// A sample guide (demo) or a real profile to start with.
  final GuideInfo? initialGuide;
  final GuideProfile? initialProfile;
  final BookingStore? store;

  @override
  State<PrivateGuideScreen> createState() => _PrivateGuideScreenState();
}

class _PrivateGuideScreenState extends State<PrivateGuideScreen> {
  late final store = widget.store ?? BookingStore.instance;
  int step = 1;
  late _Choice? guide = switch ((widget.initialProfile, widget.initialGuide)) {
    (final p?, _) => _Choice.profile(p),
    (_, final g?) => _Choice.sample(g),
    _ => null,
  };
  late Future<List<_Choice>> _guides = _loadGuides();
  PlaceData? destination;
  DateTime? date;
  TimeOfDay time = const TimeOfDay(hour: 9, minute: 0);
  int hours = 4;
  int people = 2;
  GuideAvailability? availability;
  bool checking = false;
  bool sending = false;
  final selected = <String>{};
  final notes = TextEditingController();

  static const _services = [
    OptionalService(
      id: 'private-transport',
      kind: ServiceKind.transport,
      titleEn: 'Transportation',
      titleAr: 'المواصلات',
      detailEn: 'Pick-up and return, arranged by the guide',
      detailAr: 'توصيل وعودة يرتّبها المرشد',
    ),
    OptionalService(
      id: 'private-food',
      kind: ServiceKind.food,
      titleEn: 'Food & restaurant',
      titleAr: 'الطعام والمطاعم',
      detailEn: 'A meal at a local restaurant or kitchen',
      detailAr: 'وجبة في مطعم أو مطبخ محلي',
      perPerson: true,
    ),
  ];

  Future<List<_Choice>> _loadGuides() async {
    final source = GuideDirectory.source;
    if (source == null) return [for (final g in demoGuides) _Choice.sample(g)];
    return [for (final g in await source.guides()) _Choice.profile(g)];
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  DateTime? get _start => date == null ? null : DateTime(date!.year, date!.month, date!.day, time.hour, time.minute);
  List<OptionalService> get _chosen => [for (final s in _services) if (selected.contains(s.id)) s];

  PriceQuote get _quote => PriceQuote.privateGuide(
        guideFee: store.config.minimumGuideFee,
        participants: people,
        selected: _chosen,
        config: store.config,
      );

  bool get _canContinue => switch (step) {
        1 => guide != null && destination != null,
        2 => _start != null && _start!.isAfter(store.now()) && availability != GuideAvailability.unavailable,
        _ => true,
      };

  Future<void> _checkAvailability() async {
    final start = _start;
    if (start == null || guide == null) return;
    setState(() => checking = true);
    final a = await store.guideAvailability(guide!.key, start, hours);
    if (mounted) {
      setState(() {
        availability = a;
        checking = false;
      });
    }
  }

  Future<void> _send() async {
    setState(() => sending = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final b = await store.requestPrivateGuide(
        guideKey: guide!.key,
        guideName: guide!.name,
        destinationEn: destination!.name,
        destinationAr: destination!.name,
        start: _start!,
        participants: people,
        services: _chosen,
        quote: _quote,
        notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
        image: destination!.image,
      );
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => BookingConfirmationScreen(booking: b)));
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final titles = [
      context.tr('Guide & destination', 'المرشد والوجهة'),
      context.tr('Date, time & people', 'الموعد والوقت والأشخاص'),
      context.tr('Optional services', 'خدمات اختيارية'),
      context.tr('Review request', 'مراجعة الطلب'),
    ];
    return PopScope(
      canPop: step == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => step--);
      },
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: JsTopBar(
          title: context.tr('Private guide', 'مرشد خاص'),
          onBack: () => step == 1 ? Navigator.pop(context) : setState(() => step--),
        ),
        bottomNavigationBar: JsCtaBar(children: [
          Row(children: [
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_quote.isComplete ? jod(context, _quote.total) : context.tr('from ${jod(context, _quote.total)}', 'من ${jod(context, _quote.total)}'),
                    style: JsType.of(context, JsText.h3)),
                Text(context.tr('guide fee + selected services', 'أجرة المرشد + الخدمات المختارة'),
                    style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
              ]),
            ),
            FilledButton(
              onPressed: !_canContinue || sending
                  ? null
                  : step < 4
                      ? () => setState(() => step++)
                      : _send,
              child: sending
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(step < 4 ? context.tr('Continue', 'متابعة') : context.tr('Send request', 'إرسال الطلب')),
            ),
          ]),
        ]),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          StepHeader(step: step, count: 4, title: titles[step - 1]),
          const SizedBox(height: 16),
          ...switch (step) {
            1 => _stepGuide(context),
            2 => _stepDate(context),
            3 => _stepServices(context),
            _ => _stepReview(context),
          },
        ]),
      ),
    );
  }

  List<Widget> _stepGuide(BuildContext context) {
    return [
      JsSectionHeader(title: context.tr('Choose a guide', 'اختر مرشدًا')),
      const SizedBox(height: 8),
      FutureBuilder<List<_Choice>>(
        future: _guides,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
          }
          if (snap.hasError) {
            return BackendErrorNotice(
              error: snap.error!,
              onRetry: () => setState(() {
                _guides = _loadGuides();
              }),
            );
          }
          if (snap.data!.isEmpty) return const NoGuidesYet();
          return Column(children: [for (final g in snap.data!) _guideTile(context, g)]);
        },
      ),
      const SizedBox(height: 12),
      JsSectionHeader(title: context.tr('Destination', 'الوجهة')),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final p in demoPlaces)
          ChoiceChip(
            label: Text(p.name),
            selected: destination == p,
            onSelected: (_) => setState(() => destination = p),
          ),
      ]),
    ];
  }

  Widget _guideTile(BuildContext context, _Choice g) {
    final c = context.js;
    final selected = guide?.key == g.key;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? c.oliveTint : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JsRadius.xl),
          side: BorderSide(color: selected ? c.primary : c.border, width: selected ? 1.5 : 1),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl)),
          leading: JsAvatar(g.name, asset: g.image),
          title: Text(g.name, style: JsType.of(context, JsText.labelL)),
          subtitle: Text(g.detail,
              style: JsType.of(context, JsText.bodyS, color: c.textSecondary)),
          trailing: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: c.primary),
          onTap: () => setState(() {
            guide = g;
            availability = null;
          }),
        ),
      ),
    );
  }

  List<Widget> _stepDate(BuildContext context) {
    final c = context.js;
    final start = _start;
    return [
      SectionCard(children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.calendar_today_outlined, color: c.textBrand),
          title: Text(context.tr('Date', 'التاريخ')),
          subtitle: Text(date == null ? context.tr('Choose a date', 'اختر تاريخًا') : tripDate(context, date!, time: false)),
          onTap: () async {
            final now = store.now();
            final d = await showDatePicker(
              context: context,
              firstDate: DateTime(now.year, now.month, now.day).add(const Duration(days: 1)),
              lastDate: now.add(const Duration(days: 365)),
              initialDate: date ?? now.add(const Duration(days: 1)),
            );
            if (d != null) {
              setState(() {
                date = d;
                availability = null;
              });
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.schedule, color: c.textBrand),
          title: Text(context.tr('Start time', 'وقت البدء')),
          subtitle: Text(time.format(context)),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: time);
            if (t != null) {
              setState(() {
                time = t;
                availability = null;
              });
            }
          },
        ),
        Row(children: [
          Expanded(child: Text(context.tr('Hours', 'عدد الساعات'), style: JsType.of(context, JsText.bodyM))),
          CountStepper(value: hours, min: 2, max: 12, onChanged: (v) => setState(() {
            hours = v;
            availability = null;
          })),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(context.tr('Participants', 'المشاركون'), style: JsType.of(context, JsText.bodyM))),
          CountStepper(value: people, min: 1, max: 20, onChanged: (v) => setState(() => people = v)),
        ]),
      ]),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: start == null || checking ? null : _checkAvailability,
        icon: checking
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.event_available_outlined),
        label: Text(context.tr('Check availability', 'تحقّق من التوفّر')),
      ),
      const SizedBox(height: 8),
      if (availability != null)
        switch (availability!) {
          GuideAvailability.available => StatusPill(context.tr('${guide!.name} is free at this time', '${guide!.name} متاح في هذا الوقت'),
              tone: PillTone.success, icon: Icons.check),
          GuideAvailability.unavailable => StatusPill(context.tr('Not available — choose another time', 'غير متاح — اختر وقتًا آخر'),
              tone: PillTone.danger, icon: Icons.close),
          // Signed out, nothing reaches the guide: say so before they fill
          // in the rest of the request.
          GuideAvailability.unknown when store.backendUnavailableReason == 'signed_out' => const DeviceOnlyBanner(
              en: "Sign in to check the guide's calendar and send this request. Without an account it is only saved on this device and the guide never sees it.",
              ar: 'سجّل الدخول للتحقق من تقويم المرشد وإرسال هذا الطلب. من دون حساب يُحفَظ على هذا الجهاز فقط ولن يراه المرشد.',
            ),
          GuideAvailability.unknown => const DeviceOnlyBanner(
              en: "The guide's calendar can't be checked yet. You can still send the request; the guide confirms the time.",
              ar: 'لا يمكن التحقق من تقويم المرشد بعد. يمكنك إرسال الطلب، ويؤكد المرشد الموعد.',
            ),
        },
    ];
  }

  List<Widget> _stepServices(BuildContext context) => [
        Text(context.tr('Add if you need them — nothing is pre-selected. You can remove them at any time before sending.',
            'أضِفها إن احتجتها — لا شيء محدد مسبقًا. يمكنك إزالتها في أي وقت قبل الإرسال.'),
            style: JsType.of(context, JsText.bodyM, color: context.js.textSecondary)),
        const SizedBox(height: 12),
        for (final s in _services) ...[
          ServiceOptionTile(
            service: s,
            selected: selected.contains(s.id),
            onChanged: (v) => setState(() => v ? selected.add(s.id) : selected.remove(s.id)),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        PriceBreakdown(_quote),
      ];

  List<Widget> _stepReview(BuildContext context) => [
        SectionCard(children: [
          KeyValueRow(context.tr('Guide', 'المرشد'), guide!.name),
          KeyValueRow(context.tr('Destination', 'الوجهة'), '${destination!.name} · ${destination!.region}'),
          KeyValueRow(context.tr('When', 'الموعد'), tripDate(context, _start!)),
          KeyValueRow(context.tr('Duration', 'المدة'), context.tr('$hours hours', '$hours ساعات')),
          KeyValueRow(context.tr('Participants', 'المشاركون'), '$people'),
        ]),
        const SizedBox(height: 12),
        PriceBreakdown(_quote),
        const SizedBox(height: 12),
        TextField(
          controller: notes,
          maxLines: 3,
          maxLength: 400,
          decoration: InputDecoration(labelText: context.tr('Message for the guide (optional)', 'رسالة للمرشد (اختياري)')),
        ),
        Text(
          context.tr('This is a request. The guide accepts or declines; no payment is taken in the app.',
              'هذا طلب. يقبل المرشد أو يرفض؛ ولا يتم أي دفع داخل التطبيق.'),
          style: JsType.of(context, JsText.bodyS, color: context.js.textSecondary),
        ),
      ];
}
