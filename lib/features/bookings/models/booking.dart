import 'package:flutter/foundation.dart';

import 'money.dart';
import 'price_quote.dart';

enum BookingModel { groupTrip, privateGuide }

/// Where a booking lives. Only [server] bookings are confirmed by
/// JordanSide; [device] bookings were saved locally because the booking
/// backend is not deployed (or the user is offline). [demo] bookings belong to
/// the demo on this device, where the guide role answers them.
enum BookingSource { server, device, demo }

/// What the guide recorded on the trip day. Demo only: the server has no
/// attendance step yet.
enum GuideMark { present, noShow }

enum BookingStatus {
  /// Private request waiting for the guide.
  awaitingGuide,

  /// Saved, waiting for server confirmation.
  pending,
  confirmed,
  completed,
  cancelled,

  /// The guide declined a private request.
  declined,
}

/// No payment provider is connected yet, so the app never takes money. [paid]
/// is only reached in the demo, with a test card.
enum PaymentStatus { notCollected, paid }

/// Lifecycle of a cancellation:
/// requested → approved → refundProcessing → refunded, or → rejected.
enum CancellationStatus { requested, approved, rejected, refundProcessing, refunded }

@immutable
class CancellationRequest {
  const CancellationRequest({
    required this.requestedAt,
    required this.status,
    this.reason,
    this.fee,
    this.refund,
    this.decidedAt,
    this.decisionNote,
  });

  final DateTime requestedAt;
  final CancellationStatus status;
  final String? reason;

  /// Null until the fee can be calculated (policy not configured).
  final Jod? fee;
  final Jod? refund;
  final DateTime? decidedAt;
  final String? decisionNote;

  factory CancellationRequest.fromJson(Map<String, Object?> j) => CancellationRequest(
        requestedAt: DateTime.parse(j['requested_at'] as String).toLocal(),
        status: CancellationStatus.values.firstWhere(
          (s) => s.name == _camel(j['status'] as String? ?? 'requested'),
          orElse: () => CancellationStatus.requested,
        ),
        reason: j['reason'] as String?,
        fee: j['fee_fils'] == null ? null : Jod.fils((j['fee_fils'] as num).toInt()),
        refund: j['refund_fils'] == null ? null : Jod.fils((j['refund_fils'] as num).toInt()),
        decidedAt: j['decided_at'] == null ? null : DateTime.parse(j['decided_at'] as String).toLocal(),
        decisionNote: j['decision_note'] as String?,
      );

  Map<String, Object?> toJson() => {
        'requested_at': requestedAt.toUtc().toIso8601String(),
        'status': _snake(status.name),
        'reason': reason,
        'fee_fils': fee?.fils,
        'refund_fils': refund?.fils,
        'decided_at': decidedAt?.toUtc().toIso8601String(),
        'decision_note': decisionNote,
      };
}

String _snake(String s) => s.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
String _camel(String s) => s.replaceAllMapped(RegExp('_([a-z])'), (m) => m[1]!.toUpperCase());

@immutable
class Booking {
  const Booking({
    required this.id,
    required this.model,
    required this.source,
    required this.status,
    required this.titleEn,
    required this.titleAr,
    required this.guideName,
    required this.start,
    required this.participants,
    required this.amount,
    required this.amountComplete,
    required this.createdAt,
    this.tripId,
    this.guideKey,
    this.destinationEn = '',
    this.destinationAr = '',
    this.services = const [],
    this.notes,
    this.payment = PaymentStatus.notCollected,
    this.cancellation,
    this.image,
    this.guideNotLinked = false,
    this.guideMark,
    this.declineReason,
    this.testCard,
  });

  final String id;
  final BookingModel model;
  final BookingSource source;
  final BookingStatus status;
  final String titleEn, titleAr, guideName;
  final DateTime start;
  final int participants;

  /// Total of all priced lines.
  final Jod amount;

  /// False when part of the price is still to be confirmed.
  final bool amountComplete;
  final DateTime createdAt;
  final String? tripId;

  /// Guide identifier: Supabase user id or the demo guide's name.
  final String? guideKey;
  final String destinationEn, destinationAr;
  final List<OptionalService> services;
  final String? notes;
  final PaymentStatus payment;
  final CancellationRequest? cancellation;
  final String? image;

  /// The server stored a private request but could not match it to a guide
  /// account, so the guide has not been told yet.
  final bool guideNotLinked;

  /// Attendance recorded by the guide, or null. A trip is completed only after
  /// the traveller confirmed it too.
  final GuideMark? guideMark;

  /// Why the guide declined, when they said so.
  final String? declineReason;

  /// Last four digits of the test card it was "paid" with. Demo only.
  final String? testCard;

  /// Accepted by the guide and not cancelled. A cancellation JordanSide
  /// rejected leaves the booking as it was.
  bool get isOn =>
      (status == BookingStatus.confirmed || status == BookingStatus.completed) &&
      (cancellation == null || cancellation!.status == CancellationStatus.rejected);

  /// Demo: the guide accepted a private request and it now waits for the
  /// traveller to pay. (The server never uses this combination.)
  bool get awaitsPayment =>
      source == BookingSource.demo &&
      model == BookingModel.privateGuide &&
      status == BookingStatus.pending &&
      payment == PaymentStatus.notCollected &&
      cancellation == null;

