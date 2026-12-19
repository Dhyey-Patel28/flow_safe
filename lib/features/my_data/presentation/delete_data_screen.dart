import '../../../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_lock/application/app_lock_controller.dart';
import 'package:go_router/go_router.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/security/data_deletion_service.dart';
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
    Haptics.warn(context);
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    String? problem;
    try {
      await ref.read(databaseProvider).closeConnection();
    } catch (_) {
      problem =
          'Deletion could not start, so nothing was deleted. Please try '
          'again.';
    }
    if (problem == null) {
      try {
        await ref.read(dataDeletionServiceProvider).deleteEverything();
        await ref.read(reminderServiceProvider).disable();
      } on DeletionNotStartedException {
        problem =
            'Deletion could not start, so nothing was deleted. Please '
            'try again.';
      } catch (_) {
        // The pending-deletion marker makes the next launch finish the job.
        problem =
            'Deletion could not finish. Close and reopen FlowSafe to '
            'complete it.';
      }
    }
    if (problem != null) {
      // Reopen on demand, whatever state the connection was left in.
      ref.invalidate(databaseProvider);
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    // A fresh, empty database with a brand-new key is created on demand.
    ref.invalidate(databaseProvider);
    try {
      // Deleting everything also removes the lock; keep the screen gate in
      // step with what is really stored.
      if (!await ref.read(appLockServiceProvider).isEnabled()) {
        ref.read(appLockControllerProvider.notifier).lockWasRemoved();
      }
    } catch (_) {}
    messenger.showSnackBar(
      const SnackBar(content: Text('All data has been deleted.')),
    );
    router.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Leaving mid-deletion would dispose this screen while the steps below
    // still need it, so Back (system and app bar) waits until they finish.
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: const FlowSafeAppBar(title: 'Delete Data'),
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
              'This permanently deletes everything FlowSafe keeps on this '
              'phone. FlowSafe has no cloud copy, so it cannot be recovered '
              'unless you saved a backup.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Insets.lg),
            FlowSafeSectionCard(
              tone: FlowSafeSectionTone.warning,
              icon: Icons.warning_amber_rounded,
              title: 'Warning',
              child: Text(
                'Deletes your period logs, symptoms, notes and settings, the '
                'private copy kept for undoing a restore, and the encryption '
                'key that protects your data on this phone.\n\n'
                'Backup files you saved elsewhere are not affected.',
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
              child: Material(
                type: MaterialType.transparency,
                child: SwitchListTile.adaptive(
                  value: _confirm,
                  onChanged: _busy
                      ? null
                      : (v) {
                          Haptics.selection(context);
                          setState(() => _confirm = v);
                        },
                  title: const Text('I understand this cannot be undone.'),
                  subtitle: const Text(
                    'FlowSafe will start fresh, as if newly installed.',
                  ),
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
      ),
    );
  }
}
