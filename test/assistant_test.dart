import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/assistant/data/search_model.dart';

void main() {
  final model = SearchModel.read(ByteData.sublistView(File('assets/ai/search_model.bin').readAsBytesSync()));

  test('the app searches exactly like the trained model', () {
    for (final f in jsonDecode(File('test/fixtures/search_parity.json').readAsStringSync()) as List) {
      final q = f['query'] as String, hits = model.search(q);
      expect(model.tokenise(q), f['tokens'], reason: q);
      expect([for (final h in hits.take(5)) h.$1], f['top'], reason: q);
      expect(hits.first.$2, closeTo((f['score'] as num).toDouble(), .02), reason: q);
    }
  });

  test('held-out questions find a right record', () {
    for (final (file, need3, need5) in [('retrieval_eval', .9, .95), ('retrieval_fresh', .8, .85)]) {
      final all = jsonDecode(File('ai/evaluation/$file.json').readAsStringSync()) as List;
      var one = 0, three = 0, five = 0;
      final watch = Stopwatch()..start();
      for (final q in all) {
        final rank = model.search(q['query'] as String).indexWhere((h) => (q['relevant'] as List).contains(h.$1));
        if (rank < 1) one++;
        if (rank < 3) three++;
        if (rank < 5) five++;
        if (rank >= 3) printOnFailure('${q['query']}: $rank');
      }
      final n = all.length;
      // ignore: avoid_print
      print('$file: first ${(one / n).toStringAsFixed(3)}, top 3 ${(three / n).toStringAsFixed(3)}, top 5 ${(five / n).toStringAsFixed(3)}, ${watch.elapsedMilliseconds ~/ n} ms each');
      expect(three / n, greaterThan(need3));
      expect(five / n, greaterThan(need5));
    }
  });
}
