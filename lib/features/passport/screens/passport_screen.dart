import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo/demo_mode.dart';
import '../../../core/navigation/root_shell.dart';
import '../../../core/theme/js_colors.dart';
import '../../../core/theme/js_typography.dart';
import '../../../core/widgets/js_components.dart';
import '../../discover/widgets/discover_widgets.dart';
import '../../../core/widgets/v5_kit.dart';
import '../../hidden_gems/screens/hidden_gems_screen.dart';
import '../../missions/screens/trip_history_screen.dart';
import '../../rewards/data/rewards_store.dart';
import '../../rewards/models/reward.dart';
import '../../rewards/screens/rewards_screens.dart';
import '../../rewards/widgets/reward_widgets.dart';
import '../data/experience_store.dart';
import '../data/passport_catalog.dart';
import '../data/passport_repository.dart';
import '../widgets/passport_widgets.dart';
import 'experience_screens.dart';
import 'passport_detail_screens.dart';
import 'progress_screens.dart';
import '../progress/passport_progress.dart';

/// Display name for the passport cover.
String passportHolderName([BuildContext? context]) {
  if (DemoMode.isActive) return context == null ? 'Demo explorer' : context.tr('Demo explorer', 'مستكشف تجريبي');
  if (kDemoOnlyBuild) return context == null ? 'Traveller' : context.tr('Traveller', 'مسافر');
  final user = Supabase.instance.client.auth.currentUser;
  final meta = user?.userMetadata ?? const {};
  final full = '${meta['first_name'] ?? ''} ${meta['last_name'] ?? ''}'.trim();
  if (full.isNotEmpty) return full;
  final email = user?.email ?? '';
  return email.isNotEmpty ? email.split('@').first : (context == null ? 'Traveller' : context.tr('Traveller', 'مسافر'));
}

/// "Your points", right under the cover (Figma V5 · P1).
class _PointsCard extends StatelessWidget {
  const _PointsCard({required this.store, required this.onOpen});
  final RewardsStore store;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final p = store.level;
    final next = p.next;
    return JsCard(
      onTap: onOpen,
      borderColor: c.borderBrass,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: JsLabel(context.tr('Your points', 'نقاطك'), role: JsText.title)),
          LevelPill(level: p.level),
        ]),
        JsLabel(pointsText(context, store.balance), role: JsText.h1),
        const SizedBox(height: 10),
        JsProgress(p.fraction, color: c.accent),
        const SizedBox(height: 8),
        JsLabel(
          next == null
              ? context.tr('Highest level reached', 'وصلت أعلى مستوى')
              : context.tr('${p.toNext} more to ${next.nameEn}', 'باقي ${pointsText(context, p.toNext)} لل${next.nameAr}'),
          role: JsText.bodyS,
          color: c.textSecondary,
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onOpen, child: Text(context.tr('Open points and rewards', 'افتح النقاط والمكافآت'))),
      ]),
    );
  }
}

