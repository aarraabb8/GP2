import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../activities/screens/activity_screens.dart' show ActivitiesScreen;
import '../../bookings/screens/group_trips_screen.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../cooks/screens/cook_screens.dart' show askText;
import '../../emergency/trip_safety.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/experience_store.dart';
import '../models/experience_request.dart';
import 'experience_widgets.dart';

// The traveller's side (Figma V5, page 55, Q0 to Q9): say what you want and
// your budget, get offers from local people, choose one.

/// Opens the list when there is something in it, the form otherwise.
void openExperienceRequests(BuildContext context) {
  final s = ExperienceStore.instance;
  experiencePush(context, s.live && s.requests.isNotEmpty ? const MyExperienceRequestsScreen() : const ExperienceFormScreen());
}

/// The way in, on Home (Q0).
class ExperienceEntryCard extends StatelessWidget {
  const ExperienceEntryCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ExperienceStore.instance,
        builder: (context, _) {
          final s = ExperienceStore.instance;
          final c = context.js;
          final waiting = !s.live ? 0 : [for (final r in s.requests) if (r.status == RequestStatus.open) r.offers.length].fold(0, (a, b) => a + b);
          return JsCard(
            color: c.oliveTint,
            onTap: onTap,
            child: Row(children: [
              Icon(Icons.record_voice_over_outlined, color: c.textBrand),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr('Request an experience', 'اطلب تجربتك'), role: JsText.title),
                  JsLabel(
                    waiting > 0
                        ? context.tr(waiting == 1 ? 'You have an offer waiting.' : 'You have $waiting offers waiting.', arCount(waiting, one: 'في عرض بستناك.', two: 'في عرضين بستنوك.', few: 'عروض بتستناك.', many: 'عرض بستناك.'))
                        : context.tr('Say what you want and your budget. Locals send you offers.', 'اكتب شو بدك وميزانيتك، وأهل البلد بيبعتولك عروض.'),
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: c.textTertiary),
            ]),
          );
        },
      );
}

/// Q1: a new request, or an old one sent again.
class ExperienceFormScreen extends StatefulWidget {
  const ExperienceFormScreen({super.key, this.from});
  final ExperienceRequest? from;

  @override
  State<ExperienceFormScreen> createState() => _ExperienceFormScreenState();
}

