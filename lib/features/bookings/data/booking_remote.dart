import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/backend.dart';
import '../../../core/demo/demo_mode.dart';
import '../booking_config.dart';
import '../models/booking.dart';
import '../models/cancellation_policy.dart';
import '../models/group_trip.dart';
import '../models/money.dart';

/// The booking backend is not reachable for this user: not signed in, demo
/// mode, offline, or a table / function is missing on the server.
/// Callers fall back to on-device storage.
class BookingBackendUnavailable implements Exception {
  const BookingBackendUnavailable(this.reason);
  final String reason;
  @override
  String toString() => 'BookingBackendUnavailable: $reason';
}

/// A rule the server enforced (e.g. not enough seats).
class BookingRejected implements Exception {
  const BookingRejected(this.code, [this.message]);

  /// `not_enough_seats`, `trip_unavailable`, `cutoff_passed`, `not_allowed`.
  final String code;
  final String? message;
  @override
  String toString() => 'BookingRejected: $code';
}

/// Result of asking whether a guide is free.
enum GuideAvailability { available, unavailable, unknown }

/// Server half of bookings. Every method throws [BookingBackendUnavailable]
/// when it cannot reach a deployed backend.
abstract interface class BookingRemote {
  Future<BookingConfig> loadConfig();
  Future<List<GroupTrip>> publishedTrips();

  /// One trip by id, for someone who booked it. Null when it is not readable.
  Future<GroupTrip?> trip(String id);
  Future<Booking> bookGroupTrip({required GroupTrip trip, required int seats, required List<String> serviceIds, String? notes});
  Future<GuideAvailability> guideAvailability({required String guideKey, required DateTime start, required int hours});
  Future<Booking> requestPrivateGuide(Booking draft);
  Future<List<Booking>> myBookings();
  Future<Booking> requestCancellation({required String bookingId, String? reason});

  // Guide side
  Future<List<GroupTrip>> myTrips();
  Future<GroupTrip> publishTrip(GroupTrip trip);
  Future<void> setTripPublished(String tripId, bool published);
  Future<List<Participant>> participants(String tripId);
}

/// A traveller booked on a guide's trip.
class Participant {
  const Participant({required this.name, required this.seats, required this.status, this.contact});
  final String name;
  final int seats;
  final BookingStatus status;
  final String? contact;
}

/// Supabase implementation.
class SupabaseBookingRemote implements BookingRemote {
  const SupabaseBookingRemote();

  SupabaseClient _client({required bool public}) {
    if (DemoMode.isActive) throw const BookingBackendUnavailable('demo');
    if (!public && DemoMode.currentUserId() == null) throw const BookingBackendUnavailable('signed_out');
    try {
      return Supabase.instance.client;
    } catch (_) {
      throw const BookingBackendUnavailable('not_initialised');
    }
  }

  /// Runs [op] and turns "table/function missing" and network errors into
  /// [BookingBackendUnavailable].
  Future<T> _guard<T>(Future<T> Function(SupabaseClient db) op, {bool public = false}) async {
    final db = _client(public: public);
    try {
      return await op(db).timeout(Backend.timeout);
    } on PostgrestException catch (e) {
      const missing = {'PGRST205', 'PGRST202', '42P01', '42883', 'PGRST106'};
      if (missing.contains(e.code)) throw BookingBackendUnavailable('not_deployed:${e.code}');
      if (e.code == '42501') throw BookingRejected('not_allowed', e.message);
      final msg = e.message;
      for (final code in const ['not_enough_seats', 'trip_unavailable', 'cutoff_passed', 'not_allowed', 'too_late']) {
        if (msg.contains(code)) throw BookingRejected(code, msg);
      }
      rethrow;
    } on AuthException {
      throw const BookingBackendUnavailable('auth');
    } on TimeoutException {
      throw const BookingBackendUnavailable('timeout');
    } on Exception catch (e) {
      // SocketException / ClientException / TimeoutException: offline.
      final s = e.toString();
      if (s.contains('Socket') || s.contains('ClientException') || s.contains('Timeout') || s.contains('Failed host lookup')) {
        throw const BookingBackendUnavailable('offline');
      }
      rethrow;
    }
  }

  @override
  Future<BookingConfig> loadConfig() => _guard(public: !DemoMode.hasRealUser, (db) async {
        final row = await db.from('booking_settings').select().eq('id', 1).maybeSingle();
        if (row == null) return const BookingConfig();
        final unit = row['guide_fee_unit'] as String?;
        return BookingConfig(
          minimumGuideFee: Jod.fils(((row['minimum_guide_fee_fils'] as num?) ?? 20000).toInt()),
          guideFeeUnit: unit == 'per_person'
              ? GuideFeeUnit.perPerson
              : unit == 'per_group'
                  ? GuideFeeUnit.perGroup
                  : null,
          cancellationPolicy: CancellationPolicy.fromJson(row['cancellation_tiers']),
          groupBookingCutoffHours: (row['group_booking_cutoff_hours'] as num?)?.toInt(),
          privateRequestResponseHours: (row['private_request_response_hours'] as num?)?.toInt(),
          supportEmail: row['support_email'] as String?,
        );
      });

