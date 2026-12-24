import '../../food/data/restaurant_catalog.dart' show JordanTown;
import 'planner_models.dart';

/// DEMO marketplace inventory for demo mode and tests only.
///
/// These are not real providers, trips or prices. Every listing has
/// `isDemo: true` and a generic provider name, and the UI must show a DEMO
/// label. Real listings come from approved providers via the backend.
abstract final class DemoMarketplace {
  static List<Listing> listings({DateTime? from}) {
    final base = from ?? DateTime.now();
    final d0 = DateTime(base.year, base.month, base.day);
    DateTime day(int n) => d0.add(Duration(days: n));
    List<ListingSession> every(int fromDay, int toDay, int startMinute, int seats) =>
        [for (var i = fromDay; i <= toDay; i++) ListingSession(date: day(i), startMinute: startMinute, seatsLeft: seats)];
    return [
      Listing(
        id: 'demo-petra-sunrise', titleEn: 'Sunrise walk: the Siq & Little Petra (DEMO)', providerName: 'Sample organizer A',
        providerApproved: true, type: ListingType.groupTrip, town: JordanTown.wadiMusa,
        interests: const {Interest.history, Interest.hiking, Interest.photography},
        sessions: [for (var i = 2; i <= 40; i += 7) ListingSession(date: day(i), startMinute: 6 * 60, seatsLeft: 3)],
        pricePerPersonJod: 35, durationMinutes: 360, minAge: 10, cannotAccommodate: const {}, commissionBps: 1500, isDemo: true,
      ),
      Listing(
        id: 'demo-madaba-food', titleEn: 'Madaba old town walk with home-cooked food (DEMO)', providerName: 'Sample host B',
        providerApproved: true, type: ListingType.groupTrip, town: JordanTown.madaba,
        interests: const {Interest.food, Interest.culture},
        sessions: every(1, 40, 17 * 60, 6),
        pricePerPersonJod: 30, durationMinutes: 180, cannotAccommodate: const {Allergen.nuts}, commissionBps: 1000, isDemo: true,
      ),
      Listing(
        id: 'demo-rum-jeep', titleEn: 'Wadi Rum jeep & sunset (DEMO)', providerName: 'Sample camp C',
        providerApproved: true, type: ListingType.groupTrip, town: JordanTown.wadiRum,
        interests: const {Interest.desert, Interest.photography},
        sessions: every(1, 40, 14 * 60, 4),
        pricePerPersonJod: 45, durationMinutes: 240, minAge: 6, commissionBps: 2500, isDemo: true,
      ),
    ];
  }
}
