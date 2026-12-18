import 'package:flutter/material.dart';

import '../data/local_db/database_encryption.dart';
import 'flow_safe_tokens.dart';
import 'recovery_options_screen.dart';

/// Shown when FlowSafe cannot open its data securely. Explains what
/// happened in plain words, confirms nothing was deleted, and offers safe
/// next steps. It never offers to continue without encryption.
class StartupProblemScreen extends StatefulWidget {
  const StartupProblemScreen({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onStartFresh,
    required this.onRecoveryDone,
  });

  final Object error;
  final VoidCallback onRetry;

  /// Only offered when the data can no longer be unlocked on this device.
  final Future<void> Function() onStartFresh;

  /// Called after recovery options moved conflicting files aside.
  final VoidCallback onRecoveryDone;

  @override
  State<StartupProblemScreen> createState() => _StartupProblemScreenState();
}

class _StartupProblemScreenState extends State<StartupProblemScreen> {
  /// True while files are being set aside, so a second tap or a retry can't
  /// start while the first operation is half-way through.
  bool _busy = false;

  Object get error => widget.error;
  VoidCallback get onRetry => widget.onRetry;
  VoidCallback get onRecoveryDone => widget.onRecoveryDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, body, code, canStartFresh) = switch (error) {
      DatabaseKeyMissingException() || DatabaseKeyRejectedException() => (
        'FlowSafe can\'t unlock your data',
        'FlowSafe couldn\'t unlock or verify the database. The key that '
            'protects it may be missing or no longer working, for example '
            'after the phone\'s security settings were reset, or the file '
            'may be damaged. FlowSafe hasn\'t deleted anything.\n\n'
            'If you have a .flowsafe backup, you can start fresh, which keeps '
            'the old files on this phone, and restore the backup.',
        error is DatabaseKeyMissingException
            ? 'FS-KEY-MISSING'
            : 'FS-KEY-REJECTED',
        true,
      ),
      DatabaseMigrationException(:final stage) => (
        'FlowSafe couldn\'t open your records',
        'FlowSafe couldn\'t safely open your records and stopped to avoid '
            'making things worse. Please try again. ${_migrationHint(stage)}',
        'FS-MIGRATE-$stage',
        false,
      ),
      DatabaseStorageProtectionException() => (
        'FlowSafe couldn\'t keep your data out of backups',
        'The phone didn\'t confirm that FlowSafe\'s data is excluded from '
            'iCloud and computer backups, so FlowSafe stopped before opening '
            'it. Please try again.',
        'FS-BACKUP-EXCLUDE',
        false,
      ),
      DatabaseKeyStoreException() => (
        'Secure storage isn\'t responding',
        'FlowSafe could not reach the phone\'s secure key storage, so it did '
            'not open your data. Please try again.',
        'FS-KEYSTORE',
        false,
      ),
      _ => ('FlowSafe couldn\'t start', 'Please try again.', 'FS-START', false),
    };

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Insets.xl),
          children: [
            const SizedBox(height: Insets.xxl),
            Icon(
              Icons.lock_outline_rounded,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: Insets.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: Insets.md),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Insets.xl),
            FilledButton(
              onPressed: _busy ? null : onRetry,
              child: const Text('Try again'),
            ),
            if (_hasRecoveryOptions) ...[
              const SizedBox(height: Insets.sm),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RecoveryOptionsScreen(
                      onRetry: () {
                        Navigator.of(context).pop();
                        onRetry();
                      },
                      onStartedEmpty: () {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        onRecoveryDone();
                      },
                    ),
                  ),
                ),
                child: const Text('Recovery options'),
              ),
            ],
            if (canStartFresh) ...[
              const SizedBox(height: Insets.sm),
              TextButton(
                onPressed: _busy ? null : () => _confirmStartFresh(context),
                child: const Text('Start fresh'),
              ),
            ],
            const SizedBox(height: Insets.xl),
            Text(
              'Code: $code',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  /// Leftover files from an interrupted update can't be fixed by trying
  /// again, so those errors get the recovery screen.
  bool get _hasRecoveryOptions => switch (error) {
    DatabaseMigrationException(:final stage) => const {
      'relocate',
      'orphaned-copy',
      'recovery-pending',
      'cleanup-unverified',
      'original-check',
      'encrypt',
      'verify',
      'reopen',
      'conversion-sidecars',
    }.contains(stage),
    _ => false,
  };

  Future<void> _confirmStartFresh(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start fresh?'),
        content: const Text(
          'FlowSafe will try to set the locked data aside (it is kept, not '
          'deleted) and start with an empty history. You can then restore a .flowsafe '
          'backup from My Data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start fresh'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.onStartFresh();
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'FlowSafe couldn\'t set the files aside. Nothing was deleted.',
            ),
          ),
        );
      }
    }
  }
}

String _migrationHint(String stage) => switch (stage) {
  'relocate' ||
  'orphaned-copy' ||
  'recovery-pending' ||
  'cleanup-unverified' ||
  'original-check' ||
  'encrypt' ||
  'verify' ||
  'reopen' ||
  'conversion-sidecars' =>
    'If the problem continues, keep FlowSafe installed and don\'t clear its '
        'storage, because that could remove your records. "Recovery options" '
        'lets you keep a copy of the files while you decide.',
  _ =>
    'If this keeps happening, make sure the phone has some free storage '
        'space.',
};
