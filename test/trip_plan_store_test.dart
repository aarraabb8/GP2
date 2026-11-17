import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:jordan_side/features/trips/models/trip_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final store = TripPlanStore.instance;
  late String? Function() originalRealUserId;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null; // nobody signed in → "guest"
    store.debugReset();
  });

  tearDown(() {
    DemoMode.end();
    DemoMode.debugEnabledOverride = null;
    DemoMode.realUserId = originalRealUserId;
    store.debugReset();
  });

  test('adding to an empty store creates "My Jordan trip"', () async {
    final plan = await store.addItem(
      kind: TripItemKind.food,
      title: 'Um Khaled Kitchen',
      pricePerPerson: 8,
    );
    expect(plan.title, 'My Jordan trip');
    expect(store.plans, hasLength(1));
    expect(plan.items.single.title, 'Um Khaled Kitchen');
  });

  test('total is the per-person sum times travellers', () async {
    await store.addItem(
        kind: TripItemKind.guide, title: 'Hamza', pricePerPerson: 30);
    final plan = await store.addItem(
        kind: TripItemKind.transport, title: 'Jeep', pricePerPerson: 12);
    expect(plan.total, 42);
    await store.update(plan.copyWith(people: 3));
    expect(store.byId(plan.id)!.total, 126);
  });

  test('adding the same service twice does not duplicate it', () async {
    await store.addItem(
        kind: TripItemKind.food, title: 'Siq Café', pricePerPerson: 4);
    final plan = await store.addItem(
        kind: TripItemKind.food, title: 'Siq Café', pricePerPerson: 4);
    expect(plan.items, hasLength(1));
  });

  test('items go to the plan that was opened last', () async {
    final petra = await store.createPlan(title: 'Petra');
    await store.createPlan(title: 'Dana');
    store.setActive(petra.id);
    await store.addItem(
        kind: TripItemKind.guide, title: 'Hamza', pricePerPerson: 30);
    expect(store.byId(petra.id)!.items, hasLength(1));
  });

  test('remove item and delete plan', () async {
    final plan = await store.addItem(
        kind: TripItemKind.food, title: 'Siq Café', pricePerPerson: 4);
    await store.removeItem(plan.id, plan.items.single.id);
    expect(store.byId(plan.id)!.items, isEmpty);
    await store.delete(plan.id);
    expect(store.plans, isEmpty);
  });

  test('plans survive a reload from device storage', () async {
    final plan = await store.createPlan(title: 'Wadi Rum', region: 'Aqaba');
    store.debugReset();
    await store.ensureLoaded();
    expect(store.byId(plan.id)?.title, 'Wadi Rum');
    expect(store.byId(plan.id)?.region, 'Aqaba');
  });

  test('demo plans are stored apart from other accounts', () async {
    await store.createPlan(title: 'Guest plan');

    DemoMode.debugEnabledOverride = true;
    DemoMode.start();
    await store.ensureLoaded(); // switches to the demo account
    expect(store.plans, isEmpty);
    await store.createPlan(title: 'Demo plan');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('trip_plans_guest'), contains('Guest plan'));
    expect(prefs.getString('trip_plans_guest'), isNot(contains('Demo plan')));
    expect(
      prefs.getString('trip_plans_${DemoMode.demoUserId}'),
      contains('Demo plan'),
    );
  });
}
