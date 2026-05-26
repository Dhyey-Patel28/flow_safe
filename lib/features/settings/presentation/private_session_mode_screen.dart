import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/models/app_settings.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class PrivateSessionModeScreen extends ConsumerWidget {
  const PrivateSessionModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repo = ref.watch(settingsRepositoryProvider);

    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Private Session Mode',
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
          Text('Private session mode', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'When enabled, FlowSafe will discard any new logs as soon as you '
            'close the app. Export before closing if you want to save them.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.warning,
            icon: Icons.warning_amber_rounded,
            title: 'Important',
            child: Text(
              'If you close the app without exporting, your session data will '
              'be deleted. We cannot recover it.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.white,
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.sm,
              vertical: Insets.xs,
            ),
            child: SwitchListTile.adaptive(
              value: settings.privateSessionModeEnabled,
              onChanged: (v) async {
                HapticFeedback.lightImpact();
                await repo.update(
                  settings.copyWith(privateSessionModeEnabled: v),
                );
              },
              title: const Text('Enable private session mode'),
              subtitle: const Text('Your preference is saved on this device.'),
            ),
          ),
        ],
      ),
    );
  }
}
