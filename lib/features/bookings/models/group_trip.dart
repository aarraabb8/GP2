import 'package:flutter/foundation.dart';

import 'family_suitability.dart';
import 'money.dart';
import 'price_quote.dart';

enum SeatAvailability { available, fewLeft, full }

/// An admin must approve a guide's trip before travellers see it.
enum TripReview { pending, approved, rejected }

/// Where the food of a trip stands with the home cook (demo only).
enum TripFood { none, waiting, accepted, declined }

/// What kind of trip it is, for the Home and list labels.
enum TripKind {
  hiking('Hiking', 'مشي بالطبيعة'),
  camping('Camping', 'تخييم'),
  longWalk('Long walk', 'مسير طويل'),
  cycling('Cycling', 'دراجات'),
  downtown('Downtown', 'وسط البلد'),
  museum('Museums', 'متاحف');

  const TripKind(this.nameEn, this.nameAr);
  final String nameEn, nameAr;
}

/// A scheduled trip a guide publishes with a fixed number of seats.
@immutable
class GroupTrip {
  const GroupTrip({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.destinationEn,
    required this.destinationAr,
    required this.guideName,
    this.guideId,
    required this.start,
    required this.end,
    required this.meetingPointEn,
    required this.meetingPointAr,
    required this.capacity,
    required this.bookedSeats,
    required this.pricePerSeat,
    required this.family,
    this.image,
    this.descriptionEn = '',
    this.descriptionAr = '',
    this.itinerary = const [],
    this.services = const [],
    this.isSample = false,
    this.published = true,
    this.seatsKnown = true,
    this.reviewStatus,
    this.reviewNote,
    this.kind,
    this.foodEn,
    this.foodAr,
    this.cookId,
    this.food = TripFood.none,
  });

  final String id;
  final String titleEn, titleAr, destinationEn, destinationAr;
  final String guideName;

  /// Supabase user id of the guide (null for sample trips).
  final String? guideId;
  final DateTime start, end;
  final String meetingPointEn, meetingPointAr;
  final int capacity;
  final int bookedSeats;
  final Jod pricePerSeat;
  final FamilySuitability family;
  final String? image;
  final String descriptionEn, descriptionAr;

  /// (time "07:30", title) pairs.
  final List<(String, String)> itinerary;
  final List<OptionalService> services;

  /// Clearly labelled example content — not a real scheduled trip.
  final bool isSample;
  final bool published;

  /// False when the server gave no booked-seat count (it does so only for
  /// signed-in users). [bookedSeats] is then 0 and must not be shown.
  final bool seatsKnown;

  /// JordanSide's decision on the guide's trip; null for local trips.
  final TripReview? reviewStatus;
  final String? reviewNote;

  /// The four fields below exist in the demo only and are never sent to the
  /// server. [foodEn] is one short line such as "Dawali by Umm Saeed".
  final TripKind? kind;
  final String? foodEn, foodAr;
  final String? cookId;
  final TripFood food;

  int get seatsLeft => (capacity - bookedSeats).clamp(0, capacity);

  /// "Few left" at 20 % of capacity or 5 seats, whichever is smaller.
  SeatAvailability get availability {
    if (seatsLeft <= 0) return SeatAvailability.full;
    final threshold = (capacity * 0.2).ceil().clamp(1, 5);
    return seatsLeft <= threshold ? SeatAvailability.fewLeft : SeatAvailability.available;
  }

  bool canBook(int seats) => seats > 0 && seats <= seatsLeft && published;

  GroupTrip copyWith({
    int? bookedSeats,
    bool? published,
    TripFood? food,
    Jod? pricePerSeat,
    ({String cookId, String en, String ar})? newFood,
    bool withoutFood = false,
  }) =>
      GroupTrip(
        id: id,
        titleEn: titleEn,
        titleAr: titleAr,
        destinationEn: destinationEn,
        destinationAr: destinationAr,
        guideName: guideName,
        guideId: guideId,
        start: start,
        end: end,
        meetingPointEn: meetingPointEn,
        meetingPointAr: meetingPointAr,
        capacity: capacity,
        bookedSeats: bookedSeats ?? this.bookedSeats,
        pricePerSeat: pricePerSeat ?? this.pricePerSeat,
        kind: kind,
        foodEn: withoutFood ? null : (newFood?.en ?? foodEn),
        foodAr: withoutFood ? null : (newFood?.ar ?? foodAr),
        cookId: withoutFood ? null : (newFood?.cookId ?? cookId),
        food: withoutFood ? TripFood.none : (food ?? this.food),
        family: family,
        image: image,
        descriptionEn: descriptionEn,
        descriptionAr: descriptionAr,
        itinerary: itinerary,
        services: services,
        isSample: isSample,
        published: published ?? this.published,
        seatsKnown: seatsKnown,
        reviewStatus: reviewStatus,
        reviewNote: reviewNote,
      );

