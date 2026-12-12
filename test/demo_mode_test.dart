import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_bar.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/features/authentication/screens/all_set_screen.dart';
import 'package:jordan_side/features/authentication/screens/interests_screen.dart';
import 'package:jordan_side/features/authentication/screens/login_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';
import 'package:jordan_side/features/authentication/screens/where_to_screen.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Builds the app shell the same way main.dart does, starting at Welcome.
Future<void> pumpShell(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      builder: (context, child) =>
          DemoBar(navigatorKey: navigatorKey, child: child!),
      home: const WelcomeScreen(),
    ),
  );
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late String? Function() originalRealUserId;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // Placeholder project: no network, no stored session, no deep links.
    // Home reads Supabase.instance for the greeting, so it must exist.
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
  });

  tearDown(() {
    DemoMode.end();
    DemoMode.debugEnabledOverride = null;
    DemoMode.realUserId = originalRealUserId;
  });

  group('release-build guard', () {
    test('demo is allowed only with the flag in a non-release build', () {
      expect(isDemoModeAllowed(flag: true, isRelease: false), isTrue);
      expect(isDemoModeAllowed(flag: true, isRelease: true), isFalse);
      expect(isDemoModeAllowed(flag: false, isRelease: false), isFalse);
      expect(isDemoModeAllowed(flag: false, isRelease: true), isFalse);
    });
  });

  group('demo disabled (default)', () {
    testWidgets('no demo button or bar, and start() refuses', (tester) async {
      await pumpShell(tester);

      expect(DemoMode.isEnabled, isFalse);
      expect(find.text('Try demo (no account)'), findsNothing);
      expect(find.text('Start demo'), findsNothing);
      await tapVisible(tester, find.text('Sign in or create account'));
      expect(find.text('Demo login (no account)'), findsNothing);
      expect(DemoMode.start(), isFalse);
      expect(DemoMode.isActive, isFalse);
    });
  });

  group('demo enabled', () {
    setUp(() => DemoMode.debugEnabledOverride = true);

    test('onboarding id: real user first, demo id only while active', () {
      expect(DemoMode.onboardingUserId(), isNull);

      DemoMode.start();
      expect(DemoMode.onboardingUserId(), DemoMode.demoUserId);

      DemoMode.realUserId = () => 'real-supabase-uuid';
      expect(DemoMode.onboardingUserId(), 'real-supabase-uuid');
    });

    testWidgets(
      'Welcome → Try demo → Interests → Regions → All set → Home → Exit',
      (tester) async {
        await pumpShell(tester);

        expect(find.text('Demo build — explore without an account'),
            findsOneWidget);

        await tapVisible(tester, find.text('Try demo (no account)'));
        expect(find.byType(InterestsScreen), findsOneWidget);
        expect(find.byType(WelcomeScreen), findsNothing);
        expect(DemoMode.isActive, isTrue);
        expect(find.text('DEMO — local only, not signed in to Supabase'),
            findsOneWidget);

        await tapVisible(tester, find.text('Hidden Gems'));
        await tapVisible(tester, find.text('Next'));
        expect(find.byType(WhereToScreen), findsOneWidget);

        await tapVisible(tester, find.text('Finish'));
        expect(find.byType(AllSetScreen), findsOneWidget);

        await tapVisible(tester, find.text('Start exploring'));
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Where to today?'), findsOneWidget);

        // Onboarding stored on the device under the demo id only.
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool('onboarding_completed_${DemoMode.demoUserId}'),
          isTrue,
        );
        expect(
          prefs.getStringList('onboarding_interests_${DemoMode.demoUserId}'),
          ['Hidden Gems'],
        );
        expect(
          prefs.getKeys().where(
                (k) =>
                    k.startsWith('onboarding_') &&
                    !k.endsWith(DemoMode.demoUserId),
              ),
          isEmpty,
        );

        await tapVisible(tester, find.text('Exit demo'));
        expect(find.byType(WelcomeScreen), findsOneWidget);
        expect(DemoMode.isActive, isFalse);
        expect(find.text('Start demo'), findsOneWidget);
      },
    );

    testWidgets('restarting demo after onboarding goes straight to Home', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'onboarding_completed_${DemoMode.demoUserId}': true,
      });
      await pumpShell(tester);

      await tapVisible(tester, find.text('Start demo'));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Login → Demo login opens onboarding without Supabase', (
      tester,
    ) async {
      await pumpShell(tester);
      await tapVisible(tester, find.text('Sign in or create account'));
      expect(find.byType(LoginScreen), findsOneWidget);

      await tapVisible(tester, find.text('Demo login (no account)'));
      expect(find.byType(InterestsScreen), findsOneWidget);
      expect(DemoMode.isActive, isTrue);
    });

    testWidgets('a real Supabase user blocks demo mode', (tester) async {
      DemoMode.realUserId = () => 'real-supabase-uuid';
      await pumpShell(tester);

      await tapVisible(tester, find.text('Try demo (no account)'));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(DemoMode.isActive, isFalse);
    });
  });
}
