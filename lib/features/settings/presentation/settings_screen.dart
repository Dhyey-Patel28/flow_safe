import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/models/app_settings.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _toggle(
    WidgetRef ref,
    AppSettings current,
    AppSettings next,
  ) async {
    HapticFeedback.lightImpact();
    await ref.read(settingsRepositoryProvider).update(next);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final settings = settingsAsync.value ?? const AppSettings();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const FlowSafeSliverAppBar.large(
            title: 'Settings',
            subtitle: 'Preferences and reminders',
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
                _SectionLabel(text: 'PROTECTION'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: Column(
                    children: [
                      _ToggleRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'App lock',
                        subtitle: 'PIN or biometrics on app open.',
                        value: settings.appLockEnabled,
                        onChanged: (v) => _toggle(
                          ref,
                          settings,
                          settings.copyWith(appLockEnabled: v),
                        ),
                        onTap: () => context.push('/app-lock'),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      _ToggleRow(
                        icon: Icons.visibility_off_outlined,
                        iconBg: FlowSafeColors.lavenderChip,
                        iconColor: FlowSafeColors.iconAccentPurple,
                        title: 'Private session mode',
                        subtitle: 'Forget logs when the app closes.',
                        value: settings.privateSessionModeEnabled,
                        onChanged: (v) => _toggle(
                          ref,
                          settings,
                          settings.copyWith(privateSessionModeEnabled: v),
                        ),
                        onTap: () => context.push('/private-session'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'STORAGE'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: Column(
                    children: [
                      _ToggleRow(
                        icon: Icons.backup_outlined,
                        iconBg: FlowSafeColors.lavenderChip,
                        iconColor: FlowSafeColors.iconAccentPurple,
                        title: 'Local encrypted backup',
                        subtitle: 'Backup inside app-private storage.',
                        value: settings.localBackupEnabled,
                        onChanged: (v) => _toggle(
                          ref,
                          settings,
                          settings.copyWith(localBackupEnabled: v),
                        ),
                        onTap: () => context.push('/local-backup'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'REMINDERS'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: FlowSafeListTile(
                    icon: Icons.notifications_none_rounded,
                    iconBg: FlowSafeColors.insightBlue,
                    iconColor: FlowSafeColors.iconAccentBlue,
                    title: 'Notifications',
                    subtitle: 'Local reminders only — never push.',
                    onTap: () => context.push('/notifications'),
                  ),
                ),
                const SizedBox(height: Insets.lg),
                _SectionLabel(text: 'EXPERIENCE'),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Insets.sm,
                    vertical: Insets.sm,
                  ),
                  child: Column(
                    children: [
                      _ToggleRow(
                        icon: Icons.auto_awesome_outlined,
                        title: 'Simple mode',
                        subtitle: 'Hide advanced features for a calmer screen.',
                        value: settings.simpleModeEnabled,
                        onChanged: (v) => _toggle(
                          ref,
                          settings,
                          settings.copyWith(simpleModeEnabled: v),
                        ),
                      ),
                      const Divider(height: 1, indent: Insets.huge),
                      _ComingSoonRow(
                        icon: Icons.spa_outlined,
                        title: 'Fertility insights',
                        subtitle:
                            'Optional ovulation and fertile-window estimates.',
                      ),
                    ],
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

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onTap,
    this.iconBg,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;
  final Color? iconBg;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return FlowSafeListTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      iconBg: iconBg,
      iconColor: iconColor,
      onTap: onTap,
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}

class _ComingSoonRow extends StatelessWidget {
  const _ComingSoonRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FlowSafeListTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: Insets.sm, vertical: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          'Coming soon',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
