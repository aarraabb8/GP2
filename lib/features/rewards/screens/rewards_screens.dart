import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/demo/demo_clock.dart';
import '../../../core/data/live_service.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/backend_state.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/not_active.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../bookings/data/booking_support.dart';
import '../../bookings/models/booking.dart';
import '../../bookings/screens/booking_support_screens.dart';
import '../../bookings/widgets/check_in_code_card.dart' show JsQr;
import '../../passport/progress/passport_progress.dart';
import '../data/rewards_store.dart';
import '../models/ledger_entry.dart';
import '../models/reward.dart';
import '../widgets/reward_widgets.dart';

// Points and rewards (Figma V2 · page 51). Points appear only after an
// activity is completed and checked: no screen here tells the traveller to do
// something to get points.

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// Loads the store once, then builds with every change.
class _WithRewards extends StatefulWidget {
  const _WithRewards({required this.builder});
  final Widget Function(BuildContext context, RewardsStore store) builder;

  @override
  State<_WithRewards> createState() => _WithRewardsState();
}

class _WithRewardsState extends State<_WithRewards> {
  final _store = RewardsStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _store.available && !_store.isLoaded
            ? const Center(child: CircularProgressIndicator())
            : JsReadableWidth(child: widget.builder(context, _store)),
      );
}

/// Real accounts: a balance needs the server, so there is nothing to show.
class _NotOpenYet extends StatelessWidget {
  const _NotOpenYet();

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        JsNotice(
          icon: Icons.card_giftcard_outlined,
          title: RewardsStore.instance.live ? context.tr('Sign in to see your points', 'سجّل دخولك عشان تشوف نقاطك') : context.tr('Rewards are not open yet', 'المكافآت لسا ما فتحت'),
          text: RewardsStore.instance.live
              ? null
              : context.tr(
                  'Your stamps and trips stay saved. Your balance and rewards will show here when they open.',
                  'أختامك ورحلاتك محفوظة. رصيدك ومكافآتك بيظهروا هون لما تفتح.',
                ),
        ),
      ]);
}

// ─────────────────────────────────────────────── R6 / R7 Points and rewards

Widget _notActive(BuildContext context) => NotActiveStrip(
      text: context.tr('The rewards and partners here are samples. Your stamps and trips stay saved.', 'المكافآت والشركاء هون تجريبيين. أختامك ورحلاتك محفوظة.'),
    );

/// The list is empty until an admin adds a reward a partner agreed to.
Widget _noPartners(BuildContext context) => JsNotice(
      icon: Icons.handshake_outlined,
      title: context.tr('No rewards to choose from yet', 'لسا ما في مكافآت تختار منها'),
      text: context.tr('Rewards appear here when a partner agrees with JordanSide. Your points stay yours.', 'المكافآت بتظهر هون لما نتفق مع شركاء. نقاطك بتضل إلك.'),
    );

