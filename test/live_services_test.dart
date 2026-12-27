import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/data/live_service.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/js_back_button.dart';
import 'package:jordan_side/core/widgets/server_messages.dart';
import 'package:jordan_side/features/activities/data/activity_store.dart';
import 'package:jordan_side/features/activities/models/activity.dart';
import 'package:jordan_side/features/activities/screens/activity_screens.dart';
import 'package:jordan_side/features/activities/screens/group_screens.dart';
import 'package:jordan_side/features/cooks/data/cook_store.dart';
import 'package:jordan_side/features/cooks/screens/cook_screens.dart';
import 'package:jordan_side/features/cooks/screens/cook_workspace_screen.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/notifications/data/notification_store.dart';
import 'package:jordan_side/features/notifications/screens/notification_list.dart';
import 'package:jordan_side/features/rewards/data/rewards_store.dart';
import 'package:jordan_side/features/rewards/screens/rewards_screens.dart';
import 'package:jordan_side/features/transport/data/ride_store.dart';
import 'package:jordan_side/features/transport/models/ride.dart';
import 'package:jordan_side/features/transport/screens/ride_screens.dart';
import 'package:jordan_side/features/transport/screens/transport_workspace_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The same answers the server functions of 27 Dec 2026 give, kept in memory.
class _Server implements ServerCalls {
  @override
  String? userId = 'me';
  @override
  bool get signedIn => userId != null;

  final calls = <(String, Map<String, Object?>)>[];
  final answers = <String, Object?>{};

  /// Thrown for every function in here.
  final failures = <String, BackendFailure>{};
  BackendFailure? down;

  /// How long an answer takes, as on a real network.
  Duration wait = Duration.zero;

  Map<String, Object?> sent(String function) => calls.lastWhere((c) => c.$1 == function).$2;
  bool wasCalled(String function) => calls.any((c) => c.$1 == function);

  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) async {
    calls.add((function, params));
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    final fail = down ?? failures[function];
    if (fail != null) throw fail;
    return answers[function] ?? (function.startsWith('my_points') ? {'entries': <Object?>[], 'vouchers': <Object?>[], 'rewards': <Object?>[]} : null);
  }
}

class _Inbox implements NotificationSource {
  _Inbox(this.items);
  final List<AppNotification> items;
  @override
  Future<List<AppNotification>> load() async => items;
  @override
  Future<void> markRead(String id) async {}
}

String _iso(Duration fromNow) => DateTime.now().add(fromNow).toUtc().toIso8601String();

Map<String, Object?> _activity({String id = 'a1', int taken = 3, String status = 'approved', Duration starts = const Duration(days: 3), Map<String, Object?> more = const {}}) => {
      'id': id, 'kind': 'hike', 'title': 'هايكنج عجلون', 'about': 'مشي هادي بالغابة.', 'town': 'ajloun', 'meeting_point': 'مركز الزوار',
      'starts_at': _iso(starts), 'ends_at': _iso(starts + const Duration(hours: 4)), 'capacity': 5, 'taken': taken, 'price_fils': 5000,
      'difficulty': 'easy', 'distance_km': 8.5, 'min_age': 12, 'bring': 'مي', 'status': status, 'cancel_reason': null,
      'group': {'id': 'g1', 'name': 'قروب المشي', 'about': 'منمشي كل جمعة.', 'town': 'amman', 'link': 'https://example.test/g', 'done': 2},
      ...more,
    };

Map<String, Object?> _group(String status, {List<Object?> activities = const [], String? note}) => {
      'id': 'g1', 'name': 'قروب المشي', 'about': 'منمشي كل جمعة من سنين.', 'town': 'amman', 'link': null, 'contact_phone': '0790000000',
      'licence': null, 'status': status, 'review_note': note, 'activities': activities,
    };

final _kitchen = {
  'id': 'k1', 'name': 'مطبخ أم أحمد', 'town': 'amman', 'words': 'أكل بيتي', 'delivers': true, 'fee': 2000, 'days_before': 1, 'days_off': <Object?>[], 'promised': <Object?>[],
  'dishes': [
    {'id': 'd1', 'name': 'منسف', 'about': 'جميد كركي', 'price': 7500, 'facts': ['meat'], 'max': 20, 'on': true},
  ],
};

