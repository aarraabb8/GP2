import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/widgets/booking_widgets.dart' show CountStepper, jod;
import '../../cooks/screens/cook_screens.dart' show askText;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, StateNotice;
import '../data/experience_store.dart';
import '../models/experience_request.dart';
import 'experience_widgets.dart';

// The local person's side (Figma V5, page 55, L1 to L7): guides, home cooks
// and groups see what travellers ask for and send one offer for each request.

/// L1: the way in, on the Requests tab of a guide or a cook and on the page of
/// a group. Nothing for people who are not approved for any of them.
class TravellerRequestsRow extends StatefulWidget {
  const TravellerRequestsRow({super.key, this.padding = EdgeInsets.zero});
  final EdgeInsets padding;

  @override
  State<TravellerRequestsRow> createState() => _TravellerRequestsRowState();
}

class _TravellerRequestsRowState extends State<TravellerRequestsRow> {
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
          if (_store.roles.isEmpty && _store.offered.isEmpty) return const SizedBox.shrink();
          final fresh = !_store.live ? 0 : _store.board.where((b) => !b.answered).length;
          return Padding(
            padding: widget.padding,
            child: MenuRow(
              icon: Icons.record_voice_over_outlined,
              title: context.tr('Travellers looking for an experience', 'سياح بيدوروا على تجربة'),
              subtitle: _store.live ? context.tr('Send your offer and price', 'ابعث عرضك وسعرك') : context.tr('Not active yet', 'لسا مش مفعّل'),
              trailing: fresh == 0 ? null : JsBadge(context.tr('$fresh open', arCount(fresh, one: 'طلب مفتوح', two: 'طلبين مفتوحين', few: 'طلبات مفتوحة', many: 'طلب مفتوح')), tone: JsTone.brand),
              onTap: () => experiencePush(context, const TravellerRequestsScreen()),
            ),
          );
        },
      );
}

JsBadge myOfferBadge(BuildContext context, ExperienceRequest r) {
  final o = r.mine!;
  return switch (o.status) {
    OfferStatus.chosen => switch (r.status) {
        RequestStatus.confirmed => JsBadge(context.tr('They chose you', 'اختاروك'), tone: JsTone.success),
        RequestStatus.completed => JsBadge(context.tr('Done', 'تمّت'), tone: JsTone.success),
        RequestStatus.removed => JsBadge(context.tr('Removed', 'انحذف'), tone: JsTone.danger),
        _ => JsBadge(context.tr('Cancelled', 'ملغية'), tone: JsTone.danger),
      },
    OfferStatus.waiting when r.live && o.starts.isAfter(DateTime.now()) => JsBadge(context.tr('Waiting for an answer', 'بانتظار الرد'), tone: JsTone.warning),
    OfferStatus.waiting => JsBadge(context.tr('No answer came', 'ما وصل رد')),
    _ => switch (r.status) {
        RequestStatus.closed => JsBadge(context.tr('Request closed', 'تسكّر الطلب')),
        RequestStatus.removed => JsBadge(context.tr('Removed', 'انحذف'), tone: JsTone.danger),
        _ => JsBadge(context.tr('Not chosen', 'ما تم اختياره')),
      },
  };
}

/// L2, L5 and L7.
class TravellerRequestsScreen extends StatefulWidget {
  const TravellerRequestsScreen({super.key, this.showOffers = false});
  final bool showOffers;

  @override
  State<TravellerRequestsScreen> createState() => _TravellerRequestsScreenState();
}