  @override
  Future<List<GroupTrip>> publishedTrips() {
    final guest = !DemoMode.isActive && !DemoMode.hasRealUser;
    return _guard(public: guest, (db) async {
        // Seat counts are in the view, which only signed-in users may read.
        // Guides may also read their own unapproved trips; those are not
        // offered to travellers.
        final rows = await db
            .from(guest ? 'group_trips' : 'group_trips_public')
            .select()
            .eq('published', true)
            .eq('review_status', 'approved')
            .gte('starts_at', DateTime.now().toUtc().toIso8601String())
            .order('starts_at', ascending: true);
        return [for (final r in rows) GroupTrip.fromJson(r)];
      });
  }

  @override
  Future<GroupTrip?> trip(String id) => _guard((db) async {
        final row = await db.from('group_trips_public').select().eq('id', id).maybeSingle();
        return row == null ? null : GroupTrip.fromJson(row);
      });

  @override
  Future<Booking> bookGroupTrip({required GroupTrip trip, required int seats, required List<String> serviceIds, String? notes}) =>
      _guard((db) async {
        final row = await db.rpc('book_group_trip', params: {
          'p_trip_id': trip.id,
          'p_seats': seats,
          'p_service_ids': serviceIds,
          'p_notes': notes,
        });
        return Booking.fromJson(Map<String, Object?>.from(row as Map));
      });

  @override
  Future<GuideAvailability> guideAvailability({required String guideKey, required DateTime start, required int hours}) =>
      _guard((db) async {
        final r = await db.rpc('check_guide_availability', params: {
          'p_guide_key': guideKey,
          'p_starts_at': start.toUtc().toIso8601String(),
          'p_hours': hours,
        });
        return switch (r) {
          true => GuideAvailability.available,
          false => GuideAvailability.unavailable,
          _ => GuideAvailability.unknown,
        };
      });

  @override
  Future<Booking> requestPrivateGuide(Booking draft) => _guard((db) async {
        final row = await db.rpc('request_private_guide', params: {
          'p_guide_key': draft.guideKey,
          'p_guide_name': draft.guideName,
          'p_destination_en': draft.destinationEn,
          'p_starts_at': draft.start.toUtc().toIso8601String(),
          'p_participants': draft.participants,
          'p_service_ids': [for (final s in draft.services) s.id],
          'p_notes': draft.notes,
        });
        return Booking.fromJson(Map<String, Object?>.from(row as Map));
      });

  @override
  Future<List<Booking>> myBookings() => _guard((db) async {
        final rows = await db.from('my_bookings').select().order('starts_at', ascending: true);
        // The view has no reason for a declined request, the table does.
        final declined = [for (final r in rows) if (r['status'] == 'declined' && r['decline_reason'] == null) r['id']];
        final why = <Object?, Object?>{};
        if (declined.isNotEmpty) {
          try {
            for (final r in await db.from('app_bookings').select('id, decline_reason').inFilter('id', declined)) {
              why[r['id']] = r['decline_reason'];
            }
          } on PostgrestException {
            // The list is still right without the reason.
          }
        }
        return [for (final r in rows) Booking.fromJson(why[r['id']] == null ? r : {...r, 'decline_reason': why[r['id']]})];
      });

  @override
  Future<Booking> requestCancellation({required String bookingId, String? reason}) => _guard((db) async {
        final row = await db.rpc('request_booking_cancellation', params: {'p_booking_id': bookingId, 'p_reason': reason});
        return Booking.fromJson(Map<String, Object?>.from(row as Map));
      });

  @override
  Future<List<GroupTrip>> myTrips() => _guard((db) async {
        final uid = DemoMode.currentUserId();
        final rows = await db.from('group_trips_public').select().eq('guide_id', uid!).order('starts_at', ascending: true);
        final trips = [for (final r in rows) GroupTrip.fromJson(r)];
        // The server's seat count leaves out finished bookings, so a trip that
        // took place would say that nobody came. Count those trips here.
        final past = [for (final t in trips) if (t.start.isBefore(DateTime.now())) t.id];
        if (past.isEmpty) return trips;
        final done = <String, int>{};
        try {
          final came = await db.from('app_bookings').select('trip_id, participants').inFilter('trip_id', past).eq('status', 'completed');
          for (final b in came) {
            done['${b['trip_id']}'] = (done['${b['trip_id']}'] ?? 0) + ((b['participants'] as num?) ?? 0).toInt();
          }
        } on PostgrestException {
          return trips;
        }
        return [
          for (final t in trips)
            (done[t.id] ?? 0) > t.bookedSeats ? t.copyWith(bookedSeats: done[t.id]) : t,
        ];
      });

  @override
  Future<GroupTrip> publishTrip(GroupTrip trip) => _guard((db) async {
        final json = trip.toJson()
          ..remove('id')
          ..remove('booked_seats')
          ..remove('is_sample')
          ..['guide_id'] = DemoMode.currentUserId();
        final row = await db.from('group_trips').insert(json).select().single();
        return GroupTrip.fromJson({...row, 'booked_seats': 0});
      });

  @override
  Future<void> setTripPublished(String tripId, bool published) =>
      _guard((db) => db.from('group_trips').update({'published': published}).eq('id', tripId));

  @override
  Future<List<Participant>> participants(String tripId) => _guard((db) async {
        final rows = await db.rpc('trip_participants', params: {'p_trip_id': tripId}) as List;
        return [
          for (final r in rows.cast<Map>())
            Participant(
              name: r['traveller_name'] as String? ?? '—',
              seats: ((r['participants'] as num?) ?? 1).toInt(),
              status: (r['status'] as String?) == 'cancelled' ? BookingStatus.cancelled : BookingStatus.confirmed,
              contact: r['contact'] as String?,
            ),
        ];
      });
}
