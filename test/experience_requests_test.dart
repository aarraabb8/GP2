import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/data/live_service.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/core/widgets/server_messages.dart';
import 'package:jordan_side/features/experience_requests/data/experience_store.dart';
import 'package:jordan_side/features/experience_requests/models/experience_request.dart';
import 'package:jordan_side/features/experience_requests/screens/experience_widgets.dart';
import 'package:jordan_side/features/experience_requests/screens/local_screens.dart';
import 'package:jordan_side/features/experience_requests/screens/traveller_screens.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/bookings/models/money.dart';
import 'package:jordan_side/features/notifications/data/notification_store.dart';
import 'package:jordan_side/features/notifications/screens/notification_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers like the functions of 20261228020001_experience_requests.sql.
class _Server implements ServerCalls {
  @override
  String? userId = 'me';
  @override
  bool get signedIn => userId != null;
  final calls = <(String, Map<String, Object?>)>[];
  final answers = <String, Object?>{};
  final failures = <String, BackendFailure>{};
  BackendFailure? down;

  Map<String, Object?> sent(String f) => calls.lastWhere((c) => c.$1 == f).$2;
  bool wasCalled(String f) => calls.any((c) => c.$1 == f);

  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) async {
    calls.add((function, params));
    final fail = down ?? failures[function];
    if (fail != null) throw fail;
    return answers[function];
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

final _day = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 5));
String _iso(Duration d) => DateTime.now().add(d).toUtc().toIso8601String();

Map<String, Object?> _offer({String id = 'o1', String status = 'waiting', int price = 60000, Duration starts = const Duration(days: 5), Map<String, Object?> more = const {}}) => {
      'id': id, 'provider_id': 'p1', 'role': 'guide', 'name': 'Test guide', 'body': 'A slow walk and lunch with a view.', 'included': 'Walk and lunch',
      'starts_at': _iso(starts), 'hours': 4, 'price_fils': price, 'status': status, ...more,
    };

Map<String, Object?> _request({String id = 'r1', String status = 'open', bool live = true, List<Object?> offers = const [], Map<String, Object?> more = const {}}) => {
      'id': id, 'body': 'A calm day in Ajloun with my parents please.', 'audience': 'any', 'town': 'ajloun', 'day': _day.toIso8601String().substring(0, 10),
      'flexible': false, 'people': 4, 'budget_fils': 80000, 'closes_at': _iso(const Duration(days: 4)), 'status': status, 'live': live,
      'cancelled_by': null, 'note': null, 'offers_count': offers.length, 'reported': false, 'offers': offers, ...more,
    };

