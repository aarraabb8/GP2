import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/brand/js_logo.dart';
import '../../../core/data/live_service.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../activities/data/activity_store.dart';
import '../../activities/screens/activity_screens.dart';
import '../../authentication/screens/login_screen.dart';
import '../../bookings/data/booking_store.dart';
import '../../bookings/models/booking.dart';
import '../../bookings/models/group_trip.dart';
import '../../bookings/screens/group_trips_screen.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../bookings/widgets/booking_widgets.dart' show jod, seatsShort;
import '../../cooks/data/cook_store.dart';
import '../../cooks/screens/cook_screens.dart';
import '../../experience_requests/data/experience_store.dart';
import '../../experience_requests/screens/traveller_screens.dart';
import '../../guides_providers/screens/guides_screen.dart';
import '../../guides_providers/screens/locals_screen.dart';
import '../../map/screens/explore_map_screen.dart';
import '../../missions/screens/offline_maps_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/data/passport_repository.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../../passport/screens/passport_screen.dart';
import '../../planner/plan_change.dart';
import '../../planner/screens/plan_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../rewards/data/rewards_store.dart';
import '../../rewards/screens/rewards_screens.dart' show PointsRewardsScreen;
import '../../rewards/widgets/reward_widgets.dart' show MenuRow, pointsText;
import '../../transport/screens/getting_there_screen.dart';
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
/// Header · search · category filter · your next trip · trips with locals ·
/// the four main features. Guests also get places to start with and a line
/// about the passport.
///
/// Choosing a category replaces the sections below the chips with matching
/// places and activities, on this page. "All" brings the sections back.
///
/// Trips come from approved guides via the backend. In a demo session they
/// are samples marked "Sample content"; otherwise an honest empty state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  DiscoverCategory? _category;

  /// Trips that can still be joined, soonest first.
  List<GroupTrip> _trips = const [];
  bool _loadingTrips = false, _reload = false;

  /// The last read of the trips failed and there is nothing older to show.
  bool _tripsFailed = false;
  int? _shellTab;

  /// Home stays alive in the shell: when it is shown again, new trips and
  /// answers from guides must appear without restarting the app.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = RootShellScope.maybeOf(context)?.index;
    if (_shellTab != null && _shellTab != tab && tab == RootTab.home.index) _refresh();
    _shellTab = tab;
  }

  Future<void> _refresh() {
    _loadServices();
    return Future.wait([BookingStore.instance.reload(), _loadTrips()]);
  }

  void _selectCategory(DiscoverCategory? c) {
    setState(() => _category = c);
    // The experience tiles sit further down: bring the chips into view.
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    BookingStore.instance.removeListener(_loadTrips);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    DiscoverCatalogStore.instance.ensureLoaded();
    TripPlanStore.instance.ensureLoaded();
    PassportStore.instance.ensureLoaded();
    PlanAllowance.instance.load();
    // A trip a guide publishes, or a seat that goes, shows here at once.
    if (DemoMode.isActive) BookingStore.instance.addListener(_loadTrips);
    // After this build: right after a sign-in the old Home still listens.
    Future.microtask(_loadTrips);
    _loadServices();
  }

  final _cooks = CookStore.instance;
  final _points = RewardsStore.instance;
  final _activities = ActivityStore.instance;

  /// Home does not wait for these: their parts appear when they answer.
  void _loadServices() {
    if (ServerCalls.source == null) return;
    _cooks.ensureLoaded();
    _points.ensureLoaded();
    _activities.ensureLoaded();
    ExperienceStore.instance.ensureLoaded();
  }

  /// Approved trips from the server. Sample trips are shown in the demo only.
  Future<void> _loadTrips() async {
    // Loading the store notifies this listener too: finish, then look again.
    if (_loadingTrips) {
      _reload = true;
      return;
    }
    _loadingTrips = true;
    do {
      _reload = false;
      await _readTrips();
    } while (_reload && mounted);
    _loadingTrips = false;
  }

  Future<void> _readTrips() async {
    try {
      final store = BookingStore.instance;
      final list = await store.groupTrips();
      if (!mounted) return;
      if (!(list.fromServer || DemoMode.isActive)) {
        setState(() => _tripsFailed = _trips.isEmpty && const {'offline', 'timeout', 'auth'}.contains(store.backendUnavailableReason));
        return;
      }
      final open = [for (final t in list.trips) if (t.start.isAfter(store.now()) && t.seatsLeft > 0) t]..sort((a, b) => a.start.compareTo(b.start));
      setState(() {
        _trips = open;
        _tripsFailed = false;
      });
    } on Object {
      if (mounted) setState(() => _tripsFailed = _trips.isEmpty);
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
      if (raw.isNotEmpty) return greetingName(raw);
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
    const gap = SizedBox(height: 24);
    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: const DiscoverNav(selected: 0),
      body: SafeArea(
        bottom: false,
        child: JsReadableWidth(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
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
                JsLabel(context.tr('See Jordan with its people', 'شوف الأردن مع أهله'), role: JsText.h1),
                const SizedBox(height: 14),
              ],
              JsSearchBar(
                hint: context.tr('Search places', 'ابحث عن مكان'),
                onTap: () => _open(const SearchScreen()),
                onFilter: () => _open(const ResultsScreen(openFiltersOnStart: true)),
              ),
              const SizedBox(height: 10),
              DiscoverCategoryBar(selected: _category, onSelected: _selectCategory),
              if (_category != null) _CategoryResults(category: _category!, onShowAll: () => _selectCategory(null)) else ...[
              ListenableBuilder(
                listenable: Listenable.merge([TripPlanStore.instance, BookingStore.instance]),
                builder: (context, _) {
                  final card = _nextTripCard();
                  if (card == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      JsSectionHeader(
                        title: context.tr('Your next trip', 'رحلتك القادمة'),
                        action: context.tr('My bookings', 'حجوزاتي'),
                        onAction: () => _tab(RootTab.trips, const MyTripsScreen()),
                      ),
                      card,
                    ]),
                  );
                },
              ),
              gap,
              ExperienceEntryCard(onTap: () => openExperienceRequests(context)),
              gap,
              JsSectionHeader(
                title: context.tr('Trips with locals', 'رحلات مع أهل البلد'),
                action: _trips.isEmpty ? null : context.tr('See all', 'عرض الكل'),
                onAction: () => _open(const GroupTripsScreen()),
              ),
              const SizedBox(height: 8),
              if (_trips.isEmpty && _tripsFailed)
                JsNotice(
                  tone: JsTone.warning,
                  icon: Icons.cloud_off_outlined,
                  title: context.tr('Couldn’t load the trips', 'تعذّر تحميل الرحلات'),
                  text: context.tr('Check your connection and try again.', 'تحقق من الاتصال وحاول مجددًا.'),
                  action: context.tr('Try again', 'حاول مجددًا'),
                  onAction: _refresh,
                )
              else if (_trips.isEmpty)
                JsNotice(
                  tone: JsTone.brand,
                  icon: Icons.groups_2_outlined,
                  title: context.tr('Local trips from approved guides and hosts will appear here', 'ستظهر هنا رحلات مرشدين ومضيفين معتمدين'),
                  action: context.tr('Plan your own trip meanwhile', 'خطّط رحلتك بنفسك حاليًا'),
                  onAction: () => _tab(RootTab.plan, const TripPlannerScreen()),
                )
              else ...[
                _FeaturedTrip(trip: _trips.first, onTap: () => _openTrip(_trips.first)),
                if (_trips.length > 1) ...[
                  const SizedBox(height: 12),
                  JsHScroll(height: 150 + MediaQuery.textScalerOf(context).scale(84), children: [
                    for (final t in _trips.skip(1).take(6)) _MiniTrip(trip: t, onTap: () => _openTrip(t)),
                  ]),
                ],
              ],
              ListenableBuilder(
                listenable: _activities,
                builder: (context, _) => !_activities.live || _activities.open.isEmpty
                    ? const SizedBox.shrink()
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        gap,
                        JsSectionHeader(
                          title: context.tr('Activities with local groups', 'فعاليات مع قروبات محلية'),
                          action: context.tr('See all', 'عرض الكل'),
                          onAction: () => _open(const ActivitiesScreen()),
                        ),
                        const SizedBox(height: 8),
                        for (final a in _activities.open.take(3)) Padding(padding: const EdgeInsets.only(bottom: 10), child: ActivityTile(activity: a)),
                      ]),
              ),
              gap,
              ListenableBuilder(listenable: Listenable.merge([_cooks, _points]), builder: (context, _) => _FeatureTiles(items: [
                (Icons.route_outlined, context.tr('Plan a trip', 'خطّط رحلة'), _planHint(context), () => _tab(RootTab.plan, const TripPlannerScreen())),
                (Icons.directions_bus_outlined, context.tr('Getting there', 'كيف أوصل'), context.tr('Compare ways and prices', 'قارن الطرق والأسعار'), () => _open(const GettingThereScreen())),
                (Icons.map_outlined, context.tr('Offline maps', 'خرائط بدون نت'), context.tr('Use them with no signal', 'استخدمها بدون شبكة'), () => _open(const OfflineMapsScreen())),
                (
                  Icons.groups_2_outlined,
                  context.tr('Locals', 'أهل البلد'),
                  DemoMode.isActive ? context.tr('Guides and home cooks', 'مرشدين وطبخ بيتي') : context.tr('Local guides', 'المرشدون المحليون'),
                  () => _open(DemoMode.isActive ? const LocalsScreen() : const GuidesScreen())
                ),
                (Icons.hiking, context.tr('Activities', 'الفعاليات'), context.tr('Hikes, trails, camping', 'هايكنج ومسيرات وتخييم'), () => _open(const ActivitiesScreen())),
                // Without their server side these open with samples and say so.
                if (!DemoMode.isActive) ...[
                  (
                    Icons.soup_kitchen_outlined,
                    context.tr('Home cooks', 'طبخ بيتي'),
                    _cooks.phase == ServicePhase.preview ? context.tr('Not active yet', 'لسا مش مفعّل') : context.tr('Jordanian food, delivered', 'أكل أردني بيوصلك'),
                    () => _open(const HomeCooksScreen())
                  ),
                  (
                    Icons.card_giftcard_outlined,
                    context.tr('Points and rewards', 'النقاط والمكافآت'),
                    _points.phase == ServicePhase.preview
                        ? context.tr('Not active yet', 'لسا مش مفعّلة')
                        : _points.available
                            ? pointsText(context, _points.balance)
                            : context.tr('From trips you finished', 'من رحلاتك المكتملة'),
                    () => _open(const PointsRewardsScreen())
                  ),
                ],
              ])),
              if (!signedIn) ...[
                gap,
                JsSectionHeader(
                  title: context.tr('Places to start with', 'أماكن تبدأ فيها'),
                  action: context.tr('All places', 'كل الأماكن'),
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
                gap,
                MenuRow(
                  icon: Icons.menu_book_outlined,
                  title: context.tr('Collect a Jordan Passport', 'اجمع جواز الأردن'),
                  subtitle: context.tr('Visit a place, get its stamp', 'زور مكان وخذ ختمه'),
                  onTap: () => _tab(RootTab.passport, const PassportScreen()),
                ),
              ],
              ],
            ],
          ),
          ),
        ),
      ),
    );
  }

  void _openTrip(GroupTrip t) => _open(GroupTripDetailScreen(trip: t, store: BookingStore.instance));

  String _planHint(BuildContext context) => !PlanAllowance.instance.limited
      ? context.tr('Day by day, on your dates', 'يوم بيوم، حسب تواريخك')
      : PlanAllowance.instance.planIsFree
          ? context.tr('1 free plan today', 'خطة مجانية اليوم')
          : context.tr('Day by day, on your dates', 'يوم بيوم، حسب تواريخك');

  /// The next confirmed trip, or else the next plan with a date.
  Widget? _nextTripCard() {
    final store = BookingStore.instance;
    final booked = [
      for (final b in store.bookings)
        if (b.status == BookingStatus.confirmed && b.cancellation == null && b.start.isAfter(store.now())) b,
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (booked.isNotEmpty) {
      final b = booked.first;
      return BookingTile(booking: b, onTap: () => _open(BookingDetailScreen(bookingId: b.id, store: store)));
    }
    final plan = _nextTrip(TripPlanStore.instance.plans);
    return plan == null ? null : _NextTripCard(plan: plan, onTap: () => _open(TripDetailsScreen(planId: plan.id)));
  }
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
                  DiscoverResultsHeader(items: items, category: category),
                  if (items.isEmpty) DiscoverEmpty(category: category, onShowAll: onShowAll),
                  for (final i in items) DiscoverCard(key: ValueKey(i.id), item: i),
                ]),
              ),
            ),
          );
        },
      );
}