class _ExperienceFormScreenState extends State<ExperienceFormScreen> {
  final _store = ExperienceStore.instance;
  late final _body = TextEditingController(text: widget.from?.bodyEn);
  late final _budget = TextEditingController(text: widget.from?.budget.amount);
  late LocalRole? _audience = widget.from?.audience;
  late JordanTown _town = widget.from?.town ?? JordanTown.amman;
  late bool _flexible = widget.from?.flexible ?? false;
  late int _people = widget.from?.people ?? 2;
  DateTime? _day;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
    final d = ExperienceStore.days(DateTime.now());
    final old = widget.from?.day;
    if (old != null && !old.isBefore(d.first) && !old.isAfter(d.last)) _day = old;
  }

  @override
  void dispose() {
    _body.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final d = ExperienceStore.days(DateTime.now());
    final initial = _day == null || _day!.isBefore(d.first) ? d.first : _day!;
    final v = await pickDay(context: context, initialDate: initial, firstDate: d.first, lastDate: d.last);
    if (v != null && mounted) setState(() => _day = v);
  }

  Future<void> _send() async {
    if (!_store.live) {
      return showNotActive(context, text: context.tr('Sending requests does not work yet. Nothing was sent.', 'إرسال الطلبات لسا ما بيشتغل. ما انبعث إشي.'));
    }
    // The first day moves at 16:00: a form left open can hold a day that passed.
    if (_day!.isBefore(ExperienceStore.days(DateTime.now()).first)) {
      setState(() => _day = null);
      return;
    }
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    String? id;
    await tryServer(context, () async {
      id = await _store.send(body: _body.text, audience: _audience, town: _town, day: _day!, flexible: _flexible, people: _people, budget: readPrice(_budget.text)!);
    });
    if (id != null) {
      await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => ExperienceRequestScreen(requestId: id!)));
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final guest = _store.live && !_store.signedIn;
          final preview = _store.phase == ServicePhase.preview;
          final budget = readPrice(_budget.text);
          final ready = !_busy && !guest && (_store.live || preview) && _body.text.trim().length >= 20 && _day != null && budget != null;
          // Why the button is grey, in words.
          final missing = guest || _busy
              ? const <String>[]
              : [
                  if (_body.text.trim().length < 20) context.tr('what you want (20 letters or more)', 'شو بدك (20 حرف أو أكثر)'),
                  if (_day == null) context.tr('the day', 'اليوم'),
                  if (budget == null) context.tr('your budget', 'ميزانيتك'),
                ];
          void changed(String _) => setState(() {});
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Request an experience', 'اطلب تجربتك')),
            bottomNavigationBar: JsCtaBar(children: [
              if (missing.isNotEmpty) ...[
                JsLabel(
                  context.tr('Still missing: ${missing.join(', ')}', 'ناقص: ${missing.join('، ')}'),
                  role: JsText.bodyS,
                  color: c.textSecondary,
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(onPressed: ready ? _send : null, child: Text(context.tr('Send my request', 'ابعث طلبي'))),
            ]),
            body: JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                if (preview) NotActiveStrip(text: context.tr('You can look at the steps. Nothing is sent.', 'بتقدر تشوف الخطوات. ما بينبعث إشي.')),
                ServiceLoadState(store: _store, retry: _store.reload),
                if (guest) ...[const SignInToUse(), const SizedBox(height: 14)],
                JsLabel(context.tr('Local people send you offers. You choose.', 'أهل البلد بيبعتولك عروض، وأنت بتختار.'), color: c.textSecondary),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('experience-body'),
                  controller: _body,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 600,
                  onChanged: changed,
                  decoration: experienceField(
                    context.tr('What would you like to do?', 'شو حابب تعمل؟'),
                    helper: context.tr('Write it your way, 20 letters or more. No phone number here.', 'اكتبها بطريقتك، 20 حرف أو أكثر. بدون رقم تلفون هون.'),
                  ),
                ),
                const SizedBox(height: 14),
                JsLabel(context.tr('Who should answer?', 'مين بدك يرد عليك؟'), role: JsText.labelL),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (role, label) in [
                    (null, context.tr('Anyone local', 'أي حدا محلي')),
                    (LocalRole.guide, context.tr('A guide', 'مرشد')),
                    (LocalRole.cook, context.tr('A home cook', 'طبخ بيتي')),
                    (LocalRole.group, context.tr('A local group', 'قروب محلي')),
                  ])
                    JsChip(label: label, selected: _audience == role, onTap: () => setState(() => _audience = role)),
                ]),
                const SizedBox(height: 16),
                DropdownButtonFormField<JordanTown>(
                  initialValue: _town,
                  isExpanded: true,
                  decoration: experienceField(context.tr('Where', 'وين')),
                  items: [for (final t in JordanTown.values) DropdownMenuItem(value: t, child: Text(context.tr(t.nameEn, t.nameAr)))],
                  onChanged: (t) => setState(() => _town = t ?? _town),
                ),
                const SizedBox(height: 12),
                MenuRow(
                  icon: Icons.event_outlined,
                  title: context.tr('Day', 'اليوم'),
                  subtitle: _day == null ? context.tr('Choose a day', 'اختر يوم') : jsDate(context, _day!),
                  onTap: _pickDay,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _flexible,
                  onChanged: (v) => setState(() => _flexible = v),
                  title: JsLabel(context.tr('Two days before or after is fine', 'بزبط قبل أو بعد بيومين'), role: JsText.labelL),
                  subtitle: JsLabel(context.tr('You get more offers', 'بتوصلك عروض أكثر'), role: JsText.bodyS, color: c.textSecondary),
                ),
                const SizedBox(height: 4),
                JsCard(
                  child: Row(children: [
                    Expanded(child: JsLabel(context.tr('People', 'عدد الأشخاص'), role: JsText.labelL)),
                    CountStepper(value: _people, min: 1, max: 20, onChanged: (v) => setState(() => _people = v)),
                  ]),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('experience-budget'),
                  controller: _budget,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: changed,
                  decoration: experienceField(
                    context.tr('Your budget for everyone, in JOD', 'ميزانيتك للكل، بالدينار'),
                    helper: budget == null || _people == 1
                        ? null
                        : context.tr('That is about ${_each(context, budget.fils)} for each person.', 'يعني حوالي ${_each(context, budget.fils)} للشخص.'),
                    error: _budget.text.trim().isEmpty || budget != null ? null : context.tr('Write a number from 1 to 5000.', 'اكتب رقم من 1 لـ 5000.'),
                  ),
                ),
              ]),
            ),
          );
        },
      );

  String _each(BuildContext context, int fils) {
    final v = (fils / _people / 1000);
    return jodText(context, v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2));
  }
}

