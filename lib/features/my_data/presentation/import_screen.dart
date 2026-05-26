import 'package:flutter/material.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_section_card.dart';

class ImportScreen extends StatelessWidget {
  const ImportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Import Data',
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
          Text('Import your data', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'Choose a backup file from your device. The app will check the '
            'file before importing.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.sm,
              vertical: Insets.sm,
            ),
            child: FlowSafeListTile(
              icon: Icons.upload_file_rounded,
              iconBg: FlowSafeColors.lavenderChip,
              iconColor: FlowSafeColors.iconAccentPurple,
              title: 'Choose backup file',
              subtitle: 'Import a file only when you choose it.',
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Import feature coming soon.')),
              ),
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.verified_user_outlined,
            title: 'Import safety',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _BulletLine(text: 'The app will not upload your file.'),
                _BulletLine(
                  text: 'The app will not run anything from the file.',
                ),
                _BulletLine(text: 'You will see a preview before importing.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•', style: theme.textTheme.bodyMedium),
          const SizedBox(width: Insets.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