/// The name to greet someone with. "Umm Rakan" and "Abd Allah" are one name.
String greetingName(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  const joined = {'umm', 'um', 'abu', 'abd', 'أم', 'ام', 'أبو', 'ابو', 'عبد'};
  return words.length > 1 && joined.contains(words.first.toLowerCase()) ? '${words[0]} ${words[1]}' : words.first;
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

/// The first trip, large (Figma V5 · H1).
class _FeaturedTrip extends StatelessWidget {
  const _FeaturedTrip({required this.trip, required this.onTap});
  final GroupTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final t = trip;
    final guide = listingText(context, t.guideName);
    return JsCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        JsPhoto(t.image ?? JsImages.forPlace(t.destinationEn), height: 170, radius: 0),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, runSpacing: 6, children: [
              JsBadge(t.kind == null ? context.tr('Group trip', 'رحلة جماعية') : context.tr(t.kind!.nameEn, t.kind!.nameAr)),
              if (t.isSample) JsBadge(context.tr('Sample content', 'محتوى تجريبي'), tone: JsTone.warning),
            ]),
            const SizedBox(height: 8),
            JsLabel(context.tr(t.titleEn, t.titleAr), role: JsText.title, maxLines: 2),
            const SizedBox(height: 6),
            JsIconLine(
              Icons.calendar_today_outlined,
              '${jsDate(context, t.start, time: true)} · ${seatsShort(context, t)}',
            ),
            if (t.foodEn != null) ...[
              const SizedBox(height: 4),
              JsIconLine(Icons.restaurant_outlined, context.tr(t.foodEn!, t.foodAr)),
            ],
            const SizedBox(height: 10),
            Row(children: [
              JsAvatar(guide, size: 32),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(guide, role: JsText.labelM, maxLines: 1),
                  JsLabel(context.tr('${jod(context, t.pricePerSeat)} per person', '${jod(context, t.pricePerSeat)} للشخص'), role: JsText.labelL, color: c.textAccent),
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

class _MiniTrip extends StatelessWidget {
  const _MiniTrip({required this.trip, required this.onTap});
  final GroupTrip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = trip;
    final line = [
      if (t.kind != null) context.tr(t.kind!.nameEn, t.kind!.nameAr),
      if (t.foodEn != null) context.tr(t.foodEn!, t.foodAr),
    ].join(' · ');
    return SizedBox(
      width: 200,
      // The press effect covers the card only, not the free room under it.
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(JsRadius.xl),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          JsPhoto(t.image ?? JsImages.forPlace(t.destinationEn), height: 120, width: 200),
          const SizedBox(height: 8),
          JsLabel(context.tr(t.titleEn, t.titleAr), role: JsText.labelL, maxLines: 2),
          if (line.isNotEmpty) JsLabel(line, role: JsText.bodyS, color: context.js.textSecondary, maxLines: 1),
          JsLabel('${jod(context, t.pricePerSeat)}${t.isSample ? ' · ${context.tr('sample', 'تجريبي')}' : ''}', role: JsText.labelM, maxLines: 1),
        ]),
        ),
      ),
    );
  }
}

/// The main features, two in a row.
class _FeatureTiles extends StatelessWidget {
  const _FeatureTiles({required this.items});
  final List<(IconData, String, String, VoidCallback)> items;

  Widget _tile(BuildContext context, (IconData, String, String, VoidCallback) item) {
    final (icon, title, text, onTap) = item;
    final c = context.js;
    return JsCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: c.textBrand),
        const SizedBox(height: 10),
        JsLabel(title, role: JsText.title),
        JsLabel(text, role: JsText.bodyS, color: c.textSecondary),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < items.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _tile(context, items[i])),
              if (i + 1 < items.length) ...[
                const SizedBox(width: 12),
                Expanded(child: _tile(context, items[i + 1])),
              ],
            ]),
          ),
        ],
      ]);
}
