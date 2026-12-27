import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/features/cooks/models/cook.dart';
import 'package:jordan_side/features/transport/models/ride.dart';

// Invented cooks and companies on the server must never be shown as checked.
void main() {
  Cook cook(String name) => Cook.fromServer({'id': 'c', 'name': name, 'town': 'amman', 'fee': 2000, 'days_before': 1});
  RideOffer offer(String name) => RideOffer.fromServer({
        'id': 'o', 'provider': name, 'from': 'amman', 'to': 'jerash', 'vehicle': 'saloon', 'seats': 4,
        'price_fils': 28000, 'hour': 9, 'days': [1], 'state': 'on', 'review_status': 'approved',
      });

  test('a sample name on the server makes a sample cook and a sample ride', () {
    expect(cook('أم ليان · Umm Layan (تجريبي · sample)').sample, isTrue);
    expect(offer('زيتونة · Zaytouna Rides (تجريبي · sample)').sample, isTrue);
  });

  test('a real provider stays a checked provider', () {
    expect(cook('Umm Layan').sample, isFalse);
    expect(offer('Zaytouna Rides').sample, isFalse);
  });
}
