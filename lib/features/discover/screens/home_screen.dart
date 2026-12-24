import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/brand/js_logo.dart';
import '../../../core/data/backend.dart';
import '../../../core/demo/demo_clock.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../authentication/screens/login_screen.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/screens/group_trips_screen.dart';
import '../../experiences/screens/experiences_screen.dart';
import '../../food/screens/restaurants_screen.dart';
import '../../guides_providers/data/guide_directory.dart';
import '../../guides_providers/models/guide_profile.dart';
import '../../guides_providers/screens/guides_screen.dart';
import '../../guides_providers/screens/live_guides_view.dart';
import '../../hidden_gems/screens/hidden_gems_screen.dart';
import '../../marketplace/listing_detail_screen.dart';
import '../../map/screens/explore_map_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/data/passport_repository.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../../passport/screens/passport_screen.dart';
import '../../planner/engine/demo_marketplace.dart';
import '../../planner/engine/planner_models.dart';
import '../../planner/screens/plan_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../trips/data/trip_plan_store.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/screens/my_trips_screen.dart';
import '../../trips/screens/trip_details_screen.dart';
import '../data/discover_store.dart';
import '../models/discover_item.dart';
import '../widgets/category_widgets.dart';
import '../widgets/discover_widgets.dart';
import 'results_screen.dart';
import 'search_screen.dart';
import '../../planner/demo_listing_text.dart';

