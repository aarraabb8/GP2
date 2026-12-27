import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jordan_side/features/discover/data/demo_discover_catalog.dart';
import 'package:jordan_side/features/discover/data/discover_store.dart';
import 'package:jordan_side/features/discover/models/live_destination.dart';
import 'package:jordan_side/features/discover/widgets/category_widgets.dart';
import 'package:jordan_side/features/discover/widgets/discover_widgets.dart';
import 'package:jordan_side/features/explore/places_explore_screen.dart';
import 'package:jordan_side/features/trips/data/trip_plan_store.dart';
import 'package:jordan_side/features/trips/models/trip_plan.dart';
import 'package:jordan_side/features/trips/screens/trip_details_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// The real Supabase client against a fake server in memory. This checks the
// app's requests, not the live project's rules.

const userA = '11111111-1111-4111-8111-111111111111';
const userB = '22222222-2222-4222-8222-222222222222';
const uuids = {'umm-al-jimal': 'aaaaaaaa-0000-4000-8000-000000000001', 'petra': 'aaaaaaaa-0000-4000-8000-000000000002'};

List<Map<String, Object?>> get destinations => [
      {'id': uuids['umm-al-jimal'], 'slug': 'umm-al-jimal', 'title': 'Umm al-Jimal', 'title_ar': 'أم الجمال', 'region': 'Mafraq', 'activity_type': 'sightseeing', 'description': 'Basalt town.'},
      {'id': uuids['petra'], 'slug': 'petra', 'title': 'Petra', 'title_ar': 'البتراء', 'region': "Ma'an", 'activity_type': 'sightseeing', 'description': 'Rose city.'},
    ];

class _Server {
  /// (tourist_id, destination_id)
  final rows = <(String, String)>{};
  final calls = <String>[];
  bool refuseWrites = false, placesDown = false;
  String user = userA;

  http.Response _json(http.Request r, Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, request: r, headers: {'content-type': 'application/json; charset=utf-8'});

  static String? _sub(http.Request r) {
    final parts = (r.headers['Authorization'] ?? r.headers['authorization'] ?? '').split('.');
    return parts.length < 3 ? null : (jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map)['sub'] as String?;
  }

  Future<http.Response> answer(http.Request r) async {
    final table = r.url.path.split('/').last;
    if (r.url.path.startsWith('/auth/')) return table == 'token' ? _json(r, session(user)) : _json(r, <String, Object?>{});
    if (table == 'destinations') return placesDown ? _json(r, {'message': 'down'}, 500) : _json(r, destinations);
    if (table != 'wishlist') return _json(r, <Object>[]);
    final me = _sub(r);
    calls.add(r.method);
    if (r.method == 'GET') {
      return _json(r, [
        for (final (t, d) in rows)
          if (t == me) {'destination_id': d, 'destinations': {'slug': uuids.entries.firstWhere((e) => e.value == d).key}},
      ]);
    }
    if (refuseWrites) return _json(r, {'code': '23503', 'message': 'no user row', 'details': null, 'hint': null}, 409);
    if (r.method == 'POST') {
      expect(r.url.queryParameters['on_conflict'], 'tourist_id,destination_id');
      expect(r.headers['Prefer'], contains('resolution=ignore-duplicates'));
      for (final m in (jsonDecode(r.body) as List).cast<Map<String, Object?>>()) {
        expect(m['tourist_id'], me);
        rows.add((m['tourist_id']! as String, m['destination_id']! as String));
      }
    } else if (r.method == 'DELETE') {
      final t = r.url.queryParameters['tourist_id']!.substring(3), d = r.url.queryParameters['destination_id']!.substring(3);
      expect(t, me);
      rows.remove((t, d));
    }
    return http.Response('', 201, request: r);
  }
}

