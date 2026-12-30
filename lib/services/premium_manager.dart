import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PremiumManager {
  static const _key = 'is_premium';

  /// Screens listen to this, so they change the moment Premium is bought.
  static final ValueNotifier<bool> notifier = ValueNotifier(false);

  static bool get isPremium => notifier.value;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    notifier.value = prefs.getBool(_key) ?? false;
  }

  static Future<void> setPremium(bool value) async {
    notifier.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
