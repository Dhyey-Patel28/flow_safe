import 'package:flutter/material.dart';

/// FlowSafe palette aligned with DESIGN.md and product mockups.
abstract final class FlowSafeColors {
  // Surfaces
  static const Color cream = Color(0xFFFFFBF8);
  static const Color creamSurface = Color(0xFFFFFBF9);
  static const Color creamSurfaceDim = Color(0xFFF7F2EE);

  // Text scale on cream
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textBody = Color(0xFF2C2C2C);
  static const Color textSecondary = Color(0xFF5A5A5A);
  static const Color textMuted = Color(0xFF6B6B6B);
  static const Color textSubtle = Color(0xFF9CA3A0);
  static const Color textOnSage = Color(0xFFFFFFFF);
  static const Color textOnPrediction = Color(0xFF2F3D2E);

  // Borders / dividers
  static const Color borderSubtle = Color(0xFFE8E8E6);
  static const Color borderStrong = Color(0xFFD4D4D0);

  /// Primary sage for brand, nav, and success-adjacent UI.
  static const Color sage = Color(0xFF6B7D6A);
  static const Color sageMuted = Color(0xFF8DA38B);
  static const Color sageInk = Color(0xFF4A5648);
  static const Color navPill = Color(0xFFC2D1B9);

  /// Muted burgundy / rose scale for period flow (never bright red).
  static const Color flowNoneBg = Color(0xFFFDF8F6);
  static const Color flowSpottingBg = Color(0xFFF8E8EC);
  static const Color flowLightBg = Color(0xFFF2D4DC);
  static const Color flowMediumBg = Color(0xFFD4A3AE);
  static const Color flowHeavyBg = Color(0xFFA65D70);
  static const Color flowVeryHeavyBg = Color(0xFF8E4D5B);

  static const Color flowTextDark = Color(0xFF5C3540);
  static const Color flowTextOnDark = Color(0xFFFFFFFF);

  /// In-app "logs" / notices: same family as heavy flow, not Material red.
  static const Color logBackground = Color(0xFFF5E8EA);
  static const Color logForeground = Color(0xFF6B3A45);

  // Card / chip backgrounds
  static const Color lavenderChip = Color(0xFFF2EDF7);
  static const Color lavenderInk = Color(0xFF4A4458);
  static const Color predictionCard = Color(0xFFEFF1EB);
  static const Color predictionIconBg = Color(0xFFD4DCCF);

  static const Color insightMint = Color(0xFFF0F7F0);
  static const Color insightBlue = Color(0xFFF0F7FA);
  static const Color insightTagLavender = Color(0xFFF2EEF9);
  static const Color insightInk = Color(0xFF3D3D3D);

  // Icon accents used in My Data / Settings tiles
  static const Color iconAccentBlue = Color(0xFF4D616B);
  static const Color iconAccentPurple = Color(0xFF5C5670);

  // Destructive
  static const Color deleteTintBg = Color(0xFFFFECEC);
  static const Color deleteText = Color(0xFF7A2E32);

  static const Color privacyBannerBg = Color(0xFFEEF3EE);

  // Dark mode tones
  static const Color darkSurface = Color(0xFF1A1814);
  static const Color darkSurfaceContainer = Color(0xFF24221E);
  static const Color darkSurfaceContainerHigh = Color(0xFF2D2A26);
  static const Color darkOnSurface = Color(0xFFEFE9E2);
  static const Color darkOnSurfaceVariant = Color(0xFFB6B0A8);
  static const Color darkSage = Color(0xFFA9C0A6);
  static const Color darkSageMuted = Color(0xFF7C9079);
  static const Color darkBorderSubtle = Color(0xFF35322D);
}
