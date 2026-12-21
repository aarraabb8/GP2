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
}
