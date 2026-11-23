import 'package:flutter/foundation.dart';

import 'money.dart';

/// One tier: cancelling at least [minHoursBefore] hours before the trip
/// starts costs [feePercent] % of the booking amount, plus [fixedFee].
@immutable
class CancellationTier {
  const CancellationTier({
    required this.minHoursBefore,
    this.feePercent = 0,
    this.fixedFee = Jod.zero,
  });

  final int minHoursBefore;
  final num feePercent;
  final Jod fixedFee;

  factory CancellationTier.fromJson(Map<String, Object?> j) => CancellationTier(
        minHoursBefore: (j['min_hours_before'] as num).toInt(),
        feePercent: (j['fee_percent'] as num?) ?? 0,
        fixedFee: Jod.fils(((j['fixed_fee_fils'] as num?) ?? 0).toInt()),
      );

  Map<String, Object?> toJson() => {
        'min_hours_before': minHoursBefore,
        'fee_percent': feePercent,
        'fixed_fee_fils': fixedFee.fils,
      };
}

/// The result of applying a policy to one booking.
@immutable
class RefundEstimate {
  const RefundEstimate._({
    required this.bookingAmount,
    this.fee,
    this.refund,
    this.tier,
    required this.reason,
  });

  /// The policy is not configured: the fee is decided by review.
  const RefundEstimate.toBeConfirmed(Jod bookingAmount)
      : this._(bookingAmount: bookingAmount, reason: RefundReason.policyNotConfigured);

  final Jod bookingAmount;

  /// Null when it cannot be calculated yet.
  final Jod? fee;
  final Jod? refund;
  final CancellationTier? tier;
  final RefundReason reason;

  bool get isKnown => fee != null && refund != null;
}

enum RefundReason { calculated, policyNotConfigured, tripStarted }

/// Cancellation fees by how early the traveller cancels.
///
/// The JordanSide team has not decided the tiers yet, so the default is
/// [notConfigured]. Tiers come from the `booking_settings` table or tests;
/// they are never hard-coded in the app.
@immutable
class CancellationPolicy {
  const CancellationPolicy(this.tiers);

  static const notConfigured = CancellationPolicy([]);

  /// Ordered from earliest (largest [CancellationTier.minHoursBefore]) to
  /// latest by [estimate]; any order is accepted here.
  final List<CancellationTier> tiers;

  bool get isConfigured => tiers.isNotEmpty;

  factory CancellationPolicy.fromJson(Object? json) {
    if (json is! List) return notConfigured;
    return CancellationPolicy([
      for (final t in json) CancellationTier.fromJson(Map<String, Object?>.from(t as Map)),
    ]);
  }

  List<Map<String, Object?>> toJson() => [for (final t in tiers) t.toJson()];

  /// The fee and refund for cancelling a booking worth [bookingAmount] at
  /// [now] for a trip that starts at [tripStart].
  ///
  /// Uses the tier with the largest `minHoursBefore` that is still met.
  /// If no tier is met (cancelling later than every tier allows) the whole
  /// amount is the fee. The fee is never more than the booking amount and
  /// the refund is never negative.
  RefundEstimate estimate({
    required Jod bookingAmount,
    required DateTime tripStart,
    required DateTime now,
  }) {
    if (!isConfigured) return RefundEstimate.toBeConfirmed(bookingAmount);
    final hoursBefore = tripStart.difference(now).inMinutes / 60;
    if (hoursBefore <= 0) {
      return RefundEstimate._(
        bookingAmount: bookingAmount,
        fee: bookingAmount,
        refund: Jod.zero,
        reason: RefundReason.tripStarted,
      );
    }
    final sorted = [...tiers]..sort((a, b) => b.minHoursBefore.compareTo(a.minHoursBefore));
    CancellationTier? match;
    for (final t in sorted) {
      if (hoursBefore >= t.minHoursBefore) {
        match = t;
        break;
      }
    }
    final rawFee = match == null
        ? bookingAmount
        : bookingAmount.percent(match.feePercent) + match.fixedFee;
    final fee = rawFee.clamp(Jod.zero, bookingAmount);
    return RefundEstimate._(
      bookingAmount: bookingAmount,
      fee: fee,
      refund: bookingAmount - fee,
      tier: match,
      reason: RefundReason.calculated,
    );
  }
}
