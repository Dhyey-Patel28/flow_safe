import 'package:flutter/animation.dart';

/// Spacing scale, multiples of 4dp. Use these instead of magic numbers.
abstract final class Insets {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
}

/// Corner radii.
abstract final class Radii {
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

/// Soft shadow tiers. Use sparingly: cream surfaces look best with subtle,
/// sage-tinted shadows.
abstract final class Elevations {
  static const double none = 0;
  static const double low = 1;
  static const double medium = 2;
  static const double high = 4;
}

/// Animation durations. Keep motion gentle by default; nothing exceeds [slow].
abstract final class Motion {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);

  /// Default ease for entering/leaving content.
  static const Curve gentle = Curves.easeOutCubic;

  /// A soft overshoot used for confirming a saved value.
  static const Curve confirm = Curves.easeOutBack;
}
