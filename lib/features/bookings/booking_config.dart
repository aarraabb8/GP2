import 'models/cancellation_policy.dart';
import 'models/money.dart';

/// How the private guide fee is charged. Not decided by the business yet.
enum GuideFeeUnit { perPerson, perGroup }

/// Business settings for bookings.
///
/// Only values that the JordanSide team has actually decided are filled in:
/// the guide fee starts at JOD 20. Everything else is `null` until it is
/// decided, and the UI shows "to be confirmed" instead of inventing a value.
/// When the Supabase `booking_settings` row exists, its values replace these
/// defaults (see `BookingSettingsRepository`).
class BookingConfig {
  const BookingConfig({
    this.minimumGuideFee = const Jod.dinars(20),
    this.guideFeeUnit,
    this.cancellationPolicy = CancellationPolicy.notConfigured,
    this.groupBookingCutoffHours,
    this.privateRequestResponseHours,
    this.supportEmail,
  });

  /// Lowest guide fee a guide may charge for a private trip.
  final Jod minimumGuideFee;

  /// Per person or per group — open business decision (null = undecided).
  final GuideFeeUnit? guideFeeUnit;

  /// Cancellation tiers; [CancellationPolicy.notConfigured] until decided.
  final CancellationPolicy cancellationPolicy;

  /// Hours before departure after which a group trip can't be booked.
  final int? groupBookingCutoffHours;

  /// Hours a guide has to answer a private request.
  final int? privateRequestResponseHours;

  /// Support address shown in Help & support.
  final String? supportEmail;

  BookingConfig copyWith({
    Jod? minimumGuideFee,
    GuideFeeUnit? guideFeeUnit,
    CancellationPolicy? cancellationPolicy,
    int? groupBookingCutoffHours,
    int? privateRequestResponseHours,
    String? supportEmail,
  }) =>
      BookingConfig(
        minimumGuideFee: minimumGuideFee ?? this.minimumGuideFee,
        guideFeeUnit: guideFeeUnit ?? this.guideFeeUnit,
        cancellationPolicy: cancellationPolicy ?? this.cancellationPolicy,
        groupBookingCutoffHours: groupBookingCutoffHours ?? this.groupBookingCutoffHours,
        privateRequestResponseHours: privateRequestResponseHours ?? this.privateRequestResponseHours,
        supportEmail: supportEmail ?? this.supportEmail,
      );

  /// The app-wide settings; replaced by the server values when loaded.
  static BookingConfig current = const BookingConfig();
}
