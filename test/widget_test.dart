
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/authentication/screens/splash_screen.dart';

void main() {
  testWidgets('Splash screen displays JordanSide title', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(),
      ),
    );

    expect(find.text('JordanSide'), findsOneWidget);
  });
}
