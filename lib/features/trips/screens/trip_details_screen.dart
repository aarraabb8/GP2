import 'package:flutter/material.dart';
import '../trip_actions.dart' show planTitle;

import '../../../core/data/backend.dart';
import '../../../core/widgets/day_picker.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../../core/widgets/js_components.dart';
import '../../bookings/screens/group_trips_screen.dart' show GroupTripsScreen;
import '../../food/data/restaurant_catalog.dart';
import '../../food/screens/restaurants_screen.dart';
import '../../guides_providers/screens/guides_screen.dart';
import '../../guides_providers/screens/local_food_screen.dart';
import '../../guides_providers/screens/packages_screen.dart';
import '../../guides_providers/screens/transport_screen.dart';
import '../../guides_providers/widgets/guides_widgets.dart';
import '../../map/data/trip_route.dart';
import '../../map/widgets/trip_map_card.dart';
import '../../missions/screens/offline_maps_screen.dart';
import '../../planner/engine/planner_catalog.dart';
import '../../planner/screens/plan_screen.dart' show planText;
import '../../transport/screens/transport_estimator_screen.dart';
import '../../transport/screens/getting_there_screen.dart';
import '../data/trip_plan_store.dart';
import '../models/trip_plan.dart';
import 'my_trips_screen.dart';
import '../../../core/theme/js_palette.dart';
import '../../../core/theme/js_colors.dart';
import '../../experiences/models/experience_data.dart' show experienceAr;
import '../../guides_providers/models/provider_data.dart' show demoProviderAr;

/// Details of one locally saved trip plan: date, group size, services,
/// estimated total. Everything here is editable and stays on this device.
class TripDetailsScreen extends StatefulWidget {
  const TripDetailsScreen({super.key, required this.planId});

  final String planId;

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final store = TripPlanStore.instance;

  @override
  void initState() {
    super.initState();
    store.setActive(widget.planId);
  }

  Future<void> _pickDate(TripPlan plan) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // A plan saved earlier can have a date that is now in the past; the
    // picker requires initialDate >= firstDate, so start from today then.
    final saved = plan.date;
    final initial = saved == null
        ? today.add(const Duration(days: 7))
        : (saved.isBefore(today) ? today : saved);
    final picked = await pickDay(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return; // dismissed: keep the current date
    await store.update(plan.copyWith(date: picked));
  }