Map<String, Object?> session(String id) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final expires = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token': '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': id, 'exp': expires})}.c2ln',
    'token_type': 'bearer',
    'expires_in': 3600,
    'expires_at': expires,
    'refresh_token': 'refresh',
    'user': {
      'id': id, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'traveller@example.com',
      'app_metadata': <String, Object?>{}, 'user_metadata': <String, Object?>{}, 'created_at': '2026-12-01T00:00:00Z',
    },
  };
}

void main() {
  late _Server server;
  final store = DiscoverStore.instance;
  const key = DiscoverStore.favoritesKey;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      httpClient: MockClient((r) => server.answer(r)),
      authOptions: const FlutterAuthClientOptions(localStorage: EmptyLocalStorage(), detectSessionInUri: false, autoRefreshToken: false),
    );
    DiscoverCatalogStore.instance.debugReset();
    await store.debugRestart();
  });
  tearDown(() async {
    DiscoverCatalogStore.instance.debugReset();
    await Supabase.instance.dispose();
  });

  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await store.loadFavorites();
  }

  Future<void> signIn([String id = userA]) async {
    server.user = id;
    await Supabase.instance.client.auth.signInWithPassword(email: 'traveller@example.com', password: 'test-only');
    await settle();
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    await settle();
  }

  Future<List<String>?> onDevice([String? user]) async =>
      (await SharedPreferences.getInstance()).getStringList(user == null ? key : '${key}_$user');

  test('signed in: a heart adds the row and removing it deletes the row', () async {
    await DiscoverCatalogStore.instance.ensureLive();
    await signIn();
    final done = store.toggle('umm-al-jimal');
    expect(store.isSaved('umm-al-jimal'), isTrue, reason: 'changes before the server answers');
    expect(await done, isTrue);
    expect(server.rows, {(userA, uuids['umm-al-jimal']!)});
    expect(await onDevice(), isNull);
    expect(await store.toggle('umm-al-jimal'), isTrue);
    expect(server.rows, isEmpty);
    expect(store.isSaved('umm-al-jimal'), isFalse);
  });

  test('another device with the same account shows the hearts', () async {
    server.rows.add((userA, uuids['umm-al-jimal']!));
    server.rows.add((userB, uuids['petra']!));
    await signIn();
    expect(store.favorites, {'umm-al-jimal'});
  });

  test('quick on, off, on ends saved, in that order', () async {
    await DiscoverCatalogStore.instance.ensureLive();
    await signIn();
    server.calls.clear();
    await Future.wait([store.toggle('petra'), store.toggle('petra'), store.toggle('petra')]);
    expect(server.calls, ['POST', 'DELETE', 'POST']);
    expect(store.isSaved('petra'), isTrue);
    expect(server.rows, hasLength(1));
  });

  test('a refused save goes back, both ways', () async {
    await DiscoverCatalogStore.instance.ensureLive();
    server.rows.add((userA, uuids['petra']!));
    await signIn();
    server.refuseWrites = true;
    expect(await store.toggle('umm-al-jimal'), isFalse);
    expect(await store.toggle('petra'), isFalse);
    expect(store.favorites, {'petra'});
  });

  test('guest hearts move to the account; signing out empties the hearts', () async {
    await DiscoverCatalogStore.instance.ensureLive();
    await store.toggle('umm-al-jimal');
    expect(await onDevice(), ['umm-al-jimal']);
    expect(server.calls, isEmpty);
    await signIn();
    expect(server.rows, {(userA, uuids['umm-al-jimal']!)});
    expect(await onDevice(), isNull);
    expect(await onDevice(userA), isNull);

    await signOut();
    expect(store.favorites, isEmpty);
    await signIn(userB);
    expect(store.favorites, isEmpty);
    expect(server.rows, hasLength(1));
    await signOut();
    await signIn();
    expect(store.favorites, {'umm-al-jimal'});
  });

  test('hearts that cannot be sent wait under the account and never reach the next person', () async {
    server.placesDown = true;
    await store.toggle('umm-al-jimal');
    await signIn();
    expect(server.rows, isEmpty);
    expect(store.isSaved('umm-al-jimal'), isTrue);
    expect(await onDevice(), isNull);
    await signOut();
    expect(store.favorites, isEmpty);
    await signIn(userB);
    expect(store.favorites, isEmpty);
    await signOut();

    server.placesDown = false;
    await signIn();
    expect(server.rows, {(userA, uuids['umm-al-jimal']!)});
    expect(await onDevice(userA), isNull);
  });

  test('once the server answers only real places are left; without it the bundled ones stay', () async {
    server.placesDown = true;
    final catalogue = DiscoverCatalogStore.instance;
    await catalogue.ensureLive();
    expect(catalogue.items, hasLength(demoDiscoverItems.length));
    server.placesDown = false;
    await catalogue.ensureLive();
    expect(catalogue.items.map((i) => i.id), ['umm-al-jimal', 'petra']);
    expect(catalogue.items.every((i) => i is LiveDestination && !i.isDemo && i.serverId == uuids[i.id]), isTrue);
    expect(catalogue.items.last.areaEn, 'Wadi Musa', reason: 'still takes the town from the bundled record');
  });

  for (final ar in const [false, true]) {
    Future<void> pump(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: child)));
      await tester.pumpAndSettle();
    }

    testWidgets('Explore has no demo note next to real places, and a failed heart says so (${ar ? 'Arabic' : 'English'})', (tester) async {
      await tester.runAsync(() async {
        await DiscoverCatalogStore.instance.ensureLive();
        await signIn();
      });
      await pump(tester, const PlacesExploreScreen());
      expect(find.text(ar ? 'نتيجتان' : '2 results', skipOffstage: false), findsOneWidget);
      expect(find.textContaining(ar ? 'تجريبي' : 'demo', skipOffstage: false), findsNothing);

      await pump(tester, const Scaffold(body: SaveButton('petra')));
      server.refuseWrites = true;
      await tester.runAsync(() async {
        await tester.tap(find.byType(IconButton));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(ar ? 'ما قدرنا نحفظ التغيير، جرّب مرة ثانية' : "Couldn't save, try again"), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    });

    testWidgets('a plan names the total honestly (${ar ? 'Arabic' : 'English'})', (tester) async {
      // An older debug-only notice of this screen, about ink on its cards.
      final report = FlutterError.onError;
      FlutterError.onError = (d) => '${d.exception}'.startsWith('ListTile background color') ? null : report!(d);
      addTearDown(() => FlutterError.onError = report);
      final plan = (await tester.runAsync(() => TripPlanStore.instance.createPlan(title: 'Umm al-Jimal')))!;
      await tester.runAsync(() async {
        await TripPlanStore.instance.addItem(kind: TripItemKind.activity, title: 'Amman Citadel', pricePerPerson: 0, detail: 'Day 1 · 10:30');
        await TripPlanStore.instance.addItem(kind: TripItemKind.transport, title: 'Amman → Madaba', pricePerPerson: 0, detail: 'Day 2 · 08:00');
      });
      await pump(tester, TripDetailsScreen(planId: plan.id));
      final note = find.text(ar ? 'لا يشمل تذاكر الدخول. راجع صفحة المكان.' : 'Entry tickets not included. See the place page.', skipOffstage: false);
      await tester.scrollUntilVisible(note, 200, scrollable: find.byType(Scrollable).first);
      expect(note, findsOneWidget);
      expect(find.text(ar ? 'إجمالي الخدمات' : 'Services total', skipOffstage: false), findsOneWidget);
      FlutterError.onError = report;
      if (ar) {
        expect(find.textContaining(RegExp('Citadel|Madaba|Day '), skipOffstage: false), findsNothing);
        expect(find.text('اليوم 1 · 10:30', skipOffstage: false), findsOneWidget);
      }
      expect(find.text('Estimated total'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