/// Passport tab (Figma P1 returning / P7 empty).
class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});

  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  final store = PassportStore.instance;

  @override
  void initState() {
    super.initState();
    RewardsStore.instance.ensureLoaded();
    store.ensureLoaded().then((_) {
      if (mounted) ProgressCelebrations.check(context, store);
    });
  }

  /// The places themselves are in the Explore tab.
  void _findDestination() {
    final shell = RootShellScope.maybeOf(context);
    shell == null ? _open(const HiddenGemsScreen()) : shell.select(RootTab.explore.index);
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  List<Widget> _progressBlock(ProgressSnapshot snap, int pending) => [
        // With points on, the points card right under the cover shows this.
        if (!RewardsStore.instance.isLoaded) ...[
          const SizedBox(height: 16),
          LevelCard(progress: currentLevel(store), pendingPoints: snap.pendingPoints),
        ],
        if (pending > 0) ...[
          const SizedBox(height: 10),
          PendingVisitsStrip(count: pending),
        ],
        // Documenting an experience has no server side.
        if (RewardsStore.instance.isLoaded && !RewardsStore.instance.live) ...[
          const SizedBox(height: 14),
          MenuRow(
            icon: Icons.add_a_photo_outlined,
            title: context.tr('Document an experience', 'وثّق تجربتك'),
            subtitle: context.tr(
              '${ExperienceStore.instance.records.length} in your list',
              arCount(ExperienceStore.instance.records.length, one: 'تجربة واحدة بقائمتك', two: 'تجربتان بقائمتك', few: 'تجارب بقائمتك', many: 'تجربة بقائمتك'),
            ),
            onTap: () => _open(const MyExperiencesScreen()),
          ),
          const SizedBox(height: 10),
          MenuRow(
            icon: Icons.photo_library_outlined,
            title: context.tr('Trip history and private photos', 'سجل الرحلات والصور الخاصة'),
            subtitle: context.tr('Only you see them', 'بس أنت بتشوفها'),
            onTap: () => _open(const TripHistoryScreen()),
          ),
        ],
        const SizedBox(height: 10),
        NextStepCard(store: store, snapshot: snap),
      ];

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Scaffold(
      backgroundColor: c.canvas,
      bottomNavigationBar: const DiscoverNav(selected: 2),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([store, RewardsStore.instance, ExperienceStore.instance]),
          builder: (context, _) {
            final empty = store.count == 0;
            final ach = store.achievements;
            final snap = store.progressSnapshot;
            final pending = store.pendingStampIds.length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      JsLabel(context.tr('My stamps', 'أختام جوازي'), role: JsText.h1),
                      JsLabel(context.tr('Every stamp is a place you really visited.', 'كل ختم مكانٌ زرته فعلاً.'),
                          role: JsText.bodyS, color: c.textSecondary),
                    ]),
                  ),
                  JsIconTile(
                    icon: Icons.history,
                    label: context.tr('Visit history', 'سجل الزيارات'),
                    onTap: () => _open(const VisitHistoryScreen()),
                  ),
                ]),
                const SizedBox(height: 16),
                PassportCover(
                  holder: passportHolderName(context),
                  store: store,
                  level: RewardsStore.instance.isLoaded ? RewardsStore.instance.level.level : null,
                  petraCover: RewardsStore.instance.owns(RewardCatalog.petraCoverId),
                ),
                if (RewardsStore.instance.isLoaded) ...[
                  const SizedBox(height: 14),
                  _PointsCard(store: RewardsStore.instance, onOpen: () => _open(const PointsRewardsScreen())),
                ],
                if (!empty && !RewardsStore.instance.available) ...[
                  const SizedBox(height: 14),
                  MenuRow(
                    icon: Icons.card_giftcard_outlined,
                    title: context.tr('Points and rewards', 'النقاط والمكافآت'),
                    subtitle: RewardsStore.instance.live
                        ? context.tr('Sign in to see your balance', 'سجّل دخولك عشان تشوف رصيدك')
                        : context.tr('Not active yet. See how it will work', 'لسا مش مفعّلة. شوف كيف رح تشتغل'),
                    onTap: () => _open(const PointsRewardsScreen()),
                  ),
                ],
                if (!store.canVerify) ...[
                  const SizedBox(height: 12),
                  _Notice(
                    icon: Icons.info_outline,
                    text: context.tr(
                      'Sign in to collect stamps. You can explore every region and see how each stamp is earned without an account.',
                      'سجّل الدخول لجمع الأختام. يمكنك دون حساب استكشاف كل المناطق ومعرفة طريقة جمع كل ختم.',
                    ),
                  ),
                ],
                if (store.loadFailed) ...[
                  const SizedBox(height: 12),
                  _Notice(
                    icon: Icons.cloud_off_outlined,
                    text: context.tr(
                      'Your stamps could not be loaded. Check your connection and open this page again.',
                      'تعذّر تحميل أختامك. تحقق من الاتصال وافتح هذه الصفحة مجددًا.',
                    ),
                  ),
                ],
                // PX1: level, pending visits and one next step. A first-time
                // traveller sees "your first stamp" first, then the level card.
                if (!empty && store.showsProgress) ..._progressBlock(snap, pending),
                if (empty) ...[
                  const SizedBox(height: 24),
                  _EmptyPassport(onFind: _findDestination),
                  if (!RewardsStore.instance.available) ...[
                    const SizedBox(height: 14),
                    MenuRow(
                      icon: Icons.card_giftcard_outlined,
                      title: context.tr('Points and rewards', 'النقاط والمكافآت'),
                      subtitle: RewardsStore.instance.live
                        ? context.tr('Sign in to see your balance', 'سجّل دخولك عشان تشوف رصيدك')
                        : context.tr('Not active yet. See how it will work', 'لسا مش مفعّلة. شوف كيف رح تشتغل'),
                      onTap: () => _open(const PointsRewardsScreen()),
                    ),
                  ],
                  if (store.canUseDemoTools) ...[
                    const SizedBox(height: 16),
                    const DemoProgressTools(),
                  ],
                  if (store.showsProgress) ..._progressBlock(snap, pending),
                ] else ...[
                  const SizedBox(height: 24),
                  JsSectionHeader(
                    title: context.tr('Latest stamps', 'أحدث الأختام'),
                    action: context.tr('Visit history', 'سجل الزيارات'),
                    onAction: () => _open(const VisitHistoryScreen()),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 184,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final s in store.collected.take(6))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 12, top: 6),
                            child: PassportStampView(
                              stamp: PassportCatalog.stamp(s.stampId)!,
                              collected: s,
                              onTap: () => _open(StampDetailScreen(stampId: s.stampId)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                JsSectionHeader(
                  title: context.tr('Regions', 'المناطق'),
                  action: context.tr('${PassportCatalog.regions.length} collections', '${PassportCatalog.regions.length} مجموعات'),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final r in PassportCatalog.regions)
                        SizedBox(
                          width: w,
                          child: RegionCard(
                            region: r,
                            store: store,
                            onTap: () => _open(RegionScreen(regionId: r.id)),
                          ),
                        ),
                    ],
                  );
                }),
                if (store.showsProgress) ...[
                const SizedBox(height: 24),
                JsSectionHeader(
                  title: context.tr('Challenges', 'التحديات'),
                  action: context.tr('All challenges', 'كل التحديات'),
                  onAction: () => _open(const ChallengesScreen()),
                ),
                const SizedBox(height: 8),
                if (snap.activeChallenges.isEmpty)
                  JsLabel(
                    context.tr('All current challenges completed. New ones will appear here.', 'أكملت كل التحديات الحالية. ستظهر الجديدة هنا.'),
                    role: JsText.bodyS,
                    color: c.textSecondary,
                  ),
                for (final p in snap.activeChallenges.take(2))
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: ChallengeTile(progress: p)),
                ],
                const SizedBox(height: 14),
                JsSectionHeader(
                  title: context.tr('Achievements', 'الإنجازات'),
                  action: context.tr('See all', 'عرض الكل'),
                  onAction: () => _open(const AchievementsScreen()),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  for (final a in (ach.where((x) => x.earned).followedBy(ach.where((x) => !x.earned))).take(3))
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showAchievementDetail(context, a),
                        child: Column(children: [
                        AchievementSeal(progress: a),
                        const SizedBox(height: 6),
                        JsLabel(a.achievement.name(context), role: JsText.labelM, maxLines: 2, align: TextAlign.center),
                        JsLabel(
                          a.earned
                              ? context.tr('Earned', 'نِلته')
                              : '${a.value.clamp(0, a.achievement.threshold)} / ${a.achievement.threshold}',
                          role: JsText.bodyS,
                          color: c.textTertiary,
                        ),
                      ]),
                      ),
                    ),
                ]),
                const SizedBox(height: 20),
                _Notice(
                  icon: Icons.verified_user_outlined,
                  text: context.tr(
                    'Stamps are only added after a verified visit. Your passport is private unless you choose to share it.',
                    'لا يُضاف الختم إلا بعد زيارة مؤكَّدة. جوازك خاص ما لم تختر مشاركته.',
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: c.oliveTint, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: c.textBrand),
        const SizedBox(width: 10),
        Expanded(child: JsLabel(text, role: JsText.bodyS, color: c.textSecondary)),
      ]),
    );
  }
}

