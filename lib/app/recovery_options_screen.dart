import '../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/backup/password_feedback.dart';
import '../services/recovery/recovery_service.dart';
import '../widgets/flow_safe_section_card.dart';
import 'flow_safe_tokens.dart';
import 'providers.dart';

/// Shown from the startup problem screen when files from an interrupted
/// update conflict. Nothing here deletes, merges or opens those files:
/// the person can look at what was found, save an encrypted copy, or move
/// everything aside and start with empty records.
class RecoveryOptionsScreen extends ConsumerStatefulWidget {
  const RecoveryOptionsScreen({
    super.key,
    required this.onRetry,
    required this.onStartedEmpty,
  });

  final VoidCallback onRetry;

  /// Called after the files were moved aside, so FlowSafe can open again.
  final VoidCallback onStartedEmpty;

  @override
  ConsumerState<RecoveryOptionsScreen> createState() =>
      _RecoveryOptionsScreenState();
}

class _RecoveryOptionsScreenState extends ConsumerState<RecoveryOptionsScreen> {
  List<RecoveryFile>? _files;
  bool _inventoryFailed = false;
  bool _busy = false;

  /// What the inventory looked like when a copy was last saved. A copy only
  /// counts as covering "everything" while the files are still the same.
  String? _savedFor;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _signature => [
    for (final f in _files ?? const <RecoveryFile>[])
      '${f.place.name}/${f.name}/${f.bytes}',
  ].join('|');

  bool get _copyCoversEverything =>
      _savedFor != null && _savedFor == _signature;

  Future<void> _load() async {
    try {
      final files = await ref.read(recoveryServiceProvider).list();
      if (mounted) {
        setState(() {
          _files = files;
          _inventoryFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _files = null;
          _inventoryFailed = true;
        });
      }
    }
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveCopy() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _PasswordDialog(),
    );
    if (password == null || !mounted) return;
    setState(() => _busy = true);
    try {
      // Look again, so the copy matches the files as they are right now.
      await _load();
      final signature = _signature;
      final bytes = await ref
          .read(recoveryServiceProvider)
          .createArchive(password);
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await ref
          .read(userFileAccessProvider)
          .save('FlowSafe-recovery-$day.recovery', bytes);
      if (!mounted) return;
      if (saved) {
        Haptics.confirm(context);
        setState(() => _savedFor = signature);
        _say(
          'The file was handed to the system. Check it is where you chose, '
          'and keep the password safe; it can\'t be reset.',
        );
      }
    } on RecoveryTooLargeException {
      if (mounted) {
        _say(
          'These files are too large for one recovery copy. Nothing was '
          'changed. "Start with empty records" still keeps them on this '
          'phone.',
        );
      }
    } catch (_) {
      if (mounted) {
        _say('FlowSafe couldn\'t confirm that the copy was saved.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startEmpty() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Start with empty records?'),
        content: SingleChildScrollView(
          child: Text(
            'FlowSafe will try to move these files, unchanged, into a private '
            'folder on this phone and start with empty records. Nothing is '
            'deleted.\n\n'
            'A recovery copy preserves the files FlowSafe found. FlowSafe '
            'can\'t currently import it, and some files may still need this '
            'phone\'s original encryption key, so keep FlowSafe installed and '
            'don\'t clear its storage. A .flowsafe backup can be restored '
            'normally.\n\n'
            '${_copyCoversEverything ? 'A recovery copy was handed to the system for these files; FlowSafe can\'t check that it was written. ' : 'No recovery copy has been saved from this screen. '}'
            '"Delete all data" also removes the moved files.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Start with empty records'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(recoveryServiceProvider).setAside();
      if (!mounted) return;
      widget.onStartedEmpty();
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _say(
          'FlowSafe couldn\'t move all the files. Nothing was deleted. '
          'FlowSafe will try to finish the move before opening your '
          'records.',
        );
        await _load();
      }
    }
  }