class _TravellerRequestsScreenState extends State<TravellerRequestsScreen> {
  final _store = ExperienceStore.instance;
  late bool _offers = widget.showOffers;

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
          final ready = _store.live || _store.phase == ServicePhase.preview;
          Widget gap(Widget w) => Padding(padding: const EdgeInsets.only(bottom: 10), child: w);
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Traveller requests', 'طلبات السياح')),
            body: JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _store.reload,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  if (_store.phase == ServicePhase.preview) const NotActiveStrip(),
                  JsLabel(context.tr('Send an offer to the ones that fit you.', 'ابعث عرض للي بيناسبك.'), color: c.textSecondary),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    JsChip(label: context.tr('Open', 'المفتوحة'), selected: !_offers, onTap: () => setState(() => _offers = false)),
                    JsChip(label: context.tr('My offers', 'عروضي'), selected: _offers, onTap: () => setState(() => _offers = true)),
                  ]),
                  const SizedBox(height: 16),
                  ServiceLoadState(store: _store, retry: _store.reload),
                  if (_store.live && !_store.signedIn)
                    const SignInToUse()
                  else if (_offers) ...[
                    if (ready && _store.offered.isEmpty)
                      StateNotice(icon: Icons.local_offer_outlined, title: context.tr('You have not sent an offer yet', 'لسا ما بعثت عروض')),
                    for (final r in _store.offered)
                      gap(JsCard(
                        onTap: () => experiencePush(context, TravellerRequestScreen(requestId: r.id)),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              JsLabel(requestTitle(context, r), role: JsText.title),
                              JsLabel('${bidi(context.tr(r.travellerEn, r.travellerAr))} · ${peopleText(context, r.people)}', role: JsText.bodyS, color: c.textSecondary),
                              const SizedBox(height: 8),
                              myOfferBadge(context, r),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          JsLabel(jod(context, r.mine!.price), role: JsText.title, color: c.textAccent),
                        ]),
                      )),
                  ] else ...[
                    if (ready && _store.board.isEmpty)
                      StateNotice(
                        icon: Icons.inbox_outlined,
                        title: context.tr('No open requests now', 'ما في طلبات مفتوحة هلأ'),
                        text: context.tr('You get a notification when a traveller asks for something in your town.', 'بيوصلك إشعار لما سائح يطلب تجربة بمنطقتك.'),
                      ),
                    for (final b in _store.board)
                      gap(RequestCard(
                        request: b.request,
                        maxLines: 3,
                        footer: b.answered
                            ? context.tr('You sent an offer', 'بعثت عرض')
                            : b.request.offersCount == 0
                                ? context.tr('Be the first to answer', 'كن أول واحد يرد')
                                : context.tr(b.request.offersCount == 1 ? '1 offer so far' : '${b.request.offersCount} offers so far',
                                    arCount(b.request.offersCount, one: 'وصل عرض واحد', two: 'وصل عرضين', few: 'عروض وصلت', many: 'عرض وصل')),
                        onTap: () => experiencePush(context, TravellerRequestScreen(requestId: b.request.id)),
                      )),
                  ],
                ]),
              ),
            ),
          );
        },
      );
}

/// L3 and L6: one request, before and after they chose.
class TravellerRequestScreen extends StatefulWidget {
  const TravellerRequestScreen({super.key, required this.requestId});
  final String requestId;

  @override
  State<TravellerRequestScreen> createState() => _TravellerRequestScreenState();
}

class _TravellerRequestScreenState extends State<TravellerRequestScreen> {
  final _store = ExperienceStore.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  Future<void> _run(Future<void> Function() step, String done) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await tryServer(context, step);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _withdraw(ExperienceRequest r) async {
    final yes = await askSure(
      context,
      title: context.tr('Take your offer back?', 'بدك تسحب عرضك؟'),
      text: context.tr('The traveller does not see it any more. You can send a new one while the request is open.', 'السائح ما بعود يشوفه. بتقدر تبعث عرض جديد طول ما الطلب مفتوح.'),
      yes: context.tr('Take it back', 'اسحبه'),
    );
    if (yes && mounted) await _run(() => _store.withdraw(r.id), context.tr('Your offer was taken back.', 'انسحب عرضك.'));
  }

  Future<void> _cancel(ExperienceRequest r) async {
    final why = await askText(context, title: context.tr('Why can’t you make it? The traveller reads this.', 'ليش ما بتقدر تكمّل؟ السائح رح يقرأ السبب.'), action: context.tr('Cancel it', 'ألغِها'));
    if (why != null && mounted) await _run(() => _store.cancel(r.id, reason: why), context.tr('The traveller was told.', 'خبّرنا السائح.'));
  }