class PointsRewardsScreen extends StatelessWidget {
  const PointsRewardsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Points and rewards', 'النقاط والمكافآت')),
        body: _WithRewards(builder: _body),
      );

  List<Widget> _categories(BuildContext context) => [
        for (final (cat, en, ar) in const [
          (RewardCategory.restaurants, 'Vouchers and discounts', 'قسائم وخصومات'),
          (RewardCategory.rides, 'Codes for other apps', 'أكواد لتطبيقات ثانية'),
          (RewardCategory.trips, 'Less on your next trip', 'خصم على رحلتك الجاية'),
          (RewardCategory.gifts, 'Souvenirs and covers', 'تذكارات وأغلفة'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MenuRow(
              icon: cat.icon,
              title: context.tr(cat.nameEn, cat.nameAr),
              subtitle: context.tr(en, ar),
              onTap: () => _push(context, RewardsCatalogScreen(category: cat)),
            ),
          ),
      ];

  Widget _body(BuildContext context, RewardsStore store) {
    final c = context.js;
    if (!store.available) {
      return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        ServiceLoadState(store: store, retry: store.ensureLoaded),
        if (store.live) ...[
          JsNotice(
            tone: JsTone.brand,
            icon: Icons.login,
            title: context.tr('Sign in to see your points', 'سجّل دخولك عشان تشوف نقاطك'),
            text: context.tr('Finished trips, rides and activities and your stamps are kept in your account.', 'رحلاتك ومشاويرك وفعالياتك المكتملة وأختامك محفوظة بحسابك.'),
          ),
          const SizedBox(height: 14),
        ] else if (store.phase == ServicePhase.preview)
          _notActive(context),
        JsSectionHeader(title: context.tr('Levels', 'المستويات')),
        const SizedBox(height: 8),
        JsCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(children: [
            for (final (i, l) in ExplorerLevels.all.indexed)
              JsKeyValue(context.tr(l.nameEn, l.nameAr), context.tr('from ${l.minPoints}', 'من ${l.minPoints}'), divider: i < ExplorerLevels.all.length - 1),
          ]),
        ),
        if (!store.live) ...[
          const SizedBox(height: 24),
          JsSectionHeader(title: context.tr('Where to spend your points', 'وين تصرف نقاطك')),
          const SizedBox(height: 8),
          ..._categories(context),
        ],
      ]);
    }
    if (store.entries.isEmpty && !store.live) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        StateNotice(
          icon: Icons.card_giftcard_outlined,
          title: context.tr('Nothing here yet', 'لسا ما في إشي هون'),
          text: context.tr('Your points and rewards will show here.', 'نقاطك ومكافآتك بتظهر هون.'),
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => _push(context, const RewardsCatalogScreen()),
          child: Text(context.tr('See the rewards', 'شوف المكافآت')),
        ),
      ]);
    }
    final covered = [for (final r in store.catalog) if (store.blocker(r) == null) r];
    final ready = store.ready.length;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      BalanceCard(store: store),
      const SizedBox(height: 24),
      JsSectionHeader(title: context.tr('Where to spend your points', 'وين تصرف نقاطك')),
      const SizedBox(height: 8),
      if (store.live && store.catalog.isEmpty) _noPartners(context) else ..._categories(context),
      if (covered.isNotEmpty) ...[
        const SizedBox(height: 16),
        JsSectionHeader(
          title: context.tr('Your balance covers', 'رصيدك بكفّي'),
          action: context.tr('All', 'الكل'),
          onAction: () => _push(context, const RewardsCatalogScreen()),
        ),
        const SizedBox(height: 8),
        for (final r in covered.take(2)) Padding(padding: const EdgeInsets.only(bottom: 8), child: RewardTile(reward: r, store: store)),
      ],
      const SizedBox(height: 16),
      MenuRow(
        icon: Icons.confirmation_number_outlined,
        title: context.tr('My vouchers and codes', 'قسائمي وأكوادي'),
        subtitle: context.tr(
          ready == 0 ? 'None ready to use' : '$ready ready to use',
          ready == 0 ? 'ما في إشي جاهز للاستخدام' : arCount(ready, one: 'واحدة جاهزة للاستخدام', two: '2 جاهزات للاستخدام', few: 'جاهزات للاستخدام', many: 'جاهزة للاستخدام'),
        ),
        onTap: () => _push(context, const VouchersScreen()),
      ),
      const SizedBox(height: 8),
      MenuRow(
        icon: Icons.receipt_long_outlined,
        title: context.tr('Points history', 'سجل النقاط'),
        subtitle: context.tr('What was added and spent', 'شو انضاف وشو انصرف'),
        onTap: () => _push(context, const LedgerScreen()),
      ),
      const SizedBox(height: 16),
      if (!store.live) JsLabel(context.tr('Sample points in the demo. They have no value outside it.', 'نقاط تجريبية. ما إلها قيمة خارج نسخة التجربة.'),
          role: JsText.bodyS, color: c.textTertiary),
    ]);
  }
}

// ───────────────────────────────────────────────────────── R9 Points history

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Points history', 'سجل النقاط')),
        body: _WithRewards(builder: _body),
      );

  Widget _body(BuildContext context, RewardsStore store) {
    if (!store.available) return const _NotOpenYet();
    final labels = [context.tr('All', 'الكل'), context.tr('Added', 'انضاف'), context.tr('Spent', 'انصرف')];
    final entries = [
      for (final e in store.entries)
        if (_filter == 0 || (_filter == 1) == (e.points >= 0)) e,
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      BalanceLine(store: store),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < labels.length; i++) JsChip(label: labels[i], selected: _filter == i, onTap: () => setState(() => _filter = i)),
      ]),
      const SizedBox(height: 8),
      if (entries.isEmpty)
        StateNotice(icon: Icons.receipt_long_outlined, title: context.tr('Nothing here yet', 'لسا ما في إشي هون')),
      for (final e in entries) LedgerRow(entry: e),
      const SizedBox(height: 16),
      JsNotice(
        tone: JsTone.neutral,
        title: context.tr('Something looks wrong?', 'في إشي غلط؟'),
        text: context.tr('Entries are never deleted. A mistake is fixed with a new line.', 'السجل ما بنحذف منه إشي. أي خطأ بنصلّحه بسطر جديد.'),
      ),
    ]);
  }
}

