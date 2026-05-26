import 'package:flutter/material.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Notifications',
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
          Text('Local reminders', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'FlowSafe will only ever schedule local reminders. It will never '
            'use remote push notifications.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.sm,
              vertical: Insets.xs,
            ),
            child: Column(
              children: const [
                _ComingSoonSwitchTile(
                  title: 'Remind me to log flow',
                  subtitle: 'Coming in a future update.',
                ),
                Divider(height: 1, indent: Insets.huge),
                _ComingSoonSwitchTile(
                  title: 'Period window reminder',
                  subtitle: 'Coming in a future update.',
                ),
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.visibility_off_outlined,
            title: 'Private notification text',
            child: Text(
              'Notifications will display a generic line — for example, '
              '"Reminder from your tracker" — never explicit cycle details.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _ComingSoonSwitchTile extends StatelessWidget {
  const _ComingSoonSwitchTile({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      value: false,
      onChanged: null,
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}