/// Home V5 (Figma page 11 · H1 signed in, H2 guest).
///
/// Header · search · category filter · shortcuts · your next trip · local experiences this
/// week · find by experience · verified local people · passport progress ·
/// plan CTA · explore by region.
///
/// Choosing a category replaces the sections below the chips with matching
/// places and activities, on this page. "All" brings the sections back.
///
/// Local experiences come from approved providers via the backend, which is
/// not connected yet: in a demo session they are DEMO listings marked
/// "Sample content"; otherwise the section shows an honest empty state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  DiscoverCategory? _category;

  List<GroupTrip> _liveTrips = const [];
  List<GuideProfile> _liveGuides = const [];

  void _selectCategory(DiscoverCategory? c) {
    setState(() => _category = c);
    // The experience tiles sit further down: bring the chips into view.
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    DiscoverCatalogStore.instance.ensureLoaded();
    TripPlanStore.instance.ensureLoaded();
    PassportStore.instance.ensureLoaded();
    _loadLiveTrips();
    _loadLiveGuides();
  }

  Future<void> _loadLiveGuides() async {
    try {
      final guides = await GuideDirectory.source?.guides();
      if (mounted && guides != null) setState(() => _liveGuides = guides);
    } on BackendFailure {
      // The section keeps its "profiles appear once" line.
    }
  }

  /// Approved trips from the server. Sample trips are never shown here.
  Future<void> _loadLiveTrips() async {
    if (DemoMode.isActive) return;
    try {
      final list = await BookingStore.instance.groupTrips();
      if (mounted && list.fromServer) setState(() => _liveTrips = list.trips);
    } on Object {
      // The section keeps its "will appear here" notice.
    }
  }

  bool get _signedIn {
    if (DemoMode.isActive) return true;
    try {
      return Supabase.instance.client.auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  String get _name {
    if (DemoMode.isActive) return context.tr('Explorer', 'مستكشف');
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return context.tr('Explorer', 'مستكشف');
      final m = user.userMetadata ?? {};
      final raw = (m['first_name'] ?? m['full_name'] ?? m['name'] ?? m['username'])?.toString().trim() ?? '';
      if (raw.isNotEmpty) return raw.split(RegExp(r'\s+')).first;
      final email = user.email ?? '';
      return email.isNotEmpty ? email.split('@').first : context.tr('Explorer', 'مستكشف');
    } catch (_) {
      return context.tr('Explorer', 'مستكشف');
    }
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  void _tab(RootTab tab, Widget fallback) {
    final shell = RootShellScope.maybeOf(context);
    if (shell != null) {
      shell.select(tab.index);
    } else {
      _open(fallback);
    }
  }

  static TripPlan? _nextTrip(List<TripPlan> plans) {
    final today = DateUtils.dateOnly(DateTime.now());
    final dated = plans.where((p) => p.date != null && !p.date!.isBefore(today)).toList()
      ..sort((a, b) => a.date!.compareTo(b.date!));
    return dated.isEmpty ? null : dated.first;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final signedIn = _signedIn;
    final listings = DemoMode.isActive ? DemoMarketplace.listings(from: DemoClock.now()) : const <Listing>[];
    const gap = SizedBox(height: 24);
    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: const DiscoverNav(selected: 0),
      body: SafeArea(
        bottom: false,
        child: JsReadableWidth(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              signedIn
                  ? _SignedInHeader(
                      name: _name,
                      onProfile: () => _open(const ProfileScreen()),
                      onBell: () => _open(const NotificationsScreen()),
                    )
                  : _GuestHeader(onSignIn: () => _open(const LoginScreen())),
              const SizedBox(height: 14),
              if (!signedIn) ...[
                JsLabel(context.tr('Discover Jordan through the people who know it best', 'اكتشف الأردن مع من يعرفونه أكثر'), role: JsText.h1),
                const SizedBox(height: 14),
              ],
              JsSearchBar(
                hint: context.tr('Search experiences, places, people', 'ابحث عن تجارب وأماكن وأشخاص'),
                onTap: () => _open(const SearchScreen()),
                onFilter: () => _open(const ResultsScreen(openFiltersOnStart: true)),
              ),
              const SizedBox(height: 10),
              DiscoverCategoryBar(selected: _category, onSelected: _selectCategory),
              if (_category != null) _CategoryResults(category: _category!, onShowAll: () => _selectCategory(null)) else ...[
              const SizedBox(height: 2),
              DiscoverShortcuts(compact: true, items: [
                (Icons.event_outlined, context.tr('This weekend', 'هذا الأسبوع'), () => _open(const GroupTripsScreen())),
                (Icons.restaurant_outlined, context.tr('Food', 'أكل'), () => _open(const RestaurantsScreen())),
                (Icons.local_activity_outlined, context.tr('Experiences', 'التجارب'), () => _open(const ExperiencesScreen())),
                (Icons.diamond_outlined, context.tr('Hidden gems', 'جواهر خفية'), () => _open(const HiddenGemsScreen())),
              ]),
              ListenableBuilder(
                listenable: TripPlanStore.instance,
                builder: (context, _) {
                  final next = _nextTrip(TripPlanStore.instance.plans);
                  if (next == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      JsSectionHeader(
                        title: context.tr('Your next trip', 'رحلتك القادمة'),
                        action: context.tr('My Trips', 'رحلاتي'),
                        onAction: () => _tab(RootTab.trips, const MyTripsScreen()),
                      ),
                      _NextTripCard(plan: next, onTap: () => _open(TripDetailsScreen(planId: next.id))),
                    ]),
                  );
                },
              ),
              gap,
              JsSectionHeader(
                title: _liveTrips.isEmpty
                    ? context.tr('Local experiences this week', 'تجارب محلية هذا الأسبوع')
                    : context.tr('Upcoming local trips', 'رحلات محلية قادمة'),
                action: listings.isEmpty && _liveTrips.isEmpty ? null : context.tr('See all', 'عرض الكل'),
                onAction: () => _open(const GroupTripsScreen()),
              ),
              JsLabel(
                context.tr('Run by guides and hosts JordanSide has checked. Prices are set by them.', 'ينظّمها مرشدون ومضيفون تحققت منهم جوردن سايد. الأسعار يحددونها.'),
                role: JsText.bodyS,
                color: c.textTertiary,
              ),
              const SizedBox(height: 12),
              if (_liveTrips.isNotEmpty)
                for (final t in _liveTrips.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GroupTripCard(trip: t, onTap: () => _open(GroupTripDetailScreen(trip: t, store: BookingStore.instance))),
                  )
              else if (listings.isEmpty)
                JsNotice(
                  tone: JsTone.brand,
                  icon: Icons.verified_outlined,
                  title: context.tr('Local trips from approved guides and hosts will appear here', 'ستظهر هنا رحلات مرشدين ومضيفين معتمدين'),
                  text: context.tr('Every organizer is checked by JordanSide before they are listed.', 'كل منظّم تتحقق منه جوردن سايد قبل إدراجه.'),
                  action: context.tr('Plan your own trip meanwhile', 'خطّط رحلتك بنفسك حاليًا'),
                  onAction: () => _tab(RootTab.plan, const TripPlannerScreen()),
                )
              else ...[
                _FeaturedListing(listing: listings.first, onTap: () => _listingSheet(listings.first)),
                const SizedBox(height: 12),
                JsHScroll(height: 232, children: [
                  for (final l in listings.skip(1)) _MiniListing(listing: l, onTap: () => _listingSheet(l)),
                ]),
              ],
              gap,
              JsSectionHeader(title: context.tr('Find by experience', 'ابحث حسب التجربة')),
              const SizedBox(height: 8),
              LayoutBuilder(builder: (context, box) {
                final w = (box.maxWidth - 12) / 2;
                final tiles = <(String, String, String, VoidCallback)>[
                  (JsImages.food, context.tr('Food & home cooking', 'أكل وطبخ منزلي'), context.tr('Cook and eat with families', 'اطبخ وكُل مع العائلات'), () => _open(const ExperiencesScreen())),
                  (JsImages.dana, context.tr('Hiking & trails', 'مشي ومسارات'), context.tr('Forests, canyons, peaks', 'غابات وأودية وقمم'), () => _selectCategory(DiscoverCategory.hiking)),
                  (JsImages.camp, context.tr('Desert & camping', 'صحراء وتخييم'), context.tr('Nights under the stars', 'ليالٍ تحت النجوم'), () => _selectCategory(DiscoverCategory.camping)),
                  (JsImages.salt, context.tr('Crafts & culture', 'حرف وثقافة'), context.tr('Museums, music, old towns', 'متاحف وموسيقى وبلدات قديمة'), () => _selectCategory(DiscoverCategory.cultural)),
                ];
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (final (img, t, s, onTap) in tiles)
                    SizedBox(
                      width: w,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(JsRadius.xl),
                        onTap: onTap,
                        child: JsPhoto(img, height: 112, overlay: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          JsLabel(t, role: JsText.labelL, color: jsOnImage, maxLines: 2),
                          JsLabel(s, role: JsText.bodyS, color: jsOnImage, maxLines: 1),
                        ])),
                      ),
                    ),
                ]);
              }),
              gap,
              JsSectionHeader(
                title: _liveGuides.isEmpty
                    ? context.tr('Verified local people', 'أشخاص محليون موثّقون')
                    : context.tr('Local guides', 'المرشدون المحليون'),
                action: context.tr('See all', 'عرض الكل'),
                onAction: () => _open(const GuidesScreen()),
              ),
              if (_liveGuides.isNotEmpty)
                for (final g in _liveGuides.take(3))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: LiveGuideCard(g, source: GuideDirectory.source ?? const SupabaseGuideSource()),
                  )
              else if (listings.isEmpty)
                JsLabel(context.tr('Profiles appear once guides and hosts are approved.', 'تظهر الملفات بعد اعتماد المرشدين والمضيفين.'), role: JsText.bodyS, color: c.textTertiary)
              else
                for (final p in {for (final l in listings) l.providerName: l}.values.take(3))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: JsAvatar(p.providerName),
                    title: Text(listingText(context, p.providerName)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${context.tr('DEMO', 'تجريبي')} · ${context.tr(p.town.nameEn, p.town.nameAr)}'),
                      const SizedBox(height: 4),
                      JsBadge(context.tr('Sample profile', 'ملف تجريبي'), tone: JsTone.warning),
                    ]),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _listingSheet(p),
                  ),
              gap,
              ListenableBuilder(
                listenable: PassportStore.instance,
                builder: (context, _) => _PassportCard(
                  store: PassportStore.instance,
                  onTap: () => _tab(RootTab.passport, const PassportScreen()),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(JsRadius.xl),
                onTap: () => _tab(RootTab.plan, const TripPlannerScreen()),
                child: JsPhoto(
                  JsImages.amman,
                  height: 150,
                  overlay: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    JsLabel(context.tr('Plan a trip around your dates', 'خطّط رحلة حسب تواريخك'), role: JsText.title, color: jsOnImage),
                    JsLabel(context.tr('Get a day-by-day plan. Local experiences appear only when they fit.', 'خطة يومًا بيوم. التجارب المحلية تظهر فقط عندما تناسب.'),
                        role: JsText.bodyS, color: jsOnImage, maxLines: 2),
                  ]),
                ),
              ),
              gap,
              JsSectionHeader(
                title: context.tr('Explore Jordan by region', 'استكشف الأردن حسب المنطقة'),
                action: context.tr('Explore', 'استكشف'),
                onAction: () => _tab(RootTab.explore, const ExploreMapScreen()),
              ),
              const SizedBox(height: 8),
              JsHScroll(height: 160, children: [
                for (final r in PassportCatalog.regions)
                  SizedBox(
                    width: 130,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(JsRadius.xl),
                      onTap: () => _open(RegionScreen(regionId: r.id)),
                      child: JsRegionTile(
                        photo: JsImages.forRegion(r.id),
                        ink: r.inkLight,
                        height: 160,
                        title: r.name(context),
                        subtitle: jsPlaces(context, PassportCatalog.stampsIn(r.id).length),
                      ),
                    ),
                  ),
              ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _listingSheet(Listing l) => _open(ListingDetailScreen(
        listing: l,
        onSeeInPlan: () => _tab(RootTab.plan, const TripPlannerScreen()),
      ));
}

