import 'package:flutter/material.dart';

import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/models/money.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod;
import '../../rewards/widgets/reward_widgets.dart' show StateNotice;
import '../data/impact_store.dart';

/// Number of local people and groups, for a sentence.
String localsText(BuildContext context, int n) => context.tr(
      n == 1 ? '1 local person or group' : '$n local people and groups',
      n == 1 ? 'واحد من أهل البلد' : n == 2 ? 'اثنين من أهل البلد' : '$n من أهل البلد',
    );

String _amount(BuildContext context, Jod amount, bool exact) =>
    exact ? jod(context, amount) : context.tr('from ${jod(context, amount)}', 'من ${jod(context, amount)}');

/// "أثر رحلتك": which local people the traveller's trips reached, and what
/// those bookings were worth.
class ImpactScreen extends StatefulWidget {
  const ImpactScreen({super.key});

  @override
  State<ImpactScreen> createState() => _ImpactScreenState();
}

class _ImpactScreenState extends State<ImpactScreen> {
  final _store = ImpactStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  static IconData _icon(ImpactKind k) => switch (k) {
        ImpactKind.trip => Icons.hiking,
        ImpactKind.food => Icons.soup_kitchen_outlined,
        ImpactKind.ride => Icons.directions_car_outlined,
        ImpactKind.activity => Icons.groups_outlined,
      };

  static String _role(BuildContext context, ImpactKind k) => switch (k) {
        ImpactKind.trip => context.tr('Guide', 'مرشد'),
        ImpactKind.food => context.tr('Home cook', 'طبخ بيتي'),
        ImpactKind.ride => context.tr('Transport', 'مواصلات'),
        ImpactKind.activity => context.tr('Local group', 'قروب محلي'),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Your local impact', 'أثر رحلتك')),
        body: JsReadableWidth(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) => RefreshIndicator(
              onRefresh: _store.ensureLoaded,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: _body(context)),
            ),
          ),
        ),
      );

  List<Widget> _body(BuildContext context) {
    final c = context.js;
    if (!_store.live) {
      if (_store.phase == ServicePhase.preview || !_store.signedIn) return [const SignInToUse()];
      return [ServiceLoadState(store: _store, retry: _store.ensureLoaded)];
    }
    final people = _store.people;
    if (people.isEmpty) {
      return [
        StateNotice(
          icon: Icons.volunteer_activism_outlined,
          title: context.tr('Nothing here yet', 'لسا ما في إشي هون'),
          text: context.tr('After a finished trip, meal, ride or activity you see here which local people it reached.',
              'بعد ما تخلص رحلة أو أكلة أو مشوار أو فعالية، بتشوف هون لمين من أهل البلد وصل أثرها.'),
        ),
      ];
    }
    return [
      JsCard(
        color: c.oliveTint,
        borderColor: c.borderBrass,
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel(context.tr('Booked with local people', 'حجزت مع أهل البلد بقيمة'), color: c.textSecondary),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: JsLabel(_amount(context, _store.total, _store.exact), role: JsText.display, color: c.textBrand),
          ),
          const SizedBox(height: 4),
          JsLabel(localsText(context, people.length), role: JsText.labelL),
        ]),
      ),
      const SizedBox(height: 20),
      JsSectionHeader(title: context.tr('Who they are', 'مين هم')),
      const SizedBox(height: 8),
      for (final p in people)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: JsCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
                  child: Icon(_icon(p.items.first.kind), size: 20, color: c.textBrand),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(bidi(p.name), role: JsText.labelL),
                    JsLabel(_role(context, p.items.first.kind), role: JsText.bodyS, color: c.textSecondary),
                  ]),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: JsLabel(p.amount.fils == 0 ? context.tr('Free', 'مجاني') : _amount(context, p.amount, p.exact), role: JsText.labelL, align: TextAlign.end),
                ),
              ]),
              const SizedBox(height: 8),
              for (final i in p.items)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: JsLabel('${bidi(context.tr(i.titleEn, i.titleAr))} · ${jsShortDate(context, i.at)}', role: JsText.bodyS, color: c.textSecondary),
                ),
            ]),
          ),
        ),
      const SizedBox(height: 6),
      JsNotice(
        tone: JsTone.neutral,
        icon: Icons.info_outline,
        title: context.tr('These are the prices of your bookings', 'هاي أسعار حجوزاتك'),
        text: context.tr('You pay people directly, so the app does not know what was really paid. Cancelled and missed bookings are not counted.',
            'الدفع بينك وبينهم مباشرة، فالتطبيق ما بيعرف شو اندفع فعلًا. الحجوزات الملغية واللي ما حضرتها مش محسوبة.'),
      ),
    ];
  }
}
