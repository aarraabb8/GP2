import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/backend.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../guides_providers/screens/local_food_screen.dart';
import '../data/restaurant_catalog.dart';

/// Opens [url] outside the app. Silently ignores failures (e.g. no dialer on
/// the web) but tells the user.
Future<void> openExternal(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  if (!ok) {
    messenger.showSnackBar(SnackBar(content: Text(url)));
  }
}

/// Google Maps search URL (no API key needed). Used because exact
/// coordinates were not verified.
String mapsSearchUrl(String query) =>
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}';

String restaurantName(BuildContext context, Restaurant r) => context.tr(r.nameEn, r.nameAr ?? r.nameEn);

String townName(BuildContext context, JordanTown t) => context.tr(t.nameEn, t.nameAr);

String kindLabel(BuildContext context, FoodKind k) => switch (k) {
      FoodKind.restaurant => context.tr('Restaurant', 'مطعم'),
      FoodKind.streetFood => context.tr('Street food', 'أكل شعبي'),
      FoodKind.sweets => context.tr('Sweets', 'حلويات'),
      FoodKind.cafe => context.tr('Café', 'مقهى'),
      FoodKind.cookingClass => context.tr('Cooking class', 'درس طبخ'),
    };

String priceLabel(BuildContext context, Restaurant r) => switch (r.priceLevel) {
      1 => context.tr('Budget', 'اقتصادي'),
      2 => context.tr('Mid-range', 'متوسط'),
      3 => context.tr('High-end', 'مرتفع'),
      _ => context.tr('Price not verified', 'السعر غير متحقق منه'),
    };

