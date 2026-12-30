import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The name and the light or dark choice, kept on the phone.
class AppSettings {
  static const _nameKey = 'user_name';
  static const _themeKey = 'theme_mode';
  static const _onboardingKey = 'onboarding_complete';

  static final ValueNotifier<String> userName = ValueNotifier('');
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);
  static bool onboardingComplete = false;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    userName.value = prefs.getString(_nameKey) ?? '';
    themeMode.value = ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ?? ThemeMode.system;
    onboardingComplete = prefs.getBool(_onboardingKey) ?? false;
  }

  static Future<void> setUserName(String name) async {
    userName.value = name.trim();
    await (await SharedPreferences.getInstance()).setString(_nameKey, userName.value);
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await (await SharedPreferences.getInstance()).setString(_themeKey, mode.name);
  }

  static Future<void> finishOnboarding() async {
    onboardingComplete = true;
    await (await SharedPreferences.getInstance()).setBool(_onboardingKey, true);
  }
}
