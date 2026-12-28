import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OnboardingStorage {
  static String _completedKey(String userId) {
    return 'onboarding_completed_$userId';
  }

  static String _interestsKey(String userId) {
    return 'onboarding_interests_$userId';
  }

  // Check whether this user completed onboarding.
  static Future<bool> isCompleted(String userId) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_completedKey(userId)) ?? false;
  }

  static const _accountKey = 'onboarding_completed';

  // Whether this account completed onboarding, on this device or another one.
  static Future<bool> isCompletedFor(User user) async =>
      user.userMetadata?[_accountKey] == true || await isCompleted(user.id);

  // Remember completion in the account, so the questions are not asked again
  // on another device. The device copy is enough when this fails.
  static Future<void> markAccountCompleted() async {
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {_accountKey: true}),
      );
    } on Exception {
      // Offline or refused: this device still knows.
    }
  }

  // Save completion status for this user.
  static Future<void> markCompleted(String userId) async {
    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setBool(_completedKey(userId), true);

    if (!saved) {
      throw Exception('Could not save onboarding status');
    }
  }

  // Save the user's selected interests locally.
  static Future<void> saveInterests(
    String userId,
    List<String> interests,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setStringList(_interestsKey(userId), interests);

    if (!saved) {
      throw Exception('Could not save selected interests');
    }
  }

  // Read the saved interests for this user.
  static Future<List<String>> getInterests(String userId) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getStringList(_interestsKey(userId)) ?? [];
  }

  static const _googleStartedKey = 'google_onboarding_started';

  static Future<bool> hasStartedGoogleOnboarding(User user) async {
    final prefs = await SharedPreferences.getInstance();

    return user.userMetadata?[_googleStartedKey] == true ||
        (prefs.getBool('${_googleStartedKey}_${user.id}') ?? false);
  }

  static Future<void> markGoogleOnboardingStarted(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('${_googleStartedKey}_$userId', true);
    } on Exception {
      // The server copy can still be saved.
    }

    try {
      final auth = Supabase.instance.client.auth;
      if (auth.currentUser?.id == userId) {
        await auth.updateUser(UserAttributes(data: {_googleStartedKey: true}));
      }
    } on Exception {
      // Offline or refused: the device copy is enough.
    }
  }
}
