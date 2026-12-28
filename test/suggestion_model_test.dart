import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/core/data/live_service.dart';
import 'package:jordan_side/features/assistant/data/suggestions.dart';
import 'package:jordan_side/features/assistant/data/taste.dart';
import 'package:jordan_side/features/assistant/engine/suggestion_model.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Server implements ServerCalls {
  _Server({this.issue});
  BackendIssue? issue;
  final calls = <(String, Map<String, Object?>)>[];
  @override
  bool get signedIn => true;
  @override
  String? get userId => 'me';
  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) async {
    if (issue != null) throw BackendFailure(issue!);
    calls.add((function, jsonDecode(jsonEncode(params)) as Map<String, Object?>));
    return null;
  }
}

Suggestion _offer(String id, {SuggestionKind kind = SuggestionKind.trip, JordanTown town = JordanTown.wadiRum, Set<Interest> tags = const {Interest.desert}, double? price = 20, double hours = 4, int? left = 10, DateTime? when, bool hard = false}) =>
    Suggestion(id: id, titleEn: id, titleAr: id, source: id, left: left, when: when, item: SuggestionItem(kind: kind, town: town, tags: tags, hours: hours, price: price, hard: hard));

void main() {
  final model = SuggestionModel.parse(File('assets/ai/suggestion_model.json').readAsStringSync());
  final taste = TasteStore.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    taste.clear();
    SuggestionModel.instance = model;
  });
  tearDown(() {
    ServerCalls.debugSource = null;
    SuggestionModel.instance = null;
  });

  test('the app gives the same scores as the training code', () {
    final cases = jsonDecode(File('test/fixtures/suggestion_parity.json').readAsStringSync()) as List;
    expect(cases.length, 30);
    for (final c in cases.cast<Map<String, Object?>>()) {
      final t = SuggestionTrip.fromJson(c['trip']! as Map<String, Object?>), i = SuggestionItem.fromJson(c['item']! as Map<String, Object?>);
      expect(model.score(t, i), closeTo((c['score']! as num).toDouble(), .002));
      // What is saved can be read again and means the same.
      expect(model.score(SuggestionTrip.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>), SuggestionItem.fromJson(jsonDecode(jsonEncode(i.toJson())) as Map<String, Object?>)), model.score(t, i));
    }
  });

  test('money, interests, distance and children change the order the right way', () {
    const two = SuggestionTrip(days: 4, month: 4, people: 2, budget: 200, interests: {Interest.desert}, route: {JordanTown.wadiRum});
    double s(SuggestionTrip t, Suggestion o) => model.score(t, o.item);
    expect(s(two, _offer('cheap', price: 15)), greaterThan(s(two, _offer('dear', price: 80))));
    expect(s(two, _offer('desert')), greaterThan(s(two, _offer('museum', tags: {Interest.history}))));
    expect(s(two, _offer('here')), greaterThan(s(two, _offer('far', town: JordanTown.ajloun))));
    const six = SuggestionTrip(days: 4, month: 4, people: 6, budget: 200, interests: {Interest.desert}, route: {JordanTown.wadiRum});
    expect(s(two, _offer('a', price: 30)) - s(two, _offer('b', price: 5)), greaterThan(s(six, _offer('a', price: 30)) - s(six, _offer('b', price: 5))));
    const kids = SuggestionTrip(days: 4, month: 4, people: 4, kids: true, budget: 400, interests: {Interest.hiking}, route: {JordanTown.wadiRum});
    expect(s(kids, _offer('easy', tags: {Interest.hiking})), greaterThan(s(kids, _offer('hard', tags: {Interest.hiking}, hard: true))));
  });

  test('what is impossible is never suggested, whatever the model says', () {
    final now = DateTime(2027, 3, 1);
    final r = TripRequest(startDate: DateTime(2027, 3, 10), days: 4, arrival: JordanTown.amman, adults: 3, budgetTotalJod: 100);
    bool ok(Suggestion s, {bool dates = true, Set<JordanTown> avoid = const {}}) => Suggestions.possible(s, r, datesKnown: dates, now: now, avoid: avoid);
    final day = DateTime(2027, 3, 11, 9);
    expect(ok(_offer('fits', when: day)), isTrue);
    expect(ok(_offer('2 places', when: day, left: 2)), isFalse);
    expect(ok(_offer('40 each', when: day, price: 40)), isFalse);
    expect(ok(_offer('price not known', when: day, price: null)), isTrue);
    expect(ok(_offer('yesterday', when: DateTime(2027, 2, 28)), dates: false), isFalse);
    expect(ok(_offer('after the trip', when: DateTime(2027, 3, 20))), isFalse);
    expect(ok(_offer('dates not said', when: DateTime(2027, 3, 20)), dates: false), isTrue);
    expect(ok(_offer('ends too late', when: DateTime(2027, 3, 13, 20), hours: 10)), isFalse);
    expect(ok(_offer('not there', when: day), avoid: {JordanTown.wadiRum}), isFalse);
  });

  test('answers change the order on the phone, and can be forgotten', () async {
    const trip = SuggestionTrip(days: 4, people: 2);
    final all = [for (var i = 0; i < 2; i++) ...[_offer('desert $i', price: 10), _offer('history $i', tags: {Interest.history}, price: 10)]];
    double gap() => taste.bonus(trip, all[0].item) - taste.bonus(trip, all[1].item);
    expect(gap(), 0);
    for (var i = 0; i < 4; i++) {
      await taste.answer(trip, [for (final s in all) s.item], 1, liked: true);
      final id = await taste.answer(trip, [for (final s in all) s.item], 0, liked: false);
      await taste.because(id, 'desert 0', all[0].item, WhyNot.taste);
    }
    expect(gap(), lessThan(-1));
    expect(taste.liked, [Interest.history]);
    expect(taste.disliked, [Interest.desert]);
    expect(Suggestions.best(all, trip, taste: taste).first.id, startsWith('history'));

    // It is still there after a restart.
    final prefs = await SharedPreferences.getInstance(), saved = prefs.getString('jordanside_assistant_taste')!;
    taste.clear();
    await prefs.setString('jordanside_assistant_taste', saved);
    await taste.load();
    expect(taste.liked, [Interest.history]);

    await taste.forget();
    expect(taste.knowsSomething, isFalse);
    expect(gap(), 0);
  });

  test('"too expensive" is about the money, "been there" hides only that one', () async {
    const trip = SuggestionTrip(days: 4, people: 2, budget: 200);
    final a = _offer('a', price: 60), b = _offer('b', price: 10);
    await taste.because(await taste.answer(trip, [a.item, b.item], 0, liked: false), 'a', a.item, WhyNot.price);
    expect(taste.wantsCheaper, isTrue);
    expect(taste.disliked, isEmpty);
    expect(taste.bonus(trip, a.item), lessThan(taste.bonus(trip, b.item)));
    await taste.because(await taste.answer(trip, [a.item, b.item], 1, liked: false), 'b', b.item, WhyNot.been);
    expect([for (final s in Suggestions.best([a, b], trip, taste: taste)) s.id], ['a']);
  });

  test('"too far" counts against far places, with and without a route', () async {
    for (final route in [<JordanTown>{}, {JordanTown.amman}]) {
      taste.clear();
      final trip = SuggestionTrip(days: 4, people: 2, route: route), far = _offer('far', town: JordanTown.aqaba), near = _offer('near', town: JordanTown.amman);
      await taste.because(await taste.answer(trip, [far.item, near.item], 0, liked: false), 'far', far.item, WhyNot.far);
      expect(taste.bonus(trip, far.item), lessThan(taste.bonus(trip, near.item) - .3), reason: '$route');
    }
  });

  group('the server gets', () {
    const trip = SuggestionTrip(days: 4, people: 2, budget: 200);
    final offers = [_offer('secret title').item];
    test('nothing before a yes, and nothing after a no', () async {
      final server = ServerCalls.debugSource = _Server();
      await taste.answer(trip, offers, 0, liked: true);
      await pumpEventQueue();
      expect(server.calls, isEmpty);
      expect(taste.waiting, 1);
      await taste.setShare(false);
      await taste.answer(trip, offers, 0, liked: true);
      await pumpEventQueue();
      expect(server.calls, isEmpty);
      expect(taste.waiting, 0);
    });
    test('after a yes the choice, but no title, text or id of the offer', () async {
      final server = ServerCalls.debugSource = _Server();
      await taste.setShare(true);
      final id = await taste.answer(trip, offers, 0, liked: false, test: true);
      await pumpEventQueue();
      expect(server.calls, isEmpty, reason: 'a no waits for its reason');
      await taste.because(id, 'x', offers.first, WhyNot.far);
      await pumpEventQueue();
      final (name, params) = server.calls.single;
      final a = params['p_answer']! as Map;
      expect(name, 'save_suggestion_answer');
      expect(a.keys, {'id', 'trip', 'offers', 'chosen', 'liked', 'why', 'test'});
      expect(a['id'], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-a[0-9a-f]{3}-[0-9a-f]{12}$')));
      expect((a['why'], a['test']), ('far', true));
      expect(jsonEncode(params), isNot(contains('secret')));
      expect(taste.waiting, 0);
    });
    test('answers later when it is offline or does not have the function yet', () async {
      final server = _Server(issue: BackendIssue.missing);
      ServerCalls.debugSource = server;
      await taste.setShare(true);
      await taste.answer(trip, offers, 0, liked: true);
      await pumpEventQueue();
      expect(taste.waiting, 1);
      server.issue = null;
      await taste.answer(trip, offers, 0, liked: true);
      await pumpEventQueue();
      expect(server.calls.length, 2);
      expect(taste.waiting, 0);
    });
    test('forget: says so when the server cannot be reached', () async {
      final server = _Server(issue: BackendIssue.offline);
      ServerCalls.debugSource = server;
      await taste.answer(trip, offers, 0, liked: true);
      await expectLater(taste.forget(), throwsA(isA<BackendFailure>()));
      expect(taste.knowsSomething, isTrue);
      server.issue = BackendIssue.missing; // nothing can be there
      await taste.forget();
      expect(taste.knowsSomething, isFalse);
    });
  });
}
