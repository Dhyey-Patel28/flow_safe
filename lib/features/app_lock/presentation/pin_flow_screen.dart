import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/security/app_lock_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import 'pin_pad.dart';

enum PinFlow {
  /// Choose a PIN where there was none.
  create,

  /// Prove the old PIN, then choose a new one.
  change,

  /// Prove the PIN only (before turning the lock off).
  confirm,
}

/// Pops with `true` once the flow finished, `null` if abandoned.
class PinFlowScreen extends ConsumerStatefulWidget {
  const PinFlowScreen({super.key, required this.flow});

  final PinFlow flow;

  @override
  ConsumerState<PinFlowScreen> createState() => _PinFlowScreenState();
}

enum _Step { current, choose, again }

class _PinFlowScreenState extends ConsumerState<PinFlowScreen> {
  late _Step _step = widget.flow == PinFlow.create
      ? _Step.choose
      : _Step.current;
  String? _chosen;
  String? _error;
  DateTime? _waitUntil;
  Timer? _waitTimer;
  bool _saving = false;

  @override
  void dispose() {
    _waitTimer?.cancel();
    super.dispose();
  }

  void _waitFor(DateTime until) {
    _waitTimer?.cancel();
    final left = until.difference(ref.read(appLockServiceProvider).now());
    _waitTimer = Timer(left + const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _waitUntil = null;
          _error = null;
        });
      }
    });
  }

  String get _title => switch (_step) {
    _Step.current => 'Enter your current PIN',
    _Step.choose =>
      widget.flow == PinFlow.create ? 'Choose a PIN' : 'Choose a new PIN',
    _Step.again => 'Enter it once more',
  };

  String? get _subtitle => switch (_step) {
    _Step.current => null,
    _Step.choose => '6 digits. You\'ll need it to open FlowSafe.',
    _Step.again => 'This makes sure you typed it as you meant to.',
  };

  Future<void> _done(String pin) async {
    final service = ref.read(appLockServiceProvider);
    switch (_step) {
      case _Step.current:
        final UnlockResult r;
        try {
          r = await service.verify(pin);
        } catch (_) {
          if (mounted) {
            setState(() => _error = 'FlowSafe couldn\'t check the PIN.');
          }
          return;
        }
        if (!mounted) return;
        switch (r.outcome) {
          case UnlockOutcome.unlocked:
            if (widget.flow == PinFlow.confirm) {
              Navigator.of(context).pop(true);
            } else {
              setState(() {
                _step = _Step.choose;
                _error = null;
                _waitUntil = null;
              });
            }
          case UnlockOutcome.wrong:
            setState(() => _error = 'That isn\'t your PIN.');
          case UnlockOutcome.waiting:
            setState(() {
              _waitUntil = r.until;
              _error = 'Too many tries. Entry opens again by itself shortly.';
            });
            _waitFor(r.until!);
        }
      case _Step.choose:
        final problem = AppLockService.problemWith(pin);
        setState(() {
          if (problem != null) {
            _error = problem;
          } else {
            _chosen = pin;
            _step = _Step.again;
            _error = null;
          }
        });
      case _Step.again:
        if (pin != _chosen) {
          setState(() {
            _chosen = null;
            _step = _Step.choose;
            _error = 'Those didn\'t match. Choose your PIN again.';
          });
          return;
        }
        setState(() => _saving = true);
        try {
          await service.setPin(pin);
        } catch (_) {
          if (mounted) {
            setState(() {
              _saving = false;
              _error = 'FlowSafe couldn\'t save the PIN.';
            });
          }
          return;
        }
        if (mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Leaving while the PIN is being saved would leave Settings out of step
    // with what was stored, so Back waits for the (short) save.
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: const FlowSafeAppBar(title: 'App lock'),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Insets.xxl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: PinEntry(
                  key: ValueKey(_step),
                  title: _title,
                  subtitle: _subtitle,
                  error: _error,
                  enabled: _waitUntil == null,
                  onCompleted: _done,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
