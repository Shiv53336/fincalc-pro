/// The app's name and version, in one place.
class AppInfo {
  static const String name = 'FinCalc Pro';

  /// Same as `version` in pubspec.yaml (a test checks that they match).
  static const String version = '1.1.0';

  /// The app that GitHub makes for trying on a phone. It installs beside the real
  /// one and always shows Google's test ads.
  static const bool isTest = bool.fromEnvironment('TEST_APP');

  static const String contactEmail = 'fincalcpro.app@gmail.com';
}
