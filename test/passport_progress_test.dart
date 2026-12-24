import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/passport/data/passport_catalog.dart';
import 'package:jordan_side/features/passport/models/passport_models.dart';
import 'package:jordan_side/features/passport/progress/passport_progress.dart';

CollectedStamp _s(String id, int day) =>
    CollectedStamp(stampId: id, collectedAt: DateTime(2026, 11, day), method: CheckInMethod.demo);

void main() {
  group('computeProgress', () {
    test('empty passport: level 1, no points, all challenges active', () {
      final p = computeProgress(verified: const []);
      expect(p.points, 0);
      expect(p.level.number, 1);
      expect(p.nextLevel!.number, 2);
      expect(p.toNextLevel, 300);
      expect(p.activeChallenges.length, PassportChallenges.starter.length);
      expect(p.verifiedEntries, isEmpty);
    });

    test('first stamp = stamp + first region', () {
      final p = computeProgress(verified: [_s('oval-plaza', 1)]); // Jerash, heritage
      expect(p.points, PointRules.stamp + PointRules.firstInRegion); // 20
    });

    test('a stamp is never counted twice', () {
      final p = computeProgress(verified: [_s('oval-plaza', 1), _s('oval-plaza', 2)]);
      expect(p.verifiedEntries.where((e) => e.source == PointSource.stamp).length, 1);
    });

    test('completing a region adds the region bonus once', () {
      // Jerash has two stamps, both heritage.
      final p = computeProgress(verified: [_s('oval-plaza', 1), _s('hadrians-arch', 2)]);
      final complete = p.verifiedEntries.where((e) => e.source == PointSource.regionComplete).toList();
      expect(complete.length, 1);
      expect(complete.single.refId, 'jerash');
      // 10+10 (first) + 10 (second) + 15 (region) + 20 (First steps challenge)
      expect(p.points, 65);
    });

    test('challenges complete from verified stamps only', () {
      final p = computeProgress(
        verified: [_s('oval-plaza', 1)],
        pendingStampIds: ['treasury', 'rum-camp'],
      );
      final first = p.challenges.firstWhere((c) => c.challenge.id == 'first-steps');
      expect(first.completed, isFalse);
      expect(first.value, 1);
      expect(first.pendingValue, 2);
    });

    test('pending visits are shown but never counted towards points or level', () {
      final p = computeProgress(verified: const [], pendingStampIds: ['treasury', 'monastery']);
      expect(p.points, 0);
      expect(p.pendingPoints, 2 * PointRules.stamp);
      expect(p.pendingEntries.every((e) => e.pending), isTrue);
      expect(p.level.number, 1);
    });

    test('a pending id that is already verified is not shown as pending', () {
      final p = computeProgress(verified: [_s('treasury', 1)], pendingStampIds: ['treasury']);
      expect(p.pendingEntries, isEmpty);
    });

    test('unknown stamp ids are ignored', () {
      final p = computeProgress(verified: [_s('not-a-stamp', 1)], pendingStampIds: ['nope']);
      expect(p.points, 0);
      expect(p.pendingEntries, isEmpty);
    });

    test('three regions and three kinds complete the matching challenges', () {
      final p = computeProgress(verified: [
        _s('oval-plaza', 1), // jerash · heritage
        _s('ajloun-forest', 2), // ajloun · nature
        _s('rum-camp', 3), // wadirum · adventure
      ]);
      expect(p.challenges.every((c) => c.completed), isTrue);
      // stamps 30 + regions 30 + challenges 20+30+30
      expect(p.points, 140);
      expect(p.level.nameEn, 'Bronze');
    });

    test('collecting the whole catalogue lands below the top level', () {
      final all = [
        for (var i = 0; i < PassportCatalog.stamps.length; i++) _s(PassportCatalog.stamps[i].id, 1 + i),
      ];
      final p = computeProgress(verified: all);
      expect(p.level.number, lessThan(ExplorerLevels.all.last.number),
          reason: 'higher levels must need renewable layers, not only the current catalogue');
    });

    test('history is newest first', () {
      final p = computeProgress(verified: [_s('oval-plaza', 1), _s('treasury', 5)]);
      expect(p.verifiedEntries.first.at.isAfter(p.verifiedEntries.last.at) ||
          p.verifiedEntries.first.at == p.verifiedEntries.last.at, isTrue);
    });
  });

  group('ExplorerLevels', () {
    test('thresholds are increasing and start at 0', () {
      expect(ExplorerLevels.all.first.minPoints, 0);
      for (var i = 1; i < ExplorerLevels.all.length; i++) {
        expect(ExplorerLevels.all[i].minPoints, greaterThan(ExplorerLevels.all[i - 1].minPoints));
      }
    });

    test('forPoints and next', () {
      expect(ExplorerLevels.forPoints(299).nameEn, 'Bronze');
      expect(ExplorerLevels.forPoints(300).nameEn, 'Silver');
      expect(ExplorerLevels.forPoints(799).nameEn, 'Silver');
      expect(ExplorerLevels.forPoints(800).nameEn, 'Gold');
      expect(ExplorerLevels.forPoints(10000).number, 3);
      expect(ExplorerLevels.next(ExplorerLevels.all.last), isNull);
    });
  });
}
