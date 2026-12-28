import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../activities/screens/activity_screens.dart' show ActivitiesScreen;
import '../../cooks/screens/cook_screens.dart' show HomeCooksScreen;
import '../../food/data/restaurant_catalog.dart' show RestaurantCatalog;
import '../../food/screens/restaurants_screen.dart' show RestaurantDetailScreen;
import '../../planner/engine/planner_catalog.dart';
import '../../planner/engine/planner_models.dart';
import '../../planner/screens/plan_screen.dart' show PlannerSeed, TripPlannerScreen, planText;
import '../data/knowledge.dart';
import '../data/suggestions.dart';
import '../data/taste.dart';
import '../engine/assistant_engine.dart';
import '../engine/suggestion_model.dart';
import '../widgets/suggestion_list.dart';

/// Talk about a trip. Everything runs on the device: the records and the
/// models come with the app, and nothing written here is sent anywhere. Answers
/// to suggestions leave the phone only after a yes (see [TasteStore]).
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.knowledge});

  /// Replaces the bundled records in tests.
  final KnowledgeBase? knowledge;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

/// What was asked and the answer; the greeting has no question.
class _Turn {
  _Turn(this.question, this.reply);
  final String? question;
  final AssistantReply reply;

  /// What is open and fits, from the server; null while it loads.
  List<Suggestion>? open;
  late SuggestionTrip trip;
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _text = TextEditingController(), _scroll = ScrollController(), _focus = FocusNode();
  final _turns = <_Turn>[];
  AssistantEngine? _engine;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.knowledge != null) {
      _start(widget.knowledge!);
    } else {
      _load();
    }
  }

  void _start(KnowledgeBase kb) {
    _engine = AssistantEngine(kb);
    _turns.add(_Turn(null, _engine!.answer('hello')));
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final kb = await KnowledgeBase.load();
      await SuggestionModel.load();
      TasteStore.instance.load();
      if (mounted) setState(() => _start(kb));
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send(String message) {
    final q = message.trim();
    if (q.isEmpty || _engine == null) return;
    final turn = _Turn(q, _engine!.answer(q.length > 400 ? q.substring(0, 400) : q));
    setState(() {
      _turns.add(turn);
      _text.clear();
    });
    if (turn.reply.askTrips || turn.reply.plan != null) _loadOpen(turn);
    // Show the question at the top, with its answer under it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.minScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _loadOpen(_Turn turn) async {
    final brief = _engine!.brief, now = DateTime.now(), r = turn.reply.request ?? brief.request(now);
    // Without a month the dates are a guess, and a guess must not hide anything.
    final datesKnown = brief.month != null && brief.days != null;
    final route = {if (turn.reply.plan != null) for (final d in turn.reply.plan!.days) d.town else ...brief.towns};
    turn.trip = Suggestions.context(r, datesKnown: datesKnown, route: route);
    await TasteStore.instance.load();
    final all = await Suggestions.open();
    final fit = [for (final s in all) if (Suggestions.possible(s, r, datesKnown: datesKnown, now: now, avoid: brief.avoid)) s];
    if (mounted) setState(() => turn.open = Suggestions.best(fit, turn.trip, taste: TasteStore.instance));
  }

  void _toPlanner(TripRequest r) {
    PlannerSeed.trip.value = r;
    final nav = Navigator.of(context);
    nav.popUntil((route) => route.isFirst);
    // From the Plan tab the planner is underneath and has already taken the trip.
    if (PlannerSeed.trip.value != null) nav.push(MaterialPageRoute<void>(builder: (_) => const TripPlannerScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Trip assistant', 'مساعد الرحلة'), onBack: () => Navigator.of(context).maybePop(), trailing: IconButton(key: const ValueKey('taste'), icon: Icon(Icons.tune, color: c.textPrimary), tooltip: context.tr('What I learned', 'شو تعلمت عنك'), onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TasteScreen())))),
      body: _failed
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: JsNotice(
                tone: JsTone.warning,
                title: context.tr('The assistant could not start', 'المساعد ما اشتغل'),
                action: context.tr('Try again', 'حاول مجددًا'),
                onAction: _load,
              ),
            )
          : _engine == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Expanded(
                    child: JsReadableWidth(
                      child: ListView(
                        controller: _scroll,
                        reverse: true,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [for (final t in _turns.reversed) _TurnView(turn: t, last: t == _turns.last, onAsk: _send, onPlan: _toPlanner)],
                      ),
                    ),
                  ),
                  _input(c),
                ]),
    );
  }

  Widget _input(JsColors c) => SafeArea(
        top: false,
        child: JsReadableWidth(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('assistant-input'),
                  controller: _text,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (v) {
                    _send(v);
                    _focus.requestFocus();
                  },
                  decoration: InputDecoration(hintText: context.tr('Ask about your trip', 'اسأل عن رحلتك')),
                ),
              ),
              IconButton(
                key: const ValueKey('assistant-send'),
                onPressed: () => _send(_text.text),
                icon: Icon(Icons.send_rounded, color: c.primary),
                tooltip: context.tr('Send', 'إرسال'),
              ),
            ]),
          ),
        ),
      );
}

