import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/authentication/screens/login_screen.dart';
import 'package:jordan_side/features/authentication/screens/splash_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';

/// Pumps [child] inside a MaterialApp on a typical phone viewport (390x844).
Future<void> pumpPhone(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: child));
}

void main() {
  group('SplashScreen', () {
    testWidgets('shows the JordanSide title and tagline', (tester) async {
      await pumpPhone(
        tester,
        SplashScreen(nextScreenBuilder: (_) => const Text('next screen')),
      );

      expect(find.text('JordanSide'), findsOneWidget);
      expect(find.text('DISCOVER · PLAN · EXPERIENCE'), findsOneWidget);
      expect(find.text('next screen'), findsNothing);

      // Leave the splash before the delay ends; the timer must be cancelled,
      // otherwise the test fails with "A Timer is still pending".
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('moves to the next screen after the display duration', (
      tester,
    ) async {
      await pumpPhone(
        tester,
        SplashScreen(nextScreenBuilder: (_) => const Text('next screen')),
      );

      await tester.pump(SplashScreen.displayDuration);
      await tester.pumpAndSettle();

      expect(find.text('next screen'), findsOneWidget);
      expect(find.text('JordanSide'), findsNothing);
    });
  });

  group('WelcomeScreen', () {
    testWidgets('shows the V5 entry actions', (tester) async {
      await pumpPhone(tester, const WelcomeScreen());

      expect(find.text('Experience Jordan with the people who live here'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('Start exploring'), findsOneWidget);
      expect(find.text('Sign in or create account'), findsOneWidget);
      expect(find.text('Join as a provider'), findsOneWidget);
    });

    testWidgets('Log In opens the login screen', (tester) async {
      await pumpPhone(tester, const WelcomeScreen());

      await tester.tap(find.text('Sign in or create account'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('LoginScreen validation', () {
    testWidgets('empty submit shows email and password errors', (
      tester,
    ) async {
      await pumpPhone(tester, const LoginScreen());

      expect(find.text('Enter a valid email address'), findsNothing);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('malformed email keeps the email error only', (tester) async {
      await pumpPhone(tester, const LoginScreen());

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'not-an-email');
      await tester.enterText(fields.at(1), 'secret123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Password is required'), findsNothing);
    });
  });
}