JsBadge requestBadge(BuildContext context, ExperienceRequest r) => switch (r.status) {
      RequestStatus.open when r.live => JsBadge(context.tr('Open', 'مفتوح'), tone: JsTone.brand),
      RequestStatus.open || RequestStatus.closed => JsBadge(context.tr('Closed', 'مسكّر')),
      RequestStatus.confirmed => JsBadge(context.tr('Confirmed', 'مؤكدة'), tone: JsTone.success),
      RequestStatus.completed => JsBadge(context.tr('Done', 'تمّت'), tone: JsTone.success),
      RequestStatus.cancelled => JsBadge(context.tr('Cancelled', 'ملغية'), tone: JsTone.danger),
      RequestStatus.removed => JsBadge(context.tr('Removed', 'انحذف'), tone: JsTone.danger),
    };

String offersText(BuildContext context, int n) => n == 0
    ? context.tr('No offers yet', 'لسا ما في عروض')
    : context.tr(n == 1 ? '1 offer' : '$n offers', arCount(n, one: 'عرض واحد', two: 'عرضين', few: 'عروض', many: 'عرض'));

/// One of the own requests in a list, here and in the Trips tab.
class ExperienceRequestTile extends StatelessWidget {
  const ExperienceRequestTile({super.key, required this.request});
  final ExperienceRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    return RequestCard(
      request: r,
      maxLines: 2,
      badge: requestBadge(context, r),
      footer: r.status == RequestStatus.confirmed && r.chosen != null
          ? context.tr('With ${offerName(context, r.chosen!)}', 'مع ${offerName(context, r.chosen!)}')
          : r.status == RequestStatus.open && r.live
              ? offersText(context, r.offers.length)
              : null,
      onTap: () => experiencePush(context, ExperienceRequestScreen(requestId: r.id)),
    );
  }
}

/// Q9.
class MyExperienceRequestsScreen extends StatefulWidget {
  const MyExperienceRequestsScreen({super.key});

  @override
  State<MyExperienceRequestsScreen> createState() => _MyExperienceRequestsScreenState();
}

class _MyExperienceRequestsScreenState extends State<MyExperienceRequestsScreen> {
  final _store = ExperienceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.reload();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final list = _store.requests;
          final full = _store.live && _store.openCount >= 3;
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('My requests', 'طلباتي')),
            bottomNavigationBar: JsCtaBar(children: [
              FilledButton(onPressed: full ? null : () => experiencePush(context, const ExperienceFormScreen()), child: Text(context.tr('New request', 'طلب جديد'))),
            ]),
            body: JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _store.reload,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  if (_store.phase == ServicePhase.preview) const NotActiveStrip(),
                  JsLabel(context.tr('Up to 3 open at the same time', 'لحد 3 طلبات مفتوحة بنفس الوقت'), role: JsText.bodyS, color: c.textSecondary),
                  const SizedBox(height: 14),
                  ServiceLoadState(store: _store, retry: _store.reload),
                  if (_store.live && !_store.signedIn) const SignInToUse(),
                  if (_store.live && _store.signedIn && list.isEmpty)
                    StateNotice(icon: Icons.record_voice_over_outlined, title: context.tr('No requests yet', 'لسا ما في طلبات')),
                  for (final r in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ExperienceRequestTile(request: r),
                    ),
                ]),
              ),
            ),
          );
        },
      );
}

/// Q2, Q3, Q6, Q7 and Q8: one request, wherever it stands.
class ExperienceRequestScreen extends StatefulWidget {
  const ExperienceRequestScreen({super.key, required this.requestId});
  final String requestId;

  @override
  State<ExperienceRequestScreen> createState() => _ExperienceRequestScreenState();
}

