import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// The normal app has no demo any more (owner's decision, 24 Dec 2026): it
// works with Supabase only, and `JORDANSIDE_DEMO` does nothing. The demo code
// stays for the tests and for [kDemoOnlyBuild], because points, rides, home
// cooks and test payments have no server side yet.

/// Compile-time switch for the separate demo app:
/// `--dart-define=JORDANSIDE_DEMO_ONLY=true`.
///
/// That build never starts Supabase, so it has no server connection, no
/// sign-in and no real accounts. It is the only build in which demo mode also
/// works in release mode: there is nothing real behind it to bypass.
const bool kDemoOnlyBuild = bool.fromEnvironment('JORDANSIDE_DEMO_ONLY');

/// The four sides of the app a demo visitor can play. All of them share the
/// same data on the device.
enum DemoRole { tourist, guide, cook, driver }

/// Whether demo mode may be offered for a build.
///
/// Release builds that can reach the server always return false, even when the
/// flag is passed, so demo mode can never reach a production build. Only the
/// separate demo app ([demoOnly]), which has no server connection, may be
/// built for release.
bool isDemoModeAllowed({required bool flag, required bool isRelease, bool demoOnly = false}) =>
    demoOnly || (flag && !isRelease);

/// LOCAL DEMO MODE — for exploring the app without email verification.
///
/// This is deliberately separate from Supabase:
/// * it never creates a Supabase session or calls Supabase Auth;
/// * the demo "account" exists only in memory on this device;
/// * onboarding answers are stored on the device under [demoUserId], which
///   can never collide with a real Supabase user id (those are UUIDs);
/// * a real Supabase session always takes priority, and demo mode cannot be
///   started while one exists.
class DemoMode {
  DemoMode._();

  /// Local id used for on-device demo data. Not a Supabase user.
  static const String demoUserId = 'demo-local-user';

  /// Turns demo mode on in tests. Ignored in release builds.
  @visibleForTesting
  static bool? debugEnabledOverride;

  /// Returns the id of the real Supabase user, if one is signed in.
  /// Replaceable in tests.
  @visibleForTesting
  static String? Function() realUserId = _supabaseUserId;

  /// Whether demo mode is available in this build.
  static bool get isEnabled {
    if (kDemoOnlyBuild) return true;
    if (kReleaseMode) return false;
    return debugEnabledOverride ?? false;
  }

  /// Notifies listeners when the demo session starts or ends.
  static final ValueNotifier<bool> session = ValueNotifier<bool>(false);

  /// Which side of the app the demo visitor is using.
  static final ValueNotifier<DemoRole> role = ValueNotifier<DemoRole>(DemoRole.tourist);

  /// Whether a demo session is currently running.
  static bool get isActive => isEnabled && session.value;

  /// Id of the signed-in Supabase user, or null. Use this outside tests;
  /// [realUserId] is the replaceable hook behind it.
  static String? currentUserId() => realUserId();

  /// Whether a real Supabase user is signed in.
  static bool get hasRealUser => realUserId() != null;

  /// Starts a demo session. Returns false when demo mode is disabled or a real
  /// Supabase user is signed in.
  static bool start() {
    if (!isEnabled || hasRealUser) return false;
    session.value = true;
    return true;
  }

  /// Ends the demo session. Does not touch Supabase or any real account.
  static void end() => session.value = false;

  /// Id under which on-device onboarding data is stored: the real Supabase
  /// user first; the local demo id only while a demo session is active.
  static String? onboardingUserId() => realUserId() ?? (isActive ? demoUserId : null);

  static String? _supabaseUserId() =>
      kDemoOnlyBuild ? null : Supabase.instance.client.auth.currentUser?.id;
}
