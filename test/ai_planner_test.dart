import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/backend.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/data/ai_planner.dart';
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';
import 'package:jordan_side/features/planner/screens/plan_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

/// What the server function knows about the catalogue. It is made from the
/// app's own catalogue, so the two cannot drift apart.
/// To write it again: set UPDATE_AI_CATALOG=1 and run this file.
Map<String, Object> _catalog() => {
      'towns': [for (final t in PlannerCatalog.route) {'id': t.name, 'name': t.nameEn, 'name_ar': t.nameAr}],
      'places': [
        for (final p in PlannerCatalog.places)
          {
            'id': p.id,
            'name': p.nameEn,
            'name_ar': p.nameAr,
            'town': p.town.name,
            'interests': [for (final i in p.interests) i.name],
            'visit_minutes': p.visitMinutesEstimate,
            'highlight': p.highlight,
            'less_visited': p.lessVisited,
            'walk': p.walk.name,
            'guide_needed': p.guideNeeded,
            'closed_months': [...p.closedMonths],
            'min_age': p.minAge,
          },
      ],
      'drive_minutes': {
        for (final a in PlannerCatalog.route) a.name: {for (final b in PlannerCatalog.route) b.name: TripPlannerEngine.driveMinutes(a, b)},
      },
      'petra_walk': PlannerCatalog.petraWalk,
      'interests': [for (final i in Interest.values) i.name],
    };

TripRequest _request({int days = 2, Set<JordanTown> must = const {}, int maxDrive = 300}) => TripRequest(
      startDate: DateTime(2027, 3, 1),
      days: days,
      arrival: JordanTown.amman,
      adults: 2,
      interests: const {Interest.history},
      maxDriveMinutesPerDay: maxDrive,
      mustInclude: must,
    );

Map<String, dynamic> _answer({String note = ''}) => {
      'days': [
        {'town': 'amman', 'places': ['roman-theatre', 'amman-citadel'], 'why': 'Old Amman in one easy day.'},
        {'town': 'wadiMusa', 'places': ['treasury', 'petra-siq'], 'why': 'The classic walk into Petra.'},
      ],
      'note': note,
    };

