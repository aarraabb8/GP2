import 'package:flutter_test/flutter_test.dart';
import 'package:jordan_side/core/data/live_service.dart' show isTestId;
import 'package:jordan_side/features/cooks/models/cook.dart';
import 'package:jordan_side/features/discover/models/discover_item.dart';
import 'package:jordan_side/features/discover/models/live_destination.dart';
import 'package:jordan_side/features/transport/models/ride.dart';

// Test accounts on the server must never be shown as checked by JordanSide.
// They are known by their id, not by a word in their name.
void main() {
  const testId = '5a3b1e00-0000-4000-9000-000000000021', realId = 'b5f34ed0-cfe5-4a0d-86a2-5c821f94f215';
  Cook cook(String id) => Cook.fromServer({'id': id, 'name': 'أم ليان · Umm Layan', 'town': 'amman', 'fee': 2000, 'days_before': 1});
  RideOffer offer(String id) => RideOffer.fromServer({
        'id': id, 'provider': 'زيتونة · Zaytouna Rides', 'from': 'amman', 'to': 'jerash', 'vehicle': 'saloon', 'seats': 4,
        'price_fils': 28000, 'hour': 9, 'days': [1], 'state': 'on', 'review_status': 'approved',
      });

  test('a test id makes an unchecked cook and an unchecked ride', () {
    expect(isTestId(testId), isTrue);
    expect(cook(testId).sample, isTrue);
    expect(offer(testId).sample, isTrue);
  });

  test('a real provider stays a checked provider', () {
    expect(isTestId(realId), isFalse);
    expect(cook(realId).sample, isFalse);
    expect(offer(realId).sample, isFalse);
  });

  test('local experiences from the server land in their own category', () {
    expect(LiveDestination.categoryOf('local'), DiscoverCategory.local);
  });
}
