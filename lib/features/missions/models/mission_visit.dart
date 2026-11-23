import 'package:flutter/foundation.dart';

/// Where the photo is in the upload pipeline. Uploading is NOT verification.
enum UploadState { waiting, uploading, uploaded, failed }

/// What the server decided. Only the server moves a visit to [official].
enum VerificationState {
  /// Not yet submitted (waiting for upload or connectivity).
  notSubmitted,

  /// Submitted; the server has not finished checking it.
  verifying,

  /// The server flagged the evidence for a human review. Stays provisional.
  review,

  /// Verified by the server; the passport stamp is official.
  official,

  /// The server rejected the evidence. The stamp stays unofficial.
  rejected,
}

/// How the visit's stamp looks in the passport.
enum MissionStampStatus { pending, official, rejected }

/// One captured visit to a discovery point, kept on the device until the
/// server has received it and recorded a result.
@immutable
class MissionVisit {
  const MissionVisit({
    required this.visitId,
    required this.ownerId,
    required this.pointId,
    required this.stampId,
    required this.regionId,
    required this.captureSessionId,
    required this.capturedAt,
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.distanceMeters,
    required this.photoFileName,
    required this.photoBytes,
    required this.photoSha256,
    this.tripId,
    this.isMocked = false,
    this.upload = UploadState.waiting,
    this.verification = VerificationState.notSubmitted,
    this.remotePath,
    this.uploadedAt,
    this.verifiedAt,
    this.reason,
    this.attempts = 0,
    this.nextAttemptAt,
    this.lastError,
    this.localPhotoRemoved = false,
  });

  /// Unique, client-generated (UUID v4). The server treats it as an
  /// idempotency key: re-submitting the same visit never creates a duplicate.
  final String visitId;

  /// Local account key (Supabase user id, or the local demo id).
  final String ownerId;
  final String pointId, stampId, regionId;

  /// Local trip plan this visit belongs to, when one matches.
  final String? tripId;

  /// Identifier of the camera session that produced the photo.
  final String captureSessionId;

  /// Device clock at capture (UTC). Not trusted alone: the server compares it
  /// with its own clock and with the upload time.
  final DateTime capturedAt;
  final double latitude, longitude, accuracyMeters, distanceMeters;

  /// The OS reported the fix as coming from a mock-location provider.
  final bool isMocked;

  /// File name inside the private mission photo folder.
  final String photoFileName;
  final int photoBytes;
  final String photoSha256;

  final UploadState upload;
  final VerificationState verification;

  /// Object path inside the private bucket once uploaded.
  final String? remotePath;
  final DateTime? uploadedAt, verifiedAt;

  /// Server reason code for review / rejection (e.g. `too_far`).
  final String? reason;

  final int attempts;
  final DateTime? nextAttemptAt;
  final String? lastError;

  /// The local copy was removed after a final, recorded server result.
  final bool localPhotoRemoved;

  MissionStampStatus get stampStatus => switch (verification) {
        VerificationState.official => MissionStampStatus.official,
        VerificationState.rejected => MissionStampStatus.rejected,
        _ => MissionStampStatus.pending,
      };

  /// Still counts towards the passport (pending or official).
  bool get isLive => verification != VerificationState.rejected;

  /// The server has recorded a final decision.
  bool get isFinal =>
      verification == VerificationState.official || verification == VerificationState.rejected;

  /// Something the traveller can act on (failed upload).
  bool get needsAttention => upload == UploadState.failed;

  MissionVisit copyWith({
    UploadState? upload,
    VerificationState? verification,
    String? remotePath,
    DateTime? uploadedAt,
    DateTime? verifiedAt,
    String? reason,
    int? attempts,
    DateTime? nextAttemptAt,
    bool clearNextAttempt = false,
    String? lastError,
    bool clearError = false,
    bool? localPhotoRemoved,
  }) =>
      MissionVisit(
        visitId: visitId,
        ownerId: ownerId,
        pointId: pointId,
        stampId: stampId,
        regionId: regionId,
        tripId: tripId,
        captureSessionId: captureSessionId,
        capturedAt: capturedAt,
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
        distanceMeters: distanceMeters,
        isMocked: isMocked,
        photoFileName: photoFileName,
        photoBytes: photoBytes,
        photoSha256: photoSha256,
        upload: upload ?? this.upload,
        verification: verification ?? this.verification,
        remotePath: remotePath ?? this.remotePath,
        uploadedAt: uploadedAt ?? this.uploadedAt,
        verifiedAt: verifiedAt ?? this.verifiedAt,
        reason: reason ?? this.reason,
        attempts: attempts ?? this.attempts,
        nextAttemptAt: clearNextAttempt ? null : (nextAttemptAt ?? this.nextAttemptAt),
        lastError: clearError ? null : (lastError ?? this.lastError),
        localPhotoRemoved: localPhotoRemoved ?? this.localPhotoRemoved,
      );

  Map<String, Object?> toJson() => {
        'visitId': visitId,
        'ownerId': ownerId,
        'pointId': pointId,
        'stampId': stampId,
        'regionId': regionId,
        'tripId': tripId,
        'captureSessionId': captureSessionId,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'distanceMeters': distanceMeters,
        'isMocked': isMocked,
        'photoFileName': photoFileName,
        'photoBytes': photoBytes,
        'photoSha256': photoSha256,
        // An upload interrupted by an app restart is retried from scratch.
        'upload': (upload == UploadState.uploading ? UploadState.waiting : upload).name,
        'verification': verification.name,
        'remotePath': remotePath,
        'uploadedAt': uploadedAt?.toUtc().toIso8601String(),
        'verifiedAt': verifiedAt?.toUtc().toIso8601String(),
        'reason': reason,
        'attempts': attempts,
        'nextAttemptAt': nextAttemptAt?.toUtc().toIso8601String(),
        'lastError': lastError,
        'localPhotoRemoved': localPhotoRemoved,
      };

  factory MissionVisit.fromJson(Map<String, Object?> j) {
    DateTime? date(String k) => j[k] == null ? null : DateTime.parse(j[k]! as String).toUtc();
    double number(String k) => (j[k]! as num).toDouble();
    return MissionVisit(
      visitId: j['visitId']! as String,
      ownerId: j['ownerId']! as String,
      pointId: j['pointId']! as String,
      stampId: j['stampId']! as String,
      regionId: j['regionId']! as String,
      tripId: j['tripId'] as String?,
      captureSessionId: j['captureSessionId']! as String,
      capturedAt: date('capturedAt')!,
      latitude: number('latitude'),
      longitude: number('longitude'),
      accuracyMeters: number('accuracyMeters'),
      distanceMeters: number('distanceMeters'),
      isMocked: j['isMocked'] as bool? ?? false,
      photoFileName: j['photoFileName']! as String,
      photoBytes: (j['photoBytes']! as num).toInt(),
      photoSha256: j['photoSha256']! as String,
      upload: UploadState.values.firstWhere((s) => s.name == j['upload'], orElse: () => UploadState.waiting),
      verification: VerificationState.values
          .firstWhere((s) => s.name == j['verification'], orElse: () => VerificationState.notSubmitted),
      remotePath: j['remotePath'] as String?,
      uploadedAt: date('uploadedAt'),
      verifiedAt: date('verifiedAt'),
      reason: j['reason'] as String?,
      attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAt: date('nextAttemptAt'),
      lastError: j['lastError'] as String?,
      localPhotoRemoved: j['localPhotoRemoved'] as bool? ?? false,
    );
  }
}
