import 'package:flutter/material.dart';

import 'flow_safe_colors.dart';
import 'flow_safe_tokens.dart';

class PrivateCycleTheme {
  /// Bundled under assets/fonts (SIL OFL). Never fetched at runtime.
  static const fontFamily = 'DM Sans';

  static TextTheme _withAppFont(TextTheme base) =>
      base.apply(fontFamily: fontFamily);

  static ThemeData light() {
    const burgundyError = Color(0xFF8E4D5B);
    final baseScheme = ColorScheme.fromSeed(
      seedColor: FlowSafeColors.sage,
      brightness: Brightness.light,
      surface: FlowSafeColors.cream,
      onSurface: FlowSafeColors.textBody,
      onSurfaceVariant: FlowSafeColors.textMuted,
      primary: FlowSafeColors.sage,
      onPrimary: FlowSafeColors.textOnSage,
      primaryContainer: FlowSafeColors.navPill,
      onPrimaryContainer: FlowSafeColors.textOnPrediction,
      secondary: const Color(0xFF605C6F),
      onSecondary: Colors.white,
      secondaryContainer: FlowSafeColors.lavenderChip,
      onSecondaryContainer: FlowSafeColors.lavenderInk,
      tertiary: FlowSafeColors.iconAccentBlue,
      onTertiary: Colors.white,
      surfaceContainerHighest: Colors.white,
      surfaceContainerHigh: const Color(0xFFF6F3F1),
      surfaceContainer: FlowSafeColors.creamSurfaceDim,
      outline: FlowSafeColors.borderStrong,
      outlineVariant: FlowSafeColors.borderSubtle,
      error: burgundyError,
      onError: Colors.white,
      errorContainer: FlowSafeColors.deleteTintBg,
      onErrorContainer: FlowSafeColors.deleteText,
    );

    return _baseTheme(
      scheme: baseScheme,
      isDark: false,
      cardColor: Colors.white,
      cardShadow: FlowSafeColors.sage.withValues(alpha: 0.12),
      scaffoldBg: FlowSafeColors.creamSurface,
      sage: FlowSafeColors.sage,
      sageMuted: FlowSafeColors.sageMuted,
      mutedSurface: FlowSafeColors.creamSurfaceDim,
      borderSubtle: FlowSafeColors.borderSubtle,
      onSurfaceVariant: FlowSafeColors.textMuted,
      navIndicator: FlowSafeColors.navPill,
      snackBg: FlowSafeColors.logBackground,
      snackFg: FlowSafeColors.logForeground,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: FlowSafeColors.darkSage,
      onPrimary: FlowSafeColors.darkSurface,
      primaryContainer: const Color(0xFF3F4E3D),
      onPrimaryContainer: FlowSafeColors.darkSage,
      secondary: const Color(0xFFC0BAD0),
      onSecondary: FlowSafeColors.darkSurface,
      secondaryContainer: const Color(0xFF3D3A48),
      onSecondaryContainer: const Color(0xFFE3DFEE),
      tertiary: const Color(0xFFB7CBD3),
      onTertiary: FlowSafeColors.darkSurface,
      tertiaryContainer: const Color(0xFF35464E),
      onTertiaryContainer: const Color(0xFFD7E5EB),
      error: const Color(0xFFE7AAB6),
      onError: FlowSafeColors.darkSurface,
      errorContainer: const Color(0xFF4D2B33),
      onErrorContainer: const Color(0xFFF5C9D1),
      surface: FlowSafeColors.darkSurface,
      onSurface: FlowSafeColors.darkOnSurface,
      surfaceContainerLowest: const Color(0xFF14120F),
      surfaceContainerLow: const Color(0xFF1F1C18),
      surfaceContainer: FlowSafeColors.darkSurfaceContainer,
      surfaceContainerHigh: FlowSafeColors.darkSurfaceContainerHigh,
      surfaceContainerHighest: const Color(0xFF36322D),
      onSurfaceVariant: FlowSafeColors.darkOnSurfaceVariant,
      outline: const Color(0xFF6B675F),
      outlineVariant: FlowSafeColors.darkBorderSubtle,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: FlowSafeColors.cream,
      onInverseSurface: FlowSafeColors.textBody,
      inversePrimary: FlowSafeColors.sage,
    );

    return _baseTheme(
      scheme: scheme,
      isDark: true,
      cardColor: FlowSafeColors.darkSurfaceContainer,
      cardShadow: Colors.black.withValues(alpha: 0.4),
      scaffoldBg: FlowSafeColors.darkSurface,
      sage: FlowSafeColors.darkSage,
      sageMuted: FlowSafeColors.darkSageMuted,
      mutedSurface: FlowSafeColors.darkSurfaceContainer,
      borderSubtle: FlowSafeColors.darkBorderSubtle,
      onSurfaceVariant: FlowSafeColors.darkOnSurfaceVariant,
      navIndicator: const Color(0xFF3F4E3D),
      snackBg: const Color(0xFF4A3538),
      snackFg: const Color(0xFFF5E0E3),
    );
  }

