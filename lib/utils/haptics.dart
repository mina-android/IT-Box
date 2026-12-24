import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum HapticStrength { selection, light, medium, heavy }

class AppHaptics {
  static const _prefKey = 'haptics_enabled';
  static bool enabled = true;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool(_prefKey) ?? true;
  }

  static Future<void> setEnabled(bool value) async {
    enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
  }

  static void tap(BuildContext context,
      [HapticStrength strength = HapticStrength.light]) {
    if (!enabled) {
      return;
    }
    switch (strength) {
      case HapticStrength.selection:
        HapticFeedback.selectionClick();
        break;
      case HapticStrength.light:
        HapticFeedback.lightImpact();
        break;
      case HapticStrength.medium:
        HapticFeedback.mediumImpact();
        break;
      case HapticStrength.heavy:
        HapticFeedback.heavyImpact();
        break;
    }
  }
}
