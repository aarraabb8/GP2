import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/cooks/data/cook_store.dart';
import 'package:jordan_side/features/cooks/screens/cook_screens.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/payments/test_payment_screen.dart';
import 'package:jordan_side/features/rewards/data/rewards_store.dart';
import 'package:jordan_side/features/rewards/models/reward.dart';
import 'package:jordan_side/features/rewards/screens/rewards_screens.dart';
import 'package:jordan_side/features/transport/data/ride_store.dart';
import 'package:jordan_side/features/transport/screens/getting_there_screen.dart';
import 'package:jordan_side/features/transport/screens/ride_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Card payment, rewards, rides and home cooks have no server side. In the
/// normal app they can be opened, say so, and never store or send anything.
void main() {
  late String? Function() originalRealUserId;
  final date = DateTime.now().add(const Duration(days: 3));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => 'a-real-user';
    DemoMode.end();
    CookStore.instance.clear();
    RideStore.instance.clear();
    RewardsStore.instance.clear();
  });
  tearDown(() => DemoMode.realUserId = originalRealUserId);

  Future<void> show(WidgetTester tester, Widget page, {bool arabic = false, bool dark = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: page,
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  final pages = <String, Widget Function()>{
    'cooks': () => const HomeCooksScreen(),
    'cook': () => const CookScreen(cookId: 'umm-saeed'),
    'order': () => const FoodOrderScreen(cookId: 'umm-saeed', counts: {'dawali': 2}),
    'points': () => const PointsRewardsScreen(),
    'rewards': () => const RewardsCatalogScreen(),
    'reward': () => RewardDetailScreen(reward: RewardCatalog.all.first),
    'rides': () => RideOffersScreen(from: JordanTown.amman, to: JordanTown.wadiMusa, date: date, people: 2),
    'rides, none on the route': () => RideOffersScreen(from: JordanTown.amman, to: JordanTown.jerash, date: date, people: 2),
    'ride': () => RideOfferScreen(offerId: 'rl-amman-petra', date: date, people: 2),
    'payment': () => const TestPaymentScreen(title: 'x', lines: [('y', Jod.dinars(5))]),
  };
  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name opens and says it is not active', (tester) async {
      await show(tester, page());
      expect(find.text('Not active yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await show(tester, page(), arabic: true, dark: true);
      expect(find.text('لسا مش مفعّل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a ride request, a reward and a card payment stop at the last step', (tester) async {
    await show(tester, pages['ride']!());
    await tapText(tester, 'Send request · JOD 36');
    expect(find.textContaining('No request was sent'), findsOneWidget);
    expect(RideStore.instance.rides, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await show(tester, pages['reward']!());
    await tapText(tester, 'Take for ${RewardCatalog.all.first.cost} points');
    expect(find.textContaining('Nothing was taken'), findsOneWidget);
    expect(RewardsStore.instance.vouchers, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await show(tester, pages['order']!());
    await tester.enterText(find.byKey(const ValueKey('food-place')), 'A hotel');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Continue ·'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Fill in the test card');
    await tester.tap(find.textContaining('Pay JOD'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing was charged'), findsOneWidget);
    expect(CookStore.instance.orders, isEmpty);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  testWidgets('sample rides never appear among the checked prices', (tester) async {
    await show(tester, CompareWaysScreen(from: JordanTown.amman, to: JordanTown.wadiMusa, date: date, people: 2));
    expect(find.text('Sample offer'), findsNothing);
    await tapText(tester, 'See how booking a ride will work');
    expect(find.text('Rum Line'), findsOneWidget);
  });
}