// ───────────────────────────────────────────────────────── R10–R12 Rewards

class RewardsCatalogScreen extends StatefulWidget {
  const RewardsCatalogScreen({super.key, this.category});
  final RewardCategory? category;

  @override
  State<RewardsCatalogScreen> createState() => _RewardsCatalogScreenState();
}

class _RewardsCatalogScreenState extends State<RewardsCatalogScreen> {
  late RewardCategory? _category = widget.category;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('Rewards', 'المكافآت')),
        body: _WithRewards(builder: _body),
      );

  Widget _body(BuildContext context, RewardsStore store) {
    final list = [for (final r in store.catalog) if (_category == null || r.category == _category) r];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      if (store.available) ...[BalanceLine(store: store), const SizedBox(height: 12)] else if (store.phase == ServicePhase.preview) _notActive(context),
      ServiceLoadState(store: store, retry: store.ensureLoaded),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          JsChip(label: context.tr('All', 'الكل'), selected: _category == null, onTap: () => setState(() => _category = null)),
          for (final k in RewardCategory.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: JsChip(label: context.tr(k.nameEn, k.nameAr), selected: _category == k, onTap: () => setState(() => _category = k)),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      if (store.live) ...[
        if (list.isEmpty) _noPartners(context),
      ] else
        JsNotice(
          title: context.tr('Sample partners', 'شركاء تجريبيون'),
          text: context.tr('Real partners appear here after they agree with us.', 'الشركاء الحقيقيون بيظهروا هون بعد ما نتفق معهم.'),
        ),
      const SizedBox(height: 12),
      for (final r in list) Padding(padding: const EdgeInsets.only(bottom: 8), child: RewardTile(reward: r, store: store)),
    ]);
  }
}

// ─────────────────────────────────────────────── R13 / R14 / R18 One reward

class RewardDetailScreen extends StatefulWidget {
  const RewardDetailScreen({super.key, required this.reward});
  final Reward reward;

  @override
  State<RewardDetailScreen> createState() => _RewardDetailScreenState();
}

class _RewardDetailScreenState extends State<RewardDetailScreen> {
  bool _busy = false;

  Reward get _r => widget.reward;

  Future<void> _take(RewardsStore store) async {
    final after = store.balance - _r.cost;
    final level = store.level.level;
    final yes = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JsLabel(ctx.tr('Take this reward?', 'بدك تاخذ هالمكافأة؟'), role: JsText.h2),
            const SizedBox(height: 8),
            JsLabel(
              ctx.tr(
                'It costs ${_r.cost} points. Your balance becomes $after and your level stays ${level.nameEn}. This cannot be undone.',
                'بـ ${_r.cost} نقطة. رصيدك بصير $after ومستواك بضل ${level.nameAr}. ما بتقدر ترجع عن هالخطوة.',
              ),
              color: ctx.js.textSecondary,
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Yes, take it', 'نعم، خذها'))),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Not now', 'مش هلأ'))),
          ]),
        ),
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    TakeResult? result;
    Voucher? voucher;
    final ok = await tryServer(context, () async => (result, voucher) = await store.take(_r));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    if (voucher != null) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => VoucherScreen(voucherId: voucher!.id)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${blockerText(context, _r, store, result!)}. ${context.tr('Nothing was taken from your balance.', 'ما انخصم إشي من رصيدك.')}'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Reward', 'المكافأة')),
      bottomNavigationBar: ListenableBuilder(
        listenable: RewardsStore.instance,
        builder: (context, _) {
          final store = RewardsStore.instance;
          if (!store.available && store.phase != ServicePhase.preview) return const SizedBox.shrink();
          if (!store.available) {
            return JsCtaBar(children: [
              FilledButton(
                onPressed: () => showNotActive(context,
                    text: context.tr('Rewards do not work yet. Nothing was taken and no code was made.', 'المكافآت لسا ما بتشتغل. ما انخصم إشي وما طلع أي كود.')),
                child: Text(context.tr('Take for ${_r.cost} points', 'خذها بـ ${_r.cost} نقطة')),
              ),
            ]);
          }
          if (!store.isLoaded) return const SizedBox.shrink();
          final no = store.blocker(_r);
          return JsCtaBar(children: [
            FilledButton(
              onPressed: _busy || no != null ? null : () => _take(store),
              child: Text(no == null
                  ? context.tr('Take for ${_r.cost} points', 'خذها بـ ${_r.cost} نقطة')
                  : blockerText(context, _r, store, no)),
            ),
          ]);
        },
      ),
      body: _WithRewards(builder: (context, store) {
        final after = store.balance - _r.cost;
        return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
          if (!store.available) _notActive(context),
          Row(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.xl)),
              child: Icon(_r.category.icon, color: c.textBrand, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                JsBadge(context.tr(_r.kind.nameEn, _r.kind.nameAr), tone: JsTone.brand),
                if (_r.sample) JsBadge(context.tr('Sample content', 'محتوى تجريبي'), tone: JsTone.info),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          JsLabel(context.tr(_r.titleEn, _r.titleAr), role: JsText.h2),
          const SizedBox(height: 14),
          JsCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(children: [
              JsKeyValue(context.tr('Where', 'وين'), context.tr(_r.whereEn, _r.whereAr)),
              JsKeyValue(context.tr('You get', 'بتاخذ'), context.tr(_r.getEn, _r.getAr)),
              if (_r.kind != RewardKind.inApp)
                JsKeyValue(context.tr('Valid for', 'صالحة لمدة'), context.tr('${_r.days} days, once', '${_r.days} يوم، مرة وحدة')),
              JsKeyValue(context.tr('Level', 'المستوى'), levelRequirement(context, _r)),
              JsKeyValue(context.tr('Cost', 'التكلفة'), pointsText(context, _r.cost), divider: after >= 0),
              if (after >= 0) JsKeyValue(context.tr('Balance after', 'رصيدك بعدها'), pointsText(context, after), divider: false),
            ]),
          ),
        ]);
      }),
    );
  }
}

