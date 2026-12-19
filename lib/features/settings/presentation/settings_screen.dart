import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../../app_lock/application/app_lock_controller.dart';

/// Settings only lists controls that actually do something. Planned
/// protections are shown as plainly unavailable so nobody believes they are
/// protected by a feature that does not exist yet.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockOn = switch (ref.watch(appLockControllerProvider)) {
      LockPhase.locked || LockPhase.unlocked => true,
      _ => false,
    };
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const FlowSafeSliverAppBar.large(
            title: 'Settings',
            subtitle: 'Protection and backups',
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
                const _SectionLabel(text: 'PROTECTION'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: FlowSafeListTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'App lock',
                    subtitle: lockOn
                        ? 'On. FlowSafe asks for your PIN.'
                        : 'Off. Ask for a PIN to open FlowSafe.',
                    onTap: () => context.push('/app-lock'),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                const _SectionLabel(text: 'REMINDERS'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: FlowSafeListTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Daily reminder',
                    subtitle: 'Optional, private, and off by default.',
                    onTap: () => context.push('/reminder'),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                const _SectionLabel(text: 'BACKUP'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: FlowSafeListTile(
                    icon: Icons.backup_outlined,
                    iconBg: FlowSafeColors.lavenderChip,
                    iconColor: FlowSafeColors.iconAccentPurple,
                    title: 'Encrypted backup',
                    subtitle: 'Save a password-protected copy of your data.',
                    onTap: () => context.push('/export/backup'),
                  ),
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
