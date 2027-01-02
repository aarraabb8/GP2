import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';

/// Why the JordanSide server could not answer.
/// [missing]: the server does not have this function or table yet.
enum BackendIssue { signedOut, offline, notAllowed, refused, missing, failed }

/// A failed server call. [message] is set only for rules the server explains
/// in a plain English sentence (e.g. "This trip was already reviewed").
class BackendFailure implements Exception {
  const BackendFailure(this.issue, [this.message]);
  final BackendIssue issue;
  final String? message;
  @override
  String toString() => 'BackendFailure($issue, $message)';
}

/// A write was sent and nothing came back in time, so nobody knows yet if it
/// was saved.
const noAnswerText = 'No answer from JordanSide, so it is not certain that this was saved. Look in your list before you try again.';

/// Access to the Supabase project for data classes. Screens never use this
/// directly; they go through a repository or source.
abstract final class Backend {
  static const timeout = Duration(seconds: 12);

  /// Client for content everyone may read, or null when Supabase was not
  /// started (tests, a failed start).
  static SupabaseClient? get publicClient {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Client of a really signed-in user, or null for guests and demo mode.
  static SupabaseClient? get userClient {
    if (DemoMode.isActive) return null;
    final db = publicClient;
    return db?.auth.currentUser == null ? null : db;
  }

  static bool get isSignedIn => userClient != null;

  /// Invented providers, prices and ratings may be shown only in the demo and
  /// in builds without a server. Never next to real content.
  static bool get showsSamples => DemoMode.isActive || publicClient == null;

  /// Runs a read that works without an account.
  static Future<T> read<T>(Future<T> Function(SupabaseClient db) op) => _run(publicClient, op);

  /// Runs a call that needs a signed-in user.
  /// [limit] is longer than [timeout] only for calls that upload files.
  static Future<T> asUser<T>(Future<T> Function(SupabaseClient db) op, {Duration limit = timeout}) {
    final db = userClient;
    if (db == null) return Future.error(const BackendFailure(BackendIssue.signedOut));
    return _run(db, op, limit);
  }

  static Future<T> _run<T>(SupabaseClient? db, Future<T> Function(SupabaseClient db) op, [Duration limit = timeout]) async {
    if (db == null) throw const BackendFailure(BackendIssue.offline);
    try {
      return await op(db).timeout(limit);
    } on PostgrestException catch (e) {
      throw failureFor(e);
    } on AuthException {
      throw const BackendFailure(BackendIssue.signedOut);
    } on BackendFailure {
      rethrow;
    } on Exception {
      // No connection, host lookup failed, or the timeout passed.
      throw const BackendFailure(BackendIssue.offline);
    }
  }

  /// 22023 and P0001 are raised on purpose by the server functions, so their
  /// text is safe to show. Other database errors are not shown to users.
  static BackendFailure failureFor(PostgrestException e) => switch (e.code) {
        '42501' || 'PGRST301' => const BackendFailure(BackendIssue.notAllowed),
        'PGRST202' || 'PGRST205' || '42883' || '42P01' => const BackendFailure(BackendIssue.missing),
        '22023' || 'P0001' => BackendFailure(BackendIssue.refused, e.message),
        _ => const BackendFailure(BackendIssue.failed),
      };
}