class _ExperienceRequestScreenState extends State<ExperienceRequestScreen> {
  final _store = ExperienceStore.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _store.reload();
  }

  Future<void> _run(Future<void> Function() step, String done) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await tryServer(context, step);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _close(ExperienceRequest r) async {
    if (r.sample) return showNotActive(context, text: context.tr('This is a sample. Nothing changed.', 'هاد مثال تجريبي. ما تغيّر إشي.'));
    final yes = await askSure(
      context,
      title: context.tr('Close this request?', 'بدك تسكّر الطلب؟'),
      text: context.tr('No new offers come, and the people who sent one are told.', 'ما بتوصل عروض جديدة، وبنخبّر اللي بعتوا عروض.'),
      yes: context.tr('Close request', 'سكّر الطلب'),
    );
    if (yes && mounted) await _run(() => _store.close(r.id), context.tr('The request is closed.', 'تسكّر الطلب.'));
  }

  Future<void> _cancel(ExperienceRequest r, String who) async {
    final yes = await askSure(
      context,
      title: context.tr('Cancel this experience?', 'بدك تلغي التجربة؟'),
      text: context.tr('$who is told at once. This cannot be taken back.', 'بنخبّر $who فورًا، وما في رجعة بعدها.'),
      yes: context.tr('Cancel it', 'ألغِها'),
    );
    if (yes && mounted) await _run(() => _store.cancel(r.id), context.tr('The experience is cancelled.', 'انلغت التجربة.'));
  }

  Future<void> _report(ExperienceRequest r) async {
    final text = await askText(context, title: context.tr('What went wrong?', 'شو صار غلط؟'), action: context.tr('Report', 'بلّغ'));
    if (text != null && mounted) await _run(() => _store.report(r.id, text), context.tr('Your report was sent to JordanSide.', 'بلاغك وصل لـ JordanSide.'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final r = _store.request(widget.requestId);
          final confirmed = r?.status == RequestStatus.confirmed || r?.status == RequestStatus.completed || r?.status == RequestStatus.cancelled;
          final title = confirmed ? context.tr('Your experience', 'تجربتك') : context.tr('Your request', 'طلبك');
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: title),
            bottomNavigationBar: r != null && !r.isActive
                ? JsCtaBar(children: [
                    FilledButton(
                      onPressed: () => experiencePush(context, ExperienceFormScreen(from: r)),
                      child: Text(r.status == RequestStatus.completed ? context.tr('Ask for something like it again', 'اطلب إشي مثلها مرة ثانية') : context.tr('Change it and send again', 'عدّله وابعثه مرة ثانية')),
                    ),
                  ])
                : null,
            body: JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _store.reload,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  if (r == null) ...[
                    ServiceLoadState(store: _store, retry: _store.reload),
                    if (_store.live) StateNotice(icon: Icons.search_off, title: context.tr('This request is not here any more', 'هالطلب ما عاد موجود')),
                  ] else ...[
                    if (r.sample) const NotActiveStrip(),
                    ...switch (r.status) {
                      RequestStatus.open when r.live => _open(context, r),
                      RequestStatus.confirmed when r.chosen != null => _confirmed(context, r, r.chosen!),
                      _ => _over(context, r),
                    },
                  ],
                ]),
              ),
            ),
          );
        },
      );

  List<Widget> _open(BuildContext context, ExperienceRequest r) {
    final c = context.js;
    final closed = !r.closes.isAfter(DateTime.now());
    return [
      if (r.offers.isEmpty)
        JsNotice(
          tone: JsTone.success,
          icon: Icons.check_circle_outline,
          title: context.tr('Your request is out', 'طلبك وصل لأهل البلد'),
          text: context.tr('We tell you as soon as an offer arrives. Offers until ${jsDate(context, r.closes, time: true)}.', 'بنخبّرك أول ما يوصل عرض. العروض لحد ${jsDate(context, r.closes, time: true)}.'),
        )
      else ...[
        JsLabel(offersText(context, r.offers.length), role: JsText.h2),
        const SizedBox(height: 4),
        JsLabel(
          closed
              ? context.tr('No new offers come now. You can still choose.', 'ما بتوصل عروض جديدة هلأ. لسا بتقدر تختار.')
              : context.tr('Offers until ${jsDate(context, r.closes, time: true)}.', 'العروض لحد ${jsDate(context, r.closes, time: true)}.'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
        const SizedBox(height: 14),
        for (final o in r.offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OfferTile(offer: o, request: r, onTap: () => experiencePush(context, ExperienceOfferScreen(requestId: r.id, offerId: o.id))),
          ),
      ],
      const SizedBox(height: 14),
      RequestCard(request: r, badge: requestBadge(context, r)),
      const SizedBox(height: 14),
      if (r.offers.isEmpty) ...[
        JsNotice(
          tone: JsTone.neutral,
          icon: Icons.hourglass_empty,
          title: context.tr('No offers yet', 'لسا ما في عروض'),
          text: context.tr('Approved guides, home cooks and groups can see your request.', 'المرشدين والطبّاخين والقروبات المعتمدين بيقدروا يشوفوا طلبك.'),
        ),
        const SizedBox(height: 10),
      ],
      JsNotice(
        tone: JsTone.neutral,
        icon: Icons.lock_outline,
        title: context.tr('Your phone number stays hidden', 'رقم تلفونك مخفي'),
        text: context.tr('Only the person you choose sees it.', 'بيظهر بس للشخص اللي بتختاره.'),
      ),
      const SizedBox(height: 16),
      OutlinedButton(onPressed: _busy ? null : () => _close(r), child: Text(context.tr('Close request', 'سكّر الطلب'))),
    ];
  }

  List<Widget> _confirmed(BuildContext context, ExperienceRequest r, ExperienceOffer o) {
    final started = !o.starts.isAfter(DateTime.now());
    final who = offerShortName(context, o);
    return [
      if (started) ...[
        JsLabel(context.tr('Did it happen with $who?', 'تمّت التجربة مع $who؟'), role: JsText.h2),
        const SizedBox(height: 4),
        JsLabel(context.tr('Your answer closes the request.', 'جوابك بيسكّر الطلب.'), color: context.js.textSecondary),
        const SizedBox(height: 14),
        FilledButton(onPressed: _busy ? null : () => _run(() => _store.confirm(r.id), context.tr('Thank you. The request is closed.', 'شكرًا. تسكّر الطلب.')), child: Text(context.tr('Yes, it happened', 'آه، تمّت'))),
      ] else
        JsNotice(
          tone: JsTone.success,
          icon: Icons.check_circle_outline,
          title: context.tr('You and $who are confirmed', 'تأكدت مع $who'),
          text: context.tr('$who has your number and the place.', 'رقمك والمكان وصلوا لـ $who.'),
        ),
      const SizedBox(height: 14),
      _Provider(offer: o),
      if (o.phone != null) ...[
        const SizedBox(height: 10),
        JsIconLine(Icons.call_outlined, bidi(o.phone!)),
        const SizedBox(height: 10),
        ReachButtons(phone: o.phone!),
      ],
      const SizedBox(height: 14),
      JsCard(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(children: [
          JsKeyValue(context.tr('When', 'متى'), jsDate(context, o.starts, time: true)),
          JsKeyValue(context.tr('How long', 'المدة'), hoursText(context, o.hours)),
          if (o.place != null) JsKeyValue(context.tr('Place', 'المكان'), bidi(o.place!)),
          JsKeyValue(context.tr('Included', 'شامل'), bidi(context.tr(o.includedEn, o.includedAr))),
          JsKeyValue(context.tr('You pay $who', 'بتدفع لـ $who'), jod(context, o.price), divider: false),
        ]),
      ),
      const SizedBox(height: 12),
      JsLabel(bidi(context.tr(o.bodyEn, o.bodyAr))),
      const SizedBox(height: 14),
      TripSafetyButton(
        trip: TripToShare(
          title: context.tr('Experience in ${r.town.nameEn}', 'تجربة في ${r.town.nameAr}'),
          when: jsDate(context, o.starts, time: true),
          withWhom: offerName(context, o),
          place: o.place ?? '',
        ),
      ),
      if (!started) ...[
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _busy ? null : () => _cancel(r, who), child: Text(context.tr('Cancel this experience', 'ألغِ التجربة'))),
      ],
      const SizedBox(height: 8),
      if (r.reported)
        const _Reported()
      else
        TextButton(onPressed: _busy ? null : () => _report(r), child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة'))),
    ];
  }

  List<Widget> _over(BuildContext context, ExperienceRequest r) {
    final o = r.chosen;
    final who = o == null ? '' : offerShortName(context, o);
    final (tone, icon, title, text) = switch (r.status) {
      RequestStatus.completed => (JsTone.success, Icons.check_circle_outline, context.tr('Done with $who', 'تمّت مع $who'), null),
      RequestStatus.cancelled => (
          JsTone.danger,
          Icons.event_busy_outlined,
          r.cancelledByLocal ? context.tr('$who cannot make it', 'صار ظرف عند $who وانلغت التجربة') : context.tr('You cancelled this experience', 'أنت لغيت هالتجربة'),
          r.note == null ? null : bidi(r.note!)
        ),
      RequestStatus.removed => (JsTone.danger, Icons.block_outlined, context.tr('JordanSide removed this request', 'JordanSide حذف هالطلب'), r.note == null ? null : bidi(r.note!)),
      RequestStatus.closed => (JsTone.neutral, Icons.lock_outline, context.tr('You closed this request', 'أنت سكّرت هالطلب'), null),
      _ when r.offersCount > 0 => (JsTone.neutral, Icons.hourglass_disabled_outlined, context.tr('The time to choose has ended', 'خلص وقت الاختيار'), context.tr('Send it again with a new day.', 'ابعثه مرة ثانية بيوم جديد.')),
      _ => (
          JsTone.neutral,
          Icons.hourglass_disabled_outlined,
          context.tr('Nobody sent an offer in time', 'ما وصل عرض بالوقت'),
          context.tr('A higher budget or flexible days can help.', 'ميزانية أعلى أو أيام مرنة ممكن تساعد.')
        ),
    };
    return [
      JsNotice(tone: tone, icon: icon, title: title, text: text),
      const SizedBox(height: 14),
      RequestCard(request: r, badge: requestBadge(context, r)),
      if (o != null) ...[
        const SizedBox(height: 10),
        OfferTile(offer: o, request: r),
        const SizedBox(height: 8),
        if (r.reported)
          const _Reported()
        else
          TextButton(onPressed: _busy ? null : () => _report(r), child: Text(context.tr('Report a problem', 'بلّغ عن مشكلة'))),
      ],
      if (r.status != RequestStatus.completed) ...[
        const SizedBox(height: 20),
        JsSectionHeader(title: context.tr('Or look at what is ready', 'أو شوف الجاهز')),
        const SizedBox(height: 8),
        MenuRow(
          icon: Icons.groups_outlined,
          title: context.tr('Trips with locals', 'رحلات مع أهل البلد'),
          subtitle: context.tr('Fixed dates and prices', 'مواعيد وأسعار محددة'),
          onTap: () => experiencePush(context, const GroupTripsScreen()),
        ),
        const SizedBox(height: 10),
        MenuRow(
          icon: Icons.hiking,
          title: context.tr('Activities', 'الفعاليات'),
          subtitle: context.tr('Hikes, trails, camping', 'هايكنج ومسيرات وتخييم'),
          onTap: () => experiencePush(context, const ActivitiesScreen()),
        ),
      ],
    ];
  }
}

class _Reported extends StatelessWidget {
  const _Reported();

  @override
  Widget build(BuildContext context) => JsNotice(
        tone: JsTone.neutral,
        icon: Icons.report_outlined,
        title: context.tr('You reported a problem', 'بلّغت عن مشكلة'),
        text: context.tr('JordanSide answers in your notifications.', 'رد JordanSide بيوصلك بالإشعارات.'),
      );
}

class _Provider extends StatelessWidget {
  const _Provider({required this.offer});
  final ExperienceOffer offer;

  @override
  Widget build(BuildContext context) => Row(children: [
        JsAvatar(offerName(context, offer), size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(offerName(context, offer), role: JsText.title),
            JsLabel(context.tr(offer.role.nameEn, offer.role.nameAr), role: JsText.bodyS, color: context.js.textSecondary),
          ]),
        ),
      ]);
}

