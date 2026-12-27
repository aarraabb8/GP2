import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/guide_partner_signup/data/registration_remote.dart';
import 'package:jordan_side/features/guide_partner_signup/guide_partner_signup.dart';

/// Counts what would reach the server.
class _Remote implements RegistrationRemote {
  int sent = 0;

  @override
  Future<bool> submit(RegistrationApplication application) async {
    sent++;
    return true;
  }

  @override
  Future<RegistrationStatus?> latest() async => null;
}

void main() {
  testWidgets('a guide cannot apply without the tourist guide licence', (tester) async {
    tester.view.physicalSize = const Size(1170, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final remote = _Remote();
    await tester.pumpWidget(MaterialApp(home: GuidePartnerSignupScreen(role: SignupRole.guide, remote: remote)));

    Future<void> fillAndContinue() async {
      for (var i = 0; i < find.byType(TextFormField).evaluate().length; i++) {
        await tester.enterText(find.byType(TextFormField).at(i), 'Test');
      }
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }

    await fillAndContinue();
    if (find.byIcon(Icons.check_circle).evaluate().isEmpty) await tester.tap(find.text('Guided experiences'));
    await fillAndContinue();

    // Certifications is the only optional document.
    expect(find.text('Tourist guide licence'), findsOneWidget);
    expect(find.text('Required'), findsNWidgets(3));
    expect(find.text('Optional'), findsOneWidget);

    await tester.tap(find.text('Submit for review'));
    await tester.pump();
    expect(find.textContaining('Tourist guide licence, '), findsOneWidget);
    expect(remote.sent, 0);
  });
}
