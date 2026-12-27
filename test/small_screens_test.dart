// Sheets, dialogs and the splash on the smallest phones: everything stays on
// the screen or can be scrolled to.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/authentication/screens/splash_screen.dart';
import 'package:jordan_side/features/authentication/screens/welcome_screen.dart';
import 'package:jordan_side/features/passport/progress/passport_progress.dart';
import 'package:jordan_side/features/passport/screens/progress_screens.dart';

void main() {
  const sizes = [(Size(320, 568), 1.5), (Size(568, 320), 1.0), (Size(740, 360), 1.5)];

  Future<void> pump(WidgetTester tester, Widget child, TextDirection dir, Size size, double scale) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(textDirection: dir, child: c!),
      ),
      home: child,
    ));
  }

  final popups = <String, (Future<void> Function(BuildContext), String, String)>{
    'provider choice': (openProviderSignup, 'Host, operator or service partner', 'مضيف أو مشغّل أو شريك خدمات'),
    'challenge completed': ((c) => showChallengeCompleted(c, PassportChallenges.starter.first), 'Great', 'رائع'),
    'how points work': (showHowPointsWork, 'How points work', 'كيف تعمل النقاط'),
  };
  for (final MapEntry(key: name, value: (open, en, ar)) in popups.entries) {
    testWidgets('$name fits or scrolls', (tester) async {
      for (final (size, scale) in sizes) {
        for (final dir in TextDirection.values) {
          await pump(tester, Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => open(c), child: const Text('open')))), dir, size, scale);
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$size, text $scale, ${dir.name}');
          final last = find.text(dir == TextDirection.ltr ? en : ar);
          await tester.ensureVisible(last);
          await tester.pumpAndSettle();
          expect(tester.getRect(last).bottom, lessThanOrEqualTo(size.height));
        }
      }
    });
  }

  testWidgets('splash', (tester) async {
    for (final (size, scale) in sizes) {
      await pump(tester, SplashScreen(nextScreenBuilder: (_) => const SizedBox()), TextDirection.rtl, size, scale);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
