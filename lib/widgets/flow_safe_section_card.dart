import 'package:flutter/material.dart';

import '../app/flow_safe_colors.dart';
import '../app/flow_safe_tokens.dart';

enum FlowSafeSectionTone {
  cream,
  white,
  mint,
  blue,
  lavender,
  prediction,
  warning,
  privacy,
}

extension on FlowSafeSectionTone {
  Color background(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    if (isDark) {
      switch (this) {
        case FlowSafeSectionTone.warning:
          return theme.colorScheme.errorContainer;
        case FlowSafeSectionTone.prediction:
          return theme.colorScheme.surfaceContainerHigh;
        case FlowSafeSectionTone.lavender:
          return theme.colorScheme.secondaryContainer;
        default:
          return theme.colorScheme.surfaceContainer;
      }
    }
    switch (this) {
      case FlowSafeSectionTone.cream:
        return FlowSafeColors.creamSurfaceDim;
      case FlowSafeSectionTone.white:
        return Colors.white;
      case FlowSafeSectionTone.mint:
        return FlowSafeColors.insightMint;
      case FlowSafeSectionTone.blue:
        return FlowSafeColors.insightBlue;
      case FlowSafeSectionTone.lavender:
        return FlowSafeColors.lavenderChip;
      case FlowSafeSectionTone.prediction:
        return FlowSafeColors.predictionCard;
      case FlowSafeSectionTone.warning:
        return FlowSafeColors.deleteTintBg;
      case FlowSafeSectionTone.privacy:
        return FlowSafeColors.privacyBannerBg;
    }
  }

  bool get hasBorderInLight =>
      this == FlowSafeSectionTone.white || this == FlowSafeSectionTone.warning;
}

/// Themed card primitive used everywhere a screen needs a soft container.
/// Provides consistent padding, radius, and a tone-driven background that
/// adapts to dark mode automatically.
class FlowSafeSectionCard extends StatelessWidget {
  const FlowSafeSectionCard({
    super.key,
    required this.child,
    this.tone = FlowSafeSectionTone.white,
    this.padding = const EdgeInsets.all(Insets.xl),
    this.icon,
    this.title,
    this.titleTrailing,
    this.onTap,
  });

  final Widget child;
  final FlowSafeSectionTone tone;
  final EdgeInsetsGeometry padding;
  final IconData? icon;
  final String? title;
  final Widget? titleTrailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = tone.background(theme);
    final showBorder = !isDark && tone.hasBorderInLight;

    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null || title != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Container(
                    padding: const EdgeInsets.all(Insets.sm),
                    decoration: BoxDecoration(
                      color: isDark
                          ? theme.colorScheme.surfaceContainerHighest
                          : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: Insets.md),
                ],
                if (title != null)
                  Expanded(
                    child: Text(title!, style: theme.textTheme.titleMedium),
                  ),
                ?titleTrailing,
              ],
            ),
          if (title != null || icon != null) const SizedBox(height: Insets.md),
          child,
        ],
      ),
    );

    final container = AnimatedContainer(
      duration: Motion.fast,
      curve: Motion.gentle,
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: showBorder
            ? Border.all(
                color: tone == FlowSafeSectionTone.warning
                    ? theme.colorScheme.error.withValues(alpha: 0.25)
                    : FlowSafeColors.borderSubtle,
              )
            : null,
        boxShadow: showBorder || isDark
            ? null
            : [
                BoxShadow(
                  color: FlowSafeColors.sage.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: content,
    );

    if (onTap == null) return container;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.xl),
        child: container,
      ),
    );
  }
}
