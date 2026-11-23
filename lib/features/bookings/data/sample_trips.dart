import '../models/family_suitability.dart';
import '../models/group_trip.dart';
import '../models/money.dart';
import '../models/price_quote.dart';

/// Example group trips shown while the `group_trips` table is not deployed.
///
/// Every trip is marked [GroupTrip.isSample]; the UI labels them "Sample"
/// and bookings for them are saved on this device only. Seat prices are
/// placeholders equal to the minimum guide fee (JOD 20) — not real offers.
/// Transport and food have no price: providers set them.
List<GroupTrip> sampleGroupTrips(DateTime now) {
  DateTime at(int days, int h, int m) {
    final d = DateTime(now.year, now.month, now.day).add(Duration(days: days));
    return DateTime(d.year, d.month, d.day, h, m);
  }

  const transport = OptionalService(
    id: 'svc-transport',
    kind: ServiceKind.transport,
    titleEn: 'Transportation',
    titleAr: 'المواصلات',
    detailEn: 'Hotel pick-up and return',
    detailAr: 'التوصيل من الفندق وإليه',
  );
  const food = OptionalService(
    id: 'svc-food',
    kind: ServiceKind.food,
    titleEn: 'Food & restaurant',
    titleAr: 'الطعام والمطاعم',
    detailEn: 'Lunch at a local kitchen',
    detailAr: 'غداء في مطبخ محلي',
    perPerson: true,
  );

  return [
    GroupTrip(
      id: 'sample-petra-night',
      titleEn: 'Petra: the Siq & a hidden side trail',
      titleAr: 'البترا: السيق ومسار جانبي خفي',
      destinationEn: 'Wadi Musa',
      destinationAr: 'وادي موسى',
      guideName: 'Hamza Al-Zawahra',
      start: at(5, 7, 30),
      end: at(5, 17, 0),
      meetingPointEn: 'Petra Visitor Centre',
      meetingPointAr: 'مركز زوّار البترا',
      capacity: 25,
      bookedSeats: 9,
      pricePerSeat: const Jod.dinars(20),
      image: 'assets/images/discover/petra_siq.png',
      descriptionEn: 'A full day on foot through the Siq to the Treasury and a quieter side trail.',
      descriptionAr: 'يوم كامل سيرًا عبر السيق إلى الخزنة ومسار جانبي أهدأ.',
      family: const FamilySuitability(
        childrenAllowed: true,
        familyFriendly: true,
        minimumAge: 8,
        recommendedMinAge: 8,
        recommendedMaxAge: 65,
        safetyNote: 'About 9 km of walking on uneven ground and steps. Bring water and closed shoes.',
      ),
      itinerary: const [
        ('07:30', 'Meet at Petra Visitor Centre'),
        ('08:00', 'Walk the Siq to the Treasury'),
        ('11:00', 'Street of Facades & Royal Tombs'),
        ('13:00', 'Lunch break (optional food service)'),
        ('14:30', 'Hidden Siq side trail'),
        ('17:00', 'Return to the Visitor Centre'),
      ],
      services: const [transport, food],
      isSample: true,
    ),
    GroupTrip(
      id: 'sample-rum-camp',
      titleEn: 'Wadi Rum overnight camp',
      titleAr: 'مخيّم ليلي في وادي رم',
      destinationEn: 'Wadi Rum',
      destinationAr: 'وادي رم',
      guideName: 'Yazan Aldeen',
      start: at(9, 14, 0),
      end: at(10, 10, 0),
      meetingPointEn: 'Rum Village visitor centre',
      meetingPointAr: 'مركز زوّار قرية رم',
      capacity: 12,
      bookedSeats: 10,
      pricePerSeat: const Jod.dinars(20),
      image: 'assets/images/discover/wadi_rum_camp.png',
      descriptionEn: 'Sunset in the dunes and a night under the stars.',
      descriptionAr: 'غروب في الكثبان وليلة تحت النجوم.',
      family: const FamilySuitability(
        childrenAllowed: true,
        familyFriendly: true,
        recommendedMinAge: 6,
        safetyNote: 'Desert nights are cold. Children must stay with an adult at all times.',
      ),
      itinerary: const [('14:00', 'Meet in Rum Village'), ('17:30', 'Sunset in the dunes'), ('20:00', 'Dinner at camp')],
      services: const [transport, food],
      isSample: true,
    ),
    GroupTrip(
      id: 'sample-mujib',
      titleEn: 'Dana to Feynan trek',
      titleAr: 'مسار من ضانا إلى فينان',
      destinationEn: 'Dana Biosphere Reserve',
      destinationAr: 'محمية ضانا للمحيط الحيوي',
      guideName: 'Salma Odeh',
      start: at(12, 6, 30),
      end: at(12, 16, 0),
      meetingPointEn: 'Dana Guest House',
      meetingPointAr: 'نزل ضانا',
      capacity: 15,
      bookedSeats: 15,
      pricePerSeat: const Jod.dinars(20),
      image: 'assets/images/discover/dana_village.png',
      descriptionEn: 'A long downhill trek for experienced walkers.',
      descriptionAr: 'مسار نزول طويل للمشاة ذوي الخبرة.',
      family: const FamilySuitability(
        childrenAllowed: false,
        familyFriendly: false,
        minimumAge: 16,
        recommendedMinAge: 16,
        recommendedMaxAge: 60,
        safetyNote: 'About 14 km and 6 hours. Not suitable for children.',
      ),
      itinerary: const [('06:30', 'Meet at Dana Guest House'), ('16:00', 'Arrive at Feynan')],
      services: const [transport],
      isSample: true,
    ),
  ];
}