  Future<void> _report(ExperienceRequest r) async {
    if (r.sample) return showNotActive(context, text: context.tr('This is a sample. Nothing was sent.', 'هاد مثال تجريبي. ما انبعث إشي.'));
    final text = await askText(context, title: context.tr('What is wrong with this request?', 'شو المشكلة بهالطلب؟'), action: context.tr('Report', 'بلّغ'));
    if (text != null && mounted) await _run(() => _store.report(r.id, text), context.tr('Your report was sent to JordanSide.', 'بلاغك وصل لـ JordanSide.'));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final c = context.js;
          final r = _store.forLocal(widget.requestId);
          if (r == null) {
            return Scaffold(
              backgroundColor: c.canvas,
              appBar: JsTopBar(title: context.tr('Request', 'الطلب')),
              body: _store.live
                  ? StateNotice(icon: Icons.search_off, title: context.tr('This request is not open any more', 'هالطلب ما عاد مفتوح'))
                  : ListView(padding: const EdgeInsets.all(20), children: [ServiceLoadState(store: _store, retry: _store.reload)]),
            );
          }
          final o = r.mine;
          final open = r.status == RequestStatus.open && r.closes.isAfter(DateTime.now());
          final confirmed = o?.status == OfferStatus.chosen && r.status == RequestStatus.confirmed;
          final started = o != null && !o.starts.isAfter(DateTime.now());
          final who = bidi(context.tr(r.travellerEn, r.travellerAr));
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: requestTitle(context, r)),
            bottomNavigationBar: o == null && open
                ? JsCtaBar(children: [
                    FilledButton(onPressed: () => experiencePush(context, OfferFormScreen(request: r)), child: Text(context.tr('Send an offer', 'ابعث عرض'))),
                  ])
                : null,
            body: JsReadableWidth(
              child: RefreshIndicator(
                onRefresh: _store.reload,
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                  if (r.sample) const NotActiveStrip(),
                  if (confirmed) ...[
                    JsNotice(
                      tone: JsTone.success,
                      icon: Icons.check_circle_outline,
                      title: context.tr('Your offer was chosen', 'تم اختيار عرضك'),
                      text: context.tr('Call $who to agree on the last details.', 'اتصل بـ $who واتفقوا على آخر التفاصيل.'),
                    ),
                    if (o!.phone != null) ...[
                      const SizedBox(height: 14),
                      JsCard(
                        child: Row(children: [
                          JsAvatar(who),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              JsLabel(who, role: JsText.title),
                              JsLabel(bidi(o.phone!), color: c.textSecondary),
                            ]),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                      ReachButtons(phone: o.phone!),
                    ],
                    const SizedBox(height: 14),
                  ] else if (o != null) ...[
                    Align(alignment: AlignmentDirectional.centerStart, child: myOfferBadge(context, r)),
                    if (o.status == OfferStatus.chosen && r.note != null) ...[const SizedBox(height: 8), JsLabel(bidi(r.note!), color: c.textSecondary)],
                    const SizedBox(height: 14),
                  ],
                  JsLabel(context.tr('What they want', 'شو بدهم'), role: JsText.h3),
                  const SizedBox(height: 6),
                  JsLabel(bidi(context.tr(r.bodyEn, r.bodyAr))),
                  const SizedBox(height: 14),
                  JsCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(children: [
                      JsKeyValue(context.tr('From', 'من'), who),
                      JsKeyValue(context.tr('Day', 'اليوم'), jsDate(context, r.day)),
                      if (r.flexible) JsKeyValue(context.tr('Flexible', 'مرن'), context.tr('Two days before or after', 'يومين قبل أو بعد')),
                      JsKeyValue(context.tr('People', 'الأشخاص'), '${r.people}'),
                      JsKeyValue(context.tr('Budget for everyone', 'الميزانية للكل'), jod(context, r.budget), divider: open),
                      if (open) JsKeyValue(context.tr('Offers until', 'العروض لحد'), jsDate(context, r.closes, time: true), divider: false),
                    ]),
                  ),
                  if (o != null) ...[
                    const SizedBox(height: 18),
                    JsLabel(context.tr('Your offer', 'عرضك'), role: JsText.h3),
                    const SizedBox(height: 6),
                    JsLabel(bidi(o.bodyEn)),
                    const SizedBox(height: 10),
                    JsCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(children: [
                        JsKeyValue(context.tr('When', 'متى'), jsDate(context, o.starts, time: true)),
                        JsKeyValue(context.tr('How long', 'المدة'), hoursText(context, o.hours)),
                        JsKeyValue(context.tr('Included', 'شامل'), bidi(o.includedEn)),
                        if (o.place != null) JsKeyValue(o.role == LocalRole.cook ? context.tr('Deliver to', 'التوصيل لـ') : context.tr('Meet at', 'اللقاء عند'), bidi(o.place!)),
                        JsKeyValue(context.tr('They pay you', 'بيدفعولك'), jod(context, o.price), divider: false),
                      ]),
                    ),
                  ],
                  if (o == null && open) ...[
                    const SizedBox(height: 14),
                    JsNotice(
                      tone: JsTone.neutral,
                      icon: Icons.lock_outline,
                      title: context.tr('Phone and place come after they choose you', 'التلفون والمكان بيوصلوك بعد ما يختاروك'),
                      text: context.tr('The app never asks for your home address.', 'التطبيق ما بيطلب عنوان بيتك أبدًا.'),
                    ),
                  ],
                  if (confirmed && !started) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(onPressed: _busy ? null : () => _cancel(r), child: Text(context.tr('I can’t make it', 'ما بقدر أكمّل'))),
                  ],
                  if (o?.status == OfferStatus.waiting && r.status == RequestStatus.open) ...[
                    const SizedBox(height: 16),
                    OutlinedButton(onPressed: _busy ? null : () => _withdraw(r), child: Text(context.tr('Take my offer back', 'اسحب عرضي'))),
                  ],
                  const SizedBox(height: 8),
                  if (r.reported)
                    JsNotice(
                      tone: JsTone.neutral,
                      icon: Icons.report_outlined,
                      title: context.tr('You reported a problem', 'بلّغت عن مشكلة'),
                      text: context.tr('JordanSide answers in your notifications.', 'رد JordanSide بيوصلك بالإشعارات.'),
                    )
                  else
                    TextButton(onPressed: _busy ? null : () => _report(r), child: Text(context.tr('Report this request', 'بلّغ عن الطلب'))),
                ]),
              ),
            ),
          );
        },
      );
}