class _TurnView extends StatelessWidget {
  const _TurnView({required this.turn, required this.last, required this.onAsk, required this.onPlan});
  final _Turn turn;
  final bool last;
  final ValueChanged<String> onAsk;
  final ValueChanged<TripRequest> onPlan;

  @override
  Widget build(BuildContext context) {
    final c = context.js, r = turn.reply, ar = context.isRtl;
    final danger = r.kind == ReplyKind.emergency;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (turn.question != null)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            margin: const EdgeInsetsDirectional.only(start: 48, top: 18, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(JsRadius.xl)),
            child: JsLabel(turn.question!, color: c.textOnBrand),
          ),
        ),
      if (danger)
        JsNotice(
          tone: JsTone.danger,
          icon: Icons.emergency_outlined,
          title: ar ? r.ar : r.en,
          action: context.tr('Call 911', 'اتصل بـ 911'),
          onAction: () => launchUrl(Uri(scheme: 'tel', path: '911')),
        )
      else
        Semantics(liveRegion: last, child: JsLabel(ar ? r.ar : r.en, role: JsText.bodyL)),
      if (turn.question == null) ...[
        const SizedBox(height: 6),
        JsLabel(
          context.tr('Answers come from our own records with their sources. What you write stays on your phone.', 'الأجوبة من معلومات جمعناها مع مصادرها. واللي بتكتبه بضل على جهازك.'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
      ],
      if (r.fact?.value != null) ...[
        const SizedBox(height: 6),
        JsLabel('${ar ? r.fact!.labelAr : r.fact!.labelEn}: ${ar ? r.fact!.valueAr : r.fact!.value}', role: JsText.title),
      ],
      if (r.kind == ReplyKind.topic) _Sources(record: r.records.first),
      if (r.kind == ReplyKind.places || r.kind == ReplyKind.fact)
        for (final k in r.records) Padding(padding: const EdgeInsets.only(top: 10), child: _PlaceCard(record: k)),
      if (r.plan != null) _Outline(plan: r.plan!, request: r.request!, onPlan: () => onPlan(r.request!)),
      if (r.plan != null && (turn.open?.isNotEmpty ?? false)) ...[
        const SizedBox(height: 14),
        JsLabel(context.tr('Trips, activities and food that fit this plan:', 'رحلات وفعاليات وأكل بيناسبوا هالخطة:'), role: JsText.bodyL),
        SuggestionList(items: turn.open!, trip: turn.trip),
      ],
      if (r.askTrips) ...[
        _trips(context),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(onPressed: () => _open(context, const ActivitiesScreen()), child: Text(context.tr('Activities by local groups', 'فعاليات المجموعات المحلية'))),
          OutlinedButton(onPressed: () => _open(context, const HomeCooksScreen()), child: Text(context.tr('Home cooking', 'أكل بيتي'))),
        ]),
      ],
      if (last && r.chips.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (en, chipAr) in r.chips) ActionChip(label: Text(context.tr(en, chipAr)), onPressed: () => onAsk(context.tr(en, chipAr))),
        ]),
      ],
      const SizedBox(height: 6),
    ]);
  }

  void _open(BuildContext context, Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Widget _trips(BuildContext context) {
    final open = turn.open;
    if (open == null) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
    if (open.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: JsLabel(context.tr('Nothing open fits your days, group and budget right now.', 'ما في إشي مفتوح هسا بناسب أيامك وعددكم وميزانيتكم.'), color: context.js.textSecondary),
      );
    }
    return SuggestionList(items: open, trip: turn.trip);
  }
}

class _Sources extends StatelessWidget {
  const _Sources({required this.record});
  final Knowledge record;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(
          context.tr('Checked ${record.checkedOn}. Prices and times change: confirm before you go. Sources:', 'فحص ${bidi(record.checkedOn)}. الأسعار والأوقات بتتغير، تأكد قبل ما تروح. المصادر:'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
        for (final (title, url) in record.sources)
          InkWell(
            onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(title, style: JsType.of(context, JsText.bodyS, color: c.textBrand).copyWith(decoration: TextDecoration.underline)),
            ),
          ),
      ]),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.record});
  final Knowledge record;

  @override
  Widget build(BuildContext context) {
    final c = context.js, k = record, ar = context.isRtl;
    final photo = k.photo, place = k.governorate(ar);
    return JsCard(
      padding: EdgeInsets.zero,
      onTap: () => _open(context),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (photo != null) Padding(padding: const EdgeInsets.all(10), child: JsPhoto(photo[0], width: 92, height: 104, radius: JsRadius.lg)),
        Expanded(
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(photo == null ? 14 : 2, 12, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(k.name(ar), role: JsText.title),
              if (place != null) JsLabel(place, role: JsText.bodyS, color: c.textSecondary),
              const SizedBox(height: 4),
              Text(k.about(ar), maxLines: 3, overflow: TextOverflow.ellipsis, style: JsType.of(context, JsText.bodyM, color: c.textPrimary)),
              if (k.safety(ar) != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: c.warning),
                    const SizedBox(width: 6),
                    Expanded(child: JsLabel(context.tr('Read the safety note', 'اقرأ ملاحظة السلامة'), role: JsText.bodyS, color: c.warning)),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }

  void _open(BuildContext context) {
    final restaurant = record.restaurantId == null ? null : RestaurantCatalog.byId(record.restaurantId!);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => restaurant == null ? KnowledgeScreen(record: record) : RestaurantDetailScreen(id: restaurant.id)));
  }
}

