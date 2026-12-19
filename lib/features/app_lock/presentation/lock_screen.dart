import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart' as app_router;
import '../../../core/constants/app_constants.dart';
import '../../../data/local_db/app_database.dart';
import '../../../services/security/app_lock_service.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../application/app_lock_controller.dart';
import 'pin_pad.dart';

/// Shown over the whole app while it is locked. It sits above the app's
/// navigator, so it never opens dialogs or routes: everything happens
/// in place on this screen.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.unavailable});

  /// The lock itself could not be read. No PIN pad, just a way to retry.
  final bool unavailable;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

enum _Panel { pin, forgot, erasing }

class _LockScreenState extends ConsumerState<LockScreen> {
  String? _error;
  DateTime? _until;
  Timer? _ticker;
  _Panel _panel = _Panel.pin;
  bool _biometricOffered = false;
  bool _biometricBusy = false;
  bool _understood = false;
  late final int _session;

  @override
  void initState() {
    super.initState();
    _session = ref.read(appLockControllerProvider.notifier).session;
    if (!widget.unavailable) _prepare();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  DateTime _now() => ref.read(appLockServiceProvider).now();

  Future<void> _prepare() async {
    try {
      final record = await ref.read(appLockServiceProvider).readAndCapWait();
      if (record == null || !mounted) return;
      final until = record.lockedUntilMs;
      if (until != null) {
        final when = DateTime.fromMillisecondsSinceEpoch(until);
        final capped = _now().add(AppLockService.longestWait);
        _startWait(when.isAfter(capped) ? capped : when);
      }
      if (record.biometric &&
          await ref.read(biometricAuthProvider).isAvailable()) {
        if (!mounted) return;
        setState(() => _biometricOffered = true);
        // Offer it straight away; the PIN pad stays right there.
        if (_until == null) unawaited(_tryBiometric());
      }
    } catch (_) {
      // The pad still works; verify() reports storage problems itself.
    }
  }

  void _startWait(DateTime until) {
    _ticker?.cancel();
    if (!until.isAfter(_now())) return;
    setState(() {
      _until = until;
      _error = null;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!_until!.isAfter(_now())) {
        _ticker?.cancel();
        setState(() => _until = null);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _tryBiometric() async {
    if (_biometricBusy) return;
    _biometricBusy = true;
    try {
      final ok = await ref
          .read(biometricAuthProvider)
          .authenticate('Unlock FlowSafe');
      if (ok && mounted && _panel == _Panel.pin) {
        ref.read(appLockControllerProvider.notifier).unlocked(_session);
      }
    } finally {
      _biometricBusy = false;
    }
  }

  Future<void> _check(String pin) async {
    UnlockResult result;
    try {
      result = await ref.read(appLockServiceProvider).verify(pin);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'FlowSafe couldn\'t check the PIN. Please try again.',
        );
      }
      return;
    }
    if (!mounted || _panel != _Panel.pin) return;
    switch (result.outcome) {
      case UnlockOutcome.unlocked:
        ref.read(appLockControllerProvider.notifier).unlocked(_session);
      case UnlockOutcome.wrong:
        final left = result.triesLeft ?? 0;
        setState(
          () => _error = left == 1
              ? 'That isn\'t the PIN. 1 try left before a short wait.'
              : 'That isn\'t the PIN. $left tries left before a short wait.',
        );
      case UnlockOutcome.waiting:
        _startWait(result.until!);
    }
  }

  Future<void> _erase() async {
    if (_panel == _Panel.erasing || !_understood) return;
    setState(() => _panel = _Panel.erasing);
    final router = ref.read(app_router.routerProvider);
    final lock = ref.read(appLockServiceProvider);
    final controller = ref.read(appLockControllerProvider.notifier);
    controller.erasing = true;
    String? problem;
    try {
      AppDatabase? db;
      try {
        db = ref.read(databaseProvider);
      } catch (_) {
        db = null; // startup failed: there is nothing open to close
      }
      // A real failure to close stops the erase before anything is deleted.
      await db?.closeConnection();
      await ref.read(dataDeletionServiceProvider).deleteEverything();
      await ref.read(reminderServiceProvider).disable();
      // The lock must really be gone before we say so.
      await lock.remove();
    } catch (_) {
      problem =
          'Erasing could not finish. Close and reopen FlowSafe, then try '
          'again.';
    }
    ref.invalidate(databaseProvider);
    if (problem != null) {
      controller.erasing = false;
      if (mounted) {
        setState(() {
          _panel = _Panel.forgot;
          _error = problem;
        });
      }
      return;
    }
    controller.lockWasRemoved();
    router.go('/onboarding');
  }

  String _remaining() {
    final s = _until!.difference(_now()).inSeconds + 1;
    if (s >= 90) return '${(s / 60).ceil()} minutes';
    return '$s seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Small phones need the room for the number pad.
                  if (MediaQuery.sizeOf(context).height >= 760) ...[
                    const FlowSafeIllustrationView(
                      FlowSafeIllustration.privacy,
                      size: 96,
                    ),
                    const SizedBox(height: Insets.lg),
                  ],
                  ..._content(theme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(ThemeData theme) {
    if (widget.unavailable && _panel == _Panel.pin) {
      return [
        Text(
          'FlowSafe couldn\'t check its lock',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Insets.sm),
        Text(
          'FlowSafe will stay closed until it can check the lock again.',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Insets.xl),
        FilledButton(
          onPressed: () => ref.read(appLockControllerProvider.notifier).retry(),
          child: const Text('Try again'),
        ),
        const SizedBox(height: Insets.sm),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => setState(() {
            _panel = _Panel.forgot;
            _understood = false;
            _error = null;
          }),
          child: const Text('Erase everything and start over'),
        ),
      ];
    }
    switch (_panel) {
      case _Panel.erasing:
        return [
          const CircularProgressIndicator(),
          const SizedBox(height: Insets.lg),
          Text('Erasing…', style: theme.textTheme.titleMedium),
        ];
      case _Panel.forgot:
        return [
          Text(
            'Forgot your PIN?',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Insets.md),
          Text(
            'FlowSafe can\'t recover a PIN.'
            '${_biometricOffered ? ' You can also try your fingerprint or face from the PIN screen.' : ''}'
            ' Otherwise the way back in is to erase everything '
            '${AppConstants.appName} keeps on this phone and start fresh.'
            '\n\nBackups you saved elsewhere are not touched, so you can '
            'restore one afterwards.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Insets.md),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _understood,
            onChanged: (v) => setState(() => _understood = v ?? false),
            title: const Text(
              'I understand this erases everything and can\'t be undone.',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Insets.md),
            Text(
              _error!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: Insets.xl),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _understood ? _erase : null,
            child: const Text('Erase everything and start over'),
          ),
          const SizedBox(height: Insets.sm),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => setState(() {
              _panel = _Panel.pin;
              _understood = false;
              _error = null;
            }),
            child: const Text('Keep my data, go back'),
          ),
        ];
      case _Panel.pin:
        final waiting = _until != null;
        return [
          PinEntry(
            title: 'FlowSafe is locked',
            subtitle: waiting
                ? 'Too many tries. You can try again in ${_remaining()}.'
                : 'Enter your 6-digit PIN',
            error: waiting ? null : _error,
            enabled: !waiting,
            onBiometric: _biometricOffered && !waiting ? _tryBiometric : null,
            onCompleted: _check,
          ),
          const SizedBox(height: Insets.sm),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => setState(() {
              _panel = _Panel.forgot;
              _understood = false;
              _error = null;
            }),
            child: const Text('Forgot PIN?'),
          ),
        ];
    }
  }
}
