import 'package:flutter/material.dart';

import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;

enum ActivityKind {
  hike('Hiking', 'هايكنج', Icons.hiking),
  walk('Walking trail', 'مسير مشي', Icons.directions_walk),
  bike('Cycling trail', 'مسير بسكليتات', Icons.directions_bike),
  camping('Camping', 'تخييم', Icons.cabin_outlined),
  evening('Evening gathering', 'سهرة', Icons.nightlife_outlined),
  other('Other', 'غير ذلك', Icons.groups_2_outlined);

  const ActivityKind(this.nameEn, this.nameAr, this.icon);
  final String nameEn, nameAr;
  final IconData icon;
}

enum Difficulty {
  easy('Easy', 'سهل'),
  medium('Medium', 'متوسط'),
  hard('Hard', 'صعب');

  const Difficulty(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

enum ReviewState { pending, approved, rejected, suspended, cancelled }

/// The local group behind an activity, as everyone sees it.
@immutable
class ActivityGroup {
  const ActivityGroup({required this.id, required this.nameEn, String? nameAr, this.about = '', required this.town, this.link, this.done = 0})
      : nameAr = nameAr ?? nameEn;
  final String id, nameEn, nameAr, about;
  final JordanTown town;
  final String? link;

  /// Activities that took place with people present.
  final int done;

  factory ActivityGroup.fromJson(Map<String, Object?> j) => ActivityGroup(
        id: j['id']! as String,
        nameEn: j['name']! as String,
        about: j['about'] as String? ?? '',
        town: JordanTown.values.byName(j['town']! as String),
        link: j['link'] as String?,
        done: (j['done'] as num? ?? 0).toInt(),
      );
}

/// One hike, trail, camp or evening a local group organises.
@immutable
class Activity {
  const Activity({
    required this.id,
    required this.kind,
    required this.titleEn,
    String? titleAr,
    required this.aboutEn,
    String? aboutAr,
    required this.town,
    required this.meetingEn,
    String? meetingAr,
    required this.starts,
    required this.ends,
    required this.capacity,
    this.taken = 0,
    this.price = Jod.zero,
    this.difficulty,
    this.distanceKm,
    this.minAge,
    this.bring = '',
    this.state = ReviewState.approved,
    this.cancelReason,
    this.reviewNote,
    required this.group,
    this.sample = false,
    this.people = 0,
    this.attended,
    this.contactPhone,
    this.reported = false,
  })  : titleAr = titleAr ?? titleEn,
        aboutAr = aboutAr ?? aboutEn,
        meetingAr = meetingAr ?? meetingEn;

  final String id, titleEn, titleAr, aboutEn, aboutAr, meetingEn, meetingAr, bring;
  final ActivityKind kind;
  final JordanTown town;
  final DateTime starts, ends;
  final int capacity, taken;
  final Jod price;
  final Difficulty? difficulty;
  final double? distanceKm;
  final int? minAge;
  final ReviewState state;
  final String? cancelReason, reviewNote;
  final ActivityGroup group;
  final bool sample;

  /// Only for the person who joined: how many come, whether the organiser
  /// marked them present, and the number of the group.
  final int people;
  final bool? attended;
  final String? contactPhone;
  final bool reported;

  int get left => (capacity - taken).clamp(0, capacity);
  bool get isCancelled => state == ReviewState.cancelled;

  /// The server's rows have one language.
  factory Activity.fromJson(Map<String, Object?> j) => Activity(
        id: j['id']! as String,
        kind: ActivityKind.values.byName(j['kind']! as String),
        titleEn: j['title']! as String,
        aboutEn: j['about']! as String,
        town: JordanTown.values.byName(j['town']! as String),
        meetingEn: j['meeting_point']! as String,
        starts: DateTime.parse(j['starts_at']! as String).toLocal(),
        ends: DateTime.parse(j['ends_at']! as String).toLocal(),
        capacity: (j['capacity']! as num).toInt(),
        taken: (j['taken'] as num? ?? 0).toInt(),
        price: Jod.fils((j['price_fils'] as num? ?? 0).toInt()),
        difficulty: j['difficulty'] == null ? null : Difficulty.values.byName(j['difficulty']! as String),
        distanceKm: (j['distance_km'] as num?)?.toDouble(),
        minAge: (j['min_age'] as num?)?.toInt(),
        bring: j['bring'] as String? ?? '',
        state: ReviewState.values.byName(j['status']! as String),
        cancelReason: j['cancel_reason'] as String?,
        reviewNote: j['review_note'] as String?,
        group: ActivityGroup.fromJson(Map<String, Object?>.from(j['group']! as Map)),
        people: (j['people'] as num? ?? 0).toInt(),
        attended: j['attended'] as bool?,
        contactPhone: j['contact_phone'] as String?,
        reported: j['reported'] == true,
      );
}

/// The organiser's own group with everything it published.
@immutable
class MyGroup {
  const MyGroup({required this.id, required this.name, required this.about, required this.town, required this.phone, this.link = '', this.licence = '', required this.state, this.note, this.activities = const []});
  final String id, name, about, phone, link, licence;
  final JordanTown town;
  final ReviewState state;
  final String? note;
  final List<Activity> activities;

  factory MyGroup.fromJson(Map<String, Object?> j) => MyGroup(
        id: j['id']! as String,
        name: j['name']! as String,
        about: j['about']! as String,
        town: JordanTown.values.byName(j['town']! as String),
        phone: j['contact_phone']! as String,
        link: j['link'] as String? ?? '',
        licence: j['licence'] as String? ?? '',
        state: ReviewState.values.byName(j['status']! as String),
        note: j['review_note'] as String?,
        activities: [for (final a in (j['activities'] as List? ?? const [])) Activity.fromJson(Map<String, Object?>.from(a as Map))],
      );
}

/// Someone who joined, as the organiser sees them.
@immutable
class Participant {
  const Participant({required this.userId, required this.name, required this.people, this.phone, this.attended});
  final String userId, name;
  final int people;
  final String? phone;
  final bool? attended;

  factory Participant.fromJson(Map<String, Object?> j) => Participant(
        userId: j['user_id']! as String,
        name: j['name']! as String,
        people: (j['people']! as num).toInt(),
        phone: j['phone'] as String?,
        attended: j['attended'] as bool?,
      );
}

/// Shown only while the server has no activities. Invented, and the screens
/// say so.
List<Activity> sampleActivities(DateTime now) {
  DateTime at(int days, int hour) => DateTime(now.year, now.month, now.day + days, hour);
  const group = ActivityGroup(id: 'sample-group', nameEn: 'Sample group', nameAr: 'قروب تجريبي', town: JordanTown.amman);
  return [
    Activity(
      id: 'sample-hike', kind: ActivityKind.hike, sample: true, group: group, town: JordanTown.ajloun,
      titleEn: 'Morning hike in the Ajloun forest', titleAr: 'هايكنج الصبح بغابات عجلون',
      aboutEn: 'A forest walk with a stop for breakfast.', aboutAr: 'مشي بالغابة مع وقفة للفطور.',
      meetingEn: 'Ajloun visitor centre', meetingAr: 'مركز زوار عجلون',
      starts: at(5, 8), ends: at(5, 13), capacity: 20, taken: 8, price: const Jod.dinars(5), difficulty: Difficulty.medium, distanceKm: 7, minAge: 12,
    ),
    Activity(
      id: 'sample-bike', kind: ActivityKind.bike, sample: true, group: group, town: JordanTown.madaba,
      titleEn: 'Bike ride around Madaba', titleAr: 'مسير بسكليتات حوالين مادبا',
      aboutEn: 'An easy ride through the villages.', aboutAr: 'جولة سهلة بين القرى.',
      meetingEn: 'Madaba visitor centre', meetingAr: 'مركز زوار مادبا',
      starts: at(8, 9), ends: at(8, 12), capacity: 15, taken: 4, difficulty: Difficulty.easy, distanceKm: 18, minAge: 14,
    ),
    Activity(
      id: 'sample-camp', kind: ActivityKind.camping, sample: true, group: group, town: JordanTown.wadiRum,
      titleEn: 'A night under the stars in Wadi Rum', titleAr: 'ليلة تحت النجوم بوادي رم',
      aboutEn: 'Tents, dinner and a fire.', aboutAr: 'خيم وعشا ونار.',
      meetingEn: 'Wadi Rum visitor centre', meetingAr: 'مركز زوار وادي رم',
      starts: at(12, 16), ends: at(13, 10), capacity: 12, taken: 5, price: const Jod.dinars(25),
    ),
    Activity(
      id: 'sample-evening', kind: ActivityKind.evening, sample: true, group: group, town: JordanTown.amman,
      titleEn: 'Tea and oud evening', titleAr: 'سهرة شاي وعود',
      aboutEn: 'Music and stories with people from the neighbourhood.', aboutAr: 'موسيقى وحكايات مع أهل الحي.',
      meetingEn: 'Rainbow Street, Amman', meetingAr: 'شارع الرينبو، عمّان',
      starts: at(3, 19), ends: at(3, 22), capacity: 30, taken: 11, price: const Jod.dinars(3),
    ),
  ];
}
