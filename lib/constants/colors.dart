import 'package:flutter/material.dart';

/// The app's colours. Read them with `context.colors`, so that every screen
/// follows light and dark mode. Each text colour has a contrast of at least
/// 4.5 to 1 on the backgrounds it is used on (see test/layout_test.dart).
class AppPalette extends ThemeExtension<AppPalette> {
  final Color bg, card, text, textMed, textLight, border, borderLight;
  final Color accent, success, warning, danger, purple, gold;
  final Color accentSoft, successSoft, warningSoft, dangerSoft, goldSoft, neutralSoft;
  final Color headerStart, headerEnd;

  const AppPalette({
    required this.bg,
    required this.card,
    required this.text,
    required this.textMed,
    required this.textLight,
    required this.border,
    required this.borderLight,
    required this.accent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.purple,
    required this.gold,
    required this.accentSoft,
    required this.successSoft,
    required this.warningSoft,
    required this.dangerSoft,
    required this.goldSoft,
    required this.neutralSoft,
    required this.headerStart,
    required this.headerEnd,
  });

  // Same in both modes.
  static const Color navy = Color(0xFF1A365D);
  static const Color button = Color(0xFF2B6CB0);
  static const Color onButton = Color(0xFFFFFFFF);
  static const Color goldFill = Color(0xFFD69E2E);
  static const Color goldFillEnd = Color(0xFFED8936);
  static const Color onGold = Color(0xFF1A202C);

  // On the blue header and result cards.
  static const Color onHeader = Color(0xFFFFFFFF);
  static const Color onHeaderMuted = Color(0xFFDCE6F2);
  static const Color onHeaderGood = Color(0xFF9AE6B4);
  static const Color onHeaderBad = Color(0xFFFEB2B2);
  static const Color onHeaderWarn = Color(0xFFFBD38D);

  static const LinearGradient goldGradient = LinearGradient(colors: [goldFill, goldFillEnd]);

  LinearGradient get headerGradient =>
      LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [headerStart, headerEnd]);

  static const light = AppPalette(
    bg: Color(0xFFF7FAFC),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF1A202C),
    textMed: Color(0xFF4A5568),
    textLight: Color(0xFF566274),
    border: Color(0xFFCBD5E0),
    borderLight: Color(0xFFE2E8F0),
    accent: Color(0xFF2B6CB0),
    success: Color(0xFF276749),
    warning: Color(0xFF9C4221),
    danger: Color(0xFFC53030),
    purple: Color(0xFF6B46C1),
    gold: Color(0xFF7B5A0A),
    accentSoft: Color(0xFFEBF8FF),
    successSoft: Color(0xFFF0FFF4),
    warningSoft: Color(0xFFFFFAF0),
    dangerSoft: Color(0xFFFFF5F5),
    goldSoft: Color(0xFFFEFCBF),
    neutralSoft: Color(0xFFEDF2F7),
    headerStart: Color(0xFF1A365D),
    headerEnd: Color(0xFF2C5282),
  );

  static const dark = AppPalette(
    bg: Color(0xFF0F1724),
    card: Color(0xFF1A2433),
    text: Color(0xFFF1F5F9),
    textMed: Color(0xFFCBD5E0),
    textLight: Color(0xFFA9B6C8),
    border: Color(0xFF43526A),
    borderLight: Color(0xFF2E3B50),
    accent: Color(0xFF7CC0F2),
    success: Color(0xFF7BDCA0),
    warning: Color(0xFFF6B56B),
    danger: Color(0xFFFC9A9A),
    purple: Color(0xFFC4A7F7),
    gold: Color(0xFFECC94B),
    accentSoft: Color(0xFF1B3049),
    successSoft: Color(0xFF17352A),
    warningSoft: Color(0xFF3A2A16),
    dangerSoft: Color(0xFF3B2025),
    goldSoft: Color(0xFF383113),
    neutralSoft: Color(0xFF243044),
    headerStart: Color(0xFF16294A),
    headerEnd: Color(0xFF214470),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      other is AppPalette && t >= 0.5 ? other : this;
}

extension PaletteOf on BuildContext {
  AppPalette get colors =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.dark ? AppPalette.dark : AppPalette.light);
}

ThemeData buildTheme(Brightness brightness, {String fontFamily = 'Roboto', List<String>? fontFamilyFallback}) {
  final dark = brightness == Brightness.dark;
  final p = dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme.fromSeed(seedColor: AppPalette.button, brightness: brightness).copyWith(
    primary: p.accent,
    onPrimary: dark ? const Color(0xFF0F1724) : Colors.white,
    error: p.danger,
    surface: p.card,
    onSurface: p.text,
    onSurfaceVariant: p.textMed,
    outline: p.border,
    outlineVariant: p.borderLight,
    surfaceTint: Colors.transparent,
    surfaceContainerHigh: p.card,
    surfaceContainerHighest: p.neutralSoft,
    surfaceContainer: p.card,
    surfaceContainerLow: p.card,
  );
  TextStyle style(double size, FontWeight weight, [Color? color]) => TextStyle(
      fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback, fontSize: size, fontWeight: weight, color: color);
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.card,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    extensions: [p],
    dividerTheme: DividerThemeData(color: p.borderLight, thickness: 1, space: 20),
    appBarTheme: AppBarTheme(
      backgroundColor: p.headerStart,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: style(18, FontWeight.w600, Colors.white),
      iconTheme: const IconThemeData(color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppPalette.button,
        foregroundColor: AppPalette.onButton,
        disabledBackgroundColor: p.neutralSoft,
        disabledForegroundColor: p.textLight,
        elevation: 0,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: rounded,
        textStyle: style(16, FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.accent,
        backgroundColor: p.card,
        side: BorderSide(color: p.border),
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: rounded,
        textStyle: style(14, FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        minimumSize: const Size(48, 48),
        textStyle: style(14, FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: style(17, FontWeight.w700, p.text),
      contentTextStyle: style(14, FontWeight.w400, p.textMed),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.card, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFE2E8F0) : const Color(0xFF1A202C),
      contentTextStyle: style(14, FontWeight.w500, dark ? const Color(0xFF1A202C) : Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: style(15, FontWeight.w500, p.textLight),
      floatingLabelStyle: style(15, FontWeight.w600, p.accent),
      hintStyle: style(16, FontWeight.w400, p.textLight),
      helperStyle: style(12, FontWeight.w400, p.textLight),
      errorStyle: style(13, FontWeight.w600, p.danger),
      helperMaxLines: 6,
      errorMaxLines: 6,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.accent, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.danger, width: 2)),
      focusedErrorBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.danger, width: 2)),
    ),
    // The usual grey of a switch that is off can hardly be seen on white.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? null : p.textLight),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? null : p.textLight),
    ),
    listTileTheme: ListTileThemeData(iconColor: p.textMed, textColor: p.text),
  );
}
