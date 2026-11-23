import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/demo/demo_mode.dart';
import '../mission_config.dart';
import '../models/mission_visit.dart';

/// The server's decision about one visit.
@immutable
class VerificationOutcome {
  const VerificationOutcome(this.state, {this.reason, this.verifiedAt});
  final VerificationState state;
  final String? reason;
  final DateTime? verifiedAt;
}

/// Why a sync step could not complete.
sealed class BackendFailure implements Exception {
  const BackendFailure(this.message);
  final String message;
  @override
  String toString() => '$runtimeType: $message';
}

/// Retry later: offline, timeout, server busy, expired session.
final class TransientFailure extends BackendFailure {
  const TransientFailure(super.message);
}

/// Retrying the same request will not help (e.g. file too large).
final class PermanentFailure extends BackendFailure {
  const PermanentFailure(super.message);
}

/// Nothing can be uploaded: not signed in, demo account, or the missions
/// backend (bucket / function) has not been deployed yet.
final class BackendUnavailable extends BackendFailure {
  const BackendUnavailable(super.message);
}

/// The photo object is missing on the server; upload it again.
final class PhotoMissing extends BackendFailure {
  const PhotoMissing() : super('photo_missing');
}

/// Server-side half of Offline Discovery Missions.
abstract interface class MissionBackend {
  /// Null when uploads are possible; otherwise a short reason.
  String? get unavailableReason;

  /// Uploads the photo to the private bucket under the owner's folder.
  /// Idempotent: an object that already exists for this visit counts as done.
  Future<String> uploadPhoto(MissionVisit visit, File photo, void Function(double progress) onProgress);

  /// Submits the evidence. Idempotent by [MissionVisit.visitId].
  Future<VerificationOutcome> submit(MissionVisit visit);

  /// Current server status for already-submitted visits.
  Future<Map<String, VerificationOutcome>> fetchStatus(List<String> visitIds);

  /// Short-lived URL for showing the owner's own private photo.
  Future<String> signedPhotoUrl(String remotePath);
}

VerificationState verificationFromServer(String? s) => switch (s) {
      'official' => VerificationState.official,
      'rejected' => VerificationState.rejected,
      'review' => VerificationState.review,
      _ => VerificationState.verifying,
    };

