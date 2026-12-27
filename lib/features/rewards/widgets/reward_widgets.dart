import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../passport/progress/passport_progress.dart';
import '../data/rewards_store.dart';
import '../models/reward.dart';
import '../screens/rewards_screens.dart' show RewardDetailScreen;

/// "120 points" / "120 نقطة" / "10 نقاط".
String pointsText(BuildContext context, int n) => context.isRtl
    ? arCount(n, one: 'نقطة واحدة', two: 'نقطتين', few: 'نقاط', many: 'نقطة')
    : '$n ${n == 1 ? 'point' : 'points'}';

/// Medal colour of a level.
Color levelColor(ExplorerLevel l) => switch (l.number) {
      1 => JsColors.bronze,
      2 => JsColors.silver,
      _ => JsColors.brass,
    };

/// "Silver" pill with a medal.
class LevelPill extends StatelessWidget {
  const LevelPill({super.key, required this.level});
  final ExplorerLevel level;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: levelColor(level), borderRadius: BorderRadius.circular(JsRadius.pill)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.workspace_premium_outlined, size: 14, color: JsColors.basalt),
          const SizedBox(width: 4),
          JsLabel(context.tr(level.nameEn, level.nameAr), role: JsText.labelM, color: JsColors.basalt),
        ]),
      );
}

/// Dark card with the spendable balance, the lifetime total and the level.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.store});
  final RewardsStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final p = store.level;
    final soft = JsColors.limestone.withValues(alpha: 0.78);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: c.ablaqDark, borderRadius: BorderRadius.circular(JsRadius.xl), border: Border.all(color: c.accent)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: JsLabel(context.tr('Balance you can spend', 'الرصيد المتاح للصرف'), role: JsText.bodyS, color: soft)),
          LevelPill(level: p.level),
        ]),
        const SizedBox(height: 4),
        JsLabel(pointsText(context, store.balance), role: JsText.h1, color: JsColors.limestone),
        const SizedBox(height: 12),
        JsProgress(p.fraction, color: c.accent),
        const SizedBox(height: 8),
        JsLabel(context.tr('Lifetime total: ${store.lifetime}', 'المجموع الكلي: ${store.lifetime}'), role: JsText.bodyS, color: soft),
      ]),
    );
  }
}

/// "Your balance: 275 points" with the level.
class BalanceLine extends StatelessWidget {
  const BalanceLine({super.key, required this.store});
  final RewardsStore store;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: JsLabel(
            context.tr('Your balance: ${pointsText(context, store.balance)}', 'رصيدك: ${pointsText(context, store.balance)}'),
            role: JsText.title,
          ),
        ),
        LevelPill(level: store.level.level),
      ]);
}

/// Bordered row with icon, title, subtitle and chevron.
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.title, this.subtitle, required this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return JsCard(
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
          child: Icon(icon, size: 20, color: c.textBrand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(title, role: JsText.labelL),
            if (subtitle != null) JsLabel(subtitle!, role: JsText.bodyS, color: c.textSecondary),
          ]),
        ),
        const SizedBox(width: 8),
        trailing ?? Icon(Icons.chevron_right, color: c.textTertiary),
      ]),
    );
  }
}

/// Centred icon with a short text, for empty lists.
class StateNotice extends StatelessWidget {
  const StateNotice({super.key, required this.icon, required this.title, this.text});
  final IconData icon;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(children: [
        Icon(icon, size: 44, color: c.textTertiary),
        const SizedBox(height: 12),
        JsLabel(title, role: JsText.h3, align: TextAlign.center),
        if (text != null) ...[const SizedBox(height: 6), JsLabel(text!, color: c.textSecondary, align: TextAlign.center)],
      ]),
    );
  }
}

/// "from Silver" / "Gold only".
String levelRequirement(BuildContext context, Reward r) => switch (r.level) {
      1 => context.tr('from Bronze', 'من البرونزي'),
      2 => context.tr('from Silver', 'من الفضي'),
      _ => context.tr('Gold only', 'للذهبي فقط'),
    };

/// Why a reward cannot be taken now.
String blockerText(BuildContext context, Reward r, RewardsStore store, TakeResult why) => switch (why) {
      TakeResult.levelTooLow => r.level == 3
          ? context.tr('Opens at Gold', 'بتفتح عند الذهبي')
          : context.tr('Opens at Silver', 'بتفتح عند الفضي'),
      TakeResult.notEnough => context.tr('You need ${r.cost - store.balance} more points', 'ينقصك ${pointsText(context, r.cost - store.balance)}'),
      _ => store.owns(r.id) ? context.tr('Already yours', 'صارت إلك') : context.tr('Not available now', 'مش متاحة هلأ'),
    };

String voucherStatus(BuildContext context, Voucher v, DateTime now) => v.usedAt != null
    ? context.tr('Used', 'مستخدمة')
    : v.isEnded(now)
        ? context.tr('Ended', 'منتهية')
        : context.tr('Ready to use', 'جاهزة للاستخدام');

/// A reward in the catalogue.
class RewardTile extends StatelessWidget {
  const RewardTile({super.key, required this.reward, required this.store});
  final Reward reward;
  final RewardsStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final no = store.blocker(reward);
    return MenuRow(
      icon: no == TakeResult.levelTooLow ? Icons.lock_outline : reward.category.icon,
      title: context.tr(reward.titleEn, reward.titleAr),
      subtitle: '${context.tr(reward.kind.nameEn, reward.kind.nameAr)} · ${no == null || !store.available ? levelRequirement(context, reward) : blockerText(context, reward, store, no)}',
      trailing: JsLabel('${reward.cost}', role: JsText.labelL, color: no == null || !store.available ? c.textAccent : c.textTertiary),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RewardDetailScreen(reward: reward))),
    );
  }
}