  Future<void> _confirmDelete(TripPlan plan) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('Delete this trip plan?', 'حذف خطة الرحلة هذه؟')),
        content: Text(
          context.tr('"${planTitle(context, plan.title)}" moves to Bookings › Cancelled. You can bring it back from there.',
              '«${planTitle(context, plan.title)}» بتنتقل لـ حجوزاتي › الملغاة. بتقدر ترجّعها من هناك.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Keep', 'إبقاء')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: gpClay),
            child: Text(context.tr('Delete', 'حذف')),
          ),
        ],
      ),
    );
    if (delete != true) return; // Keep, or dismissed
    if (!mounted) return;
    final deleted = context.tr('Trip plan deleted', 'حُذفت خطة الرحلة');
    await store.delete(plan.id);
    messenger.showSnackBar(SnackBar(content: Text(deleted)));
    navigator.pop();
  }

  void _addMore(Widget screen) {
    store.setActive(widget.planId);
    gpOpen(context, screen);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final plan = store.byId(widget.planId);
        if (plan == null) {
          return Scaffold(
            backgroundColor: gpCream,
            appBar: AppBar(
              backgroundColor: gpCream,
              elevation: 0,
              automaticallyImplyLeading: false,
              leading: const Padding(
                padding: EdgeInsets.all(6),
                child: JsBackButton(),
              ),
            ),
            body: Center(child: gpText(context.tr('This trip plan no longer exists.', 'لم تعد خطة الرحلة هذه موجودة.'))),
          );
        }
        return Scaffold(
          backgroundColor: gpCream,
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _hero(plan)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                sliver: SliverList.list(
                  children: [
                    _settings(plan),
                    const SizedBox(height: 14),
                    TripMapCard(
                      tripId: 'plan:${plan.id}',
                      title: planTitle(context, plan.title),
                      route: (towns) => TripRoute.ofPlan(store.byId(plan.id) ?? plan, towns: towns),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        gpTitle(context.tr('Services', 'الخدمات'), size: 19),
                        const Spacer(),
                        gpText(context.tr('Per person', 'للشخص'), color: gpSoft),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (plan.items.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: _card,
                        child: gpText(
                          context.tr('No services yet. Add a guide, transport, food or a package below.',
                              'لا توجد خدمات بعد. أضف مرشدًا أو نقلًا أو طعامًا أو باقة من الأسفل.'),
                          color: gpSoft,
                        ),
                      )
                    else
                      ...plan.items.map((item) => _itemRow(plan, item)),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _addChip(Icons.person_outline, context.tr('Add Guide', 'أضف مرشدًا'),
                            () => _addMore(const GuidesScreen())),
                        if (!Backend.showsSamples) ...[
                          _addChip(Icons.directions_bus_outlined, context.tr('Getting there', 'كيف أوصل'),
                              () => _addMore(const GettingThereScreen())),
                          _addChip(Icons.restaurant_outlined, context.tr('Restaurants', 'المطاعم'),
                              () => _addMore(const RestaurantsScreen())),
                          _addChip(Icons.groups_2_outlined, context.tr('Guides’ trips', 'رحلات المرشدين'),
                              () => _addMore(const GroupTripsScreen())),
                        ] else ...[
                        _addChip(Icons.directions_car_outlined, context.tr('Add Transport', 'أضف نقلًا'),
                            () => _addMore(const TransportScreen())),
                        _addChip(Icons.restaurant_outlined, context.tr('Add Food', 'أضف طعامًا'),
                            () => _addMore(const LocalFoodScreen())),
                        _addChip(Icons.backpack_outlined, context.tr('Add Package', 'أضف باقة'),
                            () => _addMore(const PackagesScreen())),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    gpTitle(context.tr('Getting around & offline', 'التنقل والاستخدام دون اتصال'), size: 19),
                    const SizedBox(height: 8),
                    Container(
                      decoration: _card,
                      child: Column(children: [
                        ListTile(
                          leading: const Icon(Icons.download_for_offline_outlined),
                          title: gpText(context.tr('All offline maps', 'كل الخرائط بدون نت'), weight: FontWeight.bold),
                          subtitle: gpText(context.tr('Your trips and whole regions', 'رحلاتك ومناطق كاملة'), size: 11, color: gpSoft),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OfflineMapsScreen())),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.directions_car_outlined),
                          title: gpText(context.tr('Getting there', 'كيف أوصل'), weight: FontWeight.bold),
                          subtitle: gpText(context.tr('Compare the ways for this plan', 'قارن الطرق لهالخطة'), size: 11, color: gpSoft),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => GettingThereScreen(to: townOfPlan(plan), date: plan.date, people: plan.people),
                          )),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.directions_bus_outlined),
                          title: gpText(context.tr('Fare estimates between towns', 'تقدير الأجرة بين المدن'), weight: FontWeight.bold),
                          subtitle: gpText(context.tr('Taxi tariff, JETT fares where published', 'تعرفة التاكسي وأجور جت حيث تكون منشورة'), size: 11, color: gpSoft),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TransportEstimatorScreen())),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 22),
                    _total(plan),
                    const SizedBox(height: 18),
                    gpButton(context.tr('Delete trip plan', 'حذف خطة الرحلة'), () => _confirmDelete(plan),
                        outline: true),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _hero(TripPlan plan) {
    return SizedBox(
      height: 250,
      child: Stack(
        fit: StackFit.expand,
        children: [
          tripImage(plan.image ?? JsImages.forPlace(plan.region ?? plan.title)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black38, Colors.transparent, Colors.black54],
              ),
            ),
          ),
          const PositionedDirectional(
            top: 0,
            start: 16,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(top: 8),
                child: JsBackButton(onDark: true),
              ),
            ),
          ),
          PositionedDirectional(
            start: 20,
            end: 20,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalPlanBadge(),
                const SizedBox(height: 10),
                Text(
                  planTitle(context, plan.title),
                  maxLines: 2,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'CormorantGaramond',
                    fontWeight: FontWeight.bold,
                    fontSize: 26,
                  ),
                ),
                if (plan.region != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    plan.region!,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settings(TripPlan plan) {
    final date = plan.date;
    return Container(
      decoration: _card,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.calendar_today_outlined, color: gpClay),
            title: gpText(context.tr('Date', 'التاريخ'), color: gpSoft),
            subtitle: gpText(
              date == null
                  ? context.tr('Choose a date', 'اختر تاريخًا')
                  // Same unambiguous form as My Trips ("Mon 4 Jan 2027").
                  : jsDate(context, date),
              size: 14,
              weight: FontWeight.w600,
            ),
            trailing: Icon(Icons.edit_outlined, size: 18, color: gpSoft),
            onTap: () => _pickDate(plan),
          ),
          Divider(height: 1, color: gpLine),
          ListTile(
            leading: Icon(Icons.group_outlined, color: gpClay),
            title: gpText(context.tr('Travellers', 'المسافرون'), color: gpSoft),
            subtitle: gpText(
              context.tr('${plan.people} ${plan.people == 1 ? 'person' : 'people'}', arCount(plan.people, one: 'شخص واحد', two: 'شخصان', few: 'أشخاص', many: 'شخصًا')),
              size: 14,
              weight: FontWeight.w600,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: context.tr('Fewer travellers', 'تقليل المسافرين'),
                  onPressed: plan.people <= 1
                      ? null
                      : () => store.update(
                            plan.copyWith(people: plan.people - 1),
                          ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                IconButton(
                  tooltip: context.tr('More travellers', 'زيادة المسافرين'),
                  onPressed: plan.people >= 20
                      ? null
                      : () => store.update(
                            plan.copyWith(people: plan.people + 1),
                          ),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _itemRow(TripPlan plan, TripItem item) {
    final icon = switch (item.kind) {
      TripItemKind.guide => Icons.person_outline,
      TripItemKind.transport => Icons.directions_car_outlined,
      TripItemKind.food => Icons.restaurant_outlined,
      TripItemKind.package => Icons.backpack_outlined,
      TripItemKind.activity => Icons.hiking,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: _card,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: JsPalette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: gpClay),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                gpText(_shownText(context, item.title), size: 13, weight: FontWeight.w600),
                if (item.detail != null)
                  gpText(_shownText(context, item.detail!), size: 11, color: gpSoft),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 88),
            child: gpText(item.pricePerPerson == 0 ? context.tr('No price set', 'السعر غير محدد') : jodText(context, '${item.pricePerPerson}'), weight: FontWeight.bold),
          ),
          IconButton(
            tooltip: context.tr('Remove ${item.title}', 'إزالة ${_shownText(context, item.title)}'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final removed = context.tr('${item.title} removed', 'أُزيلت ${_shownText(context, item.title)}');
              await store.removeItem(plan.id, item.id);
              messenger.showSnackBar(SnackBar(content: Text(removed)));
            },
            icon: Icon(Icons.close, size: 18, color: gpSoft),
          ),
        ],
      ),
    );
  }

  Widget _addChip(IconData icon, String label, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: gpClay),
      label: Text(label),
      onPressed: onTap,
      backgroundColor: JsPalette.surface,
      side: BorderSide(color: gpLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _total(TripPlan plan) {
    final perPerson = plan.people == 0 ? 0 : plan.total ~/ plan.people;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [JsPalette.text, Color(0xFF4A3B2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Services total', 'إجمالي الخدمات'),
                  style: TextStyle(color: JsPalette.onPrimary.withValues(alpha: 0.7), fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '${jodText(context, '$perPerson')} × ${plan.people}',
                  style: TextStyle(color: JsPalette.onPrimary.withValues(alpha: 0.7), fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('Entry tickets not included. See the place page.', 'لا يشمل تذاكر الدخول. راجع صفحة المكان.'),
                  style: TextStyle(color: JsPalette.onPrimary.withValues(alpha: 0.7), fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            jodText(context, '${plan.total}'),
            style: TextStyle(
              color: JsPalette.surface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static final _card = BoxDecoration(
    color: JsPalette.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: gpLine),
  );
}

/// Sample service text saved in English (for example before the app was
/// switched to Arabic) shown in the app language. Text the traveller or a
/// provider wrote is shown as it is.
String _shownText(BuildContext context, String text) {
  if (!context.isRtl) return text;
  final known = {
    ...demoProviderAr,
    ...experienceAr,
    // A plan made by the planner is saved in English.
    for (final p in PlannerCatalog.places) p.nameEn: p.nameAr,
    for (final r in RestaurantCatalog.all) r.nameEn: ?r.nameAr,
    'Lunch': 'غداء',
    'request to book': 'طلب حجز',
  };
  final day = RegExp(r'^Day (\d+) · ').firstMatch(text);
  if (day != null) return 'اليوم ${day[1]} · ${_shownText(context, text.substring(day.end))}';
  if (text.contains(' → ')) return planText(context, text);
  final whole = known[text];
  if (whole != null) return whole;
  // Replace whole known phrases between the " · " separators, longest first.
  final parts = text.split(' · ');
  final out = <String>[];
  for (var i = 0; i < parts.length;) {
    var matched = false;
    for (var j = parts.length; j > i; j--) {
      final ar = known[parts.sublist(i, j).join(' · ')];
      if (ar != null) {
        out.add(ar);
        i = j;
        matched = true;
        break;
      }
    }
    if (!matched) out.add(parts[i++]);
  }
  return out.join(' · ');
}