/// "Within your budget" or how much over it.
class BudgetBadge extends StatelessWidget {
  const BudgetBadge({super.key, required this.offer, required this.request});
  final ExperienceOffer offer;
  final ExperienceRequest request;

  @override
  Widget build(BuildContext context) {
    final over = offer.price - request.budget;
    return over.fils <= 0
        ? JsBadge(context.tr('Within your budget', 'ضمن ميزانيتك'), tone: JsTone.success)
        : JsBadge(context.tr('${jod(context, over)} over your budget', 'أعلى من ميزانيتك بـ ${jod(context, over)}'), tone: JsTone.warning);
  }
}

class OfferTile extends StatelessWidget {
  const OfferTile({super.key, required this.offer, required this.request, this.onTap});
  final ExperienceOffer offer;
  final ExperienceRequest request;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final o = offer;
    return JsCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _Provider(offer: o)),
          const SizedBox(width: 8),
          JsLabel(jod(context, o.price), role: JsText.title, color: c.textAccent),
        ]),
        const SizedBox(height: 10),
        JsLabel(bidi(context.tr(o.bodyEn, o.bodyAr)), maxLines: 2, color: c.textSecondary),
        const SizedBox(height: 8),
        JsLabel(jsDate(context, o.starts, time: true), role: JsText.bodyS, color: c.textTertiary),
        const SizedBox(height: 8),
        BudgetBadge(offer: o, request: request),
      ]),
    );
  }
}