/// L4: one offer with one price for everyone.
class OfferFormScreen extends StatefulWidget {
  const OfferFormScreen({super.key, required this.request});
  final ExperienceRequest request;

  @override
  State<OfferFormScreen> createState() => _OfferFormScreenState();
}

class _OfferFormScreenState extends State<OfferFormScreen> {
  final _store = ExperienceStore.instance;
  final _body = TextEditingController(), _included = TextEditingController(), _price = TextEditingController(), _phone = TextEditingController();
  late final List<LocalRole> _roles = [
    for (final r in LocalRole.values)
      if (_store.roles.contains(r) && (widget.request.audience == null || widget.request.audience == r)) r,
  ];
  late LocalRole? _role = _roles.firstOrNull;
  late DateTime _day = _days.contains(widget.request.day) ? widget.request.day : _days.first;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  int _hours = 3;
  bool _busy = false;

  /// The day they asked for, and two around it when they are flexible.
  late final List<DateTime> _days = () {
    final d = widget.request.day, spare = widget.request.flexible ? 2 : 0;
    final today = DateUtils.dateOnly(DateTime.now());
    final all = [for (var i = -spare; i <= spare; i++) DateTime(d.year, d.month, d.day + i)];
    final left = [for (final x in all) if (!x.isBefore(today)) x];
    return left.isEmpty ? [d] : left;
  }();

  /// The hour is in Jordan, wherever the phone is.
  DateTime get _starts => jordanTime(_day, _time.hour, _time.minute);

  @override
  void initState() {
    super.initState();
    for (final t in [_body, _included, _price, _phone]) {
      t.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final t in [_body, _included, _price, _phone]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null && mounted) setState(() => _time = t);
  }

