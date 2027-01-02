import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/brand/js_logo.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/navigation/root_shell.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/js_back_button.dart';
import 'package:jordan_side/features/discover/screens/search_screen.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:jordan_side/features/passport/data/passport_catalog.dart';
import 'package:jordan_side/features/missions/screens/mission_camera_screen.dart';
import 'package:jordan_side/features/passport/data/passport_repository.dart';
import 'package:jordan_side/features/passport/data/supabase_passport_repository.dart';
import 'package:jordan_side/features/passport/models/passport_models.dart';
import 'package:jordan_side/features/passport/screens/passport_detail_screens.dart';
import 'package:jordan_side/features/passport/screens/passport_screen.dart';
import 'package:jordan_side/features/passport/widgets/stamp_art.dart';
import 'package:jordan_side/features/planner/screens/plan_screen.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// In-memory repository for widget tests.
class FakePassportRepository implements PassportRepository {
  FakePassportRepository([List<CollectedStamp>? initial]) : stamps = [...?initial];
  final List<CollectedStamp> stamps;

  @override
  bool get canVerify => true;

  @override
  Future<List<CollectedStamp>> load() async => List.of(stamps);

  @override
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code}) async {
    final s = CollectedStamp(stampId: stampId, collectedAt: DateTime(2026, 11, 19, 9), method: method);
    stamps.add(s);
    return CheckInCollected(s);
  }

  @override
  Future<void> saveMemory(String stampId, String? memory) async {}
}

Future<void> pumpAt(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  ThemeMode mode = ThemeMode.light,
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Directionality(textDirection: direction, child: c!),
      ),
      home: child,
    ),
  );
  await tester.pump();
}

