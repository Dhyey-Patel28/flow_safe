import 'package:flutter/material.dart';

import '../app/flow_safe_tokens.dart';
import 'flow_safe_illustration.dart';

/// Friendly empty state with an illustration, headline, supporting copy, and
/// optional CTA. Use whenever a list/aggregate has no data yet.
class FlowSafeEmptyState extends StatelessWidget {
  const FlowSafeEmptyState({
    super.key,
    required this.headline,
    required this.body,
    this.illustration = FlowSafeIllustration.empty,
    this.cta,
    this.compact = false,
  });

  final String headline;
  final String body;
  final FlowSafeIllustration illustration;
  final Widget? cta;

  /// Renders a horizontal compact layout (illustration left, copy right) for
  /// inline use inside cards.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (compact) {
      return Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            FlowSafeIllustrationView(illustration, size: 64),
            const SizedBox(width: Insets.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(headline, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(body, style: theme.textTheme.bodySmall),
                  if (cta != null) ...[const SizedBox(height: Insets.sm), cta!],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.xl,
        vertical: Insets.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          FlowSafeIllustrationView(illustration, size: 132),
          const SizedBox(height: Insets.lg),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: Insets.sm),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (cta != null) ...[const SizedBox(height: Insets.lg), cta!],
        ],
      ),
    );
  }
}