  Future<void> _send() async {
    final r = widget.request;
    if (r.sample || !_store.live) return showNotActive(context, text: context.tr('Sending offers does not work yet. Nothing was sent.', 'إرسال العروض لسا ما بيشتغل. ما انبعث إشي.'));
    setState(() => _busy = true);
    final navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final done = context.tr('Your offer was sent.', 'انبعث عرضك.');
    final ok = await tryServer(
      context,
      () => _store.sendOffer(r.id, role: _role!, body: _body.text, included: _included.text, starts: _starts, hours: _hours, price: readPrice(_price.text)!, phone: _phone.text),
    );
    if (ok) {
      messenger.showSnackBar(SnackBar(content: Text(done)));
      return navigator.pop();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = widget.request;
    final price = readPrice(_price.text);
    final phoneOk = phoneLooksRight(_phone.text);
    final late = !_starts.isAfter(DateTime.now());
    final ready = !_busy && _role != null && _body.text.trim().length >= 20 && _included.text.trim().length >= 2 && price != null && phoneOk && !late;
    final clock = '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Your offer', 'عرضك')),
      bottomNavigationBar: JsCtaBar(children: [
        FilledButton(
          onPressed: ready ? _send : null,
          child: Text(price == null ? context.tr('Send offer', 'ابعث العرض') : context.tr('Send offer · ${jod(context, price)}', 'ابعث العرض · ${jod(context, price)}')),
        ),
      ]),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          if (r.sample) const NotActiveStrip(),
          JsLabel(
            '${context.tr('For ${bidi(r.travellerEn)}', 'لـ ${bidi(r.travellerAr)}')} · ${context.tr(r.town.nameEn, r.town.nameAr)} · ${peopleText(context, r.people)}',
            color: c.textSecondary,
          ),
          const SizedBox(height: 14),
          if (_roles.length > 1) ...[
            JsLabel(context.tr('You answer as', 'بترد كـ'), role: JsText.labelL),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final x in _roles) JsChip(label: context.tr(x.nameEn, x.nameAr), selected: _role == x, onTap: () => setState(() => _role = x)),
            ]),
            const SizedBox(height: 16),
          ],
          TextField(
            key: const ValueKey('offer-body'),
            controller: _body,
            minLines: 3,
            maxLines: 7,
            maxLength: 600,
            decoration: experienceField(
              context.tr('What will you do for them?', 'شو رح تعملهم؟'),
              helper: context.tr('20 letters or more. No phone number here.', '20 حرف أو أكثر. بدون رقم تلفون هون.'),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('offer-included'),
            controller: _included,
            maxLength: 200,
            decoration: experienceField(
              context.tr('What is included?', 'شو شامل؟'),
              helper: _role == LocalRole.cook ? context.tr('Food is delivered to them. For example: food, delivery.', 'الأكل بيوصل لعندهم. مثلًا: الأكل، التوصيل.') : null,
            ),
          ),
          const SizedBox(height: 8),
          JsLabel(context.tr('Day', 'اليوم'), role: JsText.labelL),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in _days) JsChip(label: jsDate(context, d), selected: d == _day, onTap: () => setState(() => _day = d)),
          ]),
          const SizedBox(height: 12),
          MenuRow(icon: Icons.schedule, title: context.tr('Time in Jordan', 'الساعة بتوقيت الأردن'), subtitle: clock, onTap: _pickTime),
          if (late) JsLabel(context.tr('Choose a time that has not passed.', 'اختر وقت لسا ما مضى.'), role: JsText.bodyS, color: c.danger),
          const SizedBox(height: 10),
          JsCard(
            child: Row(children: [
              Expanded(child: JsLabel(context.tr('Hours', 'عدد الساعات'), role: JsText.labelL)),
              CountStepper(value: _hours, min: 1, max: 72, onChanged: (v) => setState(() => _hours = v)),
            ]),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('offer-price'),
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: experienceField(
              context.tr('Price for everyone, in JOD', 'السعر للكل، بالدينار'),
              helper: context.tr('Their budget is ${jod(context, r.budget)}. You can go over it if you say why.', 'ميزانيتهم ${jod(context, r.budget)}. بتقدر تطلب أكثر إذا وضّحت السبب.'),
              error: _price.text.trim().isEmpty || price != null ? null : context.tr('Write a number from 1 to 5000.', 'اكتب رقم من 1 لـ 5000.'),
            ),
          ),
          const SizedBox(height: 14),
          PhoneField(controller: _phone, helper: context.tr('They see it only if they choose you.', 'بيظهر لهم بس إذا اختاروك.')),
          if (_phone.text.trim().isNotEmpty && !phoneOk) JsLabel(context.tr('Check the phone number.', 'تأكد من رقم التلفون.'), role: JsText.bodyS, color: c.danger),
          const SizedBox(height: 10),
          JsNotice(
            tone: JsTone.neutral,
            icon: Icons.badge_outlined,
            title: context.tr('They see your name with the offer', 'اسمك بيظهر مع العرض'),
            text: context.tr('They pay you directly on the day.', 'بيدفعولك مباشرة بنفس اليوم.'),
          ),
        ]),
      ),
    );
  }
}
