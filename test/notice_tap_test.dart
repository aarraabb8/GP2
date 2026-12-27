import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/v5_kit.dart';

void main() {
  testWidgets('a notice with an action opens from anywhere on the box, once', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: JsNotice(title: 'Not sure yet?', text: 'Describe your trip.', action: 'Ask', onAction: () => taps++),
      ),
    ));
    await tester.tap(find.text('Not sure yet?'));
    expect(taps, 1);
    await tester.tap(find.text('Ask'));
    expect(taps, 2);
  });
}
