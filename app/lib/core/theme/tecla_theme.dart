import 'package:flutter/material.dart';

/// Color tokens for the TeclaViva "Midnight Conservatory" design system.
abstract final class TeclaColors {
  static const Color bgDeep = Color(0xFF070B14);
  static const Color bgElevated = Color(0xFF0E1629);
  static const Color surface = Color(0xFF121C33);
  static const Color surfaceHigh = Color(0xFF192642);

  static const Color borderSubtle = Color(0x18FFFFFF);
  static const Color borderStrong = Color(0x30FFFFFF);

  static const Color cyan = Color(0xFF38BDF8);
  static const Color indigo = Color(0xFF3B82F6);
  static const Color violet = Color(0xFFA78BFA);
  static const Color emerald = Color(0xFF22C55E);
  static const Color amber = Color(0xFFF59E0B);
  static const Color gold = Color(0xFFFACC15);
  static const Color rose = Color(0xFFF43F5E);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cyan, indigo],
  );

  static const LinearGradient bossGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, amber],
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34D399), emerald],
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFB7185), rose],
  );

  static const BoxDecoration ambientBgDecoration = BoxDecoration(
    color: bgDeep,
    gradient: RadialGradient(
      center: Alignment(0.0, -1.05),
      radius: 1.15,
      colors: [
        Color(0xFF132240),
        Color(0xFF0A1121),
        bgDeep,
      ],
      stops: [0.0, 0.48, 1.0],
    ),
  );

  static const List<FontFeature> tabularNumbers = [
    FontFeature.tabularFigures(),
  ];
}

ThemeData buildTeclaTheme() {
  const colorScheme = ColorScheme.dark(
    primary: TeclaColors.cyan,
    onPrimary: Color(0xFF04111E),
    primaryContainer: Color(0xFF163253),
    onPrimaryContainer: Color(0xFFBAE6FD),
    secondary: TeclaColors.violet,
    onSecondary: Color(0xFF130B2E),
    secondaryContainer: Color(0xFF281F4A),
    onSecondaryContainer: Color(0xFFDDD6FE),
    tertiary: TeclaColors.emerald,
    onTertiary: Color(0xFF04210F),
    error: TeclaColors.rose,
    onError: Color(0xFFFFFFFF),
    surface: TeclaColors.bgElevated,
    onSurface: TeclaColors.textPrimary,
    onSurfaceVariant: TeclaColors.textSecondary,
    surfaceContainerLowest: TeclaColors.bgDeep,
    surfaceContainerLow: TeclaColors.bgElevated,
    surfaceContainer: TeclaColors.surface,
    surfaceContainerHigh: TeclaColors.surfaceHigh,
    surfaceContainerHighest: Color(0xFF213154),
    outline: TeclaColors.borderStrong,
    outlineVariant: TeclaColors.borderSubtle,
  );

  final baseText = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
  ).textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: TeclaColors.bgDeep,
    textTheme: baseText.apply(
      bodyColor: TeclaColors.textPrimary,
      displayColor: TeclaColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: TeclaColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: TeclaColors.textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: TeclaColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: TeclaColors.borderSubtle),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: TeclaColors.borderSubtle,
      thickness: 1,
      space: 1,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: TeclaColors.cyan,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
      thumbColor: TeclaColors.textPrimary,
      overlayColor: TeclaColors.cyan.withValues(alpha: 0.2),
      trackHeight: 4,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      tickMarkShape: SliderTickMarkShape.noTickMark,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: TeclaColors.surfaceHigh.withValues(alpha: 0.7),
      selectedColor: TeclaColors.cyan.withValues(alpha: 0.2),
      disabledColor: Colors.white.withValues(alpha: 0.05),
      side: const BorderSide(color: TeclaColors.borderSubtle),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      labelStyle: const TextStyle(
        color: TeclaColors.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: TeclaColors.cyan,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: TeclaColors.cyan,
        foregroundColor: const Color(0xFF04111E),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: -0.1,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TeclaColors.textPrimary,
        backgroundColor: Colors.white.withValues(alpha: 0.04),
        side: const BorderSide(color: TeclaColors.borderStrong),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          letterSpacing: -0.1,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: TeclaColors.cyan,
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return TeclaColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TeclaColors.cyan;
        }
        return Colors.white.withValues(alpha: 0.12);
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return TeclaColors.borderSubtle;
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TeclaColors.bgDeep.withValues(alpha: 0.7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: const TextStyle(color: TeclaColors.textSecondary),
      hintStyle: const TextStyle(color: TeclaColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TeclaColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TeclaColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: TeclaColors.cyan, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TeclaColors.surfaceHigh,
      contentTextStyle: const TextStyle(
        color: TeclaColors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: TeclaColors.borderStrong),
      ),
      elevation: 8,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TeclaColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: TeclaColors.bgElevated,
      dragHandleColor: Color(0x44FFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TeclaColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: TeclaColors.borderStrong),
      ),
    ),
  );
}
