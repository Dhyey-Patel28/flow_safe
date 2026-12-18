import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../app/settings_sync.dart';
import '../../../services/haptics/haptics_service.dart';
import '../../../data/local_db/date_utils_local.dart';
import '../../../services/backup/backup_codec.dart';
import '../../../services/backup/data_snapshot.dart';
import '../../../services/backup/data_transfer_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_section_card.dart';

/// Restore from a `.flowsafe` backup: choose file → password → preview →
/// confirm → done (with undo). Nothing on the device changes before the
/// final confirmation.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key, this.fromWelcome = false});

  /// Opened from the Welcome screen, before onboarding was completed.
  final bool fromWelcome;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

enum _Step { choose, password, preview, done }

class _ImportScreenState extends ConsumerState<ImportScreen> {
  _Step _step = _Step.choose;
  bool _busy = false;
  String? _error;
  Uint8List? _file;
  DataSnapshot? _incoming;
  RestorePreview? _preview;
  RestoreMode _mode = RestoreMode.merge;
  int _daysAfter = 0;
  DateTime? _undoExpires;
  bool _obscure = true;
  final _password = TextEditingController();

  bool _undoCheckFailed = false;

  /// A deadline or resume check that arrived while busy (for example with
  /// the file dialog open) runs as soon as the screen is free again.
  bool _refreshWhenFree = false;

  void _requestRefresh() {
    if (_busy) {
      _refreshWhenFree = true;
    } else {
      _refreshUndo();
    }
  }

  Timer? _expiryTimer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back to the app (perhaps after the deadline, or after the
    // clock changed) checks the copy again.
    _lifecycle = AppLifecycleListener(onResume: _requestRefresh);
    _refreshUndo();
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _lifecycle.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Rechecks the undo copy, and again at its deadline so Undo disappears
  /// on time. The service runs recovery operations one at a time, so this
  /// can't race a restore or an undo. A failure is shown, never thrown.
  Future<void> _refreshUndo() async {
    DateTime? expires;
    var failed = false;
    try {
      expires = await ref.read(backupServiceProvider).undoExpiresAt();
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _undoExpires = expires;
      _undoCheckFailed = failed;
    });
    _expiryTimer?.cancel();
    if (expires != null) {
      _expiryTimer = Timer(expires.difference(DateTime.now()), () {
        if (mounted) _requestRefresh();
      });
    }
  }

  /// Undo is only offered while its copy exists and the deadline hasn't
  /// passed (checked on every build). After the deadline the service
  /// refuses it anyway and says why.
  bool get _canUndo {
    final e = _undoExpires;
    return e != null && DateTime.now().isBefore(e);
  }

