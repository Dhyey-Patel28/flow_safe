import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../data/models/app_settings.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class AppLockScreen extends ConsumerWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final repo = ref.watch(settingsRepositoryProvider);

    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'App Lock', showLockShortcut: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Insets.xl,
          Insets.sm,
          Insets.xl,
          Insets.xxl,
        ),
        children: [
          Text('App lock', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'Keep FlowSafe locked until you unlock it. PIN, fingerprint, and '
            'face unlock support are on the way — toggle now to remember your '
            'preference.',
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
              value: settings.appLockEnabled,
              onChanged: (v) async {
                HapticFeedback.lightImpact();
                await repo.update(settings.copyWith(appLockEnabled: v));
              },
              title: const Text('Enable app lock'),
              subtitle: const Text('Your preference is saved on this device.'),
            ),
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.privacy,
            icon: Icons.shield_outlined,
            title: 'Privacy note',
            child: Text(
              'App lock helps protect your data if someone else uses your '
              'phone. The unlock secret never leaves your device.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
