import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/navigation/root_shell.dart';
import 'package:jordan_side/features/planner/screens/plan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('screen readers can use the side rail on a wide screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    DemoMode.realUserId = () => null;
    tester.view.physicalSize = const Size(1280, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: RootShell()));
    await tester.pumpAndSettle();
    final plan = find.semantics.byLabel('Planner');
    expect(plan, findsOne);
    tester.semantics.tap(plan);
    await tester.pumpAndSettle();
    expect(find.byType(TripPlannerScreen), findsOneWidget);
    handle.dispose();
  });
}