  Future<void> _discardUndo() => _run(() async {
    await ref.read(backupServiceProvider).discardUndo();
    if (!mounted) return;
    setState(() => _undoExpires = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('The undo copy was deleted.')));
  });

  String _undoDeadline() {
    final e = _undoExpires;
    if (e == null) return '';
    final now = DateTime.now();
    final days = DateUtilsLocal.daysBetween(now, e);
    final time = DateFormat.jm().format(e);
    return switch (days) {
      0 => 'today at $time',
      1 => 'tomorrow at $time',
      _ => DateFormat("MMMM d 'at' ").format(e) + time,
    };
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on BackupException catch (e) {
      if (mounted) setState(() => _error = e.userMessage);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Something went wrong. Nothing on this phone was changed.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      if (mounted && _refreshWhenFree) {
        _refreshWhenFree = false;
        _refreshUndo();
      }
    }
  }

  Future<void> _choose() => _run(() async {
    final bytes = await ref.read(userFileAccessProvider).pickOne();
    if (bytes == null) return;
    ref.read(backupServiceProvider).checkBackupFile(bytes);
    setState(() {
      _file = bytes;
      _step = _Step.password;
    });
  });

  Future<void> _open() => _run(() async {
    final backups = ref.read(backupServiceProvider);
    final incoming = await backups.openBackup(_file!, _password.text);
    final preview = await backups.preview(incoming);
    _password.clear();
    setState(() {
      _incoming = incoming;
      _preview = preview;
      _mode = RestoreMode.merge;
      _step = _Step.preview;
    });
  });

  Future<void> _restore() async {
    final p = _preview!;
    if (_mode == RestoreMode.replace) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.swap_horiz_rounded),
          title: const Text('Replace everything?'),
          content: Text(
            'Your ${p.deviceDays} logged ${_days(p.deviceDays)} on this phone '
            'will be replaced by the ${p.backupDays} in the backup.\n\n'
            'FlowSafe keeps a private copy first, so you can undo this '
            'afterwards.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _run(() async {
      final result = await ref
          .read(backupServiceProvider)
          .restore(_incoming!, _mode);
      if (mounted) Haptics.confirm(context);
      // Done and Back decide where to go from the settings provider, which
      // can trail the database by a moment.
      final settled = await waitForSettingsToSettle(ref);
      if (!mounted) return;
      if (!settled) _tellScreenCouldNotRefresh();
      setState(() {
        _daysAfter = result.daysAfter;
        _incoming = null;
        _file = null;
        _step = _Step.done;
      });
    });
    await _refreshUndo();
  }

  Future<void> _undo() async {
    await _run(() async {
      final result = await ref.read(backupServiceProvider).undoLastRestore();
      final settled = await waitForSettingsToSettle(ref);
      if (!mounted) return;
      if (!settled) _tellScreenCouldNotRefresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.daysAfter == 0
                ? 'Restore undone. This phone has no logged days again.'
                : 'Restore undone. ${result.daysAfter} ${_days(result.daysAfter)} on this phone.',
          ),
        ),
      );
      setState(() {
        _undoExpires = null;
        _step = _Step.choose;
      });
    });
    // If the copy had expired meanwhile, stop offering it.
    await _refreshUndo();
  }

  void _tellScreenCouldNotRefresh() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The change was saved, but this screen is slow to refresh. If '
          'it looks out of date, close and reopen FlowSafe.',
        ),
      ),
    );
  }

  static String _days(int n) => n == 1 ? 'day' : 'days';

  static String _entries(int n) => '$n symptom ${n == 1 ? 'entry' : 'entries'}';

  /// "Adds 2 days, adds 1 symptom entry and takes the backup's settings. "
  static String _sentence(List<String> parts) {
    if (parts.isEmpty) return '';
    final n = parts.length;
    final joined = n == 1
        ? parts.single
        : '${parts.sublist(0, n - 1).join(', ')} and ${parts.last}';
    return '${joined[0].toUpperCase()}${joined.substring(1)}. ';
  }

  static String _mergeSummary(RestorePreview p) {
    final kept = p.keptOnDevice + p.changedSymptoms;
    final change = _sentence([
      if (p.newDays > 0)
        'adds ${p.newDays} ${_days(p.newDays)} you don\'t have',
      if (p.newerInBackup > 0)
        'replaces ${p.newerInBackup} ${_days(p.newerInBackup)} with the backup\'s more recently edited version, including notes and pain levels',
      if (p.newSymptoms > 0) 'adds ${_entries(p.newSymptoms)}',
      if (p.onboardingGained) 'marks FlowSafe as set up',
      if (p.mergeTakesPrivacy) 'takes the backup\'s privacy setting',
    ]);
    final keeps = kept == 0
        ? ''
        : 'Where both have a different version of the same entry '
              '(${p.keptOnDevice > 0 ? '${p.keptOnDevice} ${_days(p.keptOnDevice)}' : ''}'
              '${p.keptOnDevice > 0 && p.changedSymptoms > 0 ? ', ' : ''}'
              '${p.changedSymptoms > 0 ? _entries(p.changedSymptoms) : ''}), '
              'this phone\'s is kept. ';
    final privacyNote = p.mergeKeepsDevicePrivacy
        ? 'The backup\'s privacy setting differs; this phone\'s is kept. '
        : '';
    if (p.mergeChangesNothing) {
      return (kept == 0 && privacyNote.isEmpty
              ? 'Nothing to add: this phone already has everything in the '
                    'backup.'
              : 'Nothing would change: every entry in the backup is already '
                    'on this phone, or this phone has its own version of it. '
                    '$keeps$privacyNote')
          .trim();
    }
    return '$change$keeps${privacyNote}Days only on this phone stay as they '
        'are.';
  }

  static String _replaceSummary(RestorePreview p) {
    final changes = _sentence([
      if (p.deviceOnlyDays > 0)
        'removes ${p.deviceOnlyDays} ${_days(p.deviceOnlyDays)} that ${p.deviceOnlyDays == 1 ? 'is' : 'are'} only on this phone',
      if (p.keptOnDevice > 0)
        'puts ${p.keptOnDevice} ${_days(p.keptOnDevice)} back to the backup\'s version, even though this phone\'s is as recent or newer',
      if (p.deviceOnlySymptoms > 0)
        'removes ${_entries(p.deviceOnlySymptoms)} only on this phone',
      if (p.changedSymptoms > 0)
        'replaces ${_entries(p.changedSymptoms)} with the backup\'s version',
      if (p.replaceChangesSettings) 'takes the backup\'s settings',
    ]);
    return 'Makes your logs, symptoms and settings match the backup. '
            '$changes'
            '${p.setupKeptDespiteBackup ? 'FlowSafe stays set up, so you won\'t see the introduction again.' : ''}'
        .trim();
  }

  /// From My Data, go back there. From Welcome, a restore that brought the
  /// person's settings back skips the rest of the introduction.
  void _done() {
    final completed =
        ref.read(appSettingsProvider).value?.onboardingCompleted ?? false;
    if (widget.fromWelcome && completed) {
      context.go('/today');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Never leave mid-restore. After a restore started from Welcome, Back
    // behaves like Done instead of returning to the introduction.
    final completed =
        ref.watch(appSettingsProvider).value?.onboardingCompleted ?? false;
    final backActsAsDone =
        _step == _Step.done && widget.fromWelcome && completed;
    return PopScope(
      canPop: !_busy && !backActsAsDone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && backActsAsDone) _done();
      },
      child: _scaffold(theme),
    );
  }

  Widget _scaffold(ThemeData theme) {
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'Restore'),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Insets.xl,
            Insets.sm,
            Insets.xl,
            Insets.xxl,
          ),
          children: [
            if (_error != null) ...[
              FlowSafeSectionCard(
                tone: FlowSafeSectionTone.warning,
                icon: Icons.info_outline_rounded,
                title: 'Couldn\'t continue',
                child: Semantics(
                  liveRegion: true,
                  child: Text(_error!, style: theme.textTheme.bodyMedium),
                ),
              ),
              const SizedBox(height: Insets.lg),
            ],
            ...switch (_step) {
              _Step.choose => _chooseStep(theme),
              _Step.password => _passwordStep(theme),
              _Step.preview => _previewStep(theme),
              _Step.done => _doneStep(theme),
            },
            if (_busy) ...[
              const SizedBox(height: Insets.lg),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _chooseStep(ThemeData theme) => [
    Text('Restore from a backup', style: theme.textTheme.headlineSmall),
    const SizedBox(height: Insets.sm),
    Text(
      'Choose a .flowsafe file you saved earlier. You will see exactly what '
      'it contains before anything on this phone changes.',
      style: theme.textTheme.bodyMedium,
    ),
    const SizedBox(height: Insets.xl),
    FilledButton.icon(
      onPressed: _choose,
      icon: const Icon(Icons.folder_open_rounded),
      label: const Text('Choose backup file'),
    ),
    if (_undoCheckFailed) ...[
      const SizedBox(height: Insets.xl),
      Text(
        'FlowSafe couldn\'t check its undo copy from an earlier restore, so '
        'Undo isn\'t offered right now. Your logs haven\'t changed. It will '
        'check again the next time you open this screen.',
        style: theme.textTheme.bodyMedium,
      ),
    ],
    if (_canUndo) ...[
      const SizedBox(height: Insets.xl),
      FlowSafeSectionCard(
        tone: FlowSafeSectionTone.lavender,
        icon: Icons.undo_rounded,
        title: 'Undo your last restore',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Put this phone back exactly as it was before the last restore. '
              'Anything you logged since then would be lost.\n\n'
              'You can undo until ${_undoDeadline()}, going by this '
              'phone\'s clock. After that Undo is no longer offered, and the '
              'private undo copy is deleted the next time FlowSafe opens or '
              'checks it.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: Insets.md),
            OutlinedButton(
              onPressed: _undo,
              child: const Text('Undo last restore'),
            ),
            TextButton(
              onPressed: _discardUndo,
              child: const Text('Delete undo copy now'),
            ),
          ],
        ),
      ),
    ],
    const SizedBox(height: Insets.xl),
    FlowSafeSectionCard(
      tone: FlowSafeSectionTone.privacy,
      icon: Icons.verified_user_outlined,
      title: 'Restore safety',
      child: Text(
        'The file is checked and decrypted on this phone only. If anything is '
        'wrong with it, nothing is changed.',
        style: theme.textTheme.bodyMedium,
      ),
    ),
  ];

  List<Widget> _passwordStep(ThemeData theme) => [
    Text('Enter the backup password', style: theme.textTheme.headlineSmall),
    const SizedBox(height: Insets.sm),
    Text(
      'This is the password you chose when you created the backup.',
      style: theme.textTheme.bodyMedium,
    ),
    const SizedBox(height: Insets.lg),
    TextField(
      controller: _password,
      autofocus: true,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.password],
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _password.text.isEmpty ? null : _open(),
      decoration: InputDecoration(
        labelText: 'Backup password',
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
    const SizedBox(height: Insets.xl),
    FilledButton(
      onPressed: _password.text.isEmpty ? null : _open,
      child: Text(_busy ? 'Opening…' : 'Open backup'),
    ),
    const SizedBox(height: Insets.sm),
    TextButton(
      onPressed: () => setState(() {
        _step = _Step.choose;
        _file = null;
        _error = null;
        _password.clear();
      }),
      child: const Text('Choose a different file'),
    ),
  ];

  List<Widget> _previewStep(ThemeData theme) {
    final p = _preview!;
    final b = _incoming!;
    final fmt = DateFormat('MMM d, y');
    final range = b.firstDay == null
        ? 'No days logged'
        : '${fmt.format(b.firstDay!)} – ${fmt.format(b.lastDay!)}';
    return [
      Text('What\'s in this backup', style: theme.textTheme.headlineSmall),
      const SizedBox(height: Insets.lg),
      FlowSafeSectionCard(
        tone: FlowSafeSectionTone.blue,
        icon: Icons.water_drop_outlined,
        title: '${p.backupDays} logged ${_days(p.backupDays)}',
        child: Text(
          '$range\nSaved ${fmt.format(b.exportedAt)}',
          style: theme.textTheme.bodyMedium,
        ),
      ),
      const SizedBox(height: Insets.lg),
      if (p.replaceChangesNothing)
        Text(
          'Everything in this backup is already on this phone. Restoring would '
          'not change anything.',
          style: theme.textTheme.bodyLarge,
        )
      else ...[
        Text('How should it be restored?', style: theme.textTheme.titleMedium),
        const SizedBox(height: Insets.md),
        _ModeCard(
          selected: _mode == RestoreMode.merge,
          title: 'Add to my data',
          badge: 'Recommended',
          body: _mergeSummary(p),
          onTap: () => setState(() => _mode = RestoreMode.merge),
        ),
        const SizedBox(height: Insets.md),
        _ModeCard(
          selected: _mode == RestoreMode.replace,
          title: 'Replace everything',
          body: _replaceSummary(p),
          onTap: () => setState(() => _mode = RestoreMode.replace),
        ),
      ],
      const SizedBox(height: Insets.xl),
      FilledButton(
        onPressed: (_mode == RestoreMode.merge && p.mergeChangesNothing)
            ? null
            : _restore,
        child: Text(
          _mode == RestoreMode.replace ? 'Replace my data' : 'Add to my data',
        ),
      ),
      const SizedBox(height: Insets.sm),
      TextButton(
        onPressed: () => setState(() {
          _step = _Step.choose;
          _incoming = null;
          _file = null;
        }),
        child: const Text('Cancel'),
      ),
    ];
  }

  List<Widget> _doneStep(ThemeData theme) => [
    const SizedBox(height: Insets.xl),
    Icon(
      Icons.check_circle_outline_rounded,
      size: 56,
      color: theme.colorScheme.primary,
    ),
    const SizedBox(height: Insets.lg),
    Text(
      'Restore complete',
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineSmall,
    ),
    const SizedBox(height: Insets.sm),
    Text(
      'This phone now has $_daysAfter logged ${_days(_daysAfter)}.'
      '${_canUndo ? ' You can undo this until ${_undoDeadline()}.' : ''}'
      '${_undoCheckFailed ? ' The restore worked, but FlowSafe couldn\'t check whether it can be undone, so Undo isn\'t offered.' : ''}',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium,
    ),
    const SizedBox(height: Insets.xl),
    FilledButton(onPressed: _done, child: const Text('Done')),
    const SizedBox(height: Insets.sm),
    if (_canUndo)
      TextButton(onPressed: _undo, child: const Text('Undo this restore')),
  ];
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.selected,
    required this.title,
    required this.body,
    required this.onTap,
    this.badge,
  });

  final bool selected;
  final String title;
  final String body;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? FlowSafeColors.predictionCard : theme.cardTheme.color,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.lg),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(Insets.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.lg),
              border: Border.all(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: Insets.sm),
                            Text(
                              badge!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: FlowSafeColors.sageInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: Insets.xs),
                      Text(body, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
