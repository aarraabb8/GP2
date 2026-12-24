import '../../../core/demo/demo_box.dart';
import '../models/booking.dart';
import 'booking_store.dart';
import 'booking_support.dart';

/// Reviews, complaints and guide answers inside the demo. Everything stays on
/// this device; nothing is sent to JordanSide or to a guide.
class DemoBookingSupport implements BookingSupport {
  const DemoBookingSupport();
  static const _box = 'booking_support_v2';

  static Future<void> clear() => DemoBox.remove(_box);

  Future<Map<String, Object?>> _read() async => await DemoBox.read(_box) ?? {};

  @override
  Future<bool> isReviewed(String bookingId) async => ((await _read())['reviews'] as Map?)?.containsKey(bookingId) ?? false;

  @override
  Future<void> submitReview(String bookingId, Map<TripPart, PartReview> ratings) async {
    final all = await _read();
    await DemoBox.write(_box, {
      ...all,
      'reviews': {
        ...?(all['reviews'] as Map?),
        bookingId: {
          for (final MapEntry(key: part, value: r) in ratings.entries) part.name: {'stars': r.stars, 'comment': r.comment},
        },
      },
    });
  }

  @override
  Future<void> fileComplaint(String bookingId, TripPart about, String description) async {
    final all = await _read();
    await DemoBox.write(_box, {
      ...all,
      'complaints': [
        ...?(all['complaints'] as List?),
        {'booking': bookingId, 'about': about.name, 'text': description},
      ],
    });
  }

  @override
  Future<List<GuideRequest>> guideRequests() async {
    final store = BookingStore.instance;
    await store.ensureLoaded();
    return [
      for (final b in store.demoBookings)
        if (b.status != BookingStatus.completed)
          GuideRequest(
            id: b.id,
            titleEn: b.titleEn,
            titleAr: b.titleAr,
            start: b.start,
            participants: b.participants,
            status: b.cancellation != null
                ? BookingStatus.cancelled
                : b.isExpiredUnconfirmed(store.now())
                    ? BookingStatus.declined
                    : b.status,
            createdAt: b.createdAt,
            services: b.services,
            notes: b.notes,
          ),
    ];
  }

  @override
  Future<void> respond(String bookingId, {required bool accept, String? reason}) =>
      BookingStore.instance.demoRespond(bookingId, accept: accept, reason: reason);
}
