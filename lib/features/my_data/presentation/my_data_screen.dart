import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';

class MyDataScreen extends StatelessWidget {
  const MyDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const FlowSafeSliverAppBar.large(
            title: 'My Data',
            subtitle: 'Privacy controls and exports',
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Insets.xl,
              0,
              Insets.xl,
              Insets.xxl,
            ),
            sliver: SliverList.list(
              children: [
                _PrivacyBanner(),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'EXPORT & IMPORT'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: Column(
                    children: [
                      FlowSafeListTile(
                        icon: Icons.description_outlined,
                        iconBg: FlowSafeColors.insightBlue,
                        iconColor: FlowSafeColors.iconAccentBlue,
                        title: 'Export Data',
                        subtitle:
                            'Encrypted backup, or a spreadsheet (CSV) or '
                            'data file (JSON).',
                        onTap: () => context.push('/export'),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      FlowSafeListTile(
                        icon: Icons.medical_information_outlined,
                        title: 'Appointment summary',
                        subtitle:
                            'Preview a short summary to show your clinician.',
                        onTap: () => context.push('/appointment-summary'),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      FlowSafeListTile(
                        icon: Icons.upload_rounded,
                        iconBg: FlowSafeColors.lavenderChip,
                        iconColor: FlowSafeColors.iconAccentPurple,
                        title: 'Restore from Backup',
                        subtitle:
                            'Bring back data from a .flowsafe backup file.',
                        onTap: () => context.push('/import'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'PRIVACY & SAFETY'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: Column(
                    children: [
                      FlowSafeListTile(
                        icon: Icons.shield_outlined,
                        title: 'Privacy Promise',
                        subtitle: 'How FlowSafe treats your information.',
                        onTap: () => context.push('/privacy-promise'),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      FlowSafeListTile(
                        icon: Icons.fact_check_outlined,
                        iconBg: FlowSafeColors.insightBlue,
                        iconColor: FlowSafeColors.iconAccentBlue,
                        title: 'Privacy Check',
                        subtitle:
                            'See exactly what the app does and does not do.',
                        onTap: () => context.push('/privacy-check'),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      FlowSafeListTile(
                        icon: Icons.description_outlined,
                        title: 'Privacy policy',
                        subtitle: 'The full policy, readable offline.',
                        onTap: () => context.push('/privacy-policy'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'DANGER ZONE'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.warning,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: FlowSafeListTile(
                    icon: Icons.delete_outline_rounded,
                    destructive: true,
                    title: 'Delete All Data',
                    subtitle:
                        'Remove period logs, symptoms, and notes from this device.',
                    onTap: () => context.push('/delete-data'),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                Text(
                  'Your data lives on this device only. FlowSafe does not '
                  'sync to the cloud or share it with anyone.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.xs, 0, 0, Insets.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PrivacyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeSectionCard(
      tone: FlowSafeSectionTone.privacy,
      padding: const EdgeInsets.all(Insets.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: theme.colorScheme.primary,
            size: 28,
          ),
          const SizedBox(width: Insets.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacy First', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'FlowSafe works fully offline and has no servers. Your '
                  'data stays on this device.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
