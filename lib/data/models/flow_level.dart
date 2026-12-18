import 'package:flutter/material.dart';

import '../../app/flow_safe_colors.dart';

enum FlowLevel {
  none,
  spotting,
  light,
  medium,
  heavy,
  veryHeavy;

  String get label {
    switch (this) {
      case FlowLevel.none:
        return 'No flow';
      case FlowLevel.spotting:
        return 'Spotting';
      case FlowLevel.light:
        return 'Light';
      case FlowLevel.medium:
        return 'Medium';
      case FlowLevel.heavy:
        return 'Heavy';
      case FlowLevel.veryHeavy:
        return 'Very heavy';
    }
  }

  String get value {
    switch (this) {
      case FlowLevel.none:
        return 'none';
      case FlowLevel.spotting:
        return 'spotting';
      case FlowLevel.light:
        return 'light';
      case FlowLevel.medium:
        return 'medium';
      case FlowLevel.heavy:
        return 'heavy';
      case FlowLevel.veryHeavy:
        return 'very_heavy';
    }
  }

  /// Parses a stored value. Unknown or missing values are treated as "not
  /// recorded" rather than "no flow", so bad data never invents a fact.
  static FlowLevel? tryFromValue(String? value) {
    for (final level in FlowLevel.values) {
      if (level.value == value) return level;
    }
    return null;
  }

  /// Light flow or heavier: counts as menstrual bleeding.
  bool get isBleeding => index >= FlowLevel.light.index;
}

extension FlowLevelStyle on FlowLevel {
  Color get flowBackground {
    switch (this) {
      case FlowLevel.none:
        return FlowSafeColors.flowNoneBg;
      case FlowLevel.spotting:
        return FlowSafeColors.flowSpottingBg;
      case FlowLevel.light:
        return FlowSafeColors.flowLightBg;
      case FlowLevel.medium:
        return FlowSafeColors.flowMediumBg;
      case FlowLevel.heavy:
        return FlowSafeColors.flowHeavyBg;
      case FlowLevel.veryHeavy:
        return FlowSafeColors.flowVeryHeavyBg;
    }
  }

  Color get flowForeground {
    switch (this) {
      case FlowLevel.none:
      case FlowLevel.spotting:
      case FlowLevel.light:
      case FlowLevel.medium:
        return FlowSafeColors.flowTextDark;
      case FlowLevel.heavy:
      case FlowLevel.veryHeavy:
        return FlowSafeColors.flowTextOnDark;
    }
  }

  /// Calendar dot under a day (lighter = milder flow).
  Color get markerDot {
    switch (this) {
      case FlowLevel.none:
        return FlowSafeColors.flowNoneBg;
      case FlowLevel.spotting:
      case FlowLevel.light:
        return FlowSafeColors.flowLightBg;
      case FlowLevel.medium:
        return FlowSafeColors.flowMediumBg;
      case FlowLevel.heavy:
      case FlowLevel.veryHeavy:
        return FlowSafeColors.flowVeryHeavyBg;
    }
  }
}