  static ThemeData _baseTheme({
    required ColorScheme scheme,
    required bool isDark,
    required Color cardColor,
    required Color cardShadow,
    required Color scaffoldBg,
    required Color sage,
    required Color sageMuted,
    required Color mutedSurface,
    required Color borderSubtle,
    required Color onSurfaceVariant,
    required Color navIndicator,
    required Color snackBg,
    required Color snackFg,
  }) {
    final base = isDark ? ThemeData.dark() : ThemeData.light();
    final textTheme = _withAppFont(
      base.textTheme,
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    final shapedTextTheme = textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      displayMedium: textTheme.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineLarge: textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: textTheme.bodyLarge?.copyWith(height: 1.4),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        height: 1.4,
        color: onSurfaceVariant,
      ),
      bodySmall: textTheme.bodySmall?.copyWith(color: onSurfaceVariant),
      labelLarge: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: shapedTextTheme,
      iconTheme: IconThemeData(color: scheme.onSurface),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: sage),
        actionsIconTheme: IconThemeData(color: sage),
      ),
      cardTheme: CardThemeData(
        elevation: Elevations.none,
        color: cardColor,
        shadowColor: cardShadow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Radii.xl)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: sage,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: sage,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: sage,
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: sage,
          minimumSize: const Size.square(44),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: mutedSurface,
        selectedColor: sage.withValues(alpha: 0.15),
        side: BorderSide(color: borderSubtle),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: 6),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: sageMuted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
        elevation: Elevations.high,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          height: 1.4,
          color: onSurfaceVariant,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return scheme.onSurface.withValues(alpha: 0.3);
          }
          if (states.contains(WidgetState.selected)) return sage;
          return cardColor;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return borderSubtle;
          }
          if (states.contains(WidgetState.selected)) {
            return sage.withValues(alpha: 0.45);
          }
          return mutedSurface;
        }),
        trackOutlineColor: WidgetStateProperty.all(borderSubtle),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: sage,
        inactiveTrackColor: sage.withValues(alpha: 0.18),
        thumbColor: sage,
        overlayColor: sage.withValues(alpha: 0.12),
        valueIndicatorColor: sage,
        valueIndicatorTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: scheme.onPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: mutedSurface,
          selectedBackgroundColor: sage.withValues(alpha: 0.18),
          selectedForegroundColor: sage,
          foregroundColor: onSurfaceVariant,
          side: BorderSide(color: borderSubtle),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: sage,
        textColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          color: onSurfaceVariant,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Insets.lg,
          vertical: 4,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: Insets.lg,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mutedSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: sage, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Insets.lg,
          vertical: Insets.md,
        ),
        hintStyle: TextStyle(fontFamily: fontFamily, color: onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: snackBg,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: snackFg,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: Elevations.medium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: navIndicator,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? sage : onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? sage : onSurfaceVariant,
            size: 24,
          );
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: sage),
    );
  }
}
