import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

class DeleteDataScreen extends ConsumerStatefulWidget {
  const DeleteDataScreen({super.key});

  @override
  ConsumerState<DeleteDataScreen> createState() => _DeleteDataScreenState();
}

class _DeleteDataScreenState extends ConsumerState<DeleteDataScreen> {
  bool _confirm = false;
  bool _busy = false;

  Future<void> _delete() async {
    HapticFeedback.heavyImpact();
    setState(() => _busy = true);
    final db = ref.read(databaseProvider);
    await db.wipe();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('All data has been deleted.')));
    context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const FlowSafeAppBar(
        title: 'Delete Data',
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
          Text('Delete all data', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Insets.sm),
          Text(
            'This will delete your local data from this device. Because the '
            'app does not use cloud storage, deleted data cannot be recovered.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: Insets.lg),
          FlowSafeSectionCard(
            tone: FlowSafeSectionTone.warning,
            icon: Icons.warning_amber_rounded,
            title: 'Warning',
            child: Text(
              'This action will delete your period logs, symptoms, notes, '
              'predictions, and settings from this device.',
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
              value: _confirm,
              onChanged: _busy
                  ? null
                  : (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _confirm = v);
                    },
              title: const Text('I understand this cannot be undone.'),
              subtitle: const Text(
                'You\'ll be returned to Today after the wipe.',
              ),
            ),
          ),
          const SizedBox(height: Insets.lg),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: !_confirm || _busy ? null : _delete,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Text('Delete all data'),
          ),
        ],
      ),
    );
  }
}
