import 'package:flutter/foundation.dart';

/// How a visit was verified. Mirrors `check_ins.method` in the migration.
enum CheckInMethod { venueQr, location, staffCode, demo, photoMission }

/// A stamp in the user's passport.
@immutable
class CollectedStamp {
  const CollectedStamp({
    required this.stampId,
    required this.collectedAt,
    required this.method,
    this.memory,
  });

  final String stampId;
  final DateTime collectedAt;
  final CheckInMethod method;

  /// Optional private note the user wrote about the visit.
  final String? memory;

  CollectedStamp copyWith({String? memory}) => CollectedStamp(
        stampId: stampId,
        collectedAt: collectedAt,
        method: method,
        memory: memory ?? this.memory,
      );

  Map<String, Object?> toJson() => {
        'stampId': stampId,
        'collectedAt': collectedAt.toUtc().toIso8601String(),
        'method': method.name,
        'memory': memory,
      };

  factory CollectedStamp.fromJson(Map<String, Object?> json) => CollectedStamp(
        stampId: json['stampId']! as String,
        collectedAt: DateTime.parse(json['collectedAt']! as String).toLocal(),
        method: CheckInMethod.values.firstWhere(
          (m) => m.name == json['method'],
          orElse: () => CheckInMethod.demo,
        ),
        memory: json['memory'] as String?,
      );
}

/// Outcome of a check-in attempt.
sealed class CheckInResult {
  const CheckInResult();
}

/// The visit was verified and the stamp added.
final class CheckInCollected extends CheckInResult {
  const CheckInCollected(this.stamp);
  final CollectedStamp stamp;
}

/// The stamp was already in the passport.
final class CheckInAlreadyCollected extends CheckInResult {
  const CheckInAlreadyCollected();
}

/// Verification isn't available: the backend for verified visits has not
/// been deployed yet. Nothing was awarded.
final class CheckInUnavailable extends CheckInResult {
  const CheckInUnavailable();
}

/// The server refused the proof (wrong code, too far away, …).
final class CheckInRejected extends CheckInResult {
  const CheckInRejected(this.reason);
  final String reason;
}