// ─────────────────────────────────────────────────── R15 / R16 Voucher, code

class VoucherScreen extends StatelessWidget {
  const VoucherScreen({super.key, required this.voucherId});
  final String voucherId;

  Future<void> _use(BuildContext context, Voucher v) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ctx.tr('Mark it as used?', 'بدك تسجّلها كمستخدمة؟')),
        content: Text(ctx.tr('It cannot be used again after this.', 'بعدها ما بتقدر تستخدمها مرة ثانية.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Not now', 'مش هلأ'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Yes, used', 'نعم، استخدمتها'))),
        ],
      ),
    );
    if (yes == true && context.mounted) await tryServer(context, () => RewardsStore.instance.markUsed(v.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final store = RewardsStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final v = store.vouchers.where((x) => x.id == voucherId).firstOrNull;
        final r = v == null ? null : store.reward(v.rewardId);
        if (v == null || r == null) {
          return Scaffold(
            backgroundColor: c.canvas,
            appBar: JsTopBar(title: context.tr('Voucher', 'قسيمة')),
            body: Center(child: JsLabel(context.tr('This voucher is no longer here.', 'هالقسيمة ما عادت موجودة.'))),
          );
        }
        final isCode = r.kind == RewardKind.code;
        final now = DemoClock.now();
        final inApp = r.kind == RewardKind.inApp;
        return Scaffold(
          backgroundColor: c.canvas,
          appBar: JsTopBar(
            title: isCode
                ? context.tr('Your code', 'كودك')
                : r.kind == RewardKind.voucher
                    ? context.tr('Your voucher', 'قسيمتك')
                    : context.tr('Your reward', 'مكافأتك'),
          ),
          body: JsReadableWidth(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
              JsLabel(context.tr(r.titleEn, r.titleAr), role: JsText.h2),
              const SizedBox(height: 2),
              JsLabel(context.tr(r.whereEn, r.whereAr), color: c.textSecondary),
              const SizedBox(height: 16),
              if (!inApp)
                Semantics(
                  label: context.tr('Code ${v.code}', 'الرمز ${v.code}'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                    decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.xl), border: Border.all(color: c.borderBrass)),
                    child: Column(children: [
                      if (store.live && v.isReady(now)) ...[JsQr(v.code, size: 150), const SizedBox(height: 14)],
                      ExcludeSemantics(
                        child: Text(v.code,
                            textDirection: TextDirection.ltr, style: JsType.of(context, JsText.h1, color: c.textBrand).copyWith(letterSpacing: 2)),
                      ),
                      const SizedBox(height: 8),
                      if (r.sample) JsLabel(
                        isCode
                            ? context.tr('Sample code. It does not work in any real app.', 'كود تجريبي. ما بشتغل بأي تطبيق حقيقي.')
                            : context.tr('Sample code. It has no value outside this demo.', 'رمز تجريبي. ليس له قيمة خارج نسخة التجربة.'),
                        role: JsText.bodyS,
                        color: c.textSecondary,
                        align: TextAlign.center,
                      ),
                    ]),
                  ),
                ),
              const SizedBox(height: 14),
              JsNotice(
                tone: JsTone.brand,
                icon: Icons.info_outline,
                title: isCode
                    ? context.tr('How to use it', 'كيف تستخدمه')
                    : r.kind == RewardKind.voucher
                        ? context.tr('Show it before you pay', 'فرجيها قبل ما تدفع')
                        : context.tr('What happens now', 'شو بصير هلأ'),
                text: context.tr(r.useEn, r.useAr),
              ),
              const SizedBox(height: 14),
              JsCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  JsKeyValue(context.tr('Status', 'الحالة'), inApp ? context.tr('On your passport', 'على جوازك') : voucherStatus(context, v, now)),
                  if (!inApp) JsKeyValue(context.tr('Valid until', 'صالحة حتى'), jsDate(context, v.until)),
                  JsKeyValue(context.tr('Paid with', 'دُفعت بـ'), pointsText(context, v.cost), divider: false),
                ]),
              ),
              if (v.isReady(now) && !inApp) ...[
                const SizedBox(height: 16),
                if (isCode)
                  FilledButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final done = context.tr('Code copied', 'انتسخ الكود');
                      await Clipboard.setData(ClipboardData(text: v.code));
                      messenger.showSnackBar(SnackBar(content: Text(done)));
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: Text(context.tr('Copy code', 'انسخ الكود')),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => store.live ? _use(context, v) : store.markUsed(v.id),
                  child: Text(store.live ? context.tr('I used it', 'استخدمتها') : context.tr('Demo: mark as used', 'تجربة: سجّلها كمستخدمة')),
                ),
              ],
            ]),
          ),
        );
      },
    );
  }
}

