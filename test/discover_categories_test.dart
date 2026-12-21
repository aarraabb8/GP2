import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/demo/demo_mode.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/discover/data/demo_discover_catalog.dart';
import 'package:jordan_side/features/discover/data/discover_store.dart';
import 'package:jordan_side/features/discover/models/discover_item.dart';
import 'package:jordan_side/features/discover/models/place_data.dart';
import 'package:jordan_side/features/discover/screens/home_screen.dart';
import 'package:jordan_side/features/discover/screens/place_details_screen.dart';
import 'package:jordan_side/features/discover/widgets/category_widgets.dart';
import 'package:jordan_side/features/explore/places_explore_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Routes extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

class _CountingSource implements DiscoverSource {
  _CountingSource(this.items);
  final List<DiscoverItem> items;
  int loads = 0;
  @override
  Future<List<DiscoverItem>> load() async {
    loads++;
    return items;
  }
}

void main() {
  late String? Function() originalRealUserId;
  late _Routes routes;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // Real fonts, so widths match the app in the overflow tests.
    for (final (family, file) in const [
      ('ReadexPro', 'ReadexPro-Regular'),
      ('ReadexPro', 'ReadexPro-Medium'),
      ('ReemKufi', 'ReemKufi-SemiBold'),
      ('CormorantGaramond', 'CormorantGaramond-SemiBold'),
    ]) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await Supabase.initialize(
      url: 'https://placeholder-test-project.supabase.co',
      publishableKey: 'test-only-placeholder-key',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalRealUserId = DemoMode.realUserId;
    DemoMode.realUserId = () => null;
    DiscoverCatalogStore.instance.debugReset();
    routes = _Routes();
  });

  tearDown(() {
    DemoMode.realUserId = originalRealUserId;
    DiscoverCatalogStore.debugSource = null;
    DiscoverCatalogStore.instance.debugReset();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(390, 844),
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      navigatorObservers: [routes],
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(textDirection: direction, child: c!),
      ),
      home: child,
    ));
    await tester.pumpAndSettle();
  }

  final bar = find.byType(DiscoverCategoryBar);
  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.descendant(of: bar, matching: find.text(label));
    // Move only the chip row, as a finger would, not the page.
    Scrollable.of(tester.element(chip)).position.ensureVisible(tester.renderObject(chip), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  DiscoverCategory? selected(WidgetTester tester) => tester.widget<DiscoverCategoryBar>(bar).selected;
  List<DiscoverItem> shown(WidgetTester tester) =>
      tester.widgetList<DiscoverCard>(find.byType(DiscoverCard, skipOffstage: false)).map((c) => c.item).toList();

  /// Scrolls to the end and collects every card on the way.
  Future<Set<String>> allShown(WidgetTester tester) async {
    final ids = <String>{};
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(0);
    await tester.pumpAndSettle();
    while (true) {
      ids.addAll(shown(tester).map((i) => i.id));
      if (position.pixels >= position.maxScrollExtent) break;
      position.jumpTo((position.pixels + 400).clamp(0, position.maxScrollExtent));
      await tester.pumpAndSettle();
    }
    return ids;
  }

  Set<String> idsOf(DiscoverCategory? c) => filterDiscover(demoDiscoverItems, category: c).map((i) => i.id).toSet();

  group('demo dataset', () {
    test('107 unique records; every category has at least 10', () {
      expect(demoDiscoverItems, hasLength(107));
      expect(demoDiscoverItems.map((i) => i.id).toSet(), hasLength(107));
      expect(demoDiscoverItems.map((i) => i.name).toSet(), hasLength(107));
      expect(demoDiscoverItems.map((i) => i.nameAr).toSet(), hasLength(107));
      for (final c in DiscoverCategory.values) {
        expect(idsOf(c).length, greaterThanOrEqualTo(10), reason: c.name);
      }
    });

    test('records are complete in both languages and photos exist', () {
      final arabic = RegExp('[\u0600-\u06FF]');
      for (final i in demoDiscoverItems) {
        expect(i.description.length, greaterThan(30), reason: i.id);
        for (final ar in [i.nameAr, i.areaAr, i.descriptionAr]) {
          expect(ar, matches(arabic), reason: i.id);
        }
        expect(i.demoRating, inInclusiveRange(1, 5), reason: i.id);
        expect(i.hours, greaterThan(0), reason: i.id);
        if (i.hasPhoto) expect(File(i.image).existsSync(), isTrue, reason: i.image);
      }
    });

    test('ids used by the Passport, gems and saved places still exist', () {
      expect(idsOf(null), containsAll(demoPlaces.map((p) => p.id)));
    });
  });

  group('filterDiscover', () {
    test('never changes the source list and combines with search', () {
      final before = List.of(demoDiscoverItems);
      final petraHikes = filterDiscover(demoDiscoverItems, category: DiscoverCategory.hiking, query: 'petra');
      expect(petraHikes, isNotEmpty);
      expect(petraHikes.every((i) => i.type == DiscoverCategory.hiking), isTrue);
      expect(petraHikes.length, lessThan(filterDiscover(demoDiscoverItems, query: 'petra').length));
      expect(demoDiscoverItems, before);
    });

    test('both Arabic spellings of Petra find the same places', () {
      List<String> ids(String q) => [for (final i in filterDiscover(demoDiscoverItems, query: q)) i.id];
      expect(ids('البتراء'), isNotEmpty);
      expect(ids('البتراء'), ids('البترا'));
    });

    test('Arabic search ignores hamza and diacritics', () {
      expect(filterDiscover(demoDiscoverItems, query: 'ام قيس').map((i) => i.id), contains('umm-qais'));
      expect(filterDiscover(demoDiscoverItems, query: 'عمان').map((i) => i.id), contains('jordan-museum'));
    });
  });

  group('Explore', () {
    testWidgets('chips filter in place, never push a route, All restores everything', (tester) async {
      final source = _CountingSource(demoDiscoverItems);
      DiscoverCatalogStore.debugSource = source;
      await pump(tester, const PlacesExploreScreen());
      final start = routes.pushes;
      expect(selected(tester), isNull);
      expect(find.text('107 results'), findsOneWidget);

      for (final c in [DiscoverCategory.hiking, DiscoverCategory.historical, DiscoverCategory.camping, DiscoverCategory.religious]) {
        await tapChip(tester, c.nameEn);
        expect(selected(tester), c);
        expect(await allShown(tester), idsOf(c), reason: c.name);
      }
      await tapChip(tester, 'All');
      expect(selected(tester), isNull);
      expect(await allShown(tester), idsOf(null));

      expect(routes.pushes, start, reason: 'choosing a category must not navigate');
      expect(source.loads, 1, reason: 'choosing a category must not reload');
      expect(find.byType(PlacesExploreScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a mouse drags the chip row; the choice does not change', (tester) async {
      await pump(tester, const PlacesExploreScreen());
      final row = find.descendant(of: find.byType(DiscoverCategoryBar), matching: find.byType(Scrollable));
      final position = tester.state<ScrollableState>(row).position;
      await tester.drag(row, const Offset(-200, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(100));
      expect(selected(tester), isNull);
      await tester.drag(row, const Offset(400, 0), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(position.pixels, 0);
    });

    testWidgets('details open, and Back keeps category, search and scroll', (tester) async {
      await pump(tester, const PlacesExploreScreen());
      await tapChip(tester, 'Hiking');
      await tester.enterText(find.byType(TextField), 'petra');
      await tester.pumpAndSettle();
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(120);
      await tester.pumpAndSettle();
      final offset = position.pixels;
      expect(offset, greaterThan(0));
      final before = shown(tester).map((i) => i.id).toList();
      final pushes = routes.pushes;

      await tester.tap(find.text('High Place of Sacrifice Trail'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceDetailsScreen), findsOneWidget);
      expect(routes.pushes, pushes + 1);
      expect(find.text('Sample rating'), findsOneWidget);
      expect(find.textContaining('(128)'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceDetailsScreen), findsNothing);
      expect(selected(tester), DiscoverCategory.hiking);
      expect(find.text('petra'), findsOneWidget);
      expect(position.pixels, offset);
      expect(shown(tester).map((i) => i.id), before);
    });

    testWidgets('search with no match offers to clear or search everywhere', (tester) async {
      await pump(tester, const PlacesExploreScreen());
      await tapChip(tester, 'Camping');
      await tester.enterText(find.byType(TextField), 'mosaic');
      await tester.pumpAndSettle();
      expect(shown(tester), isEmpty);
      expect(find.text('0 results'), findsOneWidget);
      await tester.tap(find.text('Search all categories'));
      await tester.pumpAndSettle();
      expect(selected(tester), isNull);
      expect(shown(tester), isNotEmpty);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('107 results'), findsOneWidget);
    });

    testWidgets('a category without records shows the empty state', (tester) async {
      DiscoverCatalogStore.debugSource =
          _CountingSource(filterDiscover(demoDiscoverItems, category: DiscoverCategory.hiking));
      await pump(tester, const PlacesExploreScreen());
      await tapChip(tester, 'Camping');
      expect(find.text('Nothing here yet'), findsOneWidget);
      await tester.tap(find.text('Show all'));
      await tester.pumpAndSettle();
      expect(find.text('13 results'), findsOneWidget);
    });

    for (final (name, size, direction, scale, mode) in const [
      ('small phone, Arabic', Size(320, 640), TextDirection.rtl, 1.0, ThemeMode.light),
      ('phone, Arabic, dark, large text', Size(390, 844), TextDirection.rtl, 1.6, ThemeMode.dark),
      ('phone, English, large text', Size(360, 740), TextDirection.ltr, 1.6, ThemeMode.light),
      ('tablet, English', Size(1024, 768), TextDirection.ltr, 1.0, ThemeMode.light),
    ]) {
      testWidgets('no overflow: $name', (tester) async {
        await pump(tester, const PlacesExploreScreen(), size: size, direction: direction, textScale: scale, mode: mode);
        final rtl = direction == TextDirection.rtl;
        expect(find.text(rtl ? '107 نتيجة' : '107 results', skipOffstage: false), findsOneWidget);
        await tapChip(tester, rtl ? 'مواقع دينية وتراثية' : 'Religious & Heritage Sites');
        expect(await allShown(tester), idsOf(DiscoverCategory.religious));
        tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(DiscoverCard).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DiscoverCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(PlaceDetailsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Home', () {
    testWidgets('Hiking filters Home itself; All brings the sections back', (tester) async {
      await pump(tester, const HomeScreen());
      final start = routes.pushes;
      expect(find.text('Local experiences this week'), findsOneWidget);
      await tapChip(tester, 'Hiking');
      expect(routes.pushes, start);
      expect(find.text('Local experiences this week'), findsNothing);
      expect(find.text('13 results'), findsOneWidget);
      expect(shown(tester).map((i) => i.id).toSet(), idsOf(DiscoverCategory.hiking));

      await tester.tap(find.text('Dana Village Trail'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceDetailsScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(selected(tester), DiscoverCategory.hiking);

      await tapChip(tester, 'All');
      expect(find.text('Local experiences this week'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
