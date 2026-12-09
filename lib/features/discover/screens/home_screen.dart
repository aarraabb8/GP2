import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/brand/js_logo.dart';
import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_back_button.dart';
import '../../../core/widgets/js_components.dart';
import '../../explore/places_explore_screen.dart';
import '../../planner/screens/plan_screen.dart';
import '../../planner/widgets/local_trips_strip.dart';
import '../../authentication/screens/onboarding_storage.dart';
import '../../experiences/screens/experiences_screen.dart';
import '../../guides_providers/screens/guides_screen.dart';
import '../../guides_providers/screens/packages_screen.dart';
import '../../hidden_gems/screens/hidden_gems_screen.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../passport/data/passport_catalog.dart';
import '../../passport/data/passport_repository.dart';
import '../../passport/screens/passport_detail_screens.dart';
import '../../passport/screens/passport_screen.dart';
import '../../passport/widgets/passport_widgets.dart';
import '../../profile/screens/profile_screen.dart';
import '../../trips/data/trip_plan_store.dart';
import '../../trips/models/trip_plan.dart';
import '../../trips/screens/trip_details_screen.dart';
import '../models/place_data.dart';
import '../widgets/discover_widgets.dart';
import 'place_details_screen.dart';
import 'results_screen.dart';
import 'search_screen.dart';
import '../../guides_providers/widgets/local_services_grid.dart';
import '../../bookings/screens/group_trips_screen.dart';
import '../../bookings/screens/private_guide_screen.dart';
import '../../emergency/emergency_screen.dart';