// ──────────────────────────────────────────────────── R17 My vouchers, codes

class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: context.tr('My vouchers and codes', 'قسائمي وأكوادي')),
        body: _WithRewards(builder: _body),
      );

  Widget _body(BuildContext context, RewardsStore store) {
    if (!store.available) return const _NotOpenYet();
    final now = DemoClock.now();
    final labels = [context.tr('Ready', 'جاهزة'), context.tr('Used', 'مستخدمة'), context.tr('Ended', 'منتهية')];
    final groups = [
      [for (final v in store.vouchers) if (v.isReady(now)) v],
      [for (final v in store.vouchers) if (v.usedAt != null) v],
      [for (final v in store.vouchers) if (v.isEnded(now)) v],
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < 3; i++) JsChip(label: '${labels[i]} · ${groups[i].length}', selected: _tab == i, onTap: () => setState(() => _tab = i)),
      ]),
      const SizedBox(height: 14),
      if (groups[_tab].isEmpty)
        StateNotice(icon: Icons.confirmation_number_outlined, title: context.tr('Nothing here yet', 'لسا ما في إشي هون')),
      for (final v in groups[_tab])
        if (store.reward(v.rewardId) case final r?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MenuRow(
              icon: r.category.icon,
              title: context.tr(r.titleEn, r.titleAr),
              subtitle: r.kind == RewardKind.inApp
                  ? context.tr('On your passport', 'على جوازك')
                  : '${voucherStatus(context, v, now)} · ${context.tr('until ${jsShortDate(context, v.until)}', 'حتى ${jsShortDate(context, v.until)}')}',
              onTap: () => _push(context, VoucherScreen(voucherId: v.id)),
            ),
          ),
    ]);
  }
}

// ───────────────────────────────────────────────────────── R1 Trip completed

