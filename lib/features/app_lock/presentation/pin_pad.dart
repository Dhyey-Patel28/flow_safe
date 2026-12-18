import '../../../services/haptics/haptics_service.dart';
import 'package:flutter/material.dart';

import '../../../app/flow_safe_tokens.dart';
import '../../../services/security/app_lock_service.dart';

/// Six dots, a number pad, and nothing else. A custom pad (instead of the
/// system keyboard) keeps digits out of keyboard suggestions and history.
class PinEntry extends StatefulWidget {
  const PinEntry({
    super.key,
    required this.title,
    required this.onCompleted,
    this.subtitle,
    this.error,
    this.enabled = true,
    this.onBiometric,
  });

  final String title;
  final String? subtitle;

  /// Shown under the dots. Announced to screen readers.
  final String? error;

  /// False while waiting out a delay or checking a PIN.
  final bool enabled;

  /// Called with all six digits. The entry clears itself afterwards.
  final Future<void> Function(String pin) onCompleted;

  /// When set, the pad's bottom-left key opens fingerprint or face unlock.
  final VoidCallback? onBiometric;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  String _digits = '';
  bool _busy = false;

  bool get _active => widget.enabled && !_busy;

  Future<void> _add(String d) async {
    if (!_active || _digits.length >= AppLockService.pinLength) return;
    Haptics.selection(context);
    setState(() => _digits += d);
    if (_digits.length == AppLockService.pinLength) {
      final pin = _digits;
      setState(() => _busy = true);
      try {
        await widget.onCompleted(pin);
      } finally {
        if (mounted) {
          setState(() {
            _digits = '';
            _busy = false;
          });
        }
      }
    }
  }

  void _back() {
    if (!_active || _digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.title,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        if (widget.subtitle != null) ...[
          const SizedBox(height: Insets.sm),
          Text(
            widget.subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: Insets.xxl),
        Semantics(
          liveRegion: true,
          label:
              '${_digits.length} of ${AppLockService.pinLength} digits entered',
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < AppLockService.pinLength; i++)
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _digits.length
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      border: Border.all(
                        color: theme.colorScheme.primary,
                        width: 2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.lg),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: widget.error == null
              ? null
              : Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.error!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: Insets.sm),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          _row([for (final d in row) _key(d)]),
        _row([
          widget.onBiometric == null
              ? const SizedBox(width: _keySize)
              : _iconKey(
                  Icons.fingerprint_rounded,
                  'Unlock with fingerprint or face',
                  _active ? widget.onBiometric : null,
                ),
          _key('0'),
          _iconKey(
            Icons.backspace_outlined,
            'Delete last digit',
            _active && _digits.isNotEmpty ? _back : null,
          ),
        ]),
      ],
    );
  }

  static const _keySize = 68.0;

  Widget _row(List<Widget> keys) => Padding(
    padding: const EdgeInsets.only(bottom: Insets.md),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: Insets.xl),
          keys[i],
        ],
      ],
    ),
  );

  Widget _key(String d) {
    final theme = Theme.of(context);
    return SizedBox.square(
      dimension: _keySize,
      child: Material(
        color: theme.colorScheme.primary.withValues(alpha: 0.10),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _active ? () => _add(d) : null,
          child: Center(
            child: Text(
              d,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconKey(IconData icon, String label, VoidCallback? onTap) {
    return SizedBox.square(
      dimension: _keySize,
      child: Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        onTap: onTap,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: _keySize / 2,
          child: Icon(
            icon,
            size: 28,
            color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(
              alpha: onTap == null ? 0.35 : 1,
            ),
          ),
        ),
      ),
    );
  }
}