  factory GroupTrip.fromJson(Map<String, Object?> j) => GroupTrip(
        id: j['id'] as String,
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? (j['title_en'] as String? ?? ''),
        destinationEn: j['destination_en'] as String? ?? '',
        destinationAr: j['destination_ar'] as String? ?? (j['destination_en'] as String? ?? ''),
        guideName: j['guide_name'] as String? ?? '',
        guideId: j['guide_id'] as String?,
        start: DateTime.parse(j['starts_at'] as String).toLocal(),
        end: DateTime.parse(j['ends_at'] as String).toLocal(),
        meetingPointEn: j['meeting_point_en'] as String? ?? '',
        meetingPointAr: j['meeting_point_ar'] as String? ?? (j['meeting_point_en'] as String? ?? ''),
        capacity: (j['capacity'] as num).toInt(),
        bookedSeats: ((j['booked_seats'] as num?) ?? 0).toInt(),
        pricePerSeat: Jod.fils((j['price_per_seat_fils'] as num).toInt()),
        family: FamilySuitability.fromJson(Map<String, Object?>.from((j['family'] as Map?) ?? const {})),
        image: j['image'] as String?,
        descriptionEn: j['description_en'] as String? ?? '',
        descriptionAr: j['description_ar'] as String? ?? '',
        itinerary: [
          for (final i in (j['itinerary'] as List?) ?? const [])
            ((i as Map)['time'] as String? ?? '', i['title'] as String? ?? ''),
        ],
        services: [
          for (final s in (j['services'] as List?) ?? const [])
            OptionalService.fromJson(Map<String, Object?>.from(s as Map)),
        ],
        isSample: j['is_sample'] as bool? ?? false,
        published: j['published'] as bool? ?? true,
        seatsKnown: j['booked_seats'] != null,
        reviewStatus: TripReview.values.where((r) => r.name == j['review_status']).firstOrNull,
        reviewNote: j['review_note'] as String?,
        kind: TripKind.values.where((k) => k.name == j['demo_kind']).firstOrNull,
        foodEn: j['demo_food_en'] as String?,
        foodAr: j['demo_food_ar'] as String?,
        cookId: j['demo_cook'] as String?,
        food: TripFood.values.where((f) => f.name == j['demo_food']).firstOrNull ?? TripFood.none,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'title_en': titleEn,
        'title_ar': titleAr,
        'destination_en': destinationEn,
        'destination_ar': destinationAr,
        'guide_name': guideName,
        'guide_id': guideId,
        'starts_at': start.toUtc().toIso8601String(),
        'ends_at': end.toUtc().toIso8601String(),
        'meeting_point_en': meetingPointEn,
        'meeting_point_ar': meetingPointAr,
        'capacity': capacity,
        'booked_seats': bookedSeats,
        'price_per_seat_fils': pricePerSeat.fils,
        'family': family.toJson(),
        'image': image,
        'description_en': descriptionEn,
        'description_ar': descriptionAr,
        'itinerary': [for (final (t, title) in itinerary) {'time': t, 'title': title}],
        'services': [for (final s in services) s.toJson()],
        'is_sample': isSample,
        'published': published,
        // Demo trips only, so the server never gets an unknown column.
        if (kind != null) 'demo_kind': kind!.name,
        if (foodEn != null) 'demo_food_en': foodEn,
        if (foodAr != null) 'demo_food_ar': foodAr,
        if (cookId != null) 'demo_cook': cookId,
        if (food != TripFood.none) 'demo_food': food.name,
      };
}
