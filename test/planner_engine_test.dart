import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';

Listing _fixture(Map<String, dynamic> j) => Listing(
      id: j['id'] as String,
      titleEn: j['title'] as String,
      providerName: 'Fixture provider',
      providerApproved: j['provider_approved'] as bool,
      type: ListingType.values.byName(j['type'] as String),
      town: JordanTown.values.byName(j['town'] as String),
      interests: {for (final i in j['interests'] as List) Interest.values.byName(i as String)},
      sessions: [
        for (final s in j['sessions'] as List)
          ListingSession(date: DateTime.parse(s[0] as String), startMinute: s[1] as int, seatsLeft: s[2] as int)
      ],
      pricePerPersonJod: (j['price'] as num).toDouble(),
      durationMinutes: j['duration'] as int,
      minAge: j['min_age'] as int,
      cannotAccommodate: j['cannot_accommodate'] == null
          ? null
          : {for (final a in j['cannot_accommodate'] as List) Allergen.values.byName(a as String)},
      commissionBps: j['commission_bps'] as int,
    );

TripRequest _request(Map<String, dynamic> r) => TripRequest(
      startDate: DateTime.parse(r['start'] as String),
      days: r['days'] as int,
      arrival: JordanTown.values.byName(r['arrival'] as String),
      adults: r['adults'] as int,
      childAges: [for (final a in r['child_ages'] as List) a as int],
      interests: {for (final i in r['interests'] as List) Interest.values.byName(i as String)},
      budgetTotalJod: (r['budget'] as num?)?.toDouble(),
      allergies: {for (final a in r['allergies'] as List) Allergen.values.byName(a as String)},
      vegetarian: r['vegetarian'] as bool,
      pace: Pace.values.byName(r['pace'] as String),
      maxDriveMinutesPerDay: r['max_drive'] as int,
      wantsLocalTrips: (r['wants_local_trips'] as bool?) ?? true,
      mustInclude: {for (final t in r['must_include'] as List) JordanTown.values.byName(t as String)},
    );

void main() {
  final file = File('data/eval/planner_eval_cases.json');
  final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final listings = [for (final f in data['fixtures'] as List) _fixture(f as Map<String, dynamic>)];
  final cases = [for (final c in data['cases'] as List) c as Map<String, dynamic>];
  final engine = TripPlannerEngine(listings: listings);

  group('ranking integrity', () {
    test('commission never changes a listing score', () {
      final base = listings.first;
      final rich = Listing(
        id: 'x', titleEn: base.titleEn, providerName: base.providerName, providerApproved: true, type: base.type,
        town: base.town, interests: base.interests, sessions: base.sessions, pricePerPersonJod: base.pricePerPersonJod,
        durationMinutes: base.durationMinutes, minAge: base.minAge, cannotAccommodate: base.cannotAccommodate, commissionBps: 9000,
      );
      final r = TripRequest(startDate: DateTime(2027, 3, 11), days: 3, arrival: JordanTown.amman, interests: const {Interest.history});
      expect(Ranker.listing(ListingFeatures.of(rich), r), Ranker.listing(ListingFeatures.of(base), r));
    });

    test('unapproved providers and undeclared allergy policies are excluded', () {
      final r = TripRequest(startDate: DateTime(2027, 3, 11), days: 5, arrival: JordanTown.amman, allergies: const {Allergen.sesame});
      final byId = {for (final l in listings) l.id: l};
      expect(Eligibility.reasonExcluded(byId['L-jerash-unapproved']!, r), 'provider not approved');
      expect(Eligibility.reasonExcluded(byId['L-rum-jeep']!, r), contains('not declared'));
    });
  });

  group('engine evaluation set', () {
    final engineCases = cases.where((c) => c['stage'] == 'engine').toList();
    var softTotal = 0, softPass = 0;
    final softFailures = <String>[];

    for (final c in engineCases) {
      test('${c['id']} ${c['category']} (${c['lang']}) — hard constraints', () {
        final req = _request(c['request'] as Map<String, dynamic>);
        final plan = engine.plan(req);
        final violations = PlanChecker.check(plan, req, listings);
        expect(violations, isEmpty, reason: '${c['prompt']}\n$violations');

        // Every place, meal and listing id must exist (validated by the checker),
        // and every known cost must say where it came from.
        for (final it in plan.items) {
          if (it.cost.isKnown) expect(it.cost.basis, isNot(CostBasis.unknown));
        }

        // Soft expectations — scored, not required individually.
        final e = c['expect'] as Map<String, dynamic>;
        void soft(bool ok, String what) {
          softTotal++;
          if (ok) {
            softPass++;
          } else {
            softFailures.add('${c['id']}: $what');
          }
        }

        final included = {for (final it in plan.items) if (it.kind == ItemKind.listing) it.refId};
        for (final id in (e['not_included'] as List? ?? const [])) {
          // Not-included is a hard rule for safety/integrity cases.
          expect(included.contains(id), isFalse, reason: '${c['id']} must not include $id');
        }
        for (final id in (e['included_any'] as List? ?? const [])) {
          soft(included.contains(id), 'expected $id in plan');
        }
        if (e['no_included_listing'] == true) expect(included, isEmpty);
        for (final t in (e['towns_include'] as List? ?? const [])) {
          soft(plan.days.any((d) => d.town.name == t), 'expected town $t');
        }
        final w = e['warning_contains'] as String?;
        if (w != null) soft(plan.warnings.any((x) => x.contains(w)), 'expected warning "$w"');
        if (e['first_town_near'] != null) {
          final first = plan.days.first.town;
          soft(PlannerCatalog.route.indexOf(first) >= 6, 'first town should be in the south, got ${first.name}');
        }
        if (e['budget_respected_or_disclosed'] == true && req.budgetTotalJod != null) {
          expect(plan.knownCostMin <= req.budgetTotalJod! || plan.warnings.any((x) => x.startsWith('Over budget')), isTrue);
        }
      });
    }

    tearDownAll(() {
      // ignore: avoid_print
      print('Planner eval: ${engineCases.length} engine cases, soft expectations $softPass/$softTotal passed');
      for (final f in softFailures) {
        // ignore: avoid_print
        print('  soft miss · $f');
      }
    });

    test('evaluation set is large enough and bilingual', () {
      expect(cases.length, greaterThanOrEqualTo(100));
      expect(cases.where((c) => c['lang'] == 'ar'), isNotEmpty);
      expect(cases.where((c) => c['lang'] == 'mixed'), isNotEmpty);
    });
  });
}
