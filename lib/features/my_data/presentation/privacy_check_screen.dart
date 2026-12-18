import 'package:flutter/material.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class PrivacyCheckScreen extends StatelessWidget {
  const PrivacyCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const items = [
      ('No account required', Icons.person_off_outlined),
      ('No ads', Icons.do_not_disturb_on_outlined),
      ('No analytics trackers', Icons.analytics_outlined),
      ('No cloud database', Icons.cloud_off_rounded),
      ('No admin access to your data', Icons.no_accounts_outlined),
      ('No automatic crash reports', Icons.bug_report_outlined),
      ('No remote push notifications', Icons.notifications_off_outlined),
      ('Works offline', Icons.signal_wifi_off_rounded),
      ('Data stays on your device', Icons.smartphone_rounded),
      ('Encrypted on this phone', Icons.enhanced_encryption_outlined),
      ('Backups are password-protected', Icons.shield_outlined),
      ('Export only when you choose', Icons.lock_outline_rounded),
      ('Delete anytime', Icons.delete_outline_rounded),
    ];

    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Privacy Check'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text('Privacy check', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'A clear list of what FlowSafe does and does not do. One exception: '
            'files kept aside by Recovery options are preserved exactly as '
            'they were, and some may not be encrypted.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.lg,
              vertical: Insets.sm,
            ),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      height: 1,
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Insets.md),
                    child: Row(
                      children: [
                        Icon(
                          items[i].$2,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: Insets.md),
                        Expanded(
                          child: Text(
                            items[i].$1,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        Icon(
                          Icons.check_rounded,
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.7,
                          ),
                          size: 18,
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