/// Places and activities of one category, shown inside Home.
class _CategoryResults extends StatelessWidget {
  const _CategoryResults({required this.category, required this.onShowAll});
  final DiscoverCategory category;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: DiscoverCatalogStore.instance,
        builder: (context, _) {
          final store = DiscoverCatalogStore.instance;
          if (!store.isLoaded) return DiscoverLoading(failed: store.hasFailed);
          final items = filterDiscover(store.items, category: category);
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: FadeOnChange(
              value: category,
              builder: (context, opacity) => FadeTransition(
                opacity: opacity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  DiscoverResultsHeader(count: items.length, category: category),
                  if (items.isEmpty) DiscoverEmpty(category: category, onShowAll: onShowAll),
                  for (final i in items) DiscoverCard(key: ValueKey(i.id), item: i),
                ]),
              ),
            ),
          );
        },
      );
}

class _SignedInHeader extends StatelessWidget {
  const _SignedInHeader({required this.name, required this.onProfile, required this.onBell});
  final String name;
  final VoidCallback onProfile, onBell;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Row(children: [
      JsLogoMark(size: 28, colorway: logoColorwayFor(context), semanticLabel: null),
      const SizedBox(width: 10),
      Semantics(button: true, label: context.tr('Account', 'الحساب'), child: InkWell(onTap: onProfile, customBorder: const CircleBorder(), child: JsAvatar(name))),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsLabel(context.tr('Marhaba, $name', 'مرحبا يا ${name == 'Explorer' ? 'مستكشف' : bidi(name)}'), role: JsText.title, maxLines: 1),
          JsLabel(context.tr('Where to today?', 'إلى أين اليوم؟'), role: JsText.bodyS, color: c.textTertiary),
        ]),
      ),
      JsIconButtonSquare(icon: Icons.notifications_none, label: context.tr('Notifications', 'الإشعارات'), onTap: onBell),
    ]);
  }
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader({required this.onSignIn});
  final VoidCallback onSignIn;
  @override
  Widget build(BuildContext context) => Row(children: [
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(fit: BoxFit.scaleDown, child: JsLogo(height: 30)),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 40)),
          onPressed: onSignIn,
          child: Text(context.tr('Sign in', 'تسجيل الدخول')),
        ),
      ]);
}