/// Production backend: private Supabase Storage + `submit_discovery_visit()`.
///
/// Requires `supabase/migrations/20261120000000_discovery_missions.sql`,
/// which is NOT applied yet. Until it is, every call reports
/// [BackendUnavailable] and visits stay safely pending on the device.
class SupabaseMissionBackend implements MissionBackend {
  SupabaseMissionBackend({this.config = MissionConfig.standard, http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final MissionConfig config;
  final http.Client _http;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  String? get unavailableReason {
    if (DemoMode.isActive) return 'demo';
    try {
      if (_client.auth.currentSession == null) return 'signed_out';
    } catch (_) {
      return 'signed_out';
    }
    return null;
  }

  Session _session() {
    final reason = unavailableReason;
    if (reason != null) throw BackendUnavailable(reason);
    return _client.auth.currentSession!;
  }

  String _pathFor(MissionVisit v, String userId) => '$userId/${v.visitId}.jpg';

  @override
  Future<String> uploadPhoto(MissionVisit visit, File photo, void Function(double) onProgress) async {
    var session = _session();
    if (session.isExpired) {
      try {
        session = (await _client.auth.refreshSession()).session ?? session;
      } catch (e) {
        throw TransientFailure('session refresh failed: $e');
      }
    }
    final path = _pathFor(visit, session.user.id);
    final length = await photo.length();
    if (length > config.maxPhotoBytes) throw const PermanentFailure('photo_too_large');

    final uri = Uri.parse('${SupabaseConfig.url}/storage/v1/object/${config.photoBucket}/$path');
    final req = http.StreamedRequest('POST', uri)
      ..headers.addAll({
        'Authorization': 'Bearer ${session.accessToken}',
        'apikey': SupabaseConfig.publishableKey,
        'Content-Type': 'image/jpeg',
        'x-upsert': 'false', // never overwrite: one object per visit id
        'cache-control': 'private, max-age=3600',
      })
      ..contentLength = length;

    var sent = 0;
    unawaited(() async {
      try {
        await for (final chunk in photo.openRead()) {
          req.sink.add(chunk);
          sent += chunk.length;
          onProgress(sent / length);
        }
      } finally {
        await req.sink.close();
      }
    }());

    final http.StreamedResponse res;
    try {
      res = await _http.send(req).timeout(const Duration(minutes: 3));
    } on TimeoutException {
      throw const TransientFailure('upload_timeout');
    } on SocketException catch (e) {
      throw TransientFailure('offline: ${e.message}');
    } on http.ClientException catch (e) {
      throw TransientFailure('network: ${e.message}');
    }
    final body = await res.stream.bytesToString();
    if (res.statusCode == 200 || res.statusCode == 201) return path;
    final lower = body.toLowerCase();
    // Already uploaded by an earlier attempt that lost its response.
    if (res.statusCode == 409 || lower.contains('duplicate') || lower.contains('already exists')) {
      return path;
    }
    if (lower.contains('bucket not found')) throw const BackendUnavailable('not_deployed');
    if (res.statusCode == 413 || lower.contains('maximum allowed size')) {
      throw const PermanentFailure('photo_too_large');
    }
    if (res.statusCode == 400 && lower.contains('mime')) throw const PermanentFailure('bad_type');
    throw TransientFailure('upload_http_${res.statusCode}');
  }

  @override
  Future<VerificationOutcome> submit(MissionVisit v) async {
    _session();
    final Object? data;
    try {
      data = await _client.rpc('submit_discovery_visit', params: {
        'p_visit_id': v.visitId,
        'p_point_id': v.pointId,
        'p_trip_id': v.tripId,
        'p_capture_session_id': v.captureSessionId,
        'p_captured_at': v.capturedAt.toUtc().toIso8601String(),
        'p_client_now': DateTime.now().toUtc().toIso8601String(),
        'p_lat': v.latitude,
        'p_lng': v.longitude,
        'p_accuracy': v.accuracyMeters,
        'p_is_mocked': v.isMocked,
        'p_photo_path': v.remotePath,
        'p_photo_bytes': v.photoBytes,
        'p_photo_sha256': v.photoSha256,
      }).timeout(const Duration(seconds: 30));
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') throw const BackendUnavailable('not_deployed');
      throw TransientFailure('rpc ${e.code}: ${e.message}');
    } on TimeoutException {
      throw const TransientFailure('rpc_timeout');
    } on SocketException catch (e) {
      throw TransientFailure('offline: ${e.message}');
    }
    final map = data is String ? jsonDecode(data) as Map : Map<String, Object?>.from(data! as Map);
    final status = map['status'] as String?;
    if (status == 'retry_upload') throw const PhotoMissing();
    if (status == 'retry_later') throw TransientFailure('server: ${map['reason']}');
    return VerificationOutcome(
      verificationFromServer(status),
      reason: map['reason'] as String?,
      verifiedAt: map['verified_at'] == null ? null : DateTime.tryParse('${map['verified_at']}'),
    );
  }

  @override
  Future<Map<String, VerificationOutcome>> fetchStatus(List<String> visitIds) async {
    if (visitIds.isEmpty) return const {};
    _session();
    try {
      final rows = await _client
          .from('discovery_visits')
          .select('visit_id,status,reason,verified_at')
          .inFilter('visit_id', visitIds)
          .timeout(const Duration(seconds: 30));
      return {
        for (final r in rows)
          '${r['visit_id']}': VerificationOutcome(
            verificationFromServer(r['status'] as String?),
            reason: r['reason'] as String?,
            verifiedAt: r['verified_at'] == null ? null : DateTime.tryParse('${r['verified_at']}'),
          ),
      };
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') throw const BackendUnavailable('not_deployed');
      throw TransientFailure('status ${e.code}');
    } on TimeoutException {
      throw const TransientFailure('status_timeout');
    } on SocketException catch (e) {
      throw TransientFailure('offline: ${e.message}');
    }
  }

  @override
  Future<String> signedPhotoUrl(String remotePath) =>
      _client.storage.from(config.photoBucket).createSignedUrl(remotePath, 600);
}
