import 'package:flutter/foundation.dart';

import '../demo/demo_mode.dart';
import 'backend.dart';

/// Calls to the server functions of activities, home cooks, rides and points.
/// One small interface, so tests can answer without a server.
abstract interface class ServerCalls {
  bool get signedIn;

  /// Id of the signed-in user, or null for a guest.
  String? get userId;

  /// Runs [function] and returns what it answered (lists, maps, ids or null).
  /// Failures are thrown as [BackendFailure].
  Future<Object?> call(String function, [Map<String, Object?> params]);

  @visibleForTesting
  static ServerCalls? debugSource;

  /// Null in the demo and in a build without a server.
  static ServerCalls? get source =>
      debugSource ?? (DemoMode.isActive || Backend.publicClient == null ? null : const _SupabaseCalls());
}

class _SupabaseCalls implements ServerCalls {
  const _SupabaseCalls();

  @override
  bool get signedIn => Backend.isSignedIn;

  @override
  String? get userId => Backend.userClient?.auth.currentUser?.id;

  @override
  Future<Object?> call(String function, [Map<String, Object?> params = const {}]) {
    Future<Object?> run(db) async => await db.rpc(function, params: params) as Object?;
    return signedIn ? Backend.asUser(run) : Backend.read(run);
  }
}

/// The rows of a function that returns `setof jsonb`.
List<Map<String, Object?>> jsonRows(Object? answer) =>
    [for (final r in (answer as List? ?? const [])) Map<String, Object?>.from(r as Map)];

DateTime jsonTime(Object? v) => DateTime.parse(v! as String).toLocal();

/// A calendar day as the server writes it.
String jsonDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The test accounts on the server (supabase/manual_setup, 27 and 28 Dec 2026)
/// and everything they own have ids that start like this. The screens show
/// them like any other, but must never say that JordanSide checked them.
bool isTestId(Object? id) => id is String && id.startsWith('5a3b1e00-');

/// How a service stands for the person who opens it.
enum ServicePhase {
  /// The first answer of the server is on its way.
  checking,

  /// No server, or its tables are not there yet: samples to look at.
  preview,

  /// Works for real.
  live,

  /// The server could not be reached.
  failed,
}

/// A store that works for real when the server has its functions and shows
/// samples when it does not.
mixin LiveService on ChangeNotifier {
  bool _live = false, _missing = false;
  Object? _failure;
  String? _owner;
  Future<void>? _running;

  /// True when the content on screen comes from the server.
  bool get live => _live && ServerCalls.source != null;

  /// Why the last load failed, or null.
  Object? get failure => _failure;

  ServicePhase get phase {
    if (ServerCalls.source == null || _missing) return ServicePhase.preview;
    if (_live) return ServicePhase.live;
    return _failure == null ? ServicePhase.checking : ServicePhase.failed;
  }

  bool get signedIn => ServerCalls.source?.signedIn ?? false;

  /// Personal lists belong to the account they were loaded for.
  bool get isOwner => _owner == ServerCalls.source?.userId;

  Future<Object?> callServer(String function, [Map<String, Object?> params = const {}]) {
    final s = ServerCalls.source;
    if (s == null) return Future.error(const BackendFailure(BackendIssue.offline));
    return s.call(function, params);
  }

  /// Runs one [read] at a time. A failure keeps what was loaded before. A
  /// call during a load joins it, unless [fresh]: then it reads again after.
  Future<void> loadLive(Future<void> Function() read, {bool fresh = false}) {
    final running = _running;
    if (running != null && !fresh) return running;
    late final Future<void> mine;
    mine = (running ?? Future<void>.value()).then((_) => _load(read)).whenComplete(() {
      if (identical(_running, mine)) _running = null;
    });
    return _running = mine;
  }

  Future<void> _load(Future<void> Function() read) async {
    final owner = ServerCalls.source?.userId;
    try {
      await read();
      _owner = owner;
      _live = true;
      _missing = false;
      _failure = null;
    } on BackendFailure catch (e) {
      _missing = e.issue == BackendIssue.missing;
      if (_missing) _live = false;
      _failure = _missing ? null : e;
    } catch (e, trace) {
      // An answer the app does not understand: say so instead of crashing.
      debugPrint('$runtimeType: $e\n$trace');
      _failure = e;
    }
    notifyListeners();
  }

  void forgetLive() {
    _live = false;
    _missing = false;
    _failure = null;
    _owner = null;
  }
}

/// [hour] o'clock in Jordan on a calendar day, wherever the phone is.
/// Jordan is UTC+3 all year.
DateTime jordanTime(DateTime day, int hour, [int minute = 0]) =>
    DateTime.utc(day.year, day.month, day.day, hour - 3, minute).toLocal();
