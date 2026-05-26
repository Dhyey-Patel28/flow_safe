import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/models/app_settings.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class LocalBackupSettingsScreen extends ConsumerWidget {
  const LocalBackupSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repo = ref.watch(settingsRepositoryProvider);

    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Local Backup',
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
          Text('Local encrypted backup', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'This optional backup stays inside app-private storage. It is '
            'never uploaded anywhere.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.sm,
              vertical: Insets.xs,
            ),
            child: SwitchListTile.adaptive(
              value: settings.localBackupEnabled,
              onChanged: (v) async {
                HapticFeedback.lightImpact();
                await repo.update(settings.copyWith(localBackupEnabled: v));
              },
              title: const Text('Keep local encrypted backup'),
              subtitle: const Text('Off by default. Saved on this device.'),
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.info_outline_rounded,
            title: 'Backup vs export',
            child: Text(
              'Export creates a file you choose to save anywhere. Local '
              'backup stays inside the app, so a reinstall removes it.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