/// Notice shown on every food screen.
class FoodDataNotice extends StatelessWidget {
  const FoodDataNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.fact_check_outlined, size: 20, color: c.textBrand),
        const SizedBox(width: 10),
        Expanded(
          child: JsLabel(
            context.tr(
              'Real places, researched on ${Restaurant.verifiedOn}. Only dishes named by the listed sources are shown — full menus and menu prices are not verified. JordanSide does not take orders or deliver food.',
              'أماكن حقيقية، بُحث عنها بتاريخ ${Restaurant.verifiedOn}. نعرض فقط الأطباق التي ذكرتها المصادر — القوائم الكاملة وأسعارها غير متحقق منها. جوردن سايد لا يستقبل طلبات ولا يوصل الطعام.',
            ),
            role: JsText.bodyS,
            color: c.textSecondary,
          ),
        ),
      ]),
    );
  }
}

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key, this.initialTown});
  final JordanTown? initialTown;

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  late JordanTown? town = widget.initialTown;
  bool vegetarianOnly = false;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final towns = JordanTown.values.where(RestaurantCatalog.towns.contains).toList();
    final items = RestaurantCatalog.all
        .where((r) => town == null || r.town == town)
        .where((r) => !vegetarianOnly || r.vegetarianFriendly)
        .toList();
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: context.tr('Where to eat', 'أين تأكل')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const FoodDataNotice(),
          const SizedBox(height: 10),
          if (Backend.showsSamples) ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.home_outlined, color: c.textBrand),
            title: Text(context.tr('Home kitchens (demo listings)', 'مطابخ منزلية (قوائم تجريبية)')),
            subtitle: Text(context.tr('Sample family-kitchen offers — not real businesses yet.', 'عروض مطابخ عائلية نموذجية — ليست أعمالًا حقيقية بعد.')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LocalFoodScreen())),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(context.tr('All towns', 'كل المدن')),
                  selected: town == null,
                  onSelected: (_) => setState(() => town = null),
                ),
              ),
              for (final t in towns)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text('${townName(context, t)} (${RestaurantCatalog.inTown(t).length})'),
                    selected: town == t,
                    onSelected: (_) => setState(() => town = t),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          FilterChip(
            avatar: const Icon(Icons.eco_outlined, size: 18),
            label: Text(context.tr('Vegetarian-friendly', 'مناسب للنباتيين')),
            selected: vegetarianOnly,
            onSelected: (v) => setState(() => vegetarianOnly = v),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: JsLabel(context.tr('No places match these filters.', 'لا أماكن تطابق هذه الفلاتر.'),
                  role: JsText.bodyM, color: c.textSecondary, align: TextAlign.center),
            ),
          for (final r in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: c.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.xl), side: BorderSide(color: c.border)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(JsRadius.xl),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RestaurantDetailScreen(id: r.id))),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(JsRadius.lg)),
                        child: Icon(
                          switch (r.kind) {
                            FoodKind.sweets => Icons.cake_outlined,
                            FoodKind.cafe => Icons.local_cafe_outlined,
                            FoodKind.cookingClass => Icons.soup_kitchen_outlined,
                            _ => Icons.restaurant_outlined,
                          },
                          color: c.textBrand,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(restaurantName(context, r), role: JsText.labelL, maxLines: 1),
                          JsLabel('${townName(context, r.town)} · ${context.tr(r.cuisineEn, r.cuisineAr)}',
                              role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
                          const SizedBox(height: 4),
                          JsLabel(
                            r.dishesEn.isEmpty
                                ? context.tr('Dishes not verified', 'الأطباق غير متحقق منها')
                                : context.tr(r.dishesEn.take(3).join(' · '), r.dishesAr.take(3).join(' · ')),
                            role: JsText.bodyS,
                            color: c.textTertiary,
                            maxLines: 1,
                          ),
                        ]),
                      ),
                      JsLabel(priceLabel(context, r), role: JsText.labelM, color: r.priceLevel == null ? c.textTertiary : c.textAccent),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RestaurantDetailScreen extends StatelessWidget {
  const RestaurantDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final r = RestaurantCatalog.byId(id);
    if (r == null) {
      return Scaffold(
        appBar: JsTopBar(title: context.tr('Restaurant', 'مطعم')),
        body: Center(child: JsLabel(context.tr('This place is no longer listed.', 'هذا المكان لم يعد مدرجًا.'))),
      );
    }
    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(title, role: JsText.h3),
            const SizedBox(height: 6),
            ...children,
          ]),
        );
    Widget line(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: c.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: JsLabel(text, role: JsText.bodyM)),
          ]),
        );
    return Scaffold(
      backgroundColor: c.canvas,
      appBar: JsTopBar(title: restaurantName(context, r)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          JsLabel('${kindLabel(context, r.kind)} · ${context.tr(r.cuisineEn, r.cuisineAr)}', role: JsText.caps, color: c.textTertiary),
          const SizedBox(height: 6),
          JsLabel(context.tr(r.aboutEn, r.aboutAr), role: JsText.bodyL),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ElevatedButton.icon(
              onPressed: () => openExternal(context, mapsSearchUrl('${r.nameEn} ${r.town.nameEn} Jordan')),
              icon: const Icon(Icons.directions_outlined),
              label: Text(context.tr('Directions', 'الاتجاهات')),
            ),
            if (r.phoneReported != null)
              OutlinedButton.icon(
                onPressed: () => openExternal(context, 'tel:${r.phoneReported!.replaceAll(' ', '')}'),
                icon: const Icon(Icons.call_outlined),
                label: Text(context.tr('Call', 'اتصال')),
              ),
            if (r.website != null)
              OutlinedButton.icon(
                onPressed: () => openExternal(context, r.website!),
                icon: const Icon(Icons.public),
                label: Text(context.tr('Website', 'الموقع')),
              ),
          ]),
          section(context.tr('Where', 'المكان'), [
            line(Icons.place_outlined, '${r.addressEn} · ${townName(context, r.town)}'),
            if (r.nearEn != null) line(Icons.account_balance_outlined, context.tr('Near ${r.nearEn}', 'قرب ${r.nearAr}')),
            line(Icons.info_outline, context.tr('Exact map pin not verified — "Directions" opens a map search.', 'موقع الدبوس الدقيق غير متحقق منه — زر "الاتجاهات" يفتح بحثًا في الخريطة.')),
          ]),
          section(context.tr('Food mentioned by sources', 'أطباق ذكرتها المصادر'), [
            if (r.dishesEn.isEmpty)
              JsLabel(context.tr('No specific dishes verified yet.', 'لم يُتحقق من أطباق محددة بعد.'), role: JsText.bodyM, color: c.textSecondary)
            else
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (var i = 0; i < r.dishesEn.length; i++) Chip(label: Text(context.tr(r.dishesEn[i], r.dishesAr[i]))),
              ]),
            const SizedBox(height: 6),
            JsLabel(context.tr('Not a full menu. Menu prices not verified.', 'ليست قائمة كاملة. أسعار القائمة غير متحقق منها.'), role: JsText.bodyS, color: c.textTertiary),
            if (r.vegetarianFriendly) line(Icons.eco_outlined, context.tr('Vegetarian-friendly (per sources)', 'مناسب للنباتيين (حسب المصادر)')),
          ]),
          section(context.tr('Price', 'السعر'), [
            JsLabel(priceLabel(context, r), role: JsText.labelL, color: r.priceLevel == null ? c.textTertiary : c.textAccent),
            if (r.priceNoteEn != null) JsLabel(r.priceNoteEn!, role: JsText.bodyS, color: c.textSecondary),
          ]),
          section(context.tr('Hours & contact (as reported)', 'الأوقات والتواصل (كما ورد)'), [
            line(Icons.schedule, r.hoursReported ?? context.tr('Opening hours not verified', 'أوقات العمل غير متحقق منها')),
            if (r.phoneReported != null) line(Icons.call_outlined, r.phoneReported!),
          ]),
          section(context.tr('Ordering & delivery', 'الطلب والتوصيل'), [
            line(Icons.storefront_outlined, context.tr('Dine-in: visit the restaurant.', 'تناول الطعام في المطعم: زُر المكان.')),
            line(Icons.delivery_dining_outlined, context.tr(
              'Delivery is not available in JordanSide. Some restaurants in Jordan deliver through apps such as Talabat or Careem Food — check those apps; we have not verified this restaurant there.',
              'التوصيل غير متاح في جوردن سايد. بعض المطاعم في الأردن توصل عبر تطبيقات مثل طلبات وكريم — تحقّق من تلك التطبيقات؛ لم نتحقق من وجود هذا المطعم فيها.',
            )),
          ]),
          section(context.tr('Sources · checked ${Restaurant.verifiedOn}', 'المصادر · تحقّق في ${Restaurant.verifiedOn}'), [
            for (final s in r.sources)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.link),
                title: Text(s.title),
                subtitle: Text(s.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => openExternal(context, s.url),
              ),
          ]),
        ],
      ),
    );
  }
}
