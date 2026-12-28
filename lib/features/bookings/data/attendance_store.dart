import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/backend.dart';
import '../../../core/data/live_service.dart';

/// What the guide recorded for a booking.
enum Attendance { present, absent }

Attendance? _attendance(Object? v) => switch (v) { 'present' => Attendance.present, 'absent' => Attendance.absent, _ => null };

/// The secret code of one booking. Only its traveller can read it.
class BookingCode {
  const BookingCode({required this.code, required this.opens, required this.closes, this.status, this.markedAt});
  final String code;

  /// The guide can take the code between these two.
  final DateTime opens, closes;
  final Attendance? status;
  final DateTime? markedAt;

  factory BookingCode.fromJson(Map<String, Object?> j) => BookingCode(
        code: j['code']! as String,
        opens: jsonTime(j['opens_at']),
        closes: jsonTime(j['closes_at']),
        status: _attendance(j['status']),
        markedAt: j['marked_at'] == null ? null : jsonTime(j['marked_at']),
      );

  /// What the QR code holds. The guide's scanner reads the last six letters.
  String get qr => 'jordanside:trip:$code';

  /// Easier to read aloud: ABC 234.
  String get spaced => '${code.substring(0, 3)} ${code.substring(3)}';
}

/// A guest on the guide's list.
class Guest {
  const Guest({
    required this.bookingId,
    required this.titleEn,
    required this.titleAr,
    required this.start,
    required this.opens,
    required this.closes,
    required this.name,
    required this.people,
    this.tripId,
    this.status,
  });
  final String bookingId, titleEn, titleAr, name;
  final String? tripId;
  final DateTime start, opens, closes;
  final int people;
  final Attendance? status;

  factory Guest.fromJson(Map<String, Object?> j) => Guest(
        bookingId: j['booking']! as String,
        tripId: j['trip'] as String?,
        titleEn: j['title_en'] as String? ?? '',
        titleAr: j['title_ar'] as String? ?? j['title_en'] as String? ?? '',
        start: jsonTime(j['start']),
        opens: jsonTime(j['opens_at']),
        closes: jsonTime(j['closes_at']),
        name: j['name'] as String? ?? '',
        people: (j['people'] as num? ?? 1).toInt(),
        status: _attendance(j['status']),
      );
}

/// What the server answered to a code.
enum CheckInResult { ok, already, unknown, early, late, wait }

class CheckIn {
  const CheckIn(this.result, {this.name = '', this.people = 0, this.opens});
  final CheckInResult result;
  final String name;
  final int people;
  final DateTime? opens;
}

/// The six letters of a code, from a QR code or from what the guide typed.
/// Null when there are not six.
String? codeOf(String raw) {
  final all = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return all.length < 6 ? null : all.substring(all.length - 6);
}

/// Attendance of bookings (K19): the traveller shows a code, the guide takes
/// it. Without the server functions nothing of this is shown.
class AttendanceStore extends ChangeNotifier with LiveService {
  AttendanceStore._();
  static final instance = AttendanceStore._();

  List<Guest> _guests = const [];

  /// Guests of the signed-in guide around now, soonest trip first.
  List<Guest> get guests => live && isOwner ? _guests : const [];

  Future<void> ensureLoaded() => ServerCalls.source == null || !signedIn ? Future.value() : loadLive(_read, fresh: true);

  Future<void> _read() async {
    _guests = [for (final r in jsonRows(await callServer('guide_attendance'))) Guest.fromJson(r)];
  }

  Future<CheckIn> checkIn(String code) async {
    final j = Map<String, Object?>.from(await callServer('check_in_booking', {'p_code': code}) as Map);
    final result = CheckInResult.values.asNameMap()[j['result']] ?? CheckInResult.unknown;
    if (result == CheckInResult.ok || result == CheckInResult.already) await ensureLoaded();
    return CheckIn(
      result,
      name: j['name'] as String? ?? '',
      people: (j['people'] as num? ?? 0).toInt(),
      opens: j['opens_at'] == null ? null : jsonTime(j['opens_at']),
    );
  }

  Future<void> markAbsent(String bookingId, bool absent) async {
    await callServer('mark_booking_absent', {'p_booking': bookingId, 'p_absent': absent});
    await ensureLoaded();
  }

  // ── The traveller ─────────────────────────────────────────────────────────

  String _key(String bookingId) => 'booking_code_${ServerCalls.source?.userId}_$bookingId';

  /// The code of my booking, or null when it has none. The last answer stays
  /// on the device, so the code also opens where there is no internet.
  Future<BookingCode?> myCode(String bookingId) async {
    if (ServerCalls.source == null || !signedIn) return null;
    final prefs = await SharedPreferences.getInstance();
    final key = _key(bookingId);
    try {
      final j = await callServer('my_booking_code', {'p_booking': bookingId}) as Map?;
      if (j == null) {
        await prefs.remove(key);
        return null;
      }
      await prefs.setString(key, jsonEncode(j));
      return BookingCode.fromJson(Map<String, Object?>.from(j));
    } on BackendFailure catch (e) {
      if (e.issue != BackendIssue.offline) return null;
      final saved = prefs.getString(key);
      return saved == null ? null : BookingCode.fromJson(Map<String, Object?>.from(jsonDecode(saved) as Map));
    }
  }

  @visibleForTesting
  void clear() {
    forgetLive();
    _guests = const [];
  }
}