void main() {
  late String? Function() originalRealUserId;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
    PassportStore.debugRepository = null;
    PassportStore.instance.debugReset();
    TripPlanStore.instance.debugReset();
  });

  tearDown(() {
    DemoMode.end();
    DemoMode.debugEnabledOverride = null;
    DemoMode.realUserId = originalRealUserId;
    PassportStore.debugRepository = null;
    PassportStore.instance.debugReset();
  });

  group('catalogue', () {
    test('8 regions, 21 stamps, unique ids, every stamp in a region', () {
      expect(PassportCatalog.regions, hasLength(8));
      expect(PassportCatalog.stamps, hasLength(21));
      final ids = PassportCatalog.stamps.map((s) => s.id).toSet();
      expect(ids, hasLength(21));
      final regions = PassportCatalog.regions.map((r) => r.id).toSet();
      for (final s in PassportCatalog.stamps) {
        expect(regions, contains(s.regionId), reason: s.id);
        expect(s.nameAr, isNotEmpty);
      }
      for (final r in PassportCatalog.regions) {
        expect(PassportCatalog.stampsIn(r.id), isNotEmpty, reason: r.id);
      }
    });

    test('every stamp has its own illustration', () {
      for (final s in PassportCatalog.stamps) {
        final rec = ui.PictureRecorder();
        StampArtPainter(s.id, Colors.black).paint(Canvas(rec), const Size(100, 100));
        expect(rec.endRecording().approximateBytesUsed, greaterThan(0), reason: s.id);
      }
    });
  });

  group('verification is never faked', () {
    test('real accounts: check-in is unavailable and awards nothing', () async {
      final store = PassportStore.instance;
      await store.ensureLoaded(force: true);
      expect(store.canVerify, isFalse);
      final r = await store.checkIn('treasury', CheckInMethod.location);
      expect(r, isA<CheckInUnavailable>());
      expect(store.count, 0);
      expect(store.isCollected('treasury'), isFalse);
    });

    test('demo mode: simulated check-in is stored locally and labelled demo', () async {
      DemoMode.debugEnabledOverride = true;
      expect(DemoMode.start(), isTrue);
      final store = PassportStore.instance;
      await store.ensureLoaded(force: true);
      final r = await store.checkIn('treasury', CheckInMethod.venueQr);
      expect(r, isA<CheckInCollected>());
      expect((r as CheckInCollected).stamp.method, CheckInMethod.demo);
      expect(await store.checkIn('treasury', CheckInMethod.venueQr), isA<CheckInAlreadyCollected>());
      expect(store.progress('petra').collected, 1);
      expect(store.achievements.firstWhere((a) => a.achievement.id == 'first-stamp').earned, isTrue);
      expect(store.nextMilestone?.region.id, 'petra');

      await store.saveMemory('treasury', '  Sunrise at the facade  ');
      store.debugReset();
      await store.ensureLoaded(force: true);
      expect(store.collectedFor('treasury')?.memory, 'Sunrise at the facade');
    });
  });

  group('demo progression', () {
    test('sample progress: Bronze on stamps alone, two challenges done, one in progress; reset empties it', () async {
      DemoMode.debugEnabledOverride = true;
      expect(DemoMode.start(), isTrue);
      final store = PassportStore.instance;
      await store.ensureLoaded(force: true);
      expect(store.canUseDemoTools, isTrue);
      expect(store.showsProgress, isTrue);

      await store.loadDemoSample();
      final s = store.progressSnapshot;
      expect(store.count, 6);
      expect(s.points, 165);
      expect(s.level.nameEn, 'Bronze');
      expect(s.completedChallenges.map((c) => c.challenge.id), containsAll(['first-steps', 'beyond-one-city']));
      expect(s.activeChallenges.single.challenge.id, 'many-sides');
      expect(store.collected.every((c) => c.method == CheckInMethod.demo), isTrue);

      // Persisted on the device only.
      store.debugReset();
      await store.ensureLoaded(force: true);
      expect(store.count, 6);

      await store.resetDemo();
      expect(store.count, 0);
      expect(store.progressSnapshot.points, 0);
    });

    test('real accounts: no demo tools and no progress section without stamps', () async {
      final store = PassportStore.instance;
      await store.ensureLoaded(force: true);
      expect(store.canUseDemoTools, isFalse);
      expect(store.showsProgress, isFalse);
      await store.loadDemoSample(); // ignored outside demo mode
      expect(store.count, 0);
    });
  });

  group('passport screens', () {
    for (final size in const [Size(375, 667), Size(430, 932)]) {
      testWidgets('empty passport at ${size.width}×${size.height}', (tester) async {
        await pumpAt(tester, const PassportScreen(), size: size);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('My stamps'), findsOneWidget);
        expect(find.text('Your first stamp is waiting'), findsOneWidget);
      });
    }

    testWidgets('collected stamps, dark mode and Arabic RTL', (tester) async {
      PassportStore.debugRepository = FakePassportRepository([
        CollectedStamp(stampId: 'treasury', collectedAt: DateTime(2026, 10, 18), method: CheckInMethod.venueQr),
        CollectedStamp(stampId: 'deadsea-shore', collectedAt: DateTime(2026, 11, 9), method: CheckInMethod.location),
      ]);
      await PassportStore.instance.ensureLoaded(force: true);
      await pumpAt(tester, const PassportScreen(), mode: ThemeMode.dark);
      expect(tester.takeException(), isNull);
      expect(find.text('Latest stamps'), findsOneWidget);
      expect(find.text('The Treasury'), findsWidgets);

      await pumpAt(tester, const PassportScreen(), direction: TextDirection.rtl);
      expect(tester.takeException(), isNull);
      expect(find.text('أختام جوازي'), findsOneWidget);
      expect(find.text('الخزنة'), findsWidgets);
    });
  });

  group('navigation', () {
    testWidgets('tabs keep their own stack; Back pops the tab, then goes Home', (tester) async {
      await pumpAt(tester, const RootShell());
      expect(find.byType(HomeScreen), findsOneWidget);

      // "Plan a trip" on Home switches to the Plan tab (no second planner).
      await tester.ensureVisible(find.text('Plan a trip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan a trip'));
      await tester.pumpAndSettle();
      expect(find.byType(TripPlannerScreen), findsOneWidget);
      final tabs = find.byType(JsTabBar);
      await tester.tap(find.descendant(of: tabs, matching: find.text('Home')));
      await tester.pumpAndSettle();

      // Push a detail screen inside the Home tab.
      // Home kept its scroll position; scroll back up to the search bar.
      await tester.scrollUntilVisible(
        find.text('Search trips, places, people'),
        -300,
        scrollable: find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search trips, places, people'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);

      // Switch to Passport and back: search is still on top of Home.
      await tester.tap(find.descendant(of: tabs, matching: find.text('Stamps')));
      await tester.pumpAndSettle();
      expect(find.byType(PassportScreen), findsOneWidget);
      await tester.tap(find.descendant(of: tabs, matching: find.text('Home')));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);

      // System Back pops the tab's own screen first.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);

      // On another root tab, Back returns to Home instead of leaving.
      await tester.tap(find.descendant(of: tabs, matching: find.text('Stamps')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(PassportScreen), findsNothing);
    });

    testWidgets('Arabic tab bar puts Home on the right', (tester) async {
      await pumpAt(tester, const RootShell(), direction: TextDirection.rtl);
      final home = tester.getCenter(find.descendant(of: find.byType(JsTabBar), matching: find.text('الرئيسية')));
      final passport = tester.getCenter(find.descendant(of: find.byType(JsTabBar), matching: find.text('أختامي')));
      expect(home.dx, greaterThan(passport.dx));
    });

    testWidgets('wide window uses a side rail and a centred column', (tester) async {
      await pumpAt(tester, const RootShell(), size: const Size(1280, 800));
      expect(tester.takeException(), isNull);
      expect(find.byType(JsSideRail), findsOneWidget);
      expect(find.byType(JsTabBar), findsNothing);
      expect(tester.getSize(find.byType(HomeScreen)).width, lessThanOrEqualTo(JsTabBar.wideContentWidth));
      await tester.tap(find.descendant(of: find.byType(JsSideRail), matching: find.text('Planner')));
      await tester.pumpAndSettle();
      expect(find.byType(TripPlannerScreen), findsOneWidget);
    });

    testWidgets('back button points the right way and respects PopScope', (tester) async {
      for (final (dir, icon, label) in [
        (TextDirection.ltr, Icons.chevron_left, 'Back'),
        (TextDirection.rtl, Icons.chevron_right, 'رجوع'),
      ]) {
        await pumpAt(tester, const Scaffold(body: Center(child: JsBackButton())), direction: dir);
        expect(find.byIcon(icon), findsOneWidget);
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }

      // A guarded screen (unsaved form) is not popped by the back button.
      await pumpAt(tester, Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const PopScope(canPop: false, child: Scaffold(body: Center(child: JsBackButton()))),
          )),
          child: const Text('open'),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(JsBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(JsBackButton), findsOneWidget);
    });
  });

  group('animated logo', () {
    testWidgets('completes in about a second, or at once with reduced motion', (tester) async {
      var done = 0;
      await pumpAt(tester, Center(child: JsAnimatedLogo(onCompleted: () => done++)));
      await tester.pump(const Duration(milliseconds: 600));
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 500));
      expect(done, 1);

      var reduced = 0;
      await pumpAt(tester, Center(child: JsAnimatedLogo(key: UniqueKey(), onCompleted: () => reduced++)), reduceMotion: true);
      await tester.pump(const Duration(milliseconds: 200));
      expect(reduced, 1);
    });

    testWidgets('tap skips to the final frame', (tester) async {
      var done = 0;
      await pumpAt(tester, Center(child: JsAnimatedLogo(onCompleted: () => done++)));
      await tester.tap(find.byType(JsAnimatedLogo));
      await tester.pump();
      expect(done, 1);
    });
  });

  group('photo check-in replaces the QR', () {
    for (final (dir, photo, none, noGallery) in [
      (TextDirection.ltr, 'Take a photo here', 'Not available yet', 'gallery don’t count'),
      (TextDirection.rtl, 'التقط صورة هنا', 'غير متاح بعد', 'الصور من المعرض لا تُحتسب'),
    ]) {
      testWidgets('camera instead of QR, ${dir.name}', (tester) async {
        PassportStore.debugRepository = FakePassportRepository();
        await pumpAt(tester, const CheckInScreen(stampId: 'treasury'), direction: dir);
        expect(find.text(photo), findsOneWidget);
        expect(find.text(none), findsNothing);
        expect(find.textContaining(noGallery), findsOneWidget);
        expect(find.textContaining('QR'), findsNothing);
        await tester.tap(find.text(photo));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(MissionCameraScreen), findsOneWidget);
      });

      testWidgets('a place without a capture point says so, ${dir.name}', (tester) async {
        final repo = FakePassportRepository();
        PassportStore.debugRepository = repo;
        await pumpAt(tester, const CheckInScreen(stampId: 'oval-plaza'), direction: dir);
        expect(find.text(none), findsOneWidget);
        await tester.tap(find.text(photo));
        await tester.pump();
        expect(find.byType(MissionCameraScreen), findsNothing);
        expect(repo.stamps, isEmpty);
      });
    }

    testWidgets('a guest is asked to sign in and gets nothing', (tester) async {
      await pumpAt(tester, const CheckInScreen(stampId: 'treasury'));
      await tester.tap(find.text('Take a photo here'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sign in to check in'), findsOneWidget);
      expect(find.byType(MissionCameraScreen), findsNothing);
    });

    test('a stamp from a photo is labelled as a photo', () {
      final list = SupabasePassportRepository.stampsFromRows([
        {'stamp_id': 'treasury', 'collected_at': '2026-12-10T06:00:00Z', 'memory': null, 'passport_check_ins': {'method': 'photo_mission'}},
      ]);
      expect(list.single.method, CheckInMethod.photoMission);
    });
  });
}