/// Q4: one offer.
class ExperienceOfferScreen extends StatefulWidget {
  const ExperienceOfferScreen({super.key, required this.requestId, required this.offerId});
  final String requestId, offerId;

  @override
  State<ExperienceOfferScreen> createState() => _ExperienceOfferScreenState();
}

class _ExperienceOfferScreenState extends State<ExperienceOfferScreen> {
  final _store = ExperienceStore.instance;
  bool _busy = false;

  Future<void> _decline(ExperienceRequest r, ExperienceOffer o) async {
    if (r.sample) return showNotActive(context, text: context.tr('This is a sample. Nothing changed.', 'هاد مثال تجريبي. ما تغيّر إشي.'));
    final yes = await askSure(
      context,
      title: context.tr('Hide this offer?', 'بدك تخفي هالعرض؟'),
      text: context.tr('It leaves your list and cannot be chosen any more.', 'بيختفي من قائمتك وما بتقدر تختاره بعدها.'),
      yes: context.tr('Not for me', 'مش مناسب'),
    );
    if (!yes || !mounted) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(context, () => _store.decline(o.id));
    if (ok) return navigator.pop();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final r = _store.request(widget.requestId);
          final o = r?.offers.where((o) => o.id == widget.offerId).firstOrNull;
          if (r == null || o == null) {
            return Scaffold(
              backgroundColor: c.canvas,
              appBar: JsTopBar(title: context.tr('Offer', 'العرض')),
              body: _busy ? const SizedBox.shrink() : StateNotice(icon: Icons.search_off, title: context.tr('This offer is not open any more', 'هالعرض ما عاد مفتوح')),
            );
          }
          final who = offerShortName(context, o);
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Offer', 'العرض')),
            bottomNavigationBar: o.status != OfferStatus.waiting
                ? null
                : JsCtaBar(children: [
                    Row(children: [
                      Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _decline(r, o), child: Text(context.tr('Not for me', 'مش مناسب')))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy ? null : () => experiencePush(context, ChooseOfferScreen(request: r, offer: o)),
                          child: Text(context.tr('Choose', 'اختار')),
                        ),
                      ),
                    ]),
                  ]),
            body: JsReadableWidth(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                if (r.sample) const NotActiveStrip(),
                _Provider(offer: o),
                const SizedBox(height: 14),
                Align(alignment: AlignmentDirectional.centerStart, child: BudgetBadge(offer: o, request: r)),
                const SizedBox(height: 16),
                JsLabel(context.tr('What you will do', 'شو رح تعملوا'), role: JsText.h3),
                const SizedBox(height: 6),
                JsLabel(bidi(context.tr(o.bodyEn, o.bodyAr))),
                const SizedBox(height: 16),
                JsCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(children: [
                    JsKeyValue(context.tr('When', 'متى'), jsDate(context, o.starts, time: true)),
                    JsKeyValue(context.tr('How long', 'المدة'), hoursText(context, o.hours)),
                    JsKeyValue(context.tr('Included', 'شامل'), bidi(context.tr(o.includedEn, o.includedAr))),
                    JsKeyValue(context.tr('For ${peopleText(context, r.people)}', 'لـ ${peopleText(context, r.people)}'), jod(context, o.price), divider: false),
                  ]),
                ),
                const SizedBox(height: 14),
                PayDirectNotice(who: who),
              ]),
            ),
          );
        },
      );
}