class _EmptyPassport extends StatelessWidget {
  const _EmptyPassport({required this.onFind});
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final c = context.js;
    final steps = [
      context.tr('Pick a place — each one says what counts as a visit.', 'اختر مكاناً — لكل مكان شرح لما يُحتسب زيارة.'),
      context.tr('On site, take a photo with the app’s camera.', 'في الموقع، التقط صورة بكاميرا التطبيق.'),
      context.tr('Your stamp is added with the date. Add a memory if you like.', 'يُضاف ختمك مع التاريخ، وأضف ذكرى إن أحببت.'),
    ];
    return Column(children: [
      SizedBox(
        height: 100,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final id in ['treasury', 'rum-camp', 'ajloun-castle'])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: PassportStampView(stamp: PassportCatalog.stamp(id)!, small: true),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      JsLabel(context.tr('Your first stamp is waiting', 'ختمك الأول بانتظارك'), role: JsText.h2, align: TextAlign.center),
      const SizedBox(height: 6),
      JsLabel(
        context.tr(
          'Visit a destination, check in on site, and its stamp lands here with the date — a keepsake of the places you really went.',
          'زُر وجهة وسجّل وصولك في الموقع، فيُضاف ختمها هنا مع التاريخ — تذكار للأماكن التي زرتها فعلاً.',
        ),
        role: JsText.bodyM,
        color: c.textSecondary,
        align: TextAlign.center,
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
        child: Column(children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 10),
              child: Row(children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.oliveTint, shape: BoxShape.circle),
                  child: JsLabel('${i + 1}', role: JsText.labelM, color: c.textBrand),
                ),
                const SizedBox(width: 12),
                Expanded(child: JsLabel(steps[i], role: JsText.bodyM)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onFind,
          icon: const Icon(Icons.explore_outlined),
          label: Text(context.tr('Find your first destination', 'اعثر على وجهتك الأولى')),
        ),
      ),
    ]);
  }
}
