import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'demo_mode.dart';

/// Small on-device storage for demo data. Every key ends with the demo user
/// id, so a real account's data can never be read or removed through it.
abstract final class DemoBox {
  static String key(String name) => '${name}_${DemoMode.demoUserId}';

  /// The stored map, or null when nothing (or something unreadable) is there.
  static Future<Map<String, Object?>?> read(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key(name));
    if (raw == null) return null;
    try {
      return Map<String, Object?>.from(jsonDecode(raw) as Map);
    } on Object {
      return null;
    }
  }

  static Future<void> write(String name, Map<String, Object?> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key(name), jsonEncode(value));
  }

  static Future<void> remove(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key(name));
  }
}
