import 'package:shared_preferences/shared_preferences.dart';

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
