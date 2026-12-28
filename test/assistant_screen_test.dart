import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/assistant/data/knowledge.dart';
import 'package:jordan_side/features/assistant/data/taste.dart';
import 'package:jordan_side/features/assistant/screens/assistant_screen.dart';
import 'package:jordan_side/features/planner/screens/plan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late KnowledgeBase kb;
  setUpAll(() async {
    for (final (family, file) in const [('ReadexPro', 'ReadexPro-Regular'), ('ReemKufi', 'ReemKufi-SemiBold'), ('CormorantGaramond', 'CormorantGaramond-SemiBold')]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    kb = KnowledgeBase.parse(File('assets/ai/knowledge.json').readAsStringSync(), ByteData.sublistView(File('assets/ai/search_model.bin').readAsBytesSync()));
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TasteStore.instance.clear();
  });

  Future<void> pump(WidgetTester t, Widget home, {required bool ar, bool dark = false, double scale = 1}) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: c!)),
      home: home,
    ));
    await t.pumpAndSettle();
  }

  Future<void> say(WidgetTester t, String text) async {
    await t.enterText(find.byKey(const ValueKey('assistant-input')), text);
    await t.tap(find.byKey(const ValueKey('assistant-send')));
    await t.pumpAndSettle();
  }

  for (final ar in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('every kind of answer fits a small phone (${ar ? 'ar' : 'en'}, ${dark ? 'dark' : 'light'})', (t) async {
        await pump(t, AssistantScreen(knowledge: kb), ar: ar, dark: dark, scale: 1.3);
        for (final q in ar
            ? ['مرحبا', 'وين أطيب منسف بعمان', 'كم دخولية جبل القلعة', 'كيف أروح من عمان للبترا', 'بدي خطة', '4 أيام', 'ضعنا بالوادي', 'اكتبلي شعر', 'رحلات مع مرشد']
            : ['hi', 'hidden gems in the south', 'tell me about Umm Qais', 'how do I get from Amman to Petra', 'plan a trip', '4 days', 'we are lost', 'write python code', 'trips with a local guide']) {
          await say(t, q);
          expect(t.takeException(), isNull, reason: q);
        }
      });
    }
    testWidgets('a place opens with its facts and sources (${ar ? 'ar' : 'en'})', (t) async {
      await pump(t, KnowledgeScreen(record: kb.records['wadi-bin-hammad']!), ar: ar, scale: 1.3);
      expect(find.text(ar ? 'مش متحقق منه' : 'Not verified'), findsWidgets);
      await t.scrollUntilVisible(find.textContaining('Wikivoyage'), 200);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the described trip fills the planner', (t) async {
    // The real files are read outside the test clock.
    await t.runAsync(KnowledgeBase.load);
    await pump(t, const TripPlannerScreen(), ar: false);
    await t.tap(find.text('Ask the trip assistant'));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    await say(t, 'Plan 5 days for 3 adults in April, we love hiking, budget 700 JOD, with Aqaba');
    await t.ensureVisible(find.byKey(const ValueKey('assistant-plan')));
    await t.tap(find.byKey(const ValueKey('assistant-plan')));
    await t.pumpAndSettle();
    expect(find.text('Plan your trip'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Aqaba'), findsOneWidget);
    expect(PlannerSeed.trip.value, isNull);
    await t.scrollUntilVisible(find.text('Hiking'), 200, scrollable: find.byType(Scrollable).first);
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Hiking')).selected, isTrue);
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'History')).selected, isFalse);
  });

}
