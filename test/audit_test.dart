import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_settings.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/theme/js_colors.dart';
import 'package:jordan_side/core/theme/js_palette.dart';
import 'package:jordan_side/features/guides_providers/models/provider_data.dart';
import 'package:jordan_side/features/guides_providers/screens/guides_screen.dart';
import 'package:jordan_side/features/food/screens/restaurants_screen.dart';
import 'package:jordan_side/features/guides_providers/widgets/local_services_grid.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:jordan_side/features/trips/models/trip_plan.dart';
import 'package:jordan_side/features/trips/trip_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression tests for the real-user audit (2026-11-21).
void main() {
  final store = TripPlanStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoMode.realUserId = () => null;
    store.debugReset();
    AppSettings.instance.debugReset();
  });

  tearDown(() {
    store.debugReset();
    AppSettings.instance.debugReset();
  });

  group('dark mode: legacy screens follow the theme', () {
    test('JsPalette uses the light colours in light mode', () async {
      await AppSettings.instance.setThemeMode(ThemeMode.light);
      expect(JsPalette.isDark, isFalse);
      expect(JsPalette.canvas, JsColors.light.canvas);
      expect(JsPalette.text, JsColors.light.textPrimary);
    });

    test('JsPalette switches to the dark colours in dark mode', () async {
      await AppSettings.instance.setThemeMode(ThemeMode.dark);
      expect(JsPalette.isDark, isTrue);
      expect(JsPalette.canvas, JsColors.dark.canvas);
      expect(JsPalette.surface, JsColors.dark.surface);
      // Text on cards must stay readable: light text on a dark surface.
      expect(JsPalette.text.computeLuminance(), greaterThan(JsPalette.surface.computeLuminance()));
      // Text placed on a brand fill contrasts with it.
      expect(
        (JsPalette.primary.computeLuminance() - JsPalette.onPrimary.computeLuminance()).abs(),
        greaterThan(0.3),
      );
    });
  });

  group('trip planning', () {
    test('with several plans and none opened, the traveller is asked which trip', () async {
      SharedPreferences.setMockInitialValues({
        'trip_plans_guest': jsonEncode([
          TripPlan(id: 'a', title: 'Petra weekend', createdAt: DateTime(2026, 11, 1)).toJson(),
          TripPlan(id: 'b', title: 'Wadi Rum nights', createdAt: DateTime(2026, 11, 2)).toJson(),
        ]),
      });
      store.debugReset();
      await store.ensureLoaded();
      expect(store.plans, hasLength(2));
      expect(store.hasChosenPlan, isFalse);
      store.setActive('b');
      expect(store.hasChosenPlan, isTrue);
      final plan = await store.addItem(kind: TripItemKind.guide, title: 'Hamza Al-Zawahra', pricePerPerson: 30);
      expect(plan.id, 'b');
      expect(store.byId('a')!.items, isEmpty);
    });

    testWidgets('choosing a trip in the sheet adds the service there', (tester) async {
      SharedPreferences.setMockInitialValues({
        'trip_plans_guest': jsonEncode([
          TripPlan(id: 'a', title: 'Petra weekend', createdAt: DateTime(2026, 11, 1)).toJson(),
          TripPlan(id: 'b', title: 'Wadi Rum nights', createdAt: DateTime(2026, 11, 2)).toJson(),
        ]),
      });
      store.debugReset();
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => addToTripWithFeedback(context,
                  kind: TripItemKind.food, title: 'Um Khaled Kitchen', pricePerPerson: 8),
              child: const Text('add'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('add'));
      await tester.pumpAndSettle();
      expect(find.text('Add "Um Khaled Kitchen" to which trip?'), findsOneWidget);
      await tester.tap(find.text('Wadi Rum nights'));
      await tester.pumpAndSettle();
      expect(store.byId('b')!.items.single.title, 'Um Khaled Kitchen');
      expect(store.byId('a')!.items, isEmpty);
      expect(find.textContaining('saved on this device'), findsOneWidget);
    });
  });

  group('local people and services', () {
    test('guide locations are places, not language lists', () {
      for (final g in demoGuides) {
        expect(g.location.contains('English'), isFalse, reason: g.name);
        expect(g.price, greaterThan(0));
      }
    });

    testWidgets('Meet local Jordan opens guides and local food', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SingleChildScrollView(padding: EdgeInsets.all(16), child: LocalServicesGrid())),
      ));
      expect(find.text('Local guides'), findsOneWidget);
      expect(find.text('Local food'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('Packages'), findsOneWidget);
      await tester.tap(find.text('Local guides'));
      await tester.pumpAndSettle();
      expect(find.byType(GuidesScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(GuidesScreen))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Local food'));
      await tester.pumpAndSettle();
      // Since Dec 2026 "Local food" opens the sourced restaurant list.
      expect(find.byType(RestaurantsScreen), findsOneWidget);
    });
  });
}