class _Outline extends StatelessWidget {
  const _Outline({required this.plan, required this.request, required this.onPlan});
  final Plan plan;
  final TripRequest request;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: JsCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, d) in plan.days.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(context.tr('Day ${i + 1} · ${d.town.nameEn}', 'اليوم ${i + 1} · ${d.town.nameAr}'), role: JsText.labelL, color: c.textBrand),
                const SizedBox(height: 2),
                JsLabel(
                  [
                    for (final it in d.items)
                      if (it.kind == ItemKind.place) switch (PlannerCatalog.byId(it.refId)) { final p? => context.tr(p.nameEn, p.nameAr), null => it.titleEn },
                  ].join(context.isRtl ? '، ' : ', '),
                ),
                if (d.driveMinutes > 0) JsLabel(context.tr('About ${d.driveMinutes} min of driving', 'حوالي ${d.driveMinutes} دقيقة سواقة'), role: JsText.bodyS, color: c.textSecondary),
              ]),
            ),
          for (final w in plan.warnings.take(3)) Padding(padding: const EdgeInsets.only(bottom: 8), child: JsLabel(planText(context, w), role: JsText.bodyS, color: c.warning)),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(key: const ValueKey('assistant-plan'), onPressed: onPlan, child: Text(context.tr('Continue in the planner', 'كمّل بالمخطط'))),
          ),
        ]),
      ),
    );
  }
}

/// Everything we know about one record, with what is not verified.
class KnowledgeScreen extends StatelessWidget {
  const KnowledgeScreen({super.key, required this.record});
  final Knowledge record;

  @override
  Widget build(BuildContext context) {
    final c = context.js, k = record, ar = context.isRtl, photo = k.photo;
    final unknown = context.tr('Not verified', 'مش متحقق منه');
    Widget fact(String label, String? value) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(label, role: JsText.bodyS, color: c.textSecondary),
            JsLabel(value == null || value.isEmpty ? unknown : value),
          ]),
        );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: k.name(ar), onBack: () => Navigator.of(context).maybePop()),
      body: JsReadableWidth(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
          if (photo != null) ...[
            JsPhoto(photo[0], height: 220, width: double.infinity, semanticLabel: k.name(ar)),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => launchUrl(Uri.parse(photo[3]), mode: LaunchMode.externalApplication),
              child: JsLabel(context.tr('Photo: ${photo[1]}, ${photo[2]}', 'الصورة: ${bidi('${photo[1]}, ${photo[2]}')}'), role: JsText.bodyS, color: c.textSecondary),
            ),
            const SizedBox(height: 12),
          ],
          JsLabel(k.about(ar), role: JsText.bodyL),
          if (k.safety(ar) != null) ...[
            const SizedBox(height: 14),
            JsNotice(tone: JsTone.warning, icon: Icons.warning_amber_rounded, title: context.tr('Before you go', 'قبل ما تروح'), text: k.safety(ar)!),
          ],
          fact(context.tr('Entry fee', 'رسوم الدخول'), k.fee(ar)),
          fact(context.tr('Opening hours', 'أوقات الدوام'), k.hours(ar)),
          fact(context.tr('Time to visit', 'وقت الزيارة'), k.minutes == null ? null : context.tr('About ${k.minutes} minutes', 'حوالي ${k.minutes} دقيقة')),
          fact(context.tr('Best season', 'أحسن موسم'), k.season(ar)),
          fact(context.tr('Walking and access', 'المشي وسهولة الوصول'), k.access(ar)),
          if (k.transport(ar) != null) fact(context.tr('Getting there', 'كيف توصل'), k.transport(ar)),
          if (k.opinion(ar) != null || k.complaint(ar) != null) ...[
            const SizedBox(height: 18),
            JsLabel(context.tr('What travellers say', 'شو بحكوا المسافرين'), role: JsText.h3),
            JsLabel(context.tr('Opinions we gathered, not a JordanSide rating.', 'آراء جمعناها، مش تقييم من JordanSide.'), role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 6),
            if (k.opinion(ar) != null) JsLabel(k.opinion(ar)!),
            if (k.complaint(ar) != null) Padding(padding: const EdgeInsets.only(top: 6), child: JsLabel(k.complaint(ar)!)),
          ],
          const SizedBox(height: 14),
          _Sources(record: k),
          if (k.town != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                PlannerSeed.town.value = k.town;
                Navigator.of(context).popUntil((r) => r.isFirst);
                if (PlannerSeed.town.value != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TripPlannerScreen()));
              },
              child: Text(context.tr('Plan a trip with ${k.town!.nameEn}', 'خطّط رحلة فيها ${k.town!.nameAr}')),
            ),
          ],
        ]),
      ),
    );
  }
}
