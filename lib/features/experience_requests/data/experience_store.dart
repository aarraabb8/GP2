import 'package:flutter/foundation.dart';

import '../../../core/data/live_service.dart';
import '../../bookings/models/money.dart';
import '../../food/data/restaurant_catalog.dart' show JordanTown;
import '../models/experience_request.dart';

/// "Request an experience", both sides: what the traveller asked for with the
/// offers that came, and the board of open requests with the offers the local
/// person sent. Works for real or shows samples, never a mix.
class ExperienceStore extends ChangeNotifier with LiveService {
  ExperienceStore._();
  static final instance = ExperienceStore._();

  List<ExperienceRequest> _requests = const [], _offered = const [];
  List<BoardEntry> _board = const [];
  Set<LocalRole> _roles = const {};

  bool get _mine => live && isOwner;
  bool get _preview => phase == ServicePhase.preview;

  /// The traveller's own requests, newest first.
  List<ExperienceRequest> get requests => _mine ? _requests : (_preview ? sampleRequests(DateTime.now()) : const []);

  /// Open requests this person may answer.
  List<BoardEntry> get board => _mine ? _board : (_preview ? sampleBoard(DateTime.now()) : const []);

  /// Requests this person sent an offer for, with that offer.
  List<ExperienceRequest> get offered => _mine ? _offered : const [];

  /// What this person is approved as. Empty for a traveller.
  Set<LocalRole> get roles => _mine ? _roles : (_preview ? LocalRole.values.toSet() : const {});

  int get openCount => requests.where((r) => r.status == RequestStatus.open && r.live).length;

  ExperienceRequest? request(String id) => requests.where((r) => r.id == id).firstOrNull;

  /// The offered version first: it knows the own offer.
  ExperienceRequest? forLocal(String id) => offered.where((r) => r.id == id).firstOrNull ?? board.where((b) => b.request.id == id).firstOrNull?.request;

  /// The first and the last day a new request can ask for. Offers close at
  /// 18:00 in Jordan on the day before and people need two hours at least.
  static ({DateTime first, DateTime last}) days(DateTime now) {
    final j = now.toUtc().add(const Duration(hours: 3));
    final soon = DateTime(j.year, j.month, j.day + (j.hour < 16 ? 1 : 2));
    return (first: soon, last: DateTime(j.year, j.month, j.day + 180));
  }

  Future<void> ensureLoaded() => ServerCalls.source == null ? Future.value() : loadLive(_read);
  Future<void> reload() => ServerCalls.source == null ? Future.value() : loadLive(_read, fresh: true);

  Future<void> _read() async {
    // A guest has no roles, but this tells whether the server has the service.
    final roles = {for (final r in (await callServer('my_experience_roles') as List? ?? const [])) LocalRole.values.byName(r as String)};
    if (!signedIn) {
      _requests = _offered = const [];
      _board = const [];
      _roles = const {};
      return;
    }
    final requests = [for (final r in jsonRows(await callServer('my_experience_requests'))) ExperienceRequest.fromJson(r)];
    var board = const <BoardEntry>[];
    if (roles.isNotEmpty) {
      board = [for (final r in jsonRows(await callServer('experience_board'))) BoardEntry(ExperienceRequest.fromJson(r), answered: r['mine'] != null && r['mine'] != 'withdrawn')];
    }
    // Somebody who is suspended still sees the experiences they agreed to.
    final offered = [for (final r in jsonRows(await callServer('my_experience_offers'))) ExperienceRequest.fromJson(r)];
    _requests = requests;
    _roles = roles;
    _board = board;
    _offered = offered;
  }

  /// Reads again also when the server refuses: something changed meanwhile.
  Future<Object?> _step(String function, Map<String, Object?> params) async {
    try {
      return await callServer(function, params);
    } finally {
      await reload();
    }
  }

  // ── The traveller ─────────────────────────────────────────────────────────

  /// Returns the id of the new request.
  Future<String> send({required String body, LocalRole? audience, required JordanTown town, required DateTime day, required bool flexible, required int people, required Jod budget}) async =>
      await _step('send_experience_request', {
        'p_body': body.trim(),
        'p_audience': audience?.name ?? 'any',
        'p_town': town.name,
        'p_day': jsonDay(day),
        'p_flexible': flexible,
        'p_people': people,
        'p_budget_fils': budget.fils,
      }) as String;

  Future<void> close(String id) => _step('close_experience_request', {'p_request': id});
  Future<void> decline(String offerId) => _step('decline_experience_offer', {'p_offer': offerId});
  Future<void> choose(String offerId, {required String phone, required String place}) =>
      _step('choose_experience_offer', {'p_offer': offerId, 'p_phone': phone.trim(), 'p_place': place.trim()});
  Future<void> confirm(String id) => _step('confirm_experience', {'p_request': id});

  // ── Both ──────────────────────────────────────────────────────────────────

  Future<void> cancel(String id, {String? reason}) => _step('cancel_experience', {'p_request': id, 'p_reason': reason?.trim()});
  Future<void> report(String id, String text) => _step('report_service_problem', {'p_kind': 'experience', 'p_ref': id, 'p_body': text.trim()});

  // ── The local person ──────────────────────────────────────────────────────

  Future<void> sendOffer(String id, {required LocalRole role, required String body, required String included, required DateTime starts, required int hours, required Jod price, required String phone}) =>
      _step('send_experience_offer', {
        'p_request': id,
        'p_role': role.name,
        'p_body': body.trim(),
        'p_included': included.trim(),
        'p_starts': starts.toUtc().toIso8601String(),
        'p_hours': hours,
        'p_price_fils': price.fils,
        'p_phone': phone.trim(),
      });

  Future<void> withdraw(String id) => _step('withdraw_experience_offer', {'p_request': id});

  @visibleForTesting
  void clear() {
    forgetLive();
    _requests = _offered = const [];
    _board = const [];
    _roles = const {};
    notifyListeners();
  }
}
