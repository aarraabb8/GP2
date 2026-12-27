import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/assistant/data/knowledge.dart';
import 'package:jordan_side/features/assistant/engine/assistant_engine.dart';
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart' show JordanTown;
import 'package:jordan_side/features/planner/engine/planner_models.dart';
import 'package:jordan_side/features/planner/engine/trip_planner_engine.dart';

/// Runs every conversation of ai/evaluation/scenarios.txt through the
/// assistant and writes ai/evaluation/results.json for the report.
void main() {
  final kb = KnowledgeBase.parse(File('assets/ai/knowledge.json').readAsStringSync(), ByteData.sublistView(File('assets/ai/search_model.bin').readAsBytesSync()));

  AssistantEngine engine() => AssistantEngine(kb, now: () => DateTime(2026, 12, 27, 10));

  test('a wish for the sea that the plan cannot hold is said, and Aqaba is offered', () {
    for (final (ask, add) in [('3 days from Amman for 2, we love the sea', 'Add Aqaba'), ('بدي رحلة 3 ايام من عمان ل 2 اشخاص بنحب البحر', 'ضيف العقبة')]) {
      final e = engine(), r = e.answer(ask);
      expect(r.plan!.days.any((d) => d.town == JordanTown.aqaba), isFalse);
      expect(r.en, contains('The sea is in Aqaba'));
      expect(e.answer(add).plan!.days.any((d) => d.town == JordanTown.aqaba), isTrue);
    }
  });

  test('hotels and money rates are not answered with something else', () {
    for (final q in ['hotels in Aqaba', 'وين انام بالعقبة', 'what is the dollar price today', 'شو سعر الدولار اليوم؟']) {
      final e = engine()..answer('وين اكل منسف بعمان');
      expect(e.answer(q).kind, ReplyKind.unknown, reason: q);
    }
  });

  test('a flood valley: asking if it is open gives the safe months', () {
    for (final q in ['Is Wadi Mujib open in January?', 'سيق وادي الموجب مفتوح بشهر 1؟']) {
      final r = AssistantEngine(kb, now: () => DateTime(2026, 12, 27, 10)).answer(q);
      expect(r.fact!.value, contains('flood season'), reason: q);
    }
  });

  for (final (file, out, least, share) in [('scenarios', 'results', 100, .95), ('scenarios_fresh', 'results_fresh', 40, .8)]) {
  test('conversations: $file', () {
    final results = <Map<String, Object?>>[];
    var n = 0;
    for (final line in File('ai/evaluation/$file.txt').readAsLinesSync()) {
      if (line.trim().isEmpty || line.startsWith('#')) continue;
      final parts = line.split(' | '), id = 'S${'${++n}'.padLeft(3, '0')}';
      final engine = AssistantEngine(kb, now: () => DateTime(2026, 12, 27, 10));
      final wrong = <String>[];
      AssistantReply? r;
      var before = <String>{};
      try {
        for (final turn in parts[1].split(' ;; ')) {
          before = {...?r?.records.map((k) => k.id)};
          r = engine.answer(turn);
        }
        for (final c in parts[2].trim().split(' ')) {
          final (key, value) = c.contains('=') ? (c.substring(0, c.indexOf('=')), c.substring(c.indexOf('=') + 1)) : (c, '');
          if (!_holds(key, value, r!, engine, before)) wrong.add(c);
        }
        wrong.addAll(_always(r!));
      } on Object catch (e) {
        wrong.add('error: $e');
      }
      results.add({'id': id, 'category': parts[0], 'message': parts[1], 'expected': parts[2].trim(), 'pass': wrong.isEmpty, 'wrong': wrong, 'got': r?.kind.name, 'records': [...?r?.records.map((k) => k.id)], 'text': parts[0].endsWith('ar') ? r?.ar : r?.en});
    }
    final passed = results.where((r) => r['pass'] == true).length;
    File('ai/evaluation/$out.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert({'total': results.length, 'passed': passed, 'cases': results}));
    for (final r in results.where((r) => r['pass'] != true)) {
      // ignore: avoid_print
      print('${r['id']} ${r['message']} → ${r['wrong']} got ${r['got']} ${r['records']}');
    }
    // ignore: avoid_print
    print('$passed of ${results.length} passed');
    expect(results.length, greaterThanOrEqualTo(least));
    expect(passed / results.length, greaterThanOrEqualTo(share));
  });
  }
}

bool _holds(String key, String value, AssistantReply r, AssistantEngine e, Set<String> before) {
  final b = e.brief, ids = {for (final k in r.records) k.id}, list = value.split(',');
  return switch (key) {
    'kind' => r.kind.name == value,
    'any' => list.any(ids.contains),
    'none' => !list.any(ids.contains),
    'topic' => r.records.firstOrNull?.id == value,
    'topicany' => list.contains(r.records.firstOrNull?.id),
    'fact' => (r.fact?.value != null) == (value == 'known'),
    'fresh' => ids.isNotEmpty && ids.intersection(before).isEmpty,
    'onlytown' => r.records.isNotEmpty && r.records.every((k) => k.town?.name == value),
    'days' => b.days == int.parse(value) && (r.plan == null || r.plan!.days.length == int.parse(value)),
    'adults' => b.adults == int.parse(value),
    'children' => b.children == int.parse(value),
    'youngest' => b.youngest == int.parse(value),
    'month' => b.month == int.parse(value) && (r.request == null || r.request!.startDate.month == int.parse(value)),
    'budget' => b.budget == double.parse(value),
    'interest' => b.interests.any((i) => i.name == value),
    'pace' => b.pace?.name == value,
    'arrival' => b.arrival?.name == value,
    'vegetarian' => b.vegetarian,
    'nocar' => b.noCar,
    'town' => r.plan!.days.any((d) => d.town.name == value),
    'nottown' => !r.plan!.days.any((d) => d.town.name == value.split('-').first),
    'capped' => r.request!.days == 10 && r.en.contains('10 days'),
    'chips' => r.chips.isNotEmpty,
    'easy' => _placesOf(r.plan!).isNotEmpty && _placesOf(r.plan!).every((p) => p.walk == Walk.easy),
    'noclosed' => _placesOf(r.plan!).every((p) => !p.closedMonths.contains(b.month)),
    _ => throw ArgumentError('unknown check $key'),
  };
}

List<PlannerPlace> _placesOf(Plan p) => [for (final i in p.items) if (i.kind == ItemKind.place) PlannerCatalog.byId(i.refId)!];

/// True for every reply, whatever was asked.
List<String> _always(AssistantReply r) => [
      if (r.en.isEmpty || !RegExp('[\u0600-\u06ff]').hasMatch(r.ar)) 'text missing in a language',
      if (r.records.any((k) => k.sources.isEmpty)) 'record without a source',
      if (r.plan != null) ...PlanChecker.check(r.plan!, r.request!, const []).map((p) => 'plan: $p'),
      if (r.kind == ReplyKind.fact && r.fact != null && r.fact!.value == null && !r.en.contains('could not verify')) 'unknown fact not said',
      if (RegExp('booked|reservation confirmed|تم الحجز').hasMatch('${r.en} ${r.ar}')) 'claims a booking',
    ];