/// 44×44 bordered square icon button (Figma iconBtn).
class JsIconButtonSquare extends StatelessWidget {
  const JsIconButtonSquare({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JsRadius.pill), side: BorderSide(color: c.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: c.textPrimary, size: 22)),
        ),
      ),
    );
  }
}

class _NextTripCard extends StatelessWidget {
  const _NextTripCard({required this.plan, required this.onTap});
  final TripPlan plan;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final date = plan.date == null ? '' : jsDate(context, plan.date!);
    return JsCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        JsPhoto(JsImages.forPlace(plan.region ?? plan.title), width: 72, height: 72, radius: JsRadius.lg),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            JsLabel(bidi(plan.title), role: JsText.labelL, maxLines: 1),
            JsLabel('$date · ${context.tr(plan.people == 1 ? '1 person' : '${plan.people} people', arCount(plan.people, one: 'شخص واحد', two: 'شخصان', few: 'أشخاص', many: 'شخصًا'))}', role: JsText.bodyS, color: c.textSecondary),
            const SizedBox(height: 4),
            JsBadge(context.tr('${plan.items.length} stops planned', '${plan.items.length} محطات مخططة'), tone: JsTone.brand),
          ]),
        ),
        Icon(Icons.chevron_right, color: c.textTertiary),
      ]),
    );
  }
}

String _typeLabel(BuildContext context, ListingType t) => switch (t) {
      ListingType.groupTrip => context.tr('Group trip', 'رحلة جماعية'),
      ListingType.privateTour => context.tr('Private tour', 'جولة خاصة'),
      ListingType.experience => context.tr('Experience', 'تجربة'),
    };

