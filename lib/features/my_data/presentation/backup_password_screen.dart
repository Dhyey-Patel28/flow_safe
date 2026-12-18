import '../../../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/backup/password_feedback.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

/// Creates a password-protected `.flowsafe` backup.
class BackupPasswordScreen extends ConsumerStatefulWidget {
  const BackupPasswordScreen({super.key});

  @override
  ConsumerState<BackupPasswordScreen> createState() =>
      _BackupPasswordScreenState();
}

enum _Stage { entry, working, saved }

class _BackupPasswordScreenState extends ConsumerState<BackupPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _attempted = false;
  _Stage _stage = _Stage.entry;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  PasswordFeedback get _feedback => PasswordFeedback.check(_password.text);

  String? get _passwordProblem =>
      _feedback.acceptable ? null : _feedback.message;

  String? get _confirmProblem =>
      _confirm.text == _password.text ? null : 'The passwords do not match.';

  Future<void> _create() async {
    setState(() => _attempted = true);
    if (_passwordProblem != null || _confirmProblem != null) return;
    setState(() {
      _stage = _Stage.working;
      _error = null;
    });
    final backups = ref.read(backupServiceProvider);
    try {
      final bytes = await backups.exportEncrypted(_password.text);
      final saved = await ref
          .read(userFileAccessProvider)
          .save(backups.suggestedFileName('flowsafe'), bytes);
      if (!mounted) return;
      if (saved) {
        Haptics.confirm(context);
        _password.clear();
        _confirm.clear();
      }
      setState(() => _stage = saved ? _Stage.saved : _Stage.entry);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _Stage.entry;
        _error = 'The backup could not be created. Nothing was changed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Encrypted Backup'),
      body: switch (_stage) {
        _Stage.saved => const _SavedView(),
        _ => _entry(context),
      },
    );
  }

  Widget _entry(BuildContext context) {
    final theme = Theme.of(context);
    final working = _stage == _Stage.working;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Insets.xl,
        Insets.sm,
        Insets.xl,
        Insets.xxl,
      ),
      children: [
        Text('Choose a backup password', style: theme.textTheme.headlineSmall),
        const SizedBox(height: Insets.sm),
        Text(
          'You will need this password to restore the backup. Three or four '
          'unrelated words are easy to remember and hard to guess. This is '
          'checked on this phone only.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Insets.lg),
        AutofillGroup(
          child: Column(
            children: [
              TextField(
                controller: _password,
                enabled: !working,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Backup password',
                  helperText: _password.text.isEmpty
                      ? 'At least ${PasswordFeedback.minimumLength} characters'
                      : _feedback.message,
                  errorText: _attempted ? _passwordProblem : null,
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              if (_password.text.isNotEmpty) ...[
                const SizedBox(height: Insets.sm),
                _StrengthBar(_feedback.strength),
              ],
              const SizedBox(height: Insets.md),
              TextField(
                controller: _confirm,
                enabled: !working,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _create(),
                decoration: InputDecoration(
                  labelText: 'Type it again',
                  errorText: _attempted ? _confirmProblem : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.lg),
        FlowSafeSectionCard(
          tone: FlowSafeSectionTone.warning,
          icon: Icons.key_off_outlined,
          title: 'Keep this password safe',
          child: Text(
            'FlowSafe never stores it and cannot recover it. Without it, the '
            'backup cannot be opened by you, by us, or by anyone.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: Insets.lg),
          Text(
            _error!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: Insets.xl),
        FilledButton(
          onPressed: working ? null : _create,
          child: working
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: Insets.md),
                    Text('Protecting your backup…'),
                  ],
                )
              : const Text('Create and save backup'),
        ),
      ],
    );
  }
}

/// Three segments that fill as the password gets longer and less
/// predictable. Also announced as text for screen readers.
class _StrengthBar extends StatelessWidget {
  const _StrengthBar(this.strength);

  final PasswordStrength strength;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (filled, color, label) = switch (strength) {
      PasswordStrength.tooWeak => (1, scheme.error, 'too weak'),
      PasswordStrength.fair => (2, scheme.tertiary, 'fair'),
      PasswordStrength.strong => (3, scheme.primary, 'strong'),
    };
    return Semantics(
      label: 'Password strength: $label',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: Insets.xs),
            Expanded(
              child: AnimatedContainer(
                duration: Motion.fast,
                height: 4,
                decoration: BoxDecoration(
                  color: i < filled ? color : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SavedView extends StatelessWidget {
  const _SavedView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(Insets.xl),
      children: [
        const SizedBox(height: Insets.xl),
        Icon(
          Icons.verified_user_outlined,
          size: 56,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: Insets.lg),
        Text(
          'Backup saved',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: Insets.sm),
        Text(
          'Keep the file and your password somewhere safe, ideally in '
          'different places. To restore, open My Data and choose Restore '
          'from backup.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: Insets.xl),
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
