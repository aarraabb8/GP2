import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../activities/models/activity.dart';
import '../../activities/screens/activity_screens.dart' show ActivityScreen;
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/screens/group_trips_screen.dart' show GroupTripDetailScreen;
import '../../cooks/models/cook.dart';
import '../../cooks/screens/cook_screens.dart' show CookScreen;
import '../../planner/screens/plan_screen.dart' show interestLabel;
import '../data/suggestions.dart';
import '../data/taste.dart';
import '../engine/suggestion_model.dart';

/// Suggestions with a yes and a no under each (Figma AI6 and AI7).
class SuggestionList extends StatefulWidget {
  const SuggestionList({super.key, required this.items, required this.trip});
  final List<Suggestion> items;
  final SuggestionTrip trip;

  @override
  State<SuggestionList> createState() => _SuggestionListState();
}

class _SuggestionListState extends State<SuggestionList> {
  final _answers = <int, bool>{}, _ids = <int, String>{}, _why = <int, WhyNot?>{};

  Future<void> _answer(int i, bool liked) async {
    if (_answers.containsKey(i)) return;
    setState(() => _answers[i] = liked);
    final id = await TasteStore.instance.answer(widget.trip, [for (final s in widget.items) s.item], i, liked: liked, test: widget.items.any((s) => s.test));
    if (mounted) setState(() => _ids[i] = id);
  }

  void _because(int i, WhyNot why) {
    final id = _ids[i];
    if (id == null || _why.containsKey(i)) return;
    setState(() => _why[i] = why);
    TasteStore.instance.because(id, widget.items[i].id, widget.items[i].item, why);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: TasteStore.instance,
        builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, s) in widget.items.indexed) Padding(padding: const EdgeInsets.only(top: 10), child: _card(context, i, s)),
          if (_answers.isNotEmpty && TasteStore.instance.share == null) const Padding(padding: EdgeInsets.only(top: 12), child: _Consent()),
        ]),
      );

  Widget _card(BuildContext context, int i, Suggestion s) {
    final c = context.js, ar = context.isRtl, t = widget.trip, liked = _answers[i];
    final kind = switch (s.item.kind) {
      SuggestionKind.trip => context.tr('Trip', 'رحلة'),
      SuggestionKind.activity => context.tr('Activity', 'فعالية'),
      SuggestionKind.food => context.tr('Home cooking', 'أكل بيتي'),
      SuggestionKind.place => context.tr('Place', 'مكان'),
    };
    final fits = t.interests.intersection(s.item.tags);
    final reasons = [for (final f in fits.take(2)) interestLabel(context, f), for (final (en, rAr) in Suggestions.reasons(s, t)) context.tr(en, rAr)];
    return JsCard(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 4),
      onTap: () => _open(context, s),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        JsLabel(ar ? s.titleAr : s.titleEn, role: JsText.title),
        JsLabel([kind, ar ? s.item.town.nameAr : s.item.town.nameEn, if (s.when != null) jsShortDate(context, s.when!)].join(' · '), role: JsText.bodyS, color: c.textSecondary),
        if (reasons.isNotEmpty) JsLabel(reasons.join(' · '), role: JsText.bodyS, color: c.success),
        Row(children: [
          Expanded(child: JsLabel(_price(context, s), role: JsText.labelM, color: c.textAccent)),
          _thumb(context, i, true, liked),
          _thumb(context, i, false, liked),
        ]),
        if (liked == false)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8, bottom: 10),
            child: _why.containsKey(i)
                ? JsLabel(context.tr('Thank you. I will remember that.', 'شكرًا، رح أتذكر هالشي.'), role: JsText.bodyS, color: c.textSecondary)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(context.tr('What was wrong with it?', 'شو ما عجبك فيها؟'), role: JsText.labelL),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final (why, text) in [
                        (WhyNot.price, context.tr('Too expensive', 'غالية')),
                        (WhyNot.far, context.tr('Too far', 'بعيدة')),
                        (WhyNot.taste, context.tr('Not what I like', 'مش من اهتماماتي')),
                        (WhyNot.time, context.tr('Wrong time', 'الوقت ما بناسب')),
                        (WhyNot.been, context.tr('I have been there', 'زرتها قبل')),
                      ])
                        JsChip(label: text, selected: false, onTap: () => _because(i, why)),
                    ]),
                  ]),
          ),
      ]),
    );
  }

  String _price(BuildContext context, Suggestion s) {
    final p = s.item.price, t = widget.trip;
    String n(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
    if (p == null) return context.tr('Price not known', 'السعر مش معروف');
    if (p == 0) return context.tr('Free', 'مجاني');
    final each = s.from ? context.tr('From ${jodText(context, n(p))} a portion', 'من ${jodText(context, n(p))} للحصة') : context.tr('${jodText(context, n(p))} each', '${jodText(context, n(p))} للشخص');
    if (s.from || t.people == 1 && t.budget == null) return each;
    final all = n(p * t.people), people = context.tr('for ${t.people}', arCount(t.people, one: 'لشخص واحد', two: 'لشخصين', few: 'أشخاص', many: 'شخص'));
    return t.budget == null ? '$each · ${jodText(context, all)} $people' : context.tr('$all of your ${n(t.budget!)} JOD $people', '$all من ${n(t.budget!)} دينار · $people');
  }

  Widget _thumb(BuildContext context, int i, bool up, bool? liked) {
    final c = context.js, chosen = liked == up;
    return IconButton(
      key: ValueKey('${up ? 'like' : 'dislike'}-$i'),
      isSelected: chosen,
      onPressed: liked == null ? () => _answer(i, up) : null,
      icon: Icon(up ? (chosen ? Icons.thumb_up : Icons.thumb_up_outlined) : (chosen ? Icons.thumb_down : Icons.thumb_down_outlined), size: 20, color: chosen ? (up ? c.success : c.danger) : c.textSecondary.withValues(alpha: liked == null ? 1 : .4)),
      tooltip: up ? context.tr('I like this', 'عجبتني') : context.tr('Not for me', 'مش إلي'),
    );
  }

  void _open(BuildContext context, Suggestion s) => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => switch (s.source) {
          final GroupTrip t => GroupTripDetailScreen(trip: t, store: BookingStore.instance),
          final Activity a => ActivityScreen(activityId: a.id),
          final Cook k => CookScreen(cookId: k.id),
          _ => throw StateError('unknown suggestion'),
        },
      ));
}

