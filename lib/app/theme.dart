import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flow_safe_colors.dart';

class PrivateCycleTheme {
  static ThemeData light() {
    const burgundyError = Color(0xFF8E4D5B);
    final baseScheme = ColorScheme.fromSeed(
      seedColor: FlowSafeColors.sage,
      brightness: Brightness.light,
      surface: FlowSafeColors.cream,
      onSurface: const Color(0xFF2C2C2C),
      primary: FlowSafeColors.sage,
      onPrimary: Colors.white,
      primaryContainer: FlowSafeColors.navPill,
      onPrimaryContainer: const Color(0xFF2F3D2E),
      secondary: const Color(0xFF605C6F),
      onSecondary: Colors.white,
      secondaryContainer: FlowSafeColors.lavenderChip,
      onSecondaryContainer: const Color(0xFF3D3A48),
      tertiary: const Color(0xFF4D616B),
      onTertiary: Colors.white,
      surfaceContainerHighest: Colors.white,
      surfaceContainerHigh: const Color(0xFFF6F3F1),
      surfaceContainer: const Color(0xFFF0EDEB),
      outline: const Color(0xFFC4C8BF),
      outlineVariant: const Color(0xFFE5E2E0),
      error: burgundyError,
      onError: Colors.white,
      errorContainer: FlowSafeColors.deleteTintBg,
      onErrorContainer: FlowSafeColors.deleteText,
    );

    final textTheme = GoogleFonts.dmSansTextTheme().apply(
      bodyColor: baseScheme.onSurface,
      displayColor: baseScheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: FlowSafeColors.creamSurface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: FlowSafeColors.creamSurface,
        foregroundColor: baseScheme.onSurface,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: FlowSafeColors.sageMuted,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shadowColor: FlowSafeColors.sage.withValues(alpha: 0.12),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FlowSafeColors.sage,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: FlowSafeColors.logBackground,
        contentTextStyle: GoogleFonts.dmSans(
          color: FlowSafeColors.logForeground,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: Colors.white,
        indicatorColor: FlowSafeColors.navPill,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? FlowSafeColors.sage : const Color(0xFF5C5C5C),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? FlowSafeColors.sage : const Color(0xFF5C5C5C),
            size: 24,
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: FlowSafeColors.sageMuted,
      brightness: Brightness.dark,
    );

    final textTheme = GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF4A3538),
        contentTextStyle: GoogleFonts.dmSans(
          color: const Color(0xFFF5E0E3),
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