  /// A booking that was never confirmed and whose date has passed. It must
  /// never be shown as a completed trip.
  bool isExpiredUnconfirmed(DateTime now) =>
      start.isBefore(now) &&
      cancellation == null &&
      (status == BookingStatus.pending || status == BookingStatus.awaitingGuide);

  bool get isUpcoming =>
      (status == BookingStatus.confirmed || status == BookingStatus.pending || status == BookingStatus.awaitingGuide) &&
      cancellation == null;

  /// The server frees the seats and tells the guide as soon as the traveller
  /// cancels. With nothing paid there is no refund to decide, so this is
  /// final and must not read as waiting for an approval that never comes.
  bool get cancelledForGood =>
      source == BookingSource.server &&
      payment == PaymentStatus.notCollected &&
      cancellation?.status == CancellationStatus.requested;

  /// Whether the traveller may ask to cancel.
  bool canRequestCancellation(DateTime now) =>
      cancellation == null &&
      start.isAfter(now) &&
      (status == BookingStatus.confirmed || status == BookingStatus.pending || status == BookingStatus.awaitingGuide);

  Booking copyWith({
    BookingStatus? status,
    CancellationRequest? cancellation,
    BookingSource? source,
    GuideMark? guideMark,
    String? declineReason,
    PaymentStatus? payment,
    String? testCard,
  }) =>
      Booking(
        id: id,
        model: model,
        source: source ?? this.source,
        status: status ?? this.status,
        titleEn: titleEn,
        titleAr: titleAr,
        guideName: guideName,
        start: start,
        participants: participants,
        amount: amount,
        amountComplete: amountComplete,
        createdAt: createdAt,
        tripId: tripId,
        guideKey: guideKey,
        destinationEn: destinationEn,
        destinationAr: destinationAr,
        services: services,
        notes: notes,
        payment: payment ?? this.payment,
        testCard: testCard ?? this.testCard,
        cancellation: cancellation ?? this.cancellation,
        image: image,
        guideNotLinked: guideNotLinked,
        guideMark: guideMark ?? this.guideMark,
        declineReason: declineReason ?? this.declineReason,
      );

  factory Booking.fromJson(Map<String, Object?> j) => Booking(
        id: j['id'] as String,
        model: (j['model'] as String?) == 'private_guide' ? BookingModel.privateGuide : BookingModel.groupTrip,
        source: switch (j['source']) {
          'device' => BookingSource.device,
          'demo' => BookingSource.demo,
          _ => BookingSource.server,
        },
        status: BookingStatus.values.firstWhere(
          (s) => s.name == _camel(j['status'] as String? ?? 'pending'),
          orElse: () => BookingStatus.pending,
        ),
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? (j['title_en'] as String? ?? ''),
        guideName: j['guide_name'] as String? ?? '',
        start: DateTime.parse(j['starts_at'] as String).toLocal(),
        participants: ((j['participants'] as num?) ?? 1).toInt(),
        amount: Jod.fils(((j['amount_fils'] as num?) ?? 0).toInt()),
        amountComplete: j['amount_complete'] as bool? ?? false,
        createdAt: DateTime.parse((j['created_at'] as String?) ?? DateTime.now().toUtc().toIso8601String()).toLocal(),
        tripId: j['trip_id'] as String?,
        guideKey: j['guide_key'] as String?,
        destinationEn: j['destination_en'] as String? ?? '',
        destinationAr: j['destination_ar'] as String? ?? '',
        services: [
          for (final s in (j['services'] as List?) ?? const [])
            OptionalService.fromJson(Map<String, Object?>.from(s as Map)),
        ],
        notes: j['notes'] as String?,
        payment: (j['payment_status'] as String?) == 'paid' ? PaymentStatus.paid : PaymentStatus.notCollected,
        cancellation: j['cancellation'] is Map
            ? CancellationRequest.fromJson(Map<String, Object?>.from(j['cancellation'] as Map))
            : null,
        image: j['image'] as String?,
        guideNotLinked: j['model'] == 'private_guide' &&
            j['source'] == 'server' &&
            j.containsKey('guide_id') &&
            j['guide_id'] == null,
        guideMark: GuideMark.values.where((m) => m.name == j['guide_mark']).firstOrNull,
        declineReason: j['decline_reason'] as String?,
        testCard: j['test_card'] as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'model': model == BookingModel.privateGuide ? 'private_guide' : 'group_trip',
        'source': source.name,
        'status': _snake(status.name),
        'title_en': titleEn,
        'title_ar': titleAr,
        'guide_name': guideName,
        'starts_at': start.toUtc().toIso8601String(),
        'participants': participants,
        'amount_fils': amount.fils,
        'amount_complete': amountComplete,
        'created_at': createdAt.toUtc().toIso8601String(),
        'trip_id': tripId,
        'guide_key': guideKey,
        'destination_en': destinationEn,
        'destination_ar': destinationAr,
        'services': [for (final s in services) s.toJson()],
        'notes': notes,
        'payment_status': payment == PaymentStatus.paid ? 'paid' : 'not_collected',
        'cancellation': cancellation?.toJson(),
        'image': image,
        if (guideMark != null) 'guide_mark': guideMark!.name,
        if (declineReason != null) 'decline_reason': declineReason,
        if (testCard != null) 'test_card': testCard,
      };
}
