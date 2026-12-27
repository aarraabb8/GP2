import 'package:flutter/material.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../engine/demo_marketplace.dart';
import '../engine/planner_models.dart';

/// Home section "Local trips & experiences" (Figma V4 · T1).
///
/// Real listings will come from approved providers via the backend, which is
/// not connected yet. Until then: DEMO listings in demo mode, and an honest
/// empty state otherwise. Never shows invented ratings.
class LocalTripsStrip extends StatelessWidget {
  const LocalTripsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final listings = DemoMode.isActive ? DemoMarketplace.listings() : const <Listing>[];
    void openPlan() => RootShellScope.maybeOf(context)?.select(RootTab.plan.index);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      JsSectionHeader(title: context.tr('Local trips & experiences', 'رحلات وتجارب محلية')),
      const SizedBox(height: 8),
      if (listings.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.xl)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(context.tr('Trips run by approved local guides and hosts will appear here.', 'ستظهر هنا رحلات ينظّمها مرشدون ومضيفون محليون معتمدون.'), role: JsText.bodyM),
            const SizedBox(height: 4),
            JsLabel(context.tr('Every organizer is checked by JordanSide before they are listed.', 'كل منظّم تتحقق منه جوردن سايد قبل إدراجه.'), role: JsText.bodyS, color: c.textSecondary),
            TextButton(onPressed: openPlan, child: Text(context.tr('Plan your own trip meanwhile', 'خطّط رحلتك بنفسك حاليًا'))),
          ]),
        )
      else
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: listings.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _ListingCard(listing: listings[i]),
          ),
        ),
    ]);
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final next = listing.sessions.isEmpty ? null : listing.sessions.first;
    final when = next == null ? '' : jsShortDate(context, next.date);
    return SizedBox(
      width: 250,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(JsRadius.xl),
          onTap: () => _details(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                JsLabel('DEMO', role: JsText.caps, color: c.textAccent),
                const SizedBox(width: 8),
                JsLabel(switch (listing.type) {
                  ListingType.groupTrip => context.tr('Group trip', 'رحلة جماعية'),
                  ListingType.privateTour => context.tr('Private tour', 'جولة خاصة'),
                  ListingType.experience => context.tr('Experience', 'تجربة'),
                }, role: JsText.caps, color: c.textTertiary),
              ]),
              const SizedBox(height: 6),
              JsLabel(listing.titleEn, role: JsText.labelL, maxLines: 2),
              const Spacer(),
              JsLabel('${listing.providerName} · ${context.tr(listing.town.nameEn, listing.town.nameAr)}', role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
              JsLabel(
                '${context.tr('Next', 'الأقرب')}: $when · ${next?.seatsLeft ?? 0} ${context.tr('seats left', 'مقاعد متبقية')} · ${jodText(context, listing.pricePerPersonJod.toStringAsFixed(0))}',
                role: JsText.bodyS,
                maxLines: 1,
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _details(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              JsLabel(listing.titleEn, role: JsText.h3),
              const SizedBox(height: 6),
              JsLabel(
                ctx.tr('This is DEMO content: the organizer, price and seats are examples. Real trips will be published by guides and partners approved by JordanSide, and booked as a request the organizer accepts.',
                    'هذا محتوى تجريبي: المنظّم والسعر والمقاعد أمثلة. الرحلات الحقيقية سينشرها مرشدون وشركاء معتمدون من جوردن سايد، وتُحجز كطلب يقبله المنظّم.'),
                role: JsText.bodyM,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    RootShellScope.maybeOf(context)?.select(RootTab.plan.index);
                  },
                  child: Text(ctx.tr('See it in a plan', 'شاهدها ضمن خطة')),
                ),
              ),
            ]),
          ),
        ),
      );
}