/// Home V2 — passport-first (Figma page 11, H1/H2).
///
/// Order: compact header · Digital Passport preview · search + suggestion
/// chips · continue your journey · four Explore shortcuts · two curated
/// picks. Search stays in the first viewport at every supported size.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> selectedInterests = [];
  bool loadingInterests = true;
  final Set<String> _dismissed = {};

  @override
  void initState() {
    super.initState();
    loadInterests();
    TripPlanStore.instance.ensureLoaded();
    PassportStore.instance.ensureLoaded();
  }

  Future<void> loadInterests() async {
    // Real Supabase user, or the local demo id while demo mode is active.
    final userId = DemoMode.onboardingUserId();
    if (userId == null) {
      if (!mounted) return;
      setState(() {
        selectedInterests = [];
        loadingInterests = false;
      });
      return;
    }
    try {
      final interests = await OnboardingStorage.getInterests(userId);
      if (!mounted) return;
      setState(() {
        selectedInterests = interests;
        loadingInterests = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        selectedInterests = [];
        loadingInterests = false;
      });
    }
  }

  String getUserName() {
    if (DemoMode.isActive) return 'Explorer';
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return 'Explorer';
    final metadata = user.userMetadata ?? {};
    final rawName = metadata['first_name'] ??
        metadata['full_name'] ??
        metadata['name'] ??
        metadata['username'];
    final name = rawName?.toString().trim() ?? '';
    if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
    final email = user.email?.trim() ?? '';
    if (email.isNotEmpty) return email.split('@').first;
    return 'Explorer';
  }

  void open(Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  /// Switches to a root tab when inside the shell, otherwise pushes it.
  void openTab(RootTab tab, Widget fallback) {
    final shell = RootShellScope.maybeOf(context);
    if (shell != null) {
      shell.select(tab.index);
    } else {
      open(fallback);
    }
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    if (context.isRtl) {
      return hour < 12 ? 'صباح الخير يا $name' : 'مساء الخير يا $name';
    }
    final part = hour < 12
        ? 'morning'
        : hour < 18
            ? 'afternoon'
            : 'evening';
    return 'Good $part, $name';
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
    final compact = MediaQuery.sizeOf(context).height < 700;
    final gap = compact ? 14.0 : 20.0;
    final picks = loadingInterests
        ? const <PlaceData>[]
        : recommendedPlaces(selectedInterests).where((p) => !_dismissed.contains(p.id)).take(2).toList();

    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: const DiscoverNav(selected: 0),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, compact ? 8 : 12, 20, 32),
          children: [
            // 1 · compact header
            _Header(
              greeting: _greeting(getUserName()),
              subtitle: context.tr('Where to today?', 'إلى أين اليوم؟'),
              onBell: () => open(const NotificationsScreen()),
              onSos: () => open(const EmergencyScreen()),
              onProfile: () => open(const ProfileScreen()),
            ),
            SizedBox(height: gap - 4),
            // 2 · Digital Passport — the signature element, kept compact
            ListenableBuilder(
              listenable: PassportStore.instance,
              builder: (context, _) => PassportPreviewCard(
                store: PassportStore.instance,
                onTap: () => openTab(RootTab.passport, const PassportScreen()),
              ),
            ),
            SizedBox(height: gap),
            // 3 · search
            JsSearchBar(
              hint: context.tr('Places, experiences, guides…', 'أماكن، تجارب، مرشدون…'),
              onTap: () => open(const SearchScreen()),
            ),
            const SizedBox(height: 10),
            _SuggestionChips(items: [
              (context.tr('Petra', 'البترا'), () => _openPlace('petra')),
              (context.tr('Wadi Rum', 'وادي رم'), () => _openPlace('rum')),
              (context.tr('Experiences', 'التجارب'), () => open(const ExperiencesScreen())),
              (context.tr('Local guides', 'مرشدون محليون'), () => open(const GuidesScreen())),
              (context.tr('Packages', 'الباقات'), () => open(const PackagesScreen())),
            ]),
            SizedBox(height: gap),
            // 3b · local trips & experiences first (V4 local-first; DEMO in demo mode)
            const LocalTripsStrip(),
            SizedBox(height: gap),
            // 4 · continue your journey — never an empty trip card
            JsSectionHeader(title: context.tr('Continue your journey', 'تابع رحلتك')),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: Listenable.merge([TripPlanStore.instance, PassportStore.instance]),
              builder: (context, _) => _continueCard(context),
            ),
            SizedBox(height: gap + 4),
            // 5 · meet local Jordan — the people behind the trip
            JsSectionHeader(title: context.tr('Meet local Jordan', 'تعرّف على أهل الأردن')),
            const SizedBox(height: 10),
            const LocalServicesGrid(),
            SizedBox(height: gap + 4),
            // 6 · explore Jordan — four shortcuts
            JsSectionHeader(title: context.tr('Explore Jordan', 'استكشف الأردن')),
            const SizedBox(height: 10),
            // Photographic categories (Figma V3 H1). Hidden Gems takes the
            // Dead Sea's old category slot; the Dead Sea stays a destination.
            _Shortcuts(items: [
              (context.tr('Hidden Gems', 'الجواهر الخفية'), context.tr('Untold stories of Jordan', 'حكايات الأردن غير المروية'),
                  'assets/images/redesign/salt_courtyard.jpg', () => open(const HiddenGemsScreen()), false),
              (context.tr('Culture & heritage', 'الثقافة والتراث'), context.tr('Petra, Jerash & more', 'البترا وجرش والمزيد'),
                  'assets/images/discover/petra_siq.png', () => open(const ResultsScreen(query: 'Culture')), false),
              (context.tr('Camping & desert', 'التخييم والصحراء'), context.tr('Nights under the stars', 'ليالٍ تحت النجوم'),
                  'assets/images/discover/wadi_rum_camp.png', () => open(const ResultsScreen(query: 'Camping')), false),
              (context.tr('Hiking & nature', 'المشي والطبيعة'), context.tr('Trails and reserves', 'مسارات ومحميات'),
                  'assets/images/discover/dana_village.png', () => open(const ResultsScreen(query: 'Hiking')), false),
              (context.tr('Experiences', 'التجارب'), context.tr('Food, craft, nature', 'طعام وحِرف وطبيعة'),
                  'assets/images/discover/jordan_food.png', () => open(const ExperiencesScreen()), false),
              (context.tr('Destinations', 'الوجهات'), context.tr('Regions & places', 'مناطق وأماكن'),
                  'assets/images/redesign/amman_limestone.jpg', () => openTab(RootTab.explore, const PlacesExploreScreen()), false),
              (context.tr('AI Trip Planner', 'مخطِّط الرحلات الذكي'), context.tr('A day-by-day plan in a minute', 'خطة يومية في دقيقة'),
                  'assets/images/discover/wadi_rum_dunes.png', () => openTab(RootTab.plan, const TripPlannerScreen()), true),
            ]),
            SizedBox(height: gap + 4),
            // Two booking models (Figma V3 H1): organized group trips and a
            // private guide on your own date.
            JsSectionHeader(
              title: context.tr('Group trips', 'رحلات جماعية'),
              action: context.tr('See all', 'عرض الكل'),
              onAction: () => open(const GroupTripsScreen()),
            ),
            const SizedBox(height: 10),
            _BookingCard(
              icon: Icons.groups_outlined,
              title: context.tr('Organized group trips', 'رحلات جماعية منظَّمة'),
              body: context.tr('Scheduled trips with local guides. Book a seat and see who it suits.',
                  'رحلات مجدولة مع مرشدين محليين. احجز مقعدًا واعرف لمن تناسب.'),
              onTap: () => open(const GroupTripsScreen()),
            ),
            const SizedBox(height: 10),
            _BookingCard(
              icon: Icons.person_pin_circle_outlined,
              title: context.tr('Prefer your own date?', 'تفضّل موعدًا خاصًا بك؟'),
              body: context.tr('Book a private local guide — guide fee from JOD 20.', 'احجز مرشدًا محليًا خاصًا — أجرة المرشد تبدأ من 20 د.أ.'),
              onTap: () => open(const PrivateGuideScreen()),
            ),
            if (picks.isNotEmpty) ...[
              SizedBox(height: gap + 4),
              // 6 · curated — two picks with a visible reason, dismissible
              JsSectionHeader(title: context.tr('Picked for you', 'مختارة لك')),
              const SizedBox(height: 10),
              SizedBox(
                height: 214,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final p in picks)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: _PickCard(
                          place: p,
                          reason: selectedInterests.isEmpty
                              ? context.tr('Popular this week', 'رائج هذا الأسبوع')
                              : context.tr('Because you like ${selectedInterests.first}', 'لأنك تحب ${selectedInterests.first}'),
                          onOpen: () => open(PlaceDetailsScreen(place: p)),
                          onDismiss: () => setState(() => _dismissed.add(p.id)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openPlace(String id) {
    final p = placeById(id);
    if (p != null) open(PlaceDetailsScreen(place: p));
  }

  Widget _continueCard(BuildContext context) {
    final trip = _nextTrip(TripPlanStore.instance.plans);
    if (trip != null) {
      final days = trip.date!.difference(DateUtils.dateOnly(DateTime.now())).inDays;
      final when = switch (days) {
        0 => context.tr('TODAY', 'اليوم'),
        1 => context.tr('TOMORROW', 'غدًا'),
        _ => context.tr('IN $days DAYS', 'بعد $days يوماً'),
      };
      return _JourneyCard(
        icon: Icons.calendar_today_outlined,
        kicker: '$when · ${trip.people} ${context.tr(trip.people == 1 ? 'person' : 'people', 'أشخاص')}',
        title: trip.title,
        subtitle: context.tr('${trip.items.length} stops planned', '${trip.items.length} محطات مخطَّطة'),
        onTap: () => open(TripDetailsScreen(planId: trip.id)),
      );
    }
    final store = PassportStore.instance;
    final next = store.nextMilestone;
    if (next != null) {
      final stamp = PassportCatalog.stampsIn(next.region.id).firstWhere((s) => !store.isCollected(s.id));
      return _JourneyCard(
        icon: Icons.approval_outlined,
        kicker: context.tr('NEXT STAMP', 'الختم التالي'),
        title: stamp.name(context),
        subtitle: context.tr('Completes ${next.region.nameEn} when you visit.', 'يكمل ${next.region.nameAr} عند زيارته.'),
        onTap: () => open(StampDetailScreen(stampId: stamp.id)),
      );
    }
    return _JourneyCard(
      icon: Icons.auto_awesome,
      kicker: context.tr('START HERE', 'ابدأ من هنا'),
      title: context.tr('Plan your first trip', 'خطّط رحلتك الأولى'),
      subtitle: context.tr('Tell the planner your dates and interests.', 'أخبر المخطِّط بمواعيدك واهتماماتك.'),
      onTap: () => openTab(RootTab.plan, const TripPlannerScreen()),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.greeting, required this.subtitle, required this.onBell, required this.onProfile, required this.onSos});

  final String greeting;
  final String subtitle;
  final VoidCallback onBell;
  final VoidCallback onProfile;
  final VoidCallback onSos;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Row(
      children: [
        JsLogoMark(size: 36, colorway: logoColorwayFor(context)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JsLabel(greeting, role: JsText.title, maxLines: 2),
              JsLabel(subtitle, role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
            ],
          ),
        ),
        const SizedBox(width: 8),
        JsIconTile(icon: Icons.sos_outlined, label: context.tr('Emergency', 'الطوارئ'), onTap: onSos),
        const SizedBox(width: 8),
        JsIconTile(icon: Icons.notifications_none_outlined, label: context.tr('Notifications', 'الإشعارات'), badge: true, onTap: onBell),
        const SizedBox(width: 8),
        JsIconTile(icon: Icons.person_outline, label: context.tr('Profile', 'حسابي'), onTap: onProfile),
      ],
    );
  }
}

class _SuggestionChips extends StatelessWidget {
  const _SuggestionChips({required this.items});
  final List<(String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => ActionChip(
          label: Text(items[i].$1),
          onPressed: items[i].$2,
          labelStyle: JsType.of(context, JsText.labelM, color: c.textSecondary),
          backgroundColor: c.surface,
          side: BorderSide(color: c.border),
          shape: const StadiumBorder(),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({required this.icon, required this.kicker, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String kicker, title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 10, 12),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: c.textBrand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(kicker, role: JsText.caps, color: c.textAccent, maxLines: 1),
                JsLabel(title, role: JsText.title, maxLines: 1),
                JsLabel(subtitle, role: JsText.bodyS, color: c.textSecondary, maxLines: 1),
              ]),
            ),
            JsForwardIcon(color: c.textTertiary),
          ]),
        ),
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.items});
  final List<(String, String, String, VoidCallback, bool)> items;

  @override
  Widget build(BuildContext context) {
    Widget tile((String, String, String, VoidCallback, bool) it) {
      final (title, sub, image, onTap, brand) = it;
      return Semantics(
        button: true,
        label: '$title. $sub',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 128,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(image, fit: BoxFit.cover, excludeFromSemantics: true),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, (brand ? JsColors.olive : Colors.black).withValues(alpha: 0.78)],
                  ),
                ),
              ),
              if (brand)
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: JsColors.brass, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.auto_awesome, size: 16, color: JsColors.basalt),
                  ),
                ),
              PositionedDirectional(
                start: 12,
                end: 12,
                bottom: 10,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  JsLabel(title, role: JsText.title, color: Colors.white, maxLines: 2),
                  JsLabel(sub, role: JsText.bodyS, color: Colors.white.withValues(alpha: 0.88), maxLines: 1),
                ]),
              ),
              Material(type: MaterialType.transparency, child: InkWell(onTap: onTap)),
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      for (var i = 0; i < items.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 12),
        if (i + 1 < items.length)
          Row(children: [
            Expanded(child: tile(items[i])),
            const SizedBox(width: 12),
            Expanded(child: tile(items[i + 1])),
          ])
        else
          tile(items[i]),
      ],
    ]);
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.icon, required this.title, required this.body, required this.onTap});
  final IconData icon;
  final String title, body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: c.textBrand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(title, role: JsText.title),
                JsLabel(body, role: JsText.bodyS, color: c.textSecondary),
              ]),
            ),
            JsForwardIcon(color: c.textSecondary),
          ]),
        ),
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.place, required this.reason, required this.onOpen, required this.onDismiss});
  final PlaceData place;
  final String reason;
  final VoidCallback onOpen, onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return SizedBox(
      width: 240,
      child: Material(
        color: c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.border)),
        child: InkWell(
          onTap: onOpen,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              placePhoto(place.image, width: 240, height: 124),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: Material(
                  color: Colors.black.withValues(alpha: 0.38),
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: context.tr('Not interested', 'غير مهتم'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 16, color: Colors.white),
                    onPressed: onDismiss,
                  ),
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                JsLabel(place.name, role: JsText.title, maxLines: 1),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.auto_awesome, size: 14, color: c.textAccent),
                  const SizedBox(width: 6),
                  Expanded(child: JsLabel(reason, role: JsText.bodyS, color: c.textSecondary, maxLines: 1)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
