import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/theme/app_theme.dart';
import 'package:jordan_side/features/assistant/data/suggestions.dart';
import 'package:jordan_side/features/assistant/data/taste.dart';
import 'package:jordan_side/features/assistant/engine/suggestion_model.dart';
import 'package:jordan_side/features/assistant/widgets/suggestion_list.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _items = [
  Suggestion(id: 'a', titleEn: 'A night walk with a long name in Wadi Rum', titleAr: 'مشي ليلي طويل بوادي رم تحت النجوم', source: 'a', left: 3, when: DateTime(2027, 3, 12), item: const SuggestionItem(kind: SuggestionKind.trip, town: JordanTown.wadiRum, tags: {Interest.desert}, hours: 3, price: 25)),
  Suggestion(id: 'b', titleEn: 'Free walk', titleAr: 'مشي مجاني', source: 'b', left: 2, item: const SuggestionItem(kind: SuggestionKind.activity, town: JordanTown.amman, hours: 2, price: 0)),
  Suggestion(id: 'c', titleEn: 'Kitchen', titleAr: 'مطبخ', source: 'c', from: true, item: const SuggestionItem(kind: SuggestionKind.food, town: JordanTown.aqaba, tags: {Interest.food}, hours: 1, price: 4.5)),
  Suggestion(id: 'd', titleEn: 'Unknown', titleAr: 'مجهول', source: 'd', item: const SuggestionItem(kind: SuggestionKind.trip, town: JordanTown.dana, hours: 1)),
];
const _trip = SuggestionTrip(days: 5, month: 3, people: 2, budget: 300, interests: {Interest.desert}, route: {JordanTown.wadiRum});

void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/ReadexPro-Regular.ttf').readAsBytesSync();
    await (FontLoader('ReadexPro')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TasteStore.instance.clear();
  });

  Future<void> pump(WidgetTester t, Widget home, {required bool ar, bool dark = false}) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: Directionality(textDirection: ar ? TextDirection.rtl : TextDirection.ltr, child: c!)),
      home: home,
    ));
    await t.pumpAndSettle();
  }

  for (final ar in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('answer, reason, consent and what was learned (${ar ? 'ar' : 'en'}, ${dark ? 'dark' : 'light'})', (t) async {
        await pump(t, Scaffold(body: SingleChildScrollView(child: SuggestionList(items: _items, trip: _trip))), ar: ar, dark: dark);
        expect(find.textContaining(ar ? '50 من 300 دينار' : '50 of your 300 JOD'), findsOneWidget);
        expect(find.textContaining(ar ? 'ضل 3 أماكن' : '3 places left'), findsOneWidget);
        expect(find.text(ar ? 'مجاني' : 'Free'), findsOneWidget);
        expect(find.text(ar ? 'السعر مش معروف' : 'Price not known'), findsOneWidget);
        expect(find.byKey(const ValueKey('share-yes')), findsNothing);

        await t.tap(find.byKey(const ValueKey('like-0')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        // A quick second tap must not count as agreeing.
        await t.ensureVisible(find.byKey(const ValueKey('share-yes')));
        await t.tap(find.byKey(const ValueKey('share-yes')), warnIfMissed: false);
        await t.pumpAndSettle();
        expect(TasteStore.instance.share, isNull);
        await t.ensureVisible(find.byKey(const ValueKey('dislike-2')));
        await t.tap(find.byKey(const ValueKey('dislike-2')));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(ar ? 'مش من اهتماماتي' : 'Not what I like'));
        await t.tap(find.text(ar ? 'مش من اهتماماتي' : 'Not what I like'));
        await t.pumpAndSettle();
        expect(TasteStore.instance.liked, [Interest.desert]);
        expect(TasteStore.instance.disliked, [Interest.food]);

        // Asked once; a second tap on the same card changes nothing.
        await t.ensureVisible(find.byKey(const ValueKey('share-no')));
        await t.tap(find.byKey(const ValueKey('share-no')));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('share-no')), findsNothing);
        expect(TasteStore.instance.share, isFalse);
        expect(t.takeException(), isNull);

        await pump(t, const TasteScreen(), ar: ar, dark: dark);
        expect(find.text(ar ? 'الصحراء' : 'Desert'), findsOneWidget);
        expect(t.widget<Switch>(find.byKey(const ValueKey('share-switch'))).value, isFalse);
        await t.ensureVisible(find.byKey(const ValueKey('forget')));
        await t.tap(find.byKey(const ValueKey('forget')));
        await t.pumpAndSettle();
        expect(find.text(ar ? 'الصحراء' : 'Desert'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }
}
