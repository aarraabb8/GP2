import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart';
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../models/activity.dart';

/// Activities of local groups: the public list, what the user joined, and
/// the user's own group. Everything is real or nothing: without the server
/// functions there are only samples to look at.
class ActivityStore extends ChangeNotifier with LiveService {
  ActivityStore._();
  static final instance = ActivityStore._();

  List<Activity> _board = const [], _joined = const [];
  MyGroup? _group;
  bool _groupLoaded = false;

  /// Open activities, soonest first.
  List<Activity> get open => live ? _board : (phase == ServicePhase.preview ? sampleActivities(DateTime.now()) : const []);

  /// What the signed-in user joined.
  List<Activity> get joined => live && isOwner ? _joined : const [];

  MyGroup? get group => live && isOwner ? _group : null;
  bool get groupLoaded => _groupLoaded && isOwner;

  /// The joined version first: it knows how many people come.
  Activity? byId(String id) =>
      joined.where((a) => a.id == id).firstOrNull ?? open.where((a) => a.id == id).firstOrNull ?? group?.activities.where((a) => a.id == id).firstOrNull;

  bool isMine(String id) => group?.activities.any((a) => a.id == id) ?? false;

  Future<void> ensureLoaded() => ServerCalls.source == null ? Future.value() : loadLive(_read);

  Future<void> _again() => loadLive(_read, fresh: true);

  Future<void> _read() async {
    final board = [for (final r in jsonRows(await callServer('activity_board'))) Activity.fromJson(r)];
    final mine = !signedIn ? const <Activity>[] : [for (final r in jsonRows(await callServer('my_activities'))) Activity.fromJson(r)];
    if (!isOwner) _groupLoaded = false;
    _board = board;
    _joined = mine;
  }

  /// Loads the group of the signed-in organiser too.
  Future<void> loadGroup() => ServerCalls.source == null
      ? Future.value()
      : loadLive(fresh: true, () async {
          await _read();
          final g = signedIn ? await callServer('my_activity_group') : null;
          _group = g == null ? null : MyGroup.fromJson(Map<String, Object?>.from(g as Map));
          _groupLoaded = true;
        });

  // ── Taking part ───────────────────────────────────────────────────────────

  Future<void> join(String id, {required int people, String phone = ''}) async {
    await callServer('join_activity', {'p_activity': id, 'p_people': people, 'p_phone': phone.trim().isEmpty ? null : phone.trim()});
    await _again();
  }

  Future<void> leave(String id) async {
    await callServer('leave_activity', {'p_activity': id});
    await _again();
  }

  Future<void> report(String id, String text) async {
    await callServer('report_service_problem', {'p_kind': 'activity', 'p_ref': id, 'p_body': text.trim()});
    await _again();
  }

  // ── Organising ────────────────────────────────────────────────────────────

  Future<void> saveGroup({required String name, required String about, required JordanTown town, required String phone, required String link, required String licence}) async {
    await callServer('save_activity_group', {
      'p_name': name.trim(),
      'p_about': about.trim(),
      'p_town': town.name,
      'p_phone': phone.trim(),
      'p_link': link.trim(),
      'p_licence': licence.trim(),
    });
    await loadGroup();
  }

  /// [id] null adds a new activity.
  Future<void> save({
    String? id,
    required ActivityKind kind,
    required String title,
    required String about,
    required JordanTown town,
    required String meeting,
    required DateTime starts,
    required DateTime ends,
    required int capacity,
    required Jod price,
    Difficulty? difficulty,
    double? distanceKm,
    int? minAge,
    String bring = '',
  }) async {
    await callServer('save_activity', {
      'p_id': id,
      'p_kind': kind.name,
      'p_title': title.trim(),
      'p_about': about.trim(),
      'p_town': town.name,
      'p_meeting': meeting.trim(),
      'p_starts': starts.toUtc().toIso8601String(),
      'p_ends': ends.toUtc().toIso8601String(),
      'p_capacity': capacity,
      'p_price_fils': price.fils,
      'p_difficulty': difficulty?.name,
      'p_distance_km': distanceKm,
      'p_min_age': minAge,
      'p_bring': bring.trim(),
    });
    await loadGroup();
  }

  Future<void> cancel(String id, String reason) async {
    await callServer('cancel_activity', {'p_activity': id, 'p_reason': reason.trim()});
    await loadGroup();
  }

  Future<List<Participant>> people(String id) async =>
      [for (final r in jsonRows(await callServer('activity_people', {'p_activity': id}))) Participant.fromJson(r)];

  Future<void> markAttendance(String id, String userId, bool attended) =>
      callServer('mark_attendance', {'p_activity': id, 'p_user': userId, 'p_attended': attended});

  @visibleForTesting
  void clear() {
    forgetLive();
    _board = const [];
    _joined = const [];
    _group = null;
    _groupLoaded = false;
    notifyListeners();
  }
}