/// Asked once, after the first answer. It fades in and takes no tap until it is
/// there: the cards move up for it, and nobody may agree with a tap that was
/// meant for a card.
class _Consent extends StatelessWidget {
  const _Consent();

  @override
  Widget build(BuildContext context) {
    final t = jsToneColors(context, JsTone.brand);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, v, child) => IgnorePointer(ignoring: v < 1, child: Opacity(opacity: v, child: child)),
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(JsRadius.xl)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JsLabel(context.tr('Can JordanSide learn from your answers?', 'بتسمح لـ JordanSide يتعلم من أجوبتك؟'), role: JsText.labelL, color: t.fg),
        const SizedBox(height: 4),
        JsLabel(shareText(context), role: JsText.bodyS, color: context.js.textSecondary),
        const SizedBox(height: 10),
        ElevatedButton(key: const ValueKey('share-yes'), onPressed: () => TasteStore.instance.setShare(true), child: Text(context.tr('Yes, learn from them', 'آه، اتعلموا منها'))),
        TextButton(key: const ValueKey('share-no'), onPressed: () => TasteStore.instance.setShare(false), child: Text(context.tr('Only on my phone', 'بس على جهازي'))),
      ]),
      ),
    );
  }
}

/// What is saved, before anything is.
String shareText(BuildContext c) => c.tr(
    'We save what you chose with the days, group size, budget and interests, under your account, so you can delete it. Training does not see your name or what you write.',
    'بنحفظ اختيارك مع الأيام والعدد والميزانية والاهتمامات على حسابك، عشان تقدر تمحيها. التدريب ما بشوف اسمك ولا اللي بتكتبه.');

/// What the assistant learned about this traveller (Figma AI8).
class TasteScreen extends StatefulWidget {
  const TasteScreen({super.key});

  @override
  State<TasteScreen> createState() => _TasteScreenState();
}

class _TasteScreenState extends State<TasteScreen> {
  final store = TasteStore.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    store.load();
  }

  Future<void> _forget() async {
    setState(() => _busy = true);
    var ok = true;
    try {
      await store.forget();
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? context.tr('Done. I start again with nothing.', 'تم. ببلش من الصفر.') : context.tr('We could not reach the server, so nothing was deleted. Try again.', 'ما قدرنا نوصل للسيرفر، فما انمحى إشي. حاول مرة ثانية.'))));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('What I learned', 'شو تعلمت عنك'), onBack: () => Navigator.of(context).maybePop()),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          Widget chips(List<String> names) => Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: Wrap(spacing: 8, runSpacing: 8, children: [for (final n in names) JsBadge(n, tone: JsTone.brand)]));
          final first = [for (final i in store.liked) interestLabel(context, i), if (store.wantsCheaper) context.tr('Lower prices', 'أسعار أقل'), if (store.wantsNearer) context.tr('Close by', 'أماكن قريبة')];
          final last = [for (final i in store.disliked) interestLabel(context, i)];
          return JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
              JsCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: JsLabel(context.tr('Help improve suggestions', 'ساعد بتحسين الاقتراحات'), role: JsText.title)),
                    Semantics(
                      label: context.tr('Help improve suggestions', 'ساعد بتحسين الاقتراحات'),
                      child: Switch(key: const ValueKey('share-switch'), value: store.share ?? false, onChanged: store.setShare),
                    ),
                  ]),
                  JsLabel(shareText(context), role: JsText.bodyS, color: c.textSecondary),
                  if (store.share == true && !(ServerCalls.source?.signedIn ?? false))
                    Padding(padding: const EdgeInsets.only(top: 6), child: JsLabel(context.tr('You are not signed in, so your answers stay on this phone for now.', 'إنت مش مسجّل دخول، فأجوبتك ضايلة على جهازك هسا.'), role: JsText.bodyS, color: c.warning)),
                ]),
              ),
              const SizedBox(height: 14),
              JsCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr('On this phone', 'على هالجهاز'), role: JsText.title),
                  const SizedBox(height: 6),
                  if (first.isEmpty && last.isEmpty) JsLabel(context.tr('Nothing yet. Tap the thumbs under a suggestion.', 'لسا ولا إشي. اكبس على الإبهام تحت أي اقتراح.'), color: c.textSecondary),
                  if (first.isNotEmpty) ...[JsLabel(context.tr('I put these first for you', 'هدول بحطهم أول إشي إلك'), role: JsText.bodyS, color: c.textSecondary), chips(first)],
                  if (last.isNotEmpty) ...[JsLabel(context.tr('And these last', 'وهدول بالآخر'), role: JsText.bodyS, color: c.textSecondary), chips(last)],
                ]),
              ),
              const SizedBox(height: 14),
              OutlinedButton(key: const ValueKey('forget'), onPressed: _busy ? null : _forget, child: Text(context.tr('Forget everything', 'انسَ كل شي'))),
            ]),
          );
        },
      ),
    );
  }
}