/// After the traveller confirmed a trip the guide had marked. Works for
/// guided trips and rides: [entryId] names the line in the history.
class CompletedScreen extends StatelessWidget {
  const CompletedScreen({super.key, required this.entryId, required this.title, this.booking});
  final String entryId;
  final String title;
  final Booking? booking;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.js.canvas,
        appBar: JsTopBar(title: ''),
        body: _WithRewards(builder: _body),
      );

  Widget _body(BuildContext context, RewardsStore store) {
    final c = context.js;
    final entry = store.entryFor(entryId);
    final p = store.level;
    final support = BookingHelpDesk.support;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
      Icon(Icons.verified, size: 64, color: c.success),
      const SizedBox(height: 12),
      JsLabel(booking == null ? context.tr('Ride completed', 'المشوار اكتمل') : context.tr('Trip completed', 'الرحلة اكتملت'),
          role: JsText.h1, align: TextAlign.center),
      const SizedBox(height: 4),
      JsLabel(title, color: c.textSecondary, align: TextAlign.center),
      const SizedBox(height: 16),
      if (entry != null) ...[
        JsNotice(
          tone: JsTone.success,
          icon: Icons.add_circle_outline,
          title: context.tr('${entry.points} points added', 'انضاف إلك ${entry.points} نقطة'),
          text: booking == null
              ? context.tr('Your driver marked the ride as done and you confirmed it.', 'السائق سجّل المشوار مكتمل وأنت أكدته.')
              : context.tr('Your guide marked you present and you confirmed it.', 'المرشد سجّل حضورك وأنت أكدتها.'),
        ),
        const SizedBox(height: 14),
        JsCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(children: [
            JsKeyValue(context.tr('Added', 'انضاف'), pointsText(context, entry.points)),
            JsKeyValue(context.tr('Balance', 'الرصيد'), pointsText(context, store.balance)),
            JsKeyValue(context.tr('Your level', 'مستواك'), context.tr(p.level.nameEn, p.level.nameAr), divider: false),
          ]),
        ),
        const SizedBox(height: 14),
        JsProgress(p.fraction, color: c.accent),
        const SizedBox(height: 6),
        JsLabel(toNextLevelText(context, p), role: JsText.bodyS, color: c.textSecondary),
        const SizedBox(height: 20),
      ],
      FilledButton(
        onPressed: () => _push(context, const PointsRewardsScreen()),
        child: Text(context.tr('Points and rewards', 'النقاط والمكافآت')),
      ),
      if (booking != null && support != null) ...[
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _push(context, ReviewTripScreen(booking: booking!, support: support)),
          child: Text(context.tr('Write a review', 'اكتب تقييم')),
        ),
      ],
      const SizedBox(height: 4),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.tr('Done', 'تم'))),
    ]);
  }
}

String toNextLevelText(BuildContext context, LevelProgress p) {
  final next = p.next;
  return next == null
      ? context.tr('You reached the highest level', 'وصلت أعلى مستوى')
      : context.tr('${p.toNext} more points to reach ${next.nameEn}', 'باقي ${pointsText(context, p.toNext)} للمستوى ال${next.nameAr}');
}

String ledgerTitle(BuildContext context, PointKind k) => switch (k) {
      PointKind.groupTrip => context.tr('Trip completed', 'الرحلة اكتملت'),
      PointKind.privateGuide => context.tr('Private trip completed', 'الرحلة الخاصة اكتملت'),
      PointKind.ride => context.tr('Ride completed', 'المشوار اكتمل'),
      PointKind.activity => context.tr('Activity attended', 'حضرت الفعالية'),
      PointKind.stamp => context.tr('Passport visit checked', 'تم التحقق من الزيارة'),
      PointKind.firstInRegion => context.tr('First stamp in a region', 'أول ختم بالمنطقة'),
      PointKind.regionComplete => context.tr('Region completed', 'اكتملت المنطقة'),
      PointKind.challenge => context.tr('Challenge completed', 'اكتمل التحدي'),
      PointKind.experience => context.tr('Experience checked', 'تم التحقق من التجربة'),
      PointKind.spent => context.tr('Reward taken', 'مكافأة أخذتها'),
      PointKind.correction => context.tr('Correction', 'تصحيح'),
    };

/// One line of the history.
class LedgerRow extends StatelessWidget {
  const LedgerRow({super.key, required this.entry});
  final LedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final e = entry;
    final added = e.points >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(ledgerTitle(context, e.kind), role: JsText.labelL),
            JsLabel('${context.tr(e.titleEn, e.titleAr)} · ${jsShortDate(context, e.at)}', role: JsText.bodyS, color: c.textSecondary, maxLines: 2),
          ]),
        ),
        const SizedBox(width: 12),
        // The sign stays before the number in Arabic too.
        Text(added ? '+${e.points}' : '−${-e.points}',
            textDirection: TextDirection.ltr, style: JsType.of(context, JsText.labelL, color: added ? c.success : c.textPrimary)),
      ]),
    );
  }
}
