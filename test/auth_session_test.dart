import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/core/navigation/root_shell.dart';
import 'package:jordan_side/features/authentication/screens/account_recovery_screen.dart';
import 'package:jordan_side/features/authentication/screens/all_set_screen.dart';
import 'package:jordan_side/features/authentication/screens/auth_gate.dart';
import 'package:jordan_side/features/authentication/screens/interests_screen.dart';
import 'package:jordan_side/features/authentication/screens/login_screen.dart';
import 'package:jordan_side/features/authentication/screens/onboarding_storage.dart';
import 'package:jordan_side/features/authentication/screens/otp_verification_screen.dart';
import 'package:jordan_side/features/authentication/screens/signup_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// The real Supabase client against a fake auth server in memory. This checks
// the app's side of sign-in and sessions, not the live project's settings.

const _userId = '11111111-1111-4111-8111-111111111111';

Map<String, Object?> _user({bool onboarded = false}) => {
      'id': _userId,
      'aud': 'authenticated',
      'role': 'authenticated',
      'email': 'traveller@example.com',
      'app_metadata': <String, Object?>{},
      'user_metadata': {'first_name': 'Test', if (onboarded) 'onboarding_completed': true},
      'identities': [
        {'id': 'i', 'user_id': _userId, 'identity_id': 'i', 'provider': 'email', 'identity_data': <String, Object?>{}},
      ],
      'created_at': '2026-12-01T00:00:00Z',
    };

String _jwt(DateTime expires) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': _userId, 'exp': expires.millisecondsSinceEpoch ~/ 1000})}.c2ln';
}

Map<String, Object?> _session({Duration left = const Duration(hours: 1), bool onboarded = false}) {
  final expires = DateTime.now().add(left);
  return {
    'access_token': _jwt(expires),
    'token_type': 'bearer',
    'expires_in': left.inSeconds,
    'expires_at': expires.millisecondsSinceEpoch ~/ 1000,
    'refresh_token': 'refresh',
    'user': _user(onboarded: onboarded),
  };
}