  static String _size(int bytes) => bytes < 1024
      ? '$bytes B'
      : bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(1)} KB'
      : '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';

  static String _placeLabel(RecoveryPlace place) => switch (place) {
    RecoveryPlace.privateStorage => 'Private storage',
    RecoveryPlace.oldFolder => 'Old folder',
    RecoveryPlace.setAside ||
    RecoveryPlace.setAsideOldFolder => 'Already moved aside',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final files = _files;
    final actionsEnabled = !_busy && files != null && files.isNotEmpty;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Recovery options')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(Insets.xl),
            children: [
              Text(
                'FlowSafe couldn\'t safely open its files, so it stopped rather than '
                'guess which ones to trust.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: Insets.lg),
              FlowSafeSectionCard(
                tone: FlowSafeSectionTone.white,
                icon: Icons.folder_outlined,
                title: 'What FlowSafe found',
                child: _inventoryFailed
                    ? Text(
                        'FlowSafe couldn\'t inspect the files just now. Try '
                        'again. If it keeps happening, keep the phone as it '
                        'is.',
                        style: theme.textTheme.bodyMedium,
                      )
                    : files == null
                    ? const Center(child: CircularProgressIndicator())
                    : files.isEmpty
                    ? Text(
                        'No related files were found. Try again; if the '
                        'problem continues, keep the phone as it is.',
                        style: theme.textTheme.bodyMedium,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final f in files)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '${_placeLabel(f.place)}: ${f.name} '
                                '(${_size(f.bytes)})',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          const SizedBox(height: Insets.sm),
                          Text(
                            'Only names and sizes are shown, never contents.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: Insets.xl),
              FilledButton(
                onPressed: _busy ? null : widget.onRetry,
                child: const Text('Try again'),
              ),
              if (_inventoryFailed) ...[
                const SizedBox(height: Insets.sm),
                OutlinedButton(
                  onPressed: _busy ? null : _load,
                  child: const Text('Look at the files again'),
                ),
              ],
              const SizedBox(height: Insets.sm),
              OutlinedButton(
                onPressed: actionsEnabled ? _saveCopy : null,
                child: Text(
                  _copyCoversEverything
                      ? 'Save another recovery copy'
                      : 'Save a recovery copy',
                ),
              ),
              const SizedBox(height: Insets.xs),
              Text(
                'One password-protected file with every file found, exactly '
                'as it is. FlowSafe can\'t currently import a recovery copy, '
                'and files protected by this phone\'s key may only open on '
                'this phone.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Insets.lg),
              OutlinedButton(
                onPressed: actionsEnabled ? _startEmpty : null,
                child: const Text('Start with empty records'),
              ),
              const SizedBox(height: Insets.xs),
              Text(
                'Tries to move the files aside, keeping them on this phone, '
                'so FlowSafe can open. Then you can restore a .flowsafe '
                'backup. Some older files may remain unencrypted inside '
                'FlowSafe\'s private storage; they are not re-encrypted.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Insets.lg),
              Text(
                'Please don\'t uninstall FlowSafe or clear its storage while '
                'any of this is unresolved; that could remove your records.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _attempted = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feedback = PasswordFeedback.check(_password.text);
    final mismatch = _confirm.text != _password.text;
    return AlertDialog(
      title: const Text('Protect the recovery copy'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose a password. FlowSafe can\'t reset it, and without it '
              'the copy can\'t be opened.',
            ),
            const SizedBox(height: Insets.md),
            TextField(
              controller: _password,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: _password.text.isEmpty ? null : feedback.message,
                errorText: _attempted && !feedback.acceptable
                    ? feedback.message
                    : null,
              ),
            ),
            const SizedBox(height: Insets.sm),
            TextField(
              controller: _confirm,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Repeat password',
                errorText: _attempted && mismatch
                    ? 'The passwords do not match.'
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            setState(() => _attempted = true);
            if (feedback.acceptable && !mismatch) {
              Navigator.pop(context, _password.text);
            }
          },
          child: const Text('Save copy'),
        ),
      ],
    );
  }
}
