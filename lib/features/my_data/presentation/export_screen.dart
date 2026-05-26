import 'package:flutter/material.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';

class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  void _comingSoon(BuildContext context, String label) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label coming soon.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Export Data',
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
          Text('Export your data', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'Export only happens when you choose. The app will not upload '
            'your data anywhere.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.sm,
              vertical: Insets.sm,
            ),
            child: Column(
              children: [
                FlowSafeListTile(
                  icon: Icons.lock_outline_rounded,
                  iconBg: FlowSafeColors.lavenderChip,
                  iconColor: FlowSafeColors.iconAccentPurple,
                  title: 'Encrypted backup',
                  subtitle: 'Best for saving or moving your data safely.',
                  onTap: () => _comingSoon(context, 'Encrypted backup'),
                ),
                const Divider(height: 1, indent: Insets.huge),
                FlowSafeListTile(
                  icon: Icons.code_rounded,
                  iconBg: FlowSafeColors.insightBlue,
                  iconColor: FlowSafeColors.iconAccentBlue,
                  title: 'JSON export',
                  subtitle: 'Readable data file for personal use.',
                  onTap: () => _comingSoon(context, 'JSON export'),
                ),
                const Divider(height: 1, indent: Insets.huge),
                FlowSafeListTile(
                  icon: Icons.table_chart_outlined,
                  iconBg: FlowSafeColors.insightMint,
                  iconColor: FlowSafeColors.sage,
                  title: 'CSV export',
                  subtitle: 'Spreadsheet-friendly file.',
                  onTap: () => _comingSoon(context, 'CSV export'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.shield_outlined,
            title: 'What\'s in an export',
            child: Text(
              'Period logs, symptoms, and notes you\'ve recorded — nothing '
              'else. The file lives where you save it.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
