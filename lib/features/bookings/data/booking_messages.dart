import 'package:flutter/foundation.dart';

import '../../../core/data/backend.dart';

/// A booking the signed-in user can talk about with the other side.
@immutable
class Conversation {
  const Conversation({
    required this.bookingId,
    required this.titleEn,
    required this.titleAr,
    required this.start,
    required this.otherName,
    required this.canSend,
    this.tripId,
    this.lastBody,
    this.lastAt,
    this.unread = 0,
  });

  final String bookingId, titleEn, titleAr, otherName;
  final String? tripId, lastBody;
  final DateTime start;
  final DateTime? lastAt;

  /// False after a cancellation and from three days after the start.
  final bool canSend;
  final int unread;

  factory Conversation.fromJson(Map<String, Object?> j) => Conversation(
        bookingId: j['booking_id']! as String,
        tripId: j['trip_id'] as String?,
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? j['title_en'] as String? ?? '',
        start: DateTime.parse(j['starts_at']! as String).toLocal(),
        otherName: j['other_name'] as String? ?? '',
        canSend: j['can_send'] == true,
        lastBody: j['last_body'] as String?,
        lastAt: j['last_at'] == null ? null : DateTime.parse(j['last_at']! as String).toLocal(),
        unread: ((j['unread'] as num?) ?? 0).toInt(),
      );
}

@immutable
class BookingMessage {
  const BookingMessage({required this.id, required this.body, required this.at, required this.mine, this.isRead = false});
  final String id, body;
  final DateTime at;
  final bool mine, isRead;

  factory BookingMessage.fromJson(Map<String, Object?> j) => BookingMessage(
        id: '${j['id']}',
        body: j['body'] as String? ?? '',
        at: DateTime.parse(j['created_at']! as String).toLocal(),
        mine: j['mine'] == true,
        isRead: j['is_read'] == true,
      );
}

/// Messages between a traveller and the guide of a confirmed booking.
/// Failures are thrown as [BackendFailure].
abstract interface class BookingMessages {
  Future<List<Conversation>> conversations();

  /// Oldest first. The server marks the other side's messages as read.
  Future<List<BookingMessage>> open(String bookingId);
  Future<void> send(String bookingId, String body);

  static const maxLength = 1000;

  @visibleForTesting
  static BookingMessages? debugSource;

  /// Null for guests and in the demo: there is nobody on the other side.
  static BookingMessages? get source => debugSource ?? (Backend.isSignedIn ? const SupabaseBookingMessages() : null);
}

class SupabaseBookingMessages implements BookingMessages {
  const SupabaseBookingMessages();

  static List<Map<String, Object?>> _rows(Object? r) => [for (final x in r! as List) Map<String, Object?>.from(x as Map)];

  @override
  Future<List<Conversation>> conversations() => Backend.asUser((db) async => [
        for (final r in _rows(await db.rpc('my_conversations'))) Conversation.fromJson(r),
      ]);

  @override
  Future<List<BookingMessage>> open(String bookingId) => Backend.asUser((db) async => [
        for (final r in _rows(await db.rpc('booking_conversation', params: {'p_booking_id': bookingId}))) BookingMessage.fromJson(r),
      ]);

  @override
  Future<void> send(String bookingId, String body) =>
      Backend.asUser((db) => db.rpc('send_booking_message', params: {'p_booking_id': bookingId, 'p_body': body}));
}
