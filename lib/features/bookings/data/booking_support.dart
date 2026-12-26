import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_mode.dart';
import 'demo_booking_support.dart';
import '../models/booking.dart';
import '../models/price_quote.dart';

/// Parts of a trip a traveller can rate or complain about.
enum TripPart { guide, destination, transport, food }

/// One rating with its optional comment.
typedef PartReview = ({int stars, String? comment});

/// A private guide request addressed to the signed-in guide.
@immutable
class GuideRequest {
  const GuideRequest({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.start,
    required this.participants,
    required this.status,
    required this.createdAt,
    this.services = const [],
    this.notes,
  });

  final String id, titleEn, titleAr;
  final DateTime start, createdAt;
  final int participants;
  final BookingStatus status;
  final List<OptionalService> services;
  final String? notes;

  bool get isOpen => status == BookingStatus.awaitingGuide;

  /// Accepted and still to come: belongs in the guide's schedule.
  bool isScheduled(DateTime now) => status == BookingStatus.confirmed && start.isAfter(now);

  factory GuideRequest.fromJson(Map<String, Object?> j) {
    final b = Booking.fromJson(j);
    return GuideRequest(
      id: b.id,
      titleEn: b.titleEn,
      titleAr: b.titleAr,
      start: b.start,
      participants: b.participants,
      // The booking row keeps its status when the traveller cancels.
      status: b.cancellation != null && b.cancellation!.status != CancellationStatus.rejected ? BookingStatus.cancelled : b.status,
      createdAt: b.createdAt,
      services: b.services,
      notes: b.notes,
    );
  }
}

/// What happens around a booking on the server: reviews and complaints by the
/// traveller, answers by the guide. Failures are thrown as [BackendFailure].
abstract interface class BookingSupport {
  Future<bool> isReviewed(String bookingId);
  Future<void> submitReview(String bookingId, Map<TripPart, PartReview> ratings);
  Future<void> fileComplaint(String bookingId, TripPart about, String description);
  Future<List<GuideRequest>> guideRequests();
  Future<void> respond(String bookingId, {required bool accept, String? reason});
}

class SupabaseBookingSupport implements BookingSupport {
  const SupabaseBookingSupport();

  @override
  Future<bool> isReviewed(String bookingId) => Backend.asUser((db) async {
        final rows = await db.from('reviews').select('id').eq('booking_id', bookingId).limit(1);
        return rows.isNotEmpty;
      });

  @override
  Future<void> submitReview(String bookingId, Map<TripPart, PartReview> ratings) => Backend.asUser(
      (db) => db.rpc('submit_review', params: {
            'p_booking_id': bookingId,
            for (final MapEntry(key: part, value: r) in ratings.entries) ...{
              'p_${part.name}_rating': r.stars,
              'p_${part.name}_comment': r.comment,
            },
          }));

  @override
  Future<void> fileComplaint(String bookingId, TripPart about, String description) =>
      Backend.asUser((db) => db.rpc('file_complaint', params: {
            'p_booking_id': bookingId,
            'p_target_type': about.name,
            'p_description': description,
          }));

  @override
  Future<List<GuideRequest>> guideRequests() => Backend.asUser((db) async {
        final rows = await db
            .from('app_bookings')
            .select('*, cancellation:booking_cancellations(*)')
            .eq('guide_id', db.auth.currentUser!.id)
            .eq('model', 'private_guide')
            .order('created_at', ascending: false)
            .limit(100);
        return [for (final r in rows) GuideRequest.fromJson(r)];
      });

  @override
  Future<void> respond(String bookingId, {required bool accept, String? reason}) =>
      Backend.asUser((db) => db.rpc('respond_to_booking', params: {
            'p_booking_id': bookingId,
            'p_accept': accept,
            'p_reason': reason,
          }));
}

abstract final class BookingHelpDesk {
  @visibleForTesting
  static BookingSupport? debugSupport;

  /// Null for guests. The demo keeps reviews and answers on the device.
  static BookingSupport? get support =>
      debugSupport ??
      (DemoMode.isActive
          ? const DemoBookingSupport()
          : Backend.isSignedIn
              ? const SupabaseBookingSupport()
              : null);
}
