import 'package:flutter/material.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../../../widgets/flow_safe_section_card.dart';

class PrivacyPromiseScreen extends StatelessWidget {
  const PrivacyPromiseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const promises = [
      ('No account needed', Icons.person_off_outlined),
      ('No ads', Icons.do_not_disturb_on_outlined),
      ('No cloud storage', Icons.cloud_off_rounded),
      ('No tracking', Icons.shield_outlined),
      ('No automatic crash reports', Icons.bug_report_outlined),
      ('No remote push notifications', Icons.notifications_off_outlined),
      ('Your data stays on your phone', Icons.smartphone_rounded),
      ('Export only when you choose', Icons.lock_outline_rounded),
    ];

    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Privacy Promise',
        showLockShortcut: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Center(
            child: FlowSafeIllustrationView(
              FlowSafeIllustration.privacy,
              size: 132,
            ),
          ),
          const SizedBox(height: Insets.xl),
          Text(
            'Your data belongs to you.',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Insets.sm),
          Text(
            'FlowSafe is designed to work privately on your device — no account, '
            'no cloud storage, no ads, no tracking.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Insets.xl),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg,
              vertical: Insets.sm,
            ),
            child: Column(
              children: [
                for (var i = 0; i < promises.length; i++) ...[
                  if (i > 0)
                    Divider(
                      color: FlowSafeColors.sage.withValues(alpha: 0.12),
                      height: 1,
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Insets.md),
                    child: Row(
                      children: [
                        Icon(
                          promises[i].$2,
                          size: 22,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: Insets.md),
                        Expanded(
                          child: Text(
                            promises[i].$1,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