/// Q5: phone and place, then it is confirmed.
class ChooseOfferScreen extends StatefulWidget {
  const ChooseOfferScreen({super.key, required this.request, required this.offer});
  final ExperienceRequest request;
  final ExperienceOffer offer;

  @override
  State<ChooseOfferScreen> createState() => _ChooseOfferScreenState();
}

class _ChooseOfferScreenState extends State<ChooseOfferScreen> {
  final _phone = TextEditingController(), _place = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _phone.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phone.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final r = widget.request;
    if (r.sample) return showNotActive(context, text: context.tr('Choosing an offer does not work yet. Nothing was sent.', 'اختيار العروض لسا ما بيشتغل. ما انبعث إشي.'));
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final ok = await tryServer(context, () => ExperienceStore.instance.choose(widget.offer.id, phone: _phone.text, place: _place.text));
    if (ok) {
      // Back over the offer to the request, which now shows the agreement.
      var left = 2;
      navigator.popUntil((_) => left-- == 0);
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final o = widget.offer;
    final who = offerShortName(context, o);
    final phoneOk = phoneLooksRight(_phone.text);
    final ready = !_busy && phoneOk && _place.text.trim().length >= 3;
    final food = o.role == LocalRole.cook;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Choose this offer', 'اختيار العرض')),
      bottomNavigationBar: JsCtaBar(children: [FilledButton(onPressed: ready ? _confirm : null, child: Text(context.tr('Confirm with $who', 'أكّد مع $who')))]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          if (widget.request.sample) const NotActiveStrip(),
          _Provider(offer: o),
          const SizedBox(height: 8),
          JsLabel('${jsDate(context, o.starts, time: true)} · ${jod(context, o.price)}', color: c.textSecondary),
          const SizedBox(height: 18),
          PhoneField(controller: _phone, helper: context.tr('Only $who sees it.', 'بيظهر بس لـ $who.')),
          if (_phone.text.trim().isNotEmpty && !phoneOk) JsLabel(context.tr('Check the phone number.', 'تأكد من رقم التلفون.'), role: JsText.bodyS, color: c.danger),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('experience-place'),
            controller: _place,
            maxLength: 200,
            onChanged: (_) => setState(() {}),
            decoration: experienceField(
              food ? context.tr('Where should the food arrive?', 'وين يوصل الأكل؟') : context.tr('Where do you want to meet?', 'وين حابب يكون اللقاء؟'),
              helper: context.tr('For example a hotel or a known place.', 'مثلًا فندق أو مكان معروف.'),
            ),
          ),
          const SizedBox(height: 14),
          JsLabel(context.tr('What happens next', 'شو بيصير بعدها'), role: JsText.h3),
          const SizedBox(height: 8),
          for (final (icon, text) in [
            (Icons.call_outlined, context.tr('$who gets your number, and you get the number of $who.', 'رقمك بيوصل لـ $who، والرقم من $who بيوصلك.')),
            (Icons.campaign_outlined, context.tr('The other people are told you chose another offer.', 'بنخبّر الباقي إنك اخترت عرض ثاني.')),
            (Icons.payments_outlined, context.tr('You pay $who ${jod(context, o.price)} on the day.', 'بتدفع لـ $who ${jod(context, o.price)} بنفس اليوم.')),
          ])
            Padding(padding: const EdgeInsets.only(bottom: 8), child: JsIconLine(icon, text)),
          const SizedBox(height: 8),
          JsNotice(
            tone: JsTone.neutral,
            icon: Icons.event_repeat_outlined,
            title: context.tr('Plans can change', 'ممكن تتغير الخطة'),
            text: context.tr('You can cancel before the start. $who is told at once.', 'بتقدر تلغي قبل الموعد، وبنخبّر $who فورًا.'),
          ),
        ]),
      ),
    );
  }
}