/// What the device keeps between app starts.
class _Device extends LocalStorage {
  String? session;
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => session != null;
  @override
  Future<String?> accessToken() async => session;
  @override
  Future<void> persistSession(String persistSessionString) async => session = persistSessionString;
  @override
  Future<void> removePersistedSession() async => session = null;
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

late _Device _device;
late List<String> _calls;
late http.Response Function(http.Request) _server;

Future<void> _start(WidgetTester tester, {Widget home = const AuthGate()}) async {
  await tester.runAsync(() async {
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      httpClient: MockClient((r) async {
        if (!r.url.path.startsWith('/auth/')) {
          return http.Response('[]', 200, request: r, headers: {'content-type': 'application/json'});
        }
        _calls.add('${r.method} ${r.url.path.split('/').last}');
        return _server(r);
      }),
      authOptions: FlutterAuthClientOptions(localStorage: _device, detectSessionInUri: false),
    );
    // Session recovery runs in the background after initialize.
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Ends the app and drops everything that is only in memory.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  Supabase.instance.client.auth.stopAutoRefresh();
  await tester.runAsync(() => Supabase.instance.dispose());
}

Future<void> _logIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).at(0), 'traveller@example.com');
  await tester.enterText(find.byType(TextField).at(1), 'Passw0rd!');
  final button = find.widgetWithText(ElevatedButton, 'Log in');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _settle(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _device = _Device();
    _calls = [];
    _server = (_) => _json({'msg': 'unexpected call'}, 500);
  });

  testWidgets('no session opens Welcome', (tester) async {
    await _start(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets('a returning user goes to Home, not to onboarding', (tester) async {
    await OnboardingStorage.markCompleted(_userId);
    _device.session = jsonEncode(_session());
    await _start(tester);
    expect(find.byType(RootShell), findsOneWidget);
    expect(find.byType(InterestsScreen), findsNothing);
    await _close(tester);
  });

  testWidgets('a returning user on a new device also goes to Home', (tester) async {
    _device.session = jsonEncode(_session(onboarded: true));
    await _start(tester);
    expect(find.byType(RootShell), findsOneWidget);
    await _close(tester);
  });

  testWidgets('logging in never asks for interests, even if they were never finished', (tester) async {
    _server = (_) => _json(_session());
    for (var login = 0; login < 2; login++) {
      await _start(tester, home: const LoginScreen());
      await _logIn(tester);
      expect(find.byType(RootShell), findsOneWidget);
      expect(find.byType(InterestsScreen), findsNothing);
      if (login == 0) {
        await _close(tester);
        _device.session = null;
      }
    }
    await _close(tester);
  });

  testWidgets('a guest who logs in from inside a tab gets one bottom bar', (tester) async {
    _server = (_) => _json(_session());
    await _start(tester);
    await tester.tap(find.text('Start exploring'));
    await _settle(tester);
    expect(find.byType(JsTabBar), findsOneWidget);
    // Any screen of a tab can ask for a sign-in; this is the same push.
    final home = tester.element(find.byType(HomeScreen));
    Navigator.of(home).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())).ignore();
    await _settle(tester);
    expect(find.byType(JsTabBar), findsOneWidget);
    await _logIn(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(RootShell, skipOffstage: false), findsOneWidget);
    for (final tab in ['Places', 'Planner', 'Bookings', 'Stamps', 'Home']) {
      await tester.tap(find.descendant(of: find.byType(JsTabBar), matching: find.text(tab)));
      await _settle(tester);
      expect(find.byType(JsTabBar), findsOneWidget, reason: tab);
    }
    await _close(tester);
  });

  testWidgets('finishing onboarding opened inside a tab leaves one bottom bar', (tester) async {
    _device.session = jsonEncode(_session());
    _server = (_) => _json(_user(onboarded: true));
    await _start(tester);
    final home = tester.element(find.byType(HomeScreen));
    Navigator.of(home).push(MaterialPageRoute<void>(builder: (_) => const AllSetScreen(selectedInterests: ['Nature']))).ignore();
    await _settle(tester);
    final button = find.byType(ElevatedButton).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await _settle(tester);
    expect(find.byType(AllSetScreen, skipOffstage: false), findsNothing);
    expect(find.byType(RootShell, skipOffstage: false), findsOneWidget);
    expect(find.byType(JsTabBar), findsOneWidget);
    await _close(tester);
  });

  testWidgets('a shell inside a shell never adds a second bar', (tester) async {
    await _start(tester, home: const RootShell());
    final home = tester.element(find.byType(HomeScreen));
    Navigator.of(home).push(MaterialPageRoute<void>(builder: (_) => const RootShell(initialTab: RootTab.trips))).ignore();
    await _settle(tester);
    expect(find.byType(JsTabBar), findsOneWidget);
    await _close(tester);
  });

  testWidgets('log in, close, reopen, log out, reopen', (tester) async {
    await OnboardingStorage.markCompleted(_userId);
    _server = (r) => r.url.path.endsWith('/logout') ? http.Response('', 204) : _json(_session());
    await _start(tester, home: const LoginScreen());
    await _logIn(tester);
    expect(find.byType(RootShell), findsOneWidget);
    expect(_device.session, isNotNull);
    await _close(tester);

    await _start(tester);
    expect(find.byType(RootShell), findsOneWidget);
    await tester.runAsync(() => Supabase.instance.client.auth.signOut());
    await _settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(_device.session, isNull);
    await _close(tester);

    await _start(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    await _close(tester);
  });

  testWidgets('finishing onboarding is saved on the device and in the account', (tester) async {
    _device.session = jsonEncode(_session());
    _server = (_) => _json(_user(onboarded: true));
    await _start(tester, home: const AllSetScreen(selectedInterests: ['Nature']));
    final button = find.byType(ElevatedButton).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await _settle(tester);
    expect(find.byType(RootShell), findsOneWidget);
    expect(await OnboardingStorage.isCompleted(_userId), isTrue);
    expect(_calls, contains('PUT user'));
    await _close(tester);
  });

  testWidgets('an expired session is refreshed', (tester) async {
    await OnboardingStorage.markCompleted(_userId);
    _device.session = jsonEncode(_session(left: const Duration(hours: -1)));
    _server = (_) => _json(_session());
    await _start(tester);
    expect(_calls, contains('POST token'));
    expect(find.byType(RootShell), findsOneWidget);
    expect(Supabase.instance.client.auth.currentSession!.isExpired, isFalse);
    await _close(tester);
  });

  testWidgets('an expired session the server refuses goes to Welcome', (tester) async {
    await OnboardingStorage.markCompleted(_userId);
    _device.session = jsonEncode(_session(left: const Duration(hours: -1)));
    _server = (_) => _json({'code': 400, 'error_code': 'refresh_token_not_found', 'msg': 'Invalid Refresh Token'}, 400);
    await _start(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(_device.session, isNull);
    await _close(tester);
  });

  testWidgets('an unconfirmed address can go on to the code screen', (tester) async {
    _server = (_) => _json({'code': 400, 'error_code': 'email_not_confirmed', 'msg': 'Email not confirmed'}, 400);
    await _start(tester, home: const LoginScreen());
    await _logIn(tester);
    await tester.tap(find.text('Enter code'));
    await _settle(tester);
    expect(find.byType(OtpVerificationScreen), findsOneWidget);
    await _close(tester);
  });

  group('registration', () {
    Future<void> signUp(WidgetTester tester) async {
      await _start(tester, home: const SignUpScreen());
      const values = ['Test', 'Traveller', 'traveller@example.com', '790000000', 'Passw0rd!', 'Passw0rd!'];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(find.byType(TextField).at(i), values[i]);
      }
      await tester.pump();
      final button = find.byType(ElevatedButton).last;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await _settle(tester);
    }

    testWidgets('a new user confirms the code, then starts onboarding', (tester) async {
      _server = (r) => _json(r.url.path.endsWith('/verify') ? _session() : _user());
      await signUp(tester);
      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      expect(Supabase.instance.client.auth.currentSession, isNull);
      for (var i = 0; i < 6; i++) {
        await tester.enterText(find.byType(TextField).at(i), '$i');
      }
      await tester.pump();
      final verify = find.byType(ElevatedButton).last;
      await tester.ensureVisible(verify);
      await tester.tap(verify);
      await _settle(tester);
      expect(_calls, containsAllInOrder(['POST signup', 'POST verify']));
      expect(find.byType(InterestsScreen), findsOneWidget);
      expect(_device.session, isNotNull);
      await _close(tester);
    });

    testWidgets('an address that already has an account is told to log in', (tester) async {
      _server = (_) => _json({..._user(), 'identities': <Object>[]});
      await signUp(tester);
      expect(find.byType(OtpVerificationScreen), findsNothing);
      expect(find.textContaining('already has an account'), findsOneWidget);
      await _close(tester);
    });
  });

  group('password recovery', () {
    Future<void> enterCode(WidgetTester tester) async {
      _server = (r) => switch (r.url.path.split('/').last) {
            'verify' => _json(_session()),
            'user' => _json(_user()),
            'logout' => http.Response('', 204),
            _ => _json(<String, Object?>{}),
          };
      await _start(
        tester,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AccountRecoveryScreen())),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'traveller@example.com');
      await tester.tap(find.byType(ElevatedButton).last);
      await _settle(tester);
      // The "code sent" message covers the button for a few seconds.
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
      for (var i = 0; i < 6; i++) {
        await tester.enterText(find.byType(TextField).at(i), '$i');
      }
      await tester.tap(find.byType(ElevatedButton).last);
      await _settle(tester);
      expect(find.text('New password'), findsWidgets);
      expect(Supabase.instance.client.auth.currentSession, isNotNull);
    }

    testWidgets('a new password ends the recovery session', (tester) async {
      await enterCode(tester);
      await tester.enterText(find.byType(TextField).at(0), 'NewPass1!');
      await tester.enterText(find.byType(TextField).at(1), 'NewPass1!');
      await tester.tap(find.byType(ElevatedButton).last);
      await _settle(tester);
      expect(find.text('Password updated'), findsOneWidget);
      expect(_calls, containsAllInOrder(['POST recover', 'POST verify', 'PUT user', 'POST logout']));
      expect(Supabase.instance.client.auth.currentSession, isNull);
      await _close(tester);
    });

    testWidgets('system Back does not skip the new password, and leaving signs out', (tester) async {
      await enterCode(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.byType(AccountRecoveryScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(Supabase.instance.client.auth.currentSession, isNull);
      await _close(tester);
    });
  });
}