final _offer = {
  'id': 'o1', 'provider': 'مواصلات تجريبية', 'from': 'amman', 'to': 'aqaba', 'vehicle': 'saloon', 'seats': 4, 'price_fils': 70000, 'per_person': false, 'hour': 23,
  'pickup': null, 'includes': '', 'days': [1, 2, 3, 4, 5, 6, 7], 'state': 'on', 'review_status': 'approved', 'days_off': <Object?>[], 'taken': <Object?>[],
};

final _reward = {
  'id': 'r1', 'category': 'restaurants', 'kind': 'discount', 'cost': 100, 'level': 1, 'title_en': 'Test coffee', 'title_ar': 'قهوة تجريبية', 'partner_en': 'Test partner',
  'partner_ar': 'شريك تجريبي', 'use_en': 'Show the code', 'use_ar': 'أظهر الرمز', 'days': 30, 'stock': 5,
};

void main() {
  late _Server server;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    ServerCalls.debugSource = server;
    ActivityStore.instance.clear();
    CookStore.instance.clear();
    RideStore.instance.clear();
    RewardsStore.instance.clear();
  });
  tearDown(() => ServerCalls.debugSource = null);

  Future<void> show(WidgetTester tester, Widget page, {bool arabic = false, bool dark = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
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
    final f = find.textContaining(text).last;
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  group('phase', () {
    test('no functions on the server means samples, not an error', () async {
      server.down = const BackendFailure(BackendIssue.missing);
      final s = ActivityStore.instance;
      await s.ensureLoaded();
      expect(s.phase, ServicePhase.preview);
      expect(s.open, isNotEmpty);
      expect(s.open.every((a) => a.sample), isTrue);
    });

    test('a server that is out of reach is not mistaken for a missing one, and a later answer recovers', () async {
      server.down = const BackendFailure(BackendIssue.offline);
      final s = ActivityStore.instance;
      await s.ensureLoaded();
      expect(s.phase, ServicePhase.failed);
      expect(s.open, isEmpty);
      server
        ..down = null
        ..answers['activity_board'] = [_activity()];
      await s.ensureLoaded();
      expect(s.phase, ServicePhase.live);
      expect(s.open.single.sample, isFalse);
    });

    test('an answer the app does not understand is a failure, not a crash', () async {
      server.answers['my_points'] = <Object?>[];
      await RewardsStore.instance.ensureLoaded();
      expect(RewardsStore.instance.phase, ServicePhase.failed);
    });

    test('personal lists are not shown to the next account', () async {
      server.answers['my_activities'] = [_activity(more: {'people': 2})];
      final s = ActivityStore.instance;
      await s.ensureLoaded();
      expect(s.joined, hasLength(1));
      server.userId = 'someone-else';
      expect(s.joined, isEmpty);
      expect(s.group, isNull);
    });
  });

  group('activities', () {
    testWidgets('a guest sees an activity and is asked to sign in', (tester) async {
      server
        ..userId = null
        ..answers['activity_board'] = [_activity()];
      await show(tester, const ActivityScreen(activityId: 'a1'));
      await tester.scrollUntilVisible(find.text('Sign in to continue'), 300, scrollable: find.byType(Scrollable).first);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      expect(server.wasCalled('my_activities'), isFalse);
    });

    testWidgets('joining sends the people and the phone, once', (tester) async {
      server.answers['activity_board'] = [_activity()];
      await show(tester, const ActivityScreen(activityId: 'a1'));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('phone')), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('phone')), '12');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull, reason: 'a wrong phone number');
      await tester.enterText(find.byKey(const ValueKey('phone')), '0791111111');
      await tester.pumpAndSettle();
      server.answers['my_activities'] = [_activity(taken: 4, more: {'people': 1, 'contact_phone': '0790000000'})];
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(server.sent('join_activity'), {'p_activity': 'a1', 'p_people': 1, 'p_phone': '0791111111'});
      expect(server.calls.where((c) => c.$1 == 'join_activity'), hasLength(1));
      await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.text('You joined'), findsOneWidget);
      expect(find.textContaining('0790000000'), findsOneWidget);
    });

    testWidgets('a refusal of the server is shown and nothing changes', (tester) async {
      server
        ..answers['activity_board'] = [_activity()]
        ..failures['join_activity'] = const BackendFailure(BackendIssue.refused, 'Say why.');
      await show(tester, const ActivityScreen(activityId: 'a1'), arabic: true);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.textContaining('اكتب السبب'), findsOneWidget);
      expect(find.text('أنت مشترك'), findsNothing);
    });

    testWidgets('a full or started activity cannot be joined', (tester) async {
      server.answers['activity_board'] = [_activity(taken: 5), _activity(id: 'a2', starts: const Duration(hours: -1))];
      for (final id in ['a1', 'a2']) {
        await show(tester, ActivityScreen(activityId: id));
        expect(find.byType(FilledButton), findsNothing, reason: id);
      }
    });

    testWidgets('kind filter', (tester) async {
      server.answers['activity_board'] = [_activity(), _activity(id: 'a2', more: {'kind': 'camping', 'title': 'تخييم رم'})];
      await show(tester, const ActivitiesScreen());
      expect(find.byType(ActivityTile), findsNWidgets(2));
      await tapText(tester, 'Camping');
      expect(tester.widget<ActivityTile>(find.byType(ActivityTile)).activity.kind, ActivityKind.camping);
      await tapText(tester, 'Evening gathering');
      expect(find.byType(ActivityTile), findsNothing);
      expect(find.text('Nothing here with this choice'), findsOneWidget);
    });
  });

  group('my group', () {
    testWidgets('registering sends the form; a link without https is completed', (tester) async {
      await show(tester, const MyGroupScreen());
      await tapText(tester, 'Register my group');
      final fields = find.byType(TextField);
      final send = find.widgetWithText(FilledButton, 'Send for review');
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      await tester.enterText(fields.at(0), 'Test group');
      await tester.enterText(fields.at(1), 'We walk every Friday since 2020.');
      await tester.enterText(fields.at(2), '0790000000');
      await tester.enterText(fields.at(3), 'instagram.com/test');
      await tester.pumpAndSettle();
      server.answers['my_activity_group'] = _group('pending');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(server.sent('save_activity_group'), {
        'p_name': 'Test group', 'p_about': 'We walk every Friday since 2020.', 'p_town': 'amman', 'p_phone': '0790000000', 'p_link': 'https://instagram.com/test', 'p_licence': '',
      });
      expect(find.text('JordanSide is checking your group'), findsOneWidget);
      expect(find.text('New activity'), findsNothing);
    });

    testWidgets('a rejected group reads the reason; a suspended one cannot add activities', (tester) async {
      server.answers['my_activity_group'] = _group('rejected', note: 'الصفحة ما بتفتح');
      await show(tester, const MyGroupScreen());
      expect(find.textContaining('الصفحة ما بتفتح'), findsOneWidget);
      expect(find.text('Edit and send again'), findsOneWidget);
      server.answers['my_activity_group'] = _group('suspended', note: 'x');
      await show(tester, const MyGroupScreen());
      expect(find.text('New activity'), findsNothing);
      expect(find.byTooltip('Edit the group'), findsNothing);
    });

    testWidgets('a new activity is sent with fils and utc times', (tester) async {
      server.answers['my_activity_group'] = _group('approved');
      await show(tester, const MyGroupScreen());
      await tapText(tester, 'New activity');
      await tester.enterText(find.byKey(const ValueKey('activity-title')), 'Friday hike');
      await tester.enterText(find.byKey(const ValueKey('activity-about')), 'A calm walk in the forest.');
      await tester.ensureVisible(find.byKey(const ValueKey('activity-meeting')));
      await tester.enterText(find.byKey(const ValueKey('activity-meeting')), 'Visitor centre');
      await tester.scrollUntilVisible(find.widgetWithText(TextField, 'Price per person (JOD)'), 300, scrollable: find.byType(Scrollable).first);
      await tester.enterText(find.widgetWithText(TextField, 'Price per person (JOD)'), '5,5');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Send for review'));
      await tester.pumpAndSettle();
      final p = server.sent('save_activity');
      expect(p['p_id'], isNull);
      expect(p['p_kind'], 'hike');
      expect(p['p_price_fils'], 5500);
      expect(p['p_capacity'], 15);
      expect(p['p_starts'], endsWith('Z'));
      expect(DateTime.parse(p['p_ends']! as String).difference(DateTime.parse(p['p_starts']! as String)), const Duration(hours: 4));
    });

    testWidgets('people list, attendance after the start, cancelling with a reason before it', (tester) async {
      server
        ..answers['my_activity_group'] = _group('approved', activities: [_activity(starts: const Duration(hours: -1)), _activity(id: 'a2')])
        ..answers['activity_people'] = [
          {'user_id': 'u1', 'name': 'Test Person', 'people': 2, 'phone': '0791111111', 'attended': null},
        ];
      await ActivityStore.instance.loadGroup();
      await show(tester, const ManageActivityScreen(activityId: 'a1'));
      expect(find.text('Cancel the activity'), findsNothing);
      await tapText(tester, 'Came');
      expect(server.sent('mark_attendance'), {'p_activity': 'a1', 'p_user': 'u1', 'p_attended': true});

      await show(tester, const ManageActivityScreen(activityId: 'a2'));
      expect(find.text('Came'), findsNothing, reason: 'it has not started');
      await tapText(tester, 'Cancel the activity');
      await tester.enterText(find.byType(TextField), 'Heavy rain');
      await tester.pumpAndSettle();
      await tapText(tester, 'Cancel the activity');
      expect(server.sent('cancel_activity'), {'p_activity': 'a2', 'p_reason': 'Heavy rain'});
    });
  });

  testWidgets('a notification opens what it is about', (tester) async {
    server.answers['my_food_orders'] = [
      {
        'id': 'f1', 'cook_id': 'k1', 'number': 'F-1', 'cook_name': 'Test kitchen', 'when': _iso(const Duration(days: 1)), 'created_at': _iso(Duration.zero), 'status': 'accepted',
        'delivery': 2000, 'lines': [{'id': 'd1', 'name': 'Mansaf', 'n': 1, 'price': 7500}],
      },
    ];
    AppNotification n(String id, String type, Map<String, Object?> data) => AppNotification(id: id, type: type, title: id, body: '', createdAt: DateTime(2026, 12, 27), isRead: true, data: data);
    await show(tester, Scaffold(body: NotificationList(source: _Inbox([
      n('known', 'food_accepted', {'order_id': 'f1'}),
      n('gone', 'food_accepted', {'order_id': 'f2'}),
    ]))));
    await tapText(tester, 'gone');
    expect(find.textContaining('Could not open this now'), findsOneWidget);
    await tapText(tester, 'known');
    expect(find.byType(FoodOrderStatusScreen), findsOneWidget);
  });

  test('live kitchens, orders and rides are not samples', () async {
    server
      ..answers['home_cooks'] = [_kitchen]
      ..answers['ride_board'] = [_offer];
    await Future.wait([CookStore.instance.ensureLoaded(), RideStore.instance.ensureLoaded()]);
    final k = CookStore.instance.cooks.single;
    expect((k.sample, k.menu.single.price.fils), (false, 7500));
    expect(CookStore.instance.visitorOrders, isEmpty);
    expect(RideStore.instance.phase, ServicePhase.live);
  });

  Map<String, Object?> foodOrder({String status = 'waiting'}) => {
        'id': 'f1', 'cook_id': 'k1', 'cook_name': 'مطبخ أم أحمد', 'number': '1001', 'lines': [{'id': 'd1', 'name': 'منسف', 'n': 1, 'price': 7500}],
        'when': _iso(const Duration(days: 2)), 'created_at': _iso(Duration.zero), 'status': status, 'delivery': 2000, 'person': 'سائح تجريبي',
      };

  Map<String, Object?> ride({required Duration made, required Duration leaves}) => {
        'id': 'r1', 'offer': 'o1', 'provider': 'مواصلات تجريبية', 'from': 'amman', 'to': 'aqaba', 'start': _iso(leaves), 'people': 1, 'seats': 1,
        'pickup': '', 'price_fils': 70000, 'per_person': false, 'status': 'waiting', 'created_at': _iso(made), 'passenger': 'سائح تجريبي',
      };

  for (final listed in [true, false]) {
    testWidgets('a sent food order empties the basket (${listed ? 'order listed' : 'list not read again'})', (tester) async {
      server
        ..answers['home_cooks'] = [_kitchen]
        ..answers['place_food_order'] = 'f1';
      await CookStore.instance.ensureLoaded();
      await show(tester, Builder(builder: (c) => Scaffold(body: TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const CookScreen(cookId: 'k1'))), child: const Text('start')))));
      await tapText(tester, 'start');
      FilledButton order() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Order for delivery'));
      expect(order().onPressed, isNull);
      Future<void> pick() async {
        final add = find.byIcon(Icons.add).first;
        await tester.ensureVisible(add);
        await tester.pumpAndSettle();
        await tester.tap(add);
        await tester.pumpAndSettle();
      }

      await pick();
      // Going back without sending keeps the basket.
      await tapText(tester, 'Order for delivery');
      await tester.tap(find.byType(JsBackButton).last);
      await tester.pumpAndSettle();
      expect(order().onPressed, isNotNull);

      await tapText(tester, 'Order for delivery');
      await tester.ensureVisible(find.byKey(const ValueKey('food-place')));
      await tester.enterText(find.byKey(const ValueKey('food-place')), 'Test hotel');
      await tester.enterText(find.byType(TextField).at(1), '0790000000');
      await tester.pumpAndSettle();
      if (listed) server.answers['my_food_orders'] = [foodOrder()];
      await tapText(tester, 'Send the order');
      expect(server.wasCalled('place_food_order'), isTrue);
      if (listed) {
        await tester.tap(find.byType(JsBackButton).last);
        await tester.pumpAndSettle();
      }
      expect(order().onPressed, isNull, reason: 'the basket is empty');
      expect(server.calls.where((c) => c.$1 == 'place_food_order'), hasLength(1));
    });
  }

  test('a ride request ends after 24 hours or when the ride leaves', () {
    final now = DateTime.now();
    Ride r(Duration made, Duration leaves) => Ride.fromServer(ride(made: made, leaves: leaves), mine: true);
    expect(r(Duration.zero, const Duration(hours: 21, minutes: 15)).hoursLeft(now), 21);
    expect(r(const Duration(hours: -4), const Duration(days: 5)).hoursLeft(now.subtract(const Duration(minutes: 5))), 20);
    expect(r(const Duration(hours: -1), const Duration(minutes: 30)).hoursLeft(now), 0);
    expect(r(const Duration(hours: -1), const Duration(minutes: 30)).isWaiting(now), isTrue);
    expect(r(const Duration(hours: -2), const Duration(minutes: -1)).isExpired(now), isTrue);
    expect(r(const Duration(hours: -25), const Duration(days: 5)).isExpired(now), isTrue);
  });

  testWidgets('a cook sees an order that came in after opening the workspace', (tester) async {
    server
      ..answers['home_cooks'] = [_kitchen]
      ..answers['my_kitchen'] = _kitchen;
    await show(tester, const CookWorkspaceScreen());
    server.wait = const Duration(milliseconds: 300);
    server.answers['cook_orders'] = [foodOrder()];
    await tapText(tester, 'Requests');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('سائح تجريبي'), findsWidgets);
    server.answers['cook_orders'] = <Object?>[];
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('سائح تجريبي'), findsNothing);
  });

  testWidgets('a driver sees a request that came in after opening the workspace', (tester) async {
    server
      ..answers['ride_board'] = [_offer]
      ..answers['my_ride_offers'] = [_offer];
    await show(tester, const TransportWorkspaceScreen());
    server.wait = const Duration(milliseconds: 300);
    server.answers['provider_rides'] = [ride(made: Duration.zero, leaves: const Duration(hours: 10, minutes: 30))];
    await tapText(tester, 'Requests');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('سائح تجريبي'), findsWidgets);
    expect(find.textContaining('10 h left'), findsWidgets);
  });

  testWidgets('the words of a new kitchen stop at the 200 letters the server takes', (tester) async {
    server.answers['home_cooks'] = <Object?>[];
    await show(tester, const CookWorkspaceScreen());
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.maxLength), contains(200));
    expect(tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.maxLength), isNot(contains(300)));
  });

  test('points: balance, reward and voucher come from the server', () async {
    server.answers['my_points'] = {
      'entries': [
        {'id': 'activity:1', 'kind': 'activity', 'points': 50, 'at': _iso(const Duration(days: -2)), 'title_en': 'Hike', 'title_ar': 'هايكنج'},
        {'id': 'trip:1', 'kind': 'privateGuide', 'points': 150, 'at': _iso(const Duration(days: -1)), 'title_en': 'Trip', 'title_ar': 'رحلة'},
      ],
      'vouchers': <Object?>[],
      'rewards': [_reward],
    };
    final s = RewardsStore.instance;
    await s.ensureLoaded();
    expect((s.available, s.balance), (true, 200));
    expect(s.catalog.single.sample, isFalse);
  });

  test('server texts have Arabic', () {
    for (final t in ['Your group was approved', 'New food order', 'How was your trip?']) {
      expect(notificationTitleAr(t), isNot(t));
    }
    expect(notificationTitleAr('Something new'), 'Something new');
  });

  testWidgets('every live screen: Arabic without English, both themes, no overflow', (tester) async {
    server.answers.addAll({
      'activity_board': [_activity(), _activity(id: 'a2', taken: 5)],
      'my_activities': [_activity(id: 'a3', more: {'people': 2, 'contact_phone': '0790000000', 'attended': null, 'reported': true})],
      'my_activity_group': _group('approved', activities: [_activity(), _activity(id: 'a4', status: 'pending'), _activity(id: 'a5', status: 'cancelled')]),
      'activity_people': [
        {'user_id': 'u1', 'name': 'شخص تجريبي', 'people': 2, 'phone': null, 'attended': null},
      ],
      'home_cooks': [_kitchen],
      'my_kitchen': _kitchen,
      'ride_board': [_offer],
      'my_ride_offers': [_offer],
      'my_points': {
        'entries': [
          {'id': 'trip:1', 'kind': 'privateGuide', 'points': 150, 'at': _iso(const Duration(days: -1)), 'title_en': 'Trip', 'title_ar': 'رحلة'},
        ],
        'vouchers': <Object?>[],
        'rewards': [_reward],
      },
    });
    await ActivityStore.instance.loadGroup();
    final pages = <String, Widget Function()>{
      'activities': () => const ActivitiesScreen(),
      'activity': () => const ActivityScreen(activityId: 'a1'),
      'joined': () => const ActivityScreen(activityId: 'a3'),
      'group': () => const MyGroupScreen(),
      'group form': () => const GroupFormScreen(),
      'activity form': () => const ActivityFormScreen(),
      'manage': () => const ManageActivityScreen(activityId: 'a1'),
      'cooks': () => const HomeCooksScreen(),
      'cook': () => const CookScreen(cookId: 'k1'),
      'kitchen': () => const CookWorkspaceScreen(),
      'rides': () => const TransportWorkspaceScreen(),
      'ride offers': () => RideOffersScreen(from: JordanTown.amman, to: JordanTown.aqaba, date: DateTime.now().add(const Duration(days: 1)), people: 2),
      'points': () => const PointsRewardsScreen(),
    };
    final latin = RegExp(r'[A-Za-z]{2,}');
    for (final MapEntry(key: name, value: page) in pages.entries) {
      for (final (arabic, dark) in [(true, true), (true, false), (false, true)]) {
        await show(tester, page(), arabic: arabic, dark: dark);
        expect(tester.takeException(), isNull, reason: name);
        final list = find.byType(Scrollable);
        for (var i = 0; i < 4; i++) {
          if (arabic) {
            final english = [
              for (final t in tester.widgetList<Text>(find.byType(Text)))
                if (latin.hasMatch((t.data ?? '').replaceAll('JordanSide', ''))) t.data,
            ];
            expect(english, isEmpty, reason: name);
          }
          if (list.evaluate().isEmpty) break;
          await tester.drag(list.first, const Offset(0, -500), warnIfMissed: false);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull, reason: name);
      }
    }
  });
}