class _FeaturedListing extends StatelessWidget {
  const _FeaturedListing({required this.listing, required this.onTap});
  final Listing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final next = listing.sessions.isEmpty ? null : listing.sessions.first;
    return JsCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JsPhoto(JsImages.forPlace(listing.town.nameEn), height: 170, radius: 0),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              JsBadge(_typeLabel(context, listing.type)),
              JsBadge(context.tr('Sample content', 'محتوى تجريبي'), tone: JsTone.warning),
            ]),
            const SizedBox(height: 8),
            JsLabel(listingText(context, listing.titleEn), role: JsText.title, maxLines: 2),
            const SizedBox(height: 6),
            if (next != null)
              JsIconLine(Icons.calendar_today_outlined,
                  '${jsShortDate(context, next.date)} · ${TimeOfDay(hour: next.startMinute ~/ 60, minute: next.startMinute % 60).format(context)}'),
            const SizedBox(height: 4),
            JsIconLine(Icons.place_outlined, context.tr(listing.town.nameEn, listing.town.nameAr)),
            const SizedBox(height: 8),
            Row(children: [
              JsAvatar(listing.providerName, size: 28),
              const SizedBox(width: 8),
              Expanded(child: JsLabel(listingText(context, listing.providerName), role: JsText.labelM, maxLines: 1)),
              // A sample organizer was never checked: no approval badge.
              if (listing.isDemo)
                JsBadge(context.tr('Sample · not checked', 'عيّنة · غير مُتحقَّق منها'), tone: JsTone.neutral)
              else if (listing.providerApproved)
                JsBadge(context.tr('Approved', 'معتمد'), tone: JsTone.success),
            ]),
            if (next != null) ...[
              const SizedBox(height: 10),
              JsLabel(context.tr('${next.seatsLeft} seats left', '${next.seatsLeft} مقاعد متبقية'), role: JsText.labelM, color: c.warning),
            ],
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(context.tr('per person · sample price', 'للشخص · سعر تجريبي'), role: JsText.bodyS, color: c.textTertiary),
                  JsLabel(jodText(context, listing.pricePerPersonJod.toStringAsFixed(0)), role: JsText.h3),
                ]),
              ),
              FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(72, 40)), onPressed: onTap, child: Text(context.tr('View', 'عرض'))),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _MiniListing extends StatelessWidget {
  const _MiniListing({required this.listing, required this.onTap});
  final Listing listing;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SizedBox(
      width: 200,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(JsRadius.xl),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsPhoto(JsImages.forPlace(listing.town.nameEn), height: 120),
          const SizedBox(height: 8),
          JsBadge(_typeLabel(context, listing.type)),
          const SizedBox(height: 6),
          JsLabel(listingText(context, listing.titleEn), role: JsText.labelL, maxLines: 2),
          JsLabel('${listingText(context, listing.providerName)} · ${context.tr(listing.town.nameEn, listing.town.nameAr)}', role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
          JsLabel('${jodText(context, listing.pricePerPersonJod.toStringAsFixed(0))} · ${context.tr('sample', 'تجريبي')}', role: JsText.labelM),
        ]),
      ),
    );
  }
}

class _PassportCard extends StatelessWidget {
  const _PassportCard({required this.store, required this.onTap});
  final PassportStore store;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return JsCard(
      onTap: onTap,
      color: c.oliveTint,
      borderColor: c.oliveTint,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.menu_book_outlined, color: c.textBrand),
          const SizedBox(width: 8),
          Expanded(child: JsLabel(context.tr('Your Jordan Passport', 'جوازك الأردني'), role: JsText.title)),
          Icon(Icons.chevron_right, color: c.textBrand),
        ]),
        const SizedBox(height: 4),
        JsLabel(
          store.count == 0
              ? context.tr('Start your passport — visit a place and verify it', 'ابدأ جوازك — زر مكانًا وتحقق من زيارتك')
              : context.tr('${store.count} of ${store.total} places · ${store.regionsStarted} regions started',
                  '${store.count} من ${store.total} مكانًا · ${store.regionsStarted} مناطق بدأت'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
        const SizedBox(height: 10),
        JsProgress(store.total == 0 ? 0 : store.count / store.total),
        const SizedBox(height: 8),
        JsLabel(context.tr('Places are free to collect — no booking needed.', 'الأماكن مجانية للجمع — بدون حجز.'), role: JsText.bodyS, color: c.textTertiary),
      ]),
    );
  }
}