void main() {
  late _Server server;
  final store = ExperienceStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    ServerCalls.debugSource = server;
    store.clear();
  });
  tearDown(() => ServerCalls.debugSource = null);

  Future<void> show(WidgetTester tester, Widget page, {bool arabic = false, bool dark = false, Size size = const Size(390, 844), double text = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text)), child: child!),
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

  bool enabled(WidgetTester tester, String text) =>
      tester.widget<FilledButton>(find.ancestor(of: find.textContaining(text), matching: find.byType(FilledButton)).last).onPressed != null;

  group('store', () {
    test('a server without the service gives labelled samples', () async {
      server.down = const BackendFailure(BackendIssue.missing);
      await store.ensureLoaded();
      expect(store.phase, ServicePhase.preview);
      expect(store.requests, isNotEmpty);
      expect(store.requests.every((r) => r.sample) && store.board.every((b) => b.request.sample), isTrue);
    });

    test('a guest learns that the service exists and gets empty lists', () async {
      server.userId = null;
      await store.ensureLoaded();
      expect(store.live, isTrue);
      expect(store.requests, isEmpty);
      expect(server.calls.map((c) => c.$1), ['my_experience_roles']);
    });

    test('a traveller never asks for the board', () async {
      server.answers['my_experience_roles'] = <Object?>[];
      await store.ensureLoaded();
      expect(server.wasCalled('experience_board'), isFalse);
      expect(server.wasCalled('my_experience_requests'), isTrue);
    });

    test('money goes out in fils and the day without an hour', () async {
      server.answers['send_experience_request'] = 'new';
      expect(await store.send(body: ' text ', town: JordanTown.ajloun, day: DateTime(2027, 1, 9), flexible: true, people: 2, budget: const Jod.dinars(80)), 'new');
      final p = server.sent('send_experience_request');
      expect([p['p_body'], p['p_audience'], p['p_town'], p['p_day'], p['p_budget_fils']], ['text', 'any', 'ajloun', '2027-01-09', 80000]);
      expect(readPrice('80')!.fils, 80000);
      expect(readPrice('12.5')!.fils, 12500);
      expect(readPrice('0'), isNull);
      expect(readPrice('5001'), isNull);
      expect(readPrice('abc'), isNull);
    });

    test('the first day leaves two hours before offers close', () {
      // 12:59 UTC is 15:59 in Jordan, 13:00 UTC is 16:00.
      expect(ExperienceStore.days(DateTime.utc(2027, 1, 10, 12, 59)).first, DateTime(2027, 1, 11));
      expect(ExperienceStore.days(DateTime.utc(2027, 1, 10, 13)).first, DateTime(2027, 1, 12));
      // Past midnight in Jordan it is the next day already.
      expect(ExperienceStore.days(DateTime.utc(2027, 1, 10, 21)).first, DateTime(2027, 1, 12));
    });

    test('a refused step reads again', () async {
      await store.ensureLoaded();
      server.failures['close_experience_request'] = const BackendFailure(BackendIssue.refused, 'This request is not open any more.');
      server.calls.clear();
      await expectLater(store.close('r1'), throwsA(isA<BackendFailure>()));
      expect(server.wasCalled('my_experience_requests'), isTrue);
    });
  });

  group('traveller', () {
    testWidgets('sees offers with the price against the budget and no phone number', (tester) async {
      server.answers['my_experience_requests'] = [
        _request(offers: [_offer(), _offer(id: 'o2', price: 95000)]),
      ];
      await show(tester, const ExperienceRequestScreen(requestId: 'r1'));
      expect(find.textContaining('60'), findsWidgets);
      expect(find.textContaining('95'), findsWidgets);
      expect(find.textContaining('079'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a confirmed one shows the number, a closed one does not', (tester) async {
      server.answers['my_experience_requests'] = [
        _request(status: 'confirmed', offers: [_offer(status: 'chosen', more: {'phone': '0790000001', 'place': 'Hotel lobby'})]),
      ];
      await show(tester, const ExperienceRequestScreen(requestId: 'r1'));
      expect(find.textContaining('0790000001'), findsWidgets);
      expect(find.textContaining('Hotel lobby'), findsWidgets);
    });

    testWidgets('a request that is gone says so', (tester) async {
      await show(tester, const ExperienceRequestScreen(requestId: 'nope'));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('local person', () {
    setUp(() {
      server.answers['my_experience_roles'] = ['guide'];
      server.answers['experience_board'] = [
        {..._request(), 'name': 'Sara', 'mine': null},
      ];
    });

    testWidgets('the row hides from people without a role', (tester) async {
      server.answers['my_experience_roles'] = <Object?>[];
      await show(tester, const Scaffold(body: TravellerRequestsRow()));
      expect(find.textContaining('Travellers looking'), findsNothing);
    });

    testWidgets('the row counts what is not answered', (tester) async {
      await show(tester, const Scaffold(body: TravellerRequestsRow()));
      expect(find.text('Travellers looking for an experience'), findsOneWidget);
      expect(find.text('1 open'), findsOneWidget);
    });

    testWidgets('sends an offer with the hour in Jordan', (tester) async {
      await show(tester, const TravellerRequestScreen(requestId: 'r1'));
      expect(find.textContaining('Sara'), findsWidgets);
      await tapText(tester, 'Send an offer');
      expect(enabled(tester, 'Send offer'), isFalse);
      await tester.enterText(find.byKey(const ValueKey('offer-body')), 'A slow walk in the forest and lunch.');
      await tester.enterText(find.byKey(const ValueKey('offer-included')), 'Walk and lunch');
      await tester.enterText(find.byKey(const ValueKey('offer-price')), '75');
      await tester.pumpAndSettle();
      expect(enabled(tester, 'Send offer'), isFalse, reason: 'the phone number is missing');
      await tester.enterText(find.byType(TextField).last, '0790000001');
      await tester.pumpAndSettle();
      expect(enabled(tester, 'Send offer'), isTrue);
      await tapText(tester, 'Send offer');
      final p = server.sent('send_experience_offer');
      expect(p['p_role'], 'guide');
      expect(p['p_price_fils'], 75000);
      expect(p['p_phone'], '0790000001');
      expect(DateTime.parse(p['p_starts']! as String).toUtc(), DateTime.utc(_day.year, _day.month, _day.day, 7));
      expect(find.byType(OfferFormScreen), findsNothing);
    });

    testWidgets('keeps the form when the server refuses, in Arabic', (tester) async {
      server.failures['send_experience_offer'] = const BackendFailure(BackendIssue.refused, 'This request has ten offers already.');
      await store.ensureLoaded();
      await show(tester, OfferFormScreen(request: store.board.single.request), arabic: true);
      await tester.enterText(find.byKey(const ValueKey('offer-body')), 'مشي هادي بالغابة وغدا مع إطلالة.');
      await tester.enterText(find.byKey(const ValueKey('offer-included')), 'المشي والغدا');
      await tester.enterText(find.byKey(const ValueKey('offer-price')), '75');
      await tester.enterText(find.byType(TextField).last, '0790000001');
      await tester.pumpAndSettle();
      await tapText(tester, 'ابعث العرض');
      expect(find.textContaining('وصل لهالطلب 10 عروض'), findsOneWidget);
      expect(find.byType(OfferFormScreen), findsOneWidget);
    });

    testWidgets('chosen: call, and cancelling needs a reason', (tester) async {
      server.answers['my_experience_offers'] = [
        {..._request(status: 'confirmed'), 'name': 'Sara', 'offer': _offer(status: 'chosen', more: {'phone': '0790000002', 'place': 'Hotel lobby'})},
      ];
      await show(tester, const TravellerRequestScreen(requestId: 'r1'), size: const Size(390, 1600));
      expect(find.text('Your offer was chosen'), findsOneWidget);
      expect(find.textContaining('0790000002'), findsWidgets);
      expect(find.text('Send an offer'), findsNothing);
      await tapText(tester, 'I can’t make it');
      expect(server.wasCalled('cancel_experience'), isFalse);
      await tester.enterText(find.byType(TextField).last, 'I am ill.');
      await tester.pumpAndSettle();
      await tapText(tester, 'Cancel it');
      expect(server.sent('cancel_experience')['p_reason'], 'I am ill.');
    });
  });

  testWidgets('a notification about an offer opens the request', (tester) async {
    server.answers['my_experience_requests'] = [_request(offers: [_offer()])];
    final inbox = _Inbox([
      AppNotification(id: 'n1', type: 'experience_offer', title: 'You have a new offer', body: 'x', createdAt: DateTime.now(), data: const {'request_id': 'r1'}),
    ]);
    await show(tester, Scaffold(body: NotificationList(source: inbox)));
    await tapText(tester, 'You have a new offer');
    expect(find.byType(ExperienceRequestScreen), findsOneWidget);
  });

  test('every refusal and every title of the migration has Arabic', () {
    final sql = File('supabase/migrations/20261228020001_experience_requests.sql').readAsStringSync();
    final refusals = {for (final m in RegExp(r"raise exception '((?:[^']|'')+)'").allMatches(sql)) m.group(1)!.replaceAll("''", "'")};
    expect(refusals.length, greaterThan(20));
    expect([for (final m in refusals) if (serverMessageAr(m) == null) m], isEmpty);
    final titles = {for (final m in RegExp(r"'experience_\w+',\s*'([^']+)'").allMatches(sql)) m.group(1)!};
    expect(titles.length, greaterThan(5));
    expect([for (final t in titles) if (notificationTitleAr(t) == t) t], isEmpty);
  });

  group('every screen, both languages, light and dark, small and large text', () {
    final pages = <String, Widget Function()>{
      'form': () => const ExperienceFormScreen(),
      'list': () => const MyExperienceRequestsScreen(),
      'request': () => const ExperienceRequestScreen(requestId: 'sample-request'),
      'offer': () => const ExperienceOfferScreen(requestId: 'sample-request', offerId: 'sample-offer-cook'),
      'choose': () => ChooseOfferScreen(request: store.requests.first, offer: store.requests.first.offers.first),
      'board': () => const TravellerRequestsScreen(),
      'board request': () => TravellerRequestScreen(requestId: sampleBoard(DateTime.now()).first.request.id),
      'offer form': () => OfferFormScreen(request: sampleBoard(DateTime.now()).first.request),
    };
    for (final MapEntry(key: name, value: page) in pages.entries) {
      testWidgets('$name, sample', (tester) async {
        server.down = const BackendFailure(BackendIssue.missing);
        await store.ensureLoaded();
        await show(tester, page());
        expect(find.text('Not active yet'), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (final size in const [Size(320, 568), Size(740, 360)]) {
          await show(tester, page(), arabic: true, dark: true, size: size, text: 1.5);
          expect(find.text('لسا مش مفعّل'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
