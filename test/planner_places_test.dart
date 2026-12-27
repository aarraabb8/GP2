import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/data/ai_planner.dart';
import 'package:jordan_side/features/planner/data/planner_place_source.dart';
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';

TripRequest _trip(DateTime start, {int days = 5, List<int> children = const [], Set<JordanTown> must = const {}, Set<Interest> interests = const {Interest.hiking, Interest.nature}, Pace pace = Pace.busy}) =>
    TripRequest(startDate: start, days: days, arrival: JordanTown.amman, adults: 2, childAges: children, interests: interests, pace: pace, mustInclude: must);

void main() {
  tearDown(() => PlannerCatalog.useLive(null));
  final rows = [for (final r in jsonDecode(File('tool/planner/places.json').readAsStringSync()) as List) r as Map<String, dynamic>];

  test('every place has a source, both names and a spot in Jordan', () {
    expect(rows.length, PlannerCatalog.bundled.length);
    expect({for (final r in rows) r['id']}.length, rows.length);
    for (final r in rows) {
      expect(r['source_url'], startsWith('https://'), reason: '${r['id']}');
      expect(r['name_ar'], matches(RegExp(r'[\u0600-\u06FF]')), reason: '${r['id']}');
      if (r['latitude'] != null) {
        expect(r['latitude'], inInclusiveRange(29.1, 32.6), reason: 'south of the area near Syria: ${r['id']}');
        expect(r['longitude'], inInclusiveRange(34.9, 37.0), reason: '${r['id']}');
      }
    }
    for (final t in PlannerCatalog.route) {
      expect(PlannerCatalog.inTown(t), isNotEmpty, reason: t.name);
    }
  });

  test('every place has a photo with its credit', () {
    for (final r in rows) {
      expect(r['photo_url'], startsWith('https://upload.wikimedia.org/'), reason: '${r['id']}');
      expect(r['photo_page_url'], startsWith('https://commons.wikimedia.org/wiki/File:'), reason: '${r['id']}');
      expect(r['photo_author'], isNotEmpty, reason: '${r['id']}');
      expect(r['photo_license'], matches(RegExp(r'^(CC0|CC BY|Public domain)')), reason: '${r['id']}');
    }
  });

  test('the app copy, the server table and the dataset are the same', () {
    PlannerPlace? app(String id) => PlannerCatalog.byId(id);
    final sql = File('supabase/migrations/20261227002105_planner_places.sql').readAsStringSync().replaceAll('\r\n', '\n');
    expect(sql, endsWith(File('tool/planner/places.sql').readAsStringSync().replaceAll('\r\n', '\n')));
    for (final r in rows) {
      final a = app(r['id'] as String)!, b = PlannerPlaceSource.read(r)!;
      expect([b.nameEn, b.nameAr, b.town, b.interests, b.visitMinutesEstimate, b.roadMinutes, b.highlight, b.lessVisited, b.walk, b.guideNeeded, b.closedMonths, b.minAge],
          [a.nameEn, a.nameAr, a.town, a.interests, a.visitMinutesEstimate, a.roadMinutes, a.highlight, a.lessVisited, a.walk, a.guideNeeded, a.closedMonths, a.minAge]);
    }
  });

  test('water valleys are not planned in the flood season, nor hard walks for children', () {
    for (var month = 1; month <= 12; month++) {
      for (final children in [<int>[], [7]]) {
        final r = _trip(DateTime(2027, month, 5), must: const {JordanTown.deadSea, JordanTown.wadiRum});
        final trip = _trip(r.startDate, children: children, must: r.mustInclude);
        final plan = TripPlannerEngine().plan(trip);
        expect(PlanChecker.check(plan, trip, const []), isEmpty);
        final ids = {for (final i in plan.items) i.refId};
        if (children.isNotEmpty) expect(ids.intersection({'mujib-siq', 'burdah-bridge', 'high-place'}), isEmpty);
        if (const {1, 2, 3, 11, 12}.contains(month)) expect(ids.intersection({'mujib-siq', 'khazali-canyon', 'main-hot-springs'}), isEmpty);
        if (month == 6 && children.isEmpty) expect(ids, contains('mujib-siq'));
      }
    }
  });

  test('an AI answer with a place closed that month is refused', () {
    AiPlan? read(DateTime d) => AiPlanner.read({
          'days': [
            {'town': 'deadSea', 'places': ['mujib-siq'], 'why': ''},
          ],
          'note': '',
        }, _trip(d, days: 1), const []);
    expect(read(DateTime(2027, 1, 5)), isNull);
    expect(read(DateTime(2027, 6, 5)), isNotNull);
  });

  test('Madaba and Karak have something to see', () {
    final plan = TripPlannerEngine().plan(_trip(DateTime(2027, 4, 5), days: 3, must: const {JordanTown.madaba, JordanTown.karak}, interests: const {Interest.history}));
    for (final t in [JordanTown.madaba, JordanTown.karak]) {
      final day = plan.days.firstWhere((d) => d.town == t);
      expect(day.items.where((i) => i.kind == ItemKind.place), isNotEmpty, reason: t.name);
    }
  });

  test('a place added on the server is planned; a row the app cannot read is left out', () {
    final row = {...rows.first, 'id': 'new-place', 'name_en': 'New place', 'town': 'karak', 'interests': ['history'], 'visit_minutes': 45};
    expect(PlannerPlaceSource.read({...row, 'town': 'irbid'}), isNull);
    expect(PlannerPlaceSource.read({...row, 'interests': ['space']}), isNull);
    expect(PlannerPlaceSource.read({...row, 'visit_minutes': 5}), isNull);
    PlannerCatalog.useLive([PlannerPlaceSource.read(row)!, ...PlannerCatalog.bundled]);
    final plan = TripPlannerEngine().plan(_trip(DateTime(2027, 4, 5), days: 2, must: const {JordanTown.karak}, interests: const {Interest.history}));
    expect([for (final i in plan.items) i.refId], contains('new-place'));
    PlannerCatalog.useLive(const []);
    expect(PlannerCatalog.places, same(PlannerCatalog.bundled));
  });
}
