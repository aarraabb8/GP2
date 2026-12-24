import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_mode.dart';

/// Clock of the demo. "Jump to the trip day" moves it forward so a trip can
/// be shown from booking to completion in a few minutes. Outside a running
/// demo it is always the real time.
abstract final class DemoClock {
  static const _key = 'demo_clock_offset_minutes';

  /// Added to the real time while the demo runs.
  static final ValueNotifier<Duration> offset = ValueNotifier(Duration.zero);

  static DateTime now() => DemoMode.isActive ? DateTime.now().add(offset.value) : DateTime.now();

  /// The day the demo started from, so sample dates do not move on a jump.
  static DateTime base() => DateTime.now();

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    offset.value = Duration(minutes: prefs.getInt(_key) ?? 0);
  }

  /// Moves the demo to [target]. Never goes back in time.
  static Future<void> jumpTo(DateTime target) async {
    final next = target.difference(DateTime.now());
    if (next <= offset.value) return;
    // Rounded up, so the demo is never a few seconds short of the target.
    offset.value = Duration(minutes: next.inMinutes + 1);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, offset.value.inMinutes);
  }

  static Future<void> reset() async {
    offset.value = Duration.zero;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
