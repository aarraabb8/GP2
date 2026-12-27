import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/assistant/data/knowledge.dart';
import 'package:jordan_side/features/assistant/engine/assistant_engine.dart';
import 'package:jordan_side/features/planner/engine/planner_catalog.dart';
import 'package:jordan_side/features/planner/engine/planner_models.dart';

/// Checks full trips made from one message, and keeps them as the itinerary
/// examples of the dataset (ai/datasets/itinerary_examples.json).
const _asked = [
  'Plan 1 day in Amman for 2 adults who love history and food',
  'Plan 3 days for a couple, history and photography',
  'Plan 5 days for 2 adults, we love hiking and nature, in April',
  'Plan 7 days for 2 adults with history, desert and beaches, budget 1200 JOD',
  'Plan 4 days with 2 kids aged 6 and 9, relaxed',
  'Plan 3 days starting in Aqaba, beaches and desert',
  'بدنا خطة 3 أيام لشخصين بنحب التاريخ والأكل',
  'خطة يومين لعيلة مع ولدين 5 و 8 سنين طبيعة',
  'خطة 5 أيام لأربع أشخاص بشهر 10 صحرا وبحر وميزانيتنا 800 دينار',
];

void main() {
  test('famous sights are not hidden gems', () {
    final kb = KnowledgeBase.parse(File('assets/ai/knowledge.json').readAsStringSync(), File('assets/ai/search_model.bin').readAsBytesSync().buffer.asByteData());
    for (final q in ['hidden gems in the south', 'hidden gems near Petra', 'أماكن مش معروفة بالجنوب']) {
      final r = AssistantEngine(kb).answer(q);
      expect(r.records, isNotEmpty, reason: q);
      for (final k in r.records) {
        expect(k.tags, contains('hiddenGems'), reason: '$q: ${k.id}');
        expect(k.id, isNot('petra-siq'));
      }
    }
  });

  test('trips from one message are possible in real days', () {
    final kb = KnowledgeBase.parse(File('assets/ai/knowledge.json').readAsStringSync(), File('assets/ai/search_model.bin').readAsBytesSync().buffer.asByteData());
    final out = <Map<String, Object?>>[];
    for (final q in _asked) {
      final r = AssistantEngine(kb, now: () => DateTime(2027, 1, 5)).answer(q);
      expect(r.kind, ReplyKind.plan, reason: q);
      if (q.contains('بشهر 10')) expect(r.request!.startDate.month, 10);
      final plan = r.plan!, seen = <String>{}, served = <Interest>{};
      expect(plan.days.length, r.request!.days, reason: q);
      for (final d in plan.days) {
        expect(d.driveMinutes, lessThanOrEqualTo(6 * 60), reason: '$q: a day with ${d.driveMinutes} min of driving');
        var end = 0;
        for (final i in d.items) {
          expect(i.startMinute, greaterThanOrEqualTo(end), reason: '$q: ${i.titleEn} overlaps');
          end = i.endMinute;
          if (i.kind == ItemKind.place) {
            expect(seen.add(i.refId), isTrue, reason: '$q: ${i.refId} twice');
            final p = PlannerCatalog.byId(i.refId);
            expect(p, isNotNull, reason: '$q: ${i.refId}');
            if (i.refId == 'rum-camp') {
              expect(i.startMinute, greaterThanOrEqualTo(17 * 60), reason: '$q: the camp evening is not a morning');
            } else if (!p!.interests.contains(Interest.food)) {
              expect(i.endMinute, lessThanOrEqualTo(19 * 60 + 45), reason: '$q: ${i.titleEn} after dark');
            }
            served.addAll(p!.interests);
          }
        }
        expect(end, lessThanOrEqualTo(24 * 60), reason: q);
      }
      if (r.request!.days >= 3) {
        for (final i in r.request!.interests) {
          expect(served, contains(i), reason: '$q: nothing for ${i.name}');
        }
      }
      out.add({
        'message': q,
        'days': [
          for (final d in plan.days)
            {
              'town': d.town.nameEn,
              'drive_minutes': d.driveMinutes,
              'items': [for (final i in d.items) {'kind': i.kind.name, 'id': i.refId, 'title': i.titleEn, 'start': _clock(i.startMinute), 'end': _clock(i.endMinute)}],
            },
        ],
        'warnings': plan.warnings,
      });
    }
    File('ai/datasets/itinerary_examples.json').writeAsStringSync('${const JsonEncoder.withIndent(' ').convert(out)}\n');
  });
}

String _clock(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
