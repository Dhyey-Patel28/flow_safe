import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../widgets/flow_safe_app_header.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: FlowSafeColors.creamSurface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const FlowSafeAppHeader(),
            Text(
              'Settings',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'App preferences and reminders.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            _SettingsCard(
              icon: Icons.lock_outline_rounded,
              iconBg: FlowSafeColors.insightMint,
              iconColor: FlowSafeColors.sage,
              title: 'App lock',
              subtitle: 'PIN or biometrics later.',
              onTap: () => context.push('/app-lock'),
            ),
            _SettingsCard(
              icon: Icons.notifications_none_rounded,
              iconBg: const Color(0xFFE8F0FA),
              iconColor: const Color(0xFF4A6FA8),
              title: 'Notifications',
              subtitle: 'Local reminders only.',
              onTap: () => context.push('/notifications'),
            ),
            _SettingsCard(
              icon: Icons.shield_outlined,
              iconBg: const Color(0xFFF0F0F0),
              iconColor: const Color(0xFF6B6B6B),
              title: 'Private Session Mode',
              subtitle: 'Do not keep data after closing.',
              onTap: () => context.push('/private-session'),
            ),
            _SettingsCard(
              icon: Icons.backup_outlined,
              iconBg: const Color(0xFFF0E8F7),
              iconColor: const Color(0xFF6B5B8C),
              title: 'Local encrypted backup',
              subtitle: 'Backup inside app-private storage.',
              onTap: () => context.push('/local-backup'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => context.go('/my-data'),
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              label: const Text('Back to My Data'),
              style: TextButton.styleFrom(foregroundColor: FlowSafeColors.sage),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        elevation: 1,
        shadowColor: FlowSafeColors.sage.withValues(alpha: 0.06),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF6B6B6B),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