void main() {
  tearDown(() => AiPlanner.testCall = null);

  test('the server catalogue is the app catalogue', () {
    final file = File('supabase/functions/plan-trip/catalog.json');
    final now = '${const JsonEncoder.withIndent(' ').convert(_catalog())}\n';
    if (Platform.environment['UPDATE_AI_CATALOG'] == '1') file.writeAsStringSync(now);
    expect(file.readAsStringSync().replaceAll('\r\n', '\n'), now);
  });

  group('an answer becomes a plan', () {
    test('keeps the chosen places; times, transport and costs are the engine’s', () {
      final r = _request();
      final made = AiPlanner.read(_answer(), r, const [])!;
      expect([for (final d in made.plan.days) d.town], [JordanTown.amman, JordanTown.wadiMusa]);
      final places = [for (final d in made.plan.days) [for (final i in d.items) if (i.kind == ItemKind.place) i.refId]];
      expect(places, [
        ['roman-theatre', 'amman-citadel'],
        ['petra-siq', 'treasury'], // walking order
      ]);
      expect(made.plan.days[1].items.first.kind, ItemKind.leg);
      expect(made.plan.knownCostMin, greaterThan(0));
      expect(PlanChecker.check(made.plan, r, const []), isEmpty);
    });

    test('is refused when anything is unknown or breaks the request', () {
      Map<String, dynamic> day(String town, List<String> places) => {'town': town, 'places': places, 'why': ''};
      AiPlan? read(List<Map<String, dynamic>> days, [TripRequest? r]) => AiPlanner.read({'days': days, 'note': ''}, r ?? _request(), const []);
      expect(read([day('amman', ['amman-citadel'])]), isNull, reason: 'one day is missing');
      expect(read([day('amman', ['made-up-place']), day('amman', [])]), isNull);
      expect(read([day('paris', []), day('amman', [])]), isNull);
      expect(read([day('amman', ['treasury']), day('amman', [])]), isNull, reason: 'the Treasury is not in Amman');
      expect(read([day('amman', ['amman-citadel']), day('amman', ['amman-citadel'])]), isNull);
      expect(read([day('amman', ['amman-citadel']), day('aqaba', ['aqaba-gulf'])], _request(maxDrive: 120)), isNull);
      expect(read([day('amman', ['amman-citadel']), day('amman', [])], _request(must: {JordanTown.ajloun})), isNull);
      expect(AiPlanner.read(const {}, _request(), const []), isNull);
    });

    test('says so when a chosen place does not fit in the day', () {
      final made = AiPlanner.read({
        'days': [
          {'town': 'amman', 'places': <String>[], 'why': ''},
          {'town': 'wadiMusa', 'places': ['treasury', 'monastery', 'high-place'], 'why': ''},
        ],
        'note': '',
      }, _request(), const [])!;
      expect(made.plan.warnings.where((w) => w.contains('did not fit on day 2')), isNotEmpty);
    });
  });

  test('allergies and vegetarian answers are never sent', () async {
    late Map<String, dynamic> sent;
    AiPlanner.testCall = (b) async {
      sent = b;
      return _answer();
    };
    final r = TripRequest(startDate: DateTime(2027, 3, 1), days: 2, arrival: JordanTown.amman, allergies: const {Allergen.nuts}, vegetarian: true);
    await AiPlanner.ask(r, arabic: false, listings: const [], text: 'x' * 900);
    expect(jsonEncode(sent), isNot(anyOf(contains('nuts'), contains('allerg'), contains('vegetarian'))));
    expect((sent['text'] as String).length, AiPlanner.maxText);
  });

  test('each refusal has its own reason', () async {
    Future<AiIssue?> issue(Object error) async {
      AiPlanner.testCall = (_) async => throw error;
      return (await AiPlanner.ask(_request(), arabic: false, listings: const [])).$2;
    }

    expect(await issue(const FunctionException(status: 429, details: {'error': 'limit', 'reason': 'user'})), AiIssue.limit);
    expect(await issue(const FunctionException(status: 429, details: {'error': 'limit', 'reason': 'total'})), AiIssue.busy);
    expect(await issue(const FunctionException(status: 503)), AiIssue.notReady);
    expect(await issue(const FunctionException(status: 404)), AiIssue.notReady);
    expect(await issue(const FunctionException(status: 502)), AiIssue.failed);
    expect(await issue(const BackendFailure(BackendIssue.offline)), AiIssue.offline);
  });

  group('Plan screen', () {
    Future<void> build(WidgetTester t, {TextDirection dir = TextDirection.ltr}) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(builder: (_, c) => Directionality(textDirection: dir, child: c!), home: const TripPlannerScreen()));
      await t.tap(find.text(dir == TextDirection.ltr ? 'Next: optional details' : 'التالي: تفاصيل اختيارية'));
      await t.pumpAndSettle();
    }

    // Jumps instead of dragging: a drag that starts on the map moves the map.
    Future<void> reveal(WidgetTester t, Finder f) async {
      final list = t.state<ScrollableState>(find.byType(Scrollable).first).position;
      for (var y = 0.0; f.evaluate().isEmpty && y <= list.maxScrollExtent; y += 300) {
        list.jumpTo(y);
        await t.pump();
      }
      await t.ensureVisible(f);
      await t.pumpAndSettle();
    }

    // The form asks for four days.
    Map<String, dynamic> four(String note) => {
          'days': [
            ..._answer()['days'] as List,
            {'town': 'wadiRum', 'places': ['um-fruth'], 'why': ''},
            {'town': 'aqaba', 'places': ['aqaba-gulf'], 'why': ''},
          ],
          'note': note,
        };

    testWidgets('shows the AI plan, its reasons and what it left out', (t) async {
      late Map<String, dynamic> sent;
      AiPlanner.testCall = (b) async {
        sent = b;
        return four('Booking a hotel is not possible here.');
      };
      await build(t);
      await t.enterText(find.byKey(const ValueKey('plan-wish')), 'a calm trip');
      await t.tap(find.text('Build my plan'));
      await t.pumpAndSettle();
      expect(sent['text'], 'a calm trip');
      expect(find.textContaining('AI chose the towns'), findsOneWidget);
      expect(find.text('Booking a hotel is not possible here.'), findsOneWidget);
      await reveal(t, find.text('The classic walk into Petra.'));
      expect(t.takeException(), isNull);
    });

    testWidgets('falls back to the rules and says why, in Arabic', (t) async {
      AiPlanner.testCall = (_) async => throw const FunctionException(status: 429, details: {'reason': 'user'});
      await build(t, dir: TextDirection.rtl);
      await t.tap(find.text('ابنِ خطتي'));
      await t.pumpAndSettle();
      expect(find.textContaining('استخدمت طلب الذكاء الاصطناعي لليوم'), findsOneWidget);
      expect(find.textContaining('بدون ذكاء اصطناعي'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a guest gets the quick plan and is not asked for AI text', (t) async {
      await build(t);
      expect(find.byKey(const ValueKey('plan-wish')), findsNothing);
      await t.tap(find.text('Build my plan'));
      await t.pumpAndSettle();
      expect(find.textContaining('without AI'), findsOneWidget);
    });

    testWidgets('skipping the wait keeps the quick plan', (t) async {
      AiPlanner.testCall = (_) => Future.delayed(const Duration(seconds: 20), () => four(''));
      await build(t);
      await t.tap(find.text('Build my plan'));
      await t.pump();
      await t.tap(find.text('Skip and use the quick plan'));
      await t.pump(const Duration(seconds: 30));
      await t.pumpAndSettle();
      expect(find.textContaining('without AI'), findsOneWidget);
    });

    testWidgets('a change sends the current plan and its choice', (t) async {
      final calls = <Map<String, dynamic>>[];
      AiPlanner.testCall = (b) async {
        calls.add(b);
        return four('');
      };
      await build(t);
      await t.tap(find.text('Build my plan'));
      await t.pumpAndSettle();
      await reveal(t, find.text('Change something'));
      await t.tap(find.text('Change something'));
      await t.pumpAndSettle();
      await t.tap(find.text('Less walking'));
      await t.pump();
      await t.tap(find.widgetWithText(FilledButton, 'Change my plan'));
      await t.pumpAndSettle();
      expect(calls.last['kind'], 'change');
      expect(calls.last['wishes'], ['lessWalking']);
      expect((calls.last['current'] as List).first, {'town': 'amman', 'places': ['roman-theatre', 'amman-citadel']});
      expect(find.byType(TripPlannerScreen), findsOneWidget);
    });
  });
}
