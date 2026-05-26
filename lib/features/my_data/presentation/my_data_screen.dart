import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../widgets/flow_safe_app_header.dart';

class MyDataScreen extends StatelessWidget {
  const MyDataScreen({super.key});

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
              'My Data',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Manage your privacy and security settings.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: FlowSafeColors.privacyBannerBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined, color: FlowSafeColors.sage, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Privacy First',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2F3D2E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF4A5648),
                              height: 1.4,
                            ),
                            children: const [
                              TextSpan(
                                text: 'FlowSafe is offline-first. Your ',
                              ),
                              TextSpan(
                                text: 'data',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(
                                text:
                                    ' stays securely on your device, not on our servers.',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionLabel(text: 'DATA CONTROL'),
            _SettingsTile(
              icon: Icons.download_rounded,
              iconBg: const Color(0xFFF0E8F7),
              iconColor: const Color(0xFF6B5B8C),
              title: 'Export Encrypted Backup',
              subtitle: 'Create a private backup file you can store anywhere.',
              onTap: () => context.push('/export'),
            ),
            _SettingsTile(
              icon: Icons.upload_rounded,
              iconBg: const Color(0xFFF0E8F7),
              iconColor: const Color(0xFF6B5B8C),
              title: 'Import Backup',
              subtitle: 'Restore from a backup you previously exported.',
              onTap: () => context.push('/import'),
            ),
            _SettingsTile(
              icon: Icons.description_outlined,
              iconBg: const Color(0xFFE8F0FA),
              iconColor: const Color(0xFF4A6FA8),
              title: 'Export Data',
              subtitle: 'Download as CSV or JSON for personal use.',
              onTap: () => context.push('/export'),
            ),
            const SizedBox(height: 20),
            _SectionLabel(text: 'SECURITY'),
            _SettingsTile(
              icon: Icons.fingerprint_rounded,
              iconBg: FlowSafeColors.insightMint,
              iconColor: FlowSafeColors.sage,
              title: 'App Lock',
              subtitle: 'Protect the app with PIN or biometrics later.',
              onTap: () => context.push('/app-lock'),
            ),
            _SettingsTile(
              icon: Icons.shield_outlined,
              iconBg: const Color(0xFFF0F0F0),
              iconColor: const Color(0xFF6B6B6B),
              title: 'Privacy Promise',
              subtitle: 'How FlowSafe treats your information.',
              onTap: () => context.push('/privacy-promise'),
            ),
            const SizedBox(height: 20),
            _SectionLabel(text: 'SAFETY'),
            _SettingsTile(
              icon: Icons.bug_report_outlined,
              iconBg: const Color(0xFFF0F0F0),
              iconColor: const Color(0xFF6B6B6B),
              title: 'Manual Crash Report',
              subtitle: 'Review a sanitized report before sharing.',
              onTap: () => context.push('/crash-report'),
              trailing: FilledButton.tonal(
                onPressed: () => context.push('/crash-report'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: const Text('Send'),
              ),
            ),
            const SizedBox(height: 10),
            _DeleteTile(onTap: () => context.push('/delete-data')),
            const SizedBox(height: 20),
            _SettingsTile(
              icon: Icons.folder_special_outlined,
              iconBg: const Color(0xFFE8F4F0),
              iconColor: FlowSafeColors.sage,
              title: 'Local Encrypted Backup',
              subtitle: 'Optional backup inside app-private storage.',
              onTap: () => context.push('/local-backup'),
            ),
            _SettingsTile(
              icon: Icons.visibility_off_outlined,
              iconBg: FlowSafeColors.lavenderChip,
              iconColor: const Color(0xFF5C5670),
              title: 'Private Session Mode',
              subtitle: 'Delete session data unless exported.',
              onTap: () => context.push('/private-session'),
            ),
            _SettingsTile(
              icon: Icons.fact_check_outlined,
              iconBg: const Color(0xFFE8F0FA),
              iconColor: const Color(0xFF4A6FA8),
              title: 'Privacy Check',
              subtitle: 'See what the app does and does not do.',
              onTap: () => context.push('/privacy-check'),
            ),
            const SizedBox(height: 24),
          ],
        ),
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
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 0.12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF9A9A9A),
            ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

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
                          color: const Color(0xFF2C2C2C),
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
                trailing ??
                    Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteTile extends StatelessWidget {
  const _DeleteTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: FlowSafeColors.deleteTintBg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.delete_outline_rounded, color: FlowSafeColors.deleteText, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delete All Data',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: FlowSafeColors.deleteText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Remove period logs, symptoms, and notes from this device.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: FlowSafeColors.deleteText.withValues(alpha: 0.85),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: FlowSafeColors.deleteText.withValues(alpha: 0.45)),
            ],
          ),
        ),
      ),
    );
  }
}
