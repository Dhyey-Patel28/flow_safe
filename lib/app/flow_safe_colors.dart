import 'package:flutter/material.dart';

/// FlowSafe palette aligned with DESIGN.md and product mockups.
abstract final class FlowSafeColors {
  static const Color cream = Color(0xFFFFFBF8);
  static const Color creamSurface = Color(0xFFFFFBF9);

  /// Primary sage for brand, nav, and success-adjacent UI.
  static const Color sage = Color(0xFF6B7D6A);
  static const Color sageMuted = Color(0xFF8DA38B);
  static const Color navPill = Color(0xFFC2D1B9);

  /// Muted burgundy / rose scale for period flow (never bright red).
  static const Color flowNoneBg = Color(0xFFFDF8F6);
  static const Color flowSpottingBg = Color(0xFFF8E8EC);
  static const Color flowLightBg = Color(0xFFF2D4DC);
  static const Color flowMediumBg = Color(0xFFD4A3AE);
  static const Color flowHeavyBg = Color(0xFFB87082);
  static const Color flowVeryHeavyBg = Color(0xFF8E4D5B);

  static const Color flowTextDark = Color(0xFF5C3540);
  static const Color flowTextOnDark = Color(0xFFFFFFFF);

  /// In-app “logs” / notices: same family as heavy flow, not Material red.
  static const Color logBackground = Color(0xFFF5E8EA);
  static const Color logForeground = Color(0xFF6B3A45);

  static const Color lavenderChip = Color(0xFFF2EDF7);
  static const Color predictionCard = Color(0xFFEFF1EB);
  static const Color predictionIconBg = Color(0xFFD4DCCF);

  static const Color insightMint = Color(0xFFF0F7F0);
  static const Color insightBlue = Color(0xFFF0F7FA);
  static const Color insightTagLavender = Color(0xFFF2EEF9);

  static const Color deleteTintBg = Color(0xFFFFECEC);
  static const Color deleteText = Color(0xFF7A2E32);

  static const Color privacyBannerBg = Color(0xFFEEF3EE);
}
