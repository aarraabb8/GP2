import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/ai_planner/models/planner_request.dart';
import 'package:jordan_side/features/ai_planner/screens/ai_planner_screen.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:jordan_side/features/experiences/screens/experiences_screen.dart';
import 'package:jordan_side/features/hidden_gems/screens/hidden_gems_screen.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pumps [child] at a phone size with the Redesign V1 theme.
Future<void> pumpAt(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  ThemeMode mode = ThemeMode.light,
  TextDirection direction = TextDirection.ltr,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      builder: (context, c) =>
          Directionality(textDirection: direction, child: c!),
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
    // Home reads Supabase.instance for the greeting (same setup as
    // demo_mode_test.dart): placeholder project, no network, no session.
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
    TripPlanStore.instance.debugReset();
  });

  tearDown(() {
    DemoMode.realUserId = originalRealUserId;
    TripPlanStore.instance.debugReset();
  });

  for (final size in const [Size(375, 667), Size(390, 844), Size(430, 932)]) {
    testWidgets('Home V5 (guest) first viewport fits at ${size.width}×${size.height}',
        (tester) async {
      await pumpAt(tester, const HomeScreen(), size: size);
      expect(tester.takeException(), isNull);
      // Guest header: sign-in, no personal greeting.
      expect(find.text('Sign in'), findsOneWidget);
      final fold = size.height - 64;
      final search = tester.getRect(find.text('Search trips, places, people'));
      expect(search.bottom, lessThan(fold), reason: 'search must stay in the first viewport');
      expect(tester.getRect(find.text('Trips with locals')).top, lessThan(fold));
      // The test server refuses every call: Home says the trips could not be
      // loaded, not that there are none, and shows no sample trips.
      expect(find.text('Couldn’t load the trips'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Local trips from approved guides and hosts will appear here'), findsNothing);
      expect(find.text('Sample content'), findsNothing);
      final list = find.byType(Scrollable).first;
      for (final text in ['Plan a trip', 'Getting there', 'Offline maps', 'Locals', 'Places to start with', 'Collect a Jordan Passport']) {
        await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
        expect(find.text(text), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Home renders Arabic copy in RTL', (tester) async {
    await pumpAt(tester, const HomeScreen(), direction: TextDirection.rtl);
    expect(tester.takeException(), isNull);
    expect(find.text('ابحث عن رحلات وأماكن وأشخاص'), findsOneWidget);
    expect(find.text('رحلات مع أهل البلد'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('Redesigned screens build in dark mode', (tester) async {
    for (final screen in const [
      HomeScreen(),
      AiPlannerScreen(),
      HiddenGemsScreen(),
      ExperiencesScreen(),
    ]) {
      await pumpAt(tester, screen, mode: ThemeMode.dark);
      expect(tester.takeException(), isNull);
    }
  });

  test('draftPlan follows pace and number of days', () {
    final start = DateTime(2026, 12, 12);
    final plan = draftPlan(PlannerRequest(
      dates: DateTimeRange(start: start, end: DateTime(2026, 12, 15)),
      travellers: 2,
      interests: {'Heritage'},
      pace: TripPace.balanced,
      budget: const RangeValues(300, 500),
    ));
    expect(plan, hasLength(4));
    expect(plan.every((day) => day.length == 3), isTrue);
  });

  test('greets with the whole first name', () {
    expect(greetingName('Umm Rakan'), 'Umm Rakan');
    expect(greetingName('أبو خالد الزعبي'), 'أبو خالد');
    expect(greetingName('Lina Haddad'), 'Lina');
    expect(greetingName('Umm'), 'Umm');
  });
}
