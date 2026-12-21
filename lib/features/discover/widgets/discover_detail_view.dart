import 'package:flutter/material.dart';

import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../../trips/trip_actions.dart';
import '../models/discover_item.dart';
import 'category_widgets.dart';

/// Details of an Explore record, shown by `PlaceDetailsScreen`.
///
/// Shows only what the record holds. Sample figures are labelled, and there
/// is no review count, photo gallery or guide because the record has none.
class DiscoverDetailView extends StatelessWidget {
  const DiscoverDetailView({super.key, required this.item});
  final DiscoverItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final cost = item.demoCostJod;
    final stamp = PassportCatalog.stamps.where((s) => s.placeId == item.id).firstOrNull;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Column(children: [
        Expanded(
          child: CustomScrollView(slivers: [
            SliverAppBar(
              expandedHeight: item.hasPhoto ? 280 : 180,
              pinned: true,
              backgroundColor: c.canvas,
              automaticallyImplyLeading: false,
              leading: const Padding(padding: EdgeInsets.all(6), child: JsBackButton()),
              actions: [SaveButton(item.id, onPhoto: true), const SizedBox(width: 8)],
              flexibleSpace: FlexibleSpaceBar(background: DiscoverThumb(item, radius: 0, iconSize: 64)),
            ),
            SliverToBoxAdapter(
              child: JsReadableWidth(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      JsBadge(item.type.label(context), tone: JsTone.brand, icon: item.type.icon),
                      JsBadge(item.isActivity ? context.tr('Activity', 'نشاط') : context.tr('Place', 'مكان')),
                      JsBadge(context.tr('Demo data', 'بيانات تجريبية'), tone: JsTone.warning),
                    ]),
                    const SizedBox(height: 10),
                    JsLabel(item.nameOf(context), role: JsText.h1),
                    const SizedBox(height: 8),
                    JsIconLine(Icons.place_outlined, item.locationOf(context)),
                    const SizedBox(height: 16),
                    JsLabel(item.descriptionOf(context), role: JsText.bodyL, color: c.textSecondary),
                    const SizedBox(height: 20),
                    JsLabel(context.tr('Good to know', 'معلومات مهمة'), role: JsText.h3),
                    JsKeyValue(context.tr('Sample rating', 'تقييم تجريبي'), '${item.rating} / 5', icon: Icons.star_outline),
                    JsKeyValue(context.tr('Sample duration', 'مدة تجريبية'), item.durationOf(context), icon: Icons.schedule),
                    if (cost != null)
                      JsKeyValue(
                        context.tr('Sample cost', 'تكلفة تجريبية'),
                        cost == 0 ? context.tr('No separate fee', 'بدون رسوم منفصلة') : context.tr('${jodText(context, '$cost')} per person', '${jodText(context, '$cost')} للشخص'),
                        icon: Icons.payments_outlined,
                      ),
                    if (item.difficulty != null)
                      JsKeyValue(context.tr('Difficulty', 'الصعوبة'), item.difficulty!.label(context), icon: Icons.terrain),
                    JsKeyValue(context.tr('Best time', 'أفضل وقت'), item.season.label(context), icon: Icons.calendar_today_outlined, divider: false),
                    const SizedBox(height: 16),
                    JsNotice(
                      tone: JsTone.warning,
                      title: context.tr('These figures are samples', 'هذه الأرقام أمثلة'),
                      text: context.tr('The rating is not from customers. Check opening times, prices and safety with the site before you go.',
                          'التقييم ليس من الزوار. تأكد من أوقات العمل والأسعار والسلامة من الموقع قبل ذهابك.'),
                    ),
                    if (stamp != null) ...[
                      const SizedBox(height: 16),
                      JsCard(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => StampDetailScreen(stampId: stamp.id))),
                        child: Row(children: [
                          Icon(Icons.approval_outlined, color: c.textBrand),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              JsLabel(context.tr('Passport stamp available', 'ختم جواز متاح'), role: JsText.labelL),
                              JsLabel(stamp.name(context), role: JsText.bodyS, color: c.textSecondary),
                            ]),
                          ),
                          JsForwardIcon(color: c.textTertiary),
                        ]),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ]),
        ),
        Container(
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
          child: JsReadableWidth(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => planTripForPlace(context, item),
                child: Text(context.tr('Plan your trip', 'خطّط رحلتك')),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
