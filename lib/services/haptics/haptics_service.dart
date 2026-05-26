import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart' show BuildContext, MediaQuery;

/// Tiny façade over [HapticFeedback] so the rest of the app can opt-in to a
/// gentle haptic without thinking about platform availability or the user's
/// motion preferences.
///
/// We treat `MediaQuery.disableAnimations` as a "reduced effects" hint:
/// when set, all haptics are suppressed.
abstract final class Haptics {
  /// Lightest tap for selection / value changes.
  static Future<void> selection(BuildContext context) async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    return HapticFeedback.selectionClick();
  }

  /// Soft confirmation tap when persisting a choice.
  static Future<void> confirm(BuildContext context) async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    return HapticFeedback.lightImpact();
  }

  /// Stronger tap for destructive confirmations.
  static Future<void> warn(BuildContext context) async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    return HapticFeedback.heavyImpact();
  }
}
