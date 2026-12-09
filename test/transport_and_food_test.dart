import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/food/data/restaurant_catalog.dart';
import 'package:jordan_side/features/transport/data/transport_estimator.dart';

void main() {
  test('same town gives no estimates', () {
    expect(TransportEstimator.estimate(JordanTown.amman, JordanTown.amman), isEmpty);
  });

  test('meter fare follows the tariff', () {
    expect(TransportEstimator.meterFare(10, night: false), closeTo(0.39 + 2.8, 1e-9));
    expect(TransportEstimator.meterFare(10, night: true), closeTo(0.40 + 3.3, 1e-9));
  });

  test('Amman–Petra uses published JETT fare and source range', () {
    final r = TransportEstimator.estimate(JordanTown.amman, JordanTown.wadiMusa);
    final jett = r.firstWhere((e) => e.mode == TransportMode.jettBus);
    expect(jett.basis, EstimateBasis.publishedFare);
    expect(jett.minJod, 10);
    final driver = r.firstWhere((e) => e.mode == TransportMode.privateDriver);
    expect((driver.minJod, driver.maxJod), (70, 100));
    // Road distance should be in a plausible range (real road ≈ 230 km).
    expect(TransportEstimator.roadKm(JordanTown.amman, JordanTown.wadiMusa), inInclusiveRange(200, 260));
  });

  test('unverified routes never show a price for bus or driver', () {
    final r = TransportEstimator.estimate(JordanTown.jerash, JordanTown.karak);
    for (final e in r.where((e) => e.mode == TransportMode.jettBus || e.mode == TransportMode.privateDriver)) {
      expect(e.basis, EstimateBasis.notVerified);
      expect(e.hasPrice, isFalse);
    }
  });

  test('every restaurant has at least one source and dishes match in both languages', () {
    for (final r in RestaurantCatalog.all) {
      expect(r.sources, isNotEmpty, reason: r.id);
      expect(r.dishesEn.length, r.dishesAr.length, reason: r.id);
    }
    expect(RestaurantCatalog.all.map((r) => r.id).toSet().length, RestaurantCatalog.all.length);
  });
}
