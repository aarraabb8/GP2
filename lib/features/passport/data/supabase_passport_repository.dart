import '../../../core/data/backend.dart';
import '../../missions/services/location_service.dart';
import '../models/passport_models.dart';
import 'passport_catalog.dart';
import 'passport_repository.dart';

/// Reasons a check-in can fail before the server is asked. The other codes
/// come from the server function `verify_check_in`.
abstract final class CheckInReason {
  static const offline = 'offline';
  static const noLocationAccess = 'no_location_access';
  static const noFix = 'no_fix';
  static const mockedLocation = 'mocked_location';
}

/// Passport of a signed-in user. Only the server decides whether a visit
/// counts; this class sends the proof and shows the answer.
class SupabasePassportRepository implements PassportRepository {
  SupabasePassportRepository({LocationService? location}) : _location = location;

  final LocationService? _location;

  @override
  bool get canVerify => true;

  @override
  Future<List<CollectedStamp>> load() => Backend.asUser((db) async {
        final rows = await db
            .from('passport_user_stamps')
            .select('stamp_id, collected_at, memory, passport_check_ins(method)')
            .eq('user_id', db.auth.currentUser!.id);
        return stampsFromRows(rows);
      });

  /// Rows of `passport_user_stamps`; stamps this app version doesn't know are
  /// skipped.
  static List<CollectedStamp> stampsFromRows(List<Map<String, Object?>> rows) => [
        for (final r in rows)
          if (PassportCatalog.stamp(r['stamp_id']! as String) != null)
            CollectedStamp(
              stampId: r['stamp_id']! as String,
              collectedAt: DateTime.parse(r['collected_at']! as String).toLocal(),
              method: _method((r['passport_check_ins'] as Map?)?['method']),
              memory: r['memory'] as String?,
            ),
      ];

  static CheckInMethod _method(Object? name) => switch (name) {
        'location' => CheckInMethod.location,
        'staff_code' => CheckInMethod.staffCode,
        'photo_mission' => CheckInMethod.photoMission,
        _ => CheckInMethod.venueQr,
      };

  @override
  Future<CheckInResult> checkIn(String stampId, CheckInMethod method, {String? code}) async {
    final params = <String, Object?>{
      'p_stamp_id': stampId,
      'p_method': switch (method) {
        CheckInMethod.location => 'location',
        CheckInMethod.staffCode => 'staff_code',
        _ => 'venue_qr',
      },
      'p_code': code,
    };
    if (method == CheckInMethod.location) {
      try {
        final service = _location ?? GeolocatorLocationService.instance;
        if (await service.requestPermission() != LocationAvailability.ready) {
          return const CheckInRejected(CheckInReason.noLocationAccess);
        }
        final fix = await service.currentFix();
        if (fix.isMocked) return const CheckInRejected(CheckInReason.mockedLocation);
        params.addAll({'p_lat': fix.latitude, 'p_lng': fix.longitude, 'p_accuracy': fix.accuracyMeters});
      } on LocationUnavailable {
        return const CheckInRejected(CheckInReason.noFix);
      }
    }
    try {
      final answer = await Backend.asUser((db) => db.rpc('verify_check_in', params: params));
      return resultFrom(Map<String, Object?>.from(answer as Map), stampId, method);
    } on BackendFailure catch (e) {
      return switch (e.issue) {
        BackendIssue.signedOut => const CheckInRejected('not_signed_in'),
        BackendIssue.offline => const CheckInRejected(CheckInReason.offline),
        _ => const CheckInUnavailable(),
      };
    }
  }

  /// Turns the answer of `verify_check_in` into a result.
  static CheckInResult resultFrom(Map<String, Object?> answer, String stampId, CheckInMethod method) =>
      switch (answer['status']) {
        'collected' => CheckInCollected(CollectedStamp(
            stampId: stampId,
            collectedAt: (DateTime.tryParse('${answer['collected_at']}') ?? DateTime.now()).toLocal(),
            method: method,
          )),
        'already_collected' => const CheckInAlreadyCollected(),
        'rejected' => CheckInRejected('${answer['reason']}'),
        _ => const CheckInUnavailable(),
      };

  @override
  Future<void> saveMemory(String stampId, String? memory) => Backend.asUser((db) => db
      .from('passport_user_stamps')
      .update({'memory': (memory == null || memory.trim().isEmpty) ? null : memory.trim()})
      .eq('user_id', db.auth.currentUser!.id)
      .eq('stamp_id', stampId));
}
