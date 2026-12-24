import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_bar.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/demo/demo_role_screen.dart';
import 'package:jordan_side/features/provider/provider_workspace_screen.dart';
import 'package:jordan_side/features/transport/screens/transport_workspace_screen.dart';
import 'package:jordan_side/features/authentication/screens/interests_screen.dart';
import 'package:jordan_side/features/authentication/screens/login_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';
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

    test('only the separate demo app, which has no server, may be a release', () {
      expect(isDemoModeAllowed(flag: false, isRelease: true, demoOnly: true), isTrue);
      expect(kDemoOnlyBuild, isFalse, reason: 'normal builds are never the demo app');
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

    testWidgets('Welcome → role choice → tourist, guide, driver → leave → normal app', (tester) async {
      await pumpShell(tester);
      expect(find.text('Demo build, explore without an account'), findsOneWidget);

      await tapVisible(tester, find.text('Try demo (no account)'));
      expect(find.byType(DemoRoleScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
      expect(DemoMode.isActive, isFalse, reason: 'nothing starts before a role is chosen');

      // No onboarding: the role opens its own first screen.
      await tapVisible(tester, find.text('Tourist'));
      expect(find.byType(InterestsScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(DemoMode.isActive, isTrue);
      expect(find.text('Demo · Tourist'), findsOneWidget);

      Future<void> switchTo(String role) async {
        await tester.tap(find.text('Controls'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(role).last);
        await tester.pumpAndSettle();
      }

      await switchTo('Guide');
      expect(find.byType(ProviderWorkspaceScreen), findsOneWidget);
      expect(find.text('Demo · Guide'), findsOneWidget);
      await switchTo('Transport provider');
      expect(find.byType(TransportWorkspaceScreen), findsOneWidget);

      await tester.tap(find.text('Controls'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Leave to role choice'));
      expect(find.byType(DemoRoleScreen), findsOneWidget);
      expect(DemoMode.isActive, isFalse);

      await tester.scrollUntilVisible(find.text('Back to the normal app'), 200, scrollable: find.byType(Scrollable).first);
      await tapVisible(tester, find.text('Back to the normal app'));
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('Start demo'), findsOneWidget);

      // Everything the demo stored is under the demo id or a demo key.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => !k.contains('demo')), isEmpty);
    });

    testWidgets('Login → Demo login opens the role choice without Supabase', (tester) async {
      await pumpShell(tester);
      await tapVisible(tester, find.text('Sign in or create account'));
      expect(find.byType(LoginScreen), findsOneWidget);

      await tapVisible(tester, find.text('Demo login (no account)'));
      expect(find.byType(DemoRoleScreen), findsOneWidget);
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
