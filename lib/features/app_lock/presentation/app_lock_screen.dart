import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/flow_safe_colors.dart';
import '../../../app/flow_safe_tokens.dart';
import '../../../app/providers.dart';
import '../../../services/security/app_lock_service.dart';
import '../../../widgets/flow_safe_app_bar.dart';
import '../../../widgets/flow_safe_list_tile.dart';
import '../../../widgets/flow_safe_expandable_card.dart';
import '../../../widgets/flow_safe_section_card.dart';
import '../application/app_lock_controller.dart';
import 'app_lock_gate.dart';
import 'pin_flow_screen.dart';

/// Turn the lock on or off, change the PIN, switch fingerprint/face unlock.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  AppLockRecord? _record;
  bool _biometricAvailable = false;
  bool _loaded = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final record = await ref.read(appLockServiceProvider).read();
      final bio = await ref.read(biometricAuthProvider).isAvailable();
      if (!mounted) return;
      setState(() {
        _record = record;
        _biometricAvailable = bio;
        _loaded = true;
        _problem = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loaded = true;
          _problem = 'FlowSafe couldn\'t read the lock settings.';
        });
      }
    }
  }

  Future<bool> _runFlow(PinFlow flow) async {
    final ok = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => PinFlowScreen(flow: flow)));
    return ok == true;
  }

  Future<void> _turnOn() async {
    if (!await _runFlow(PinFlow.create)) return;
    ref.read(appLockControllerProvider.notifier).lockWasEnabled();
    await _load();
  }

  Future<void> _change() async {
    if (!await _runFlow(PinFlow.change)) return;
    await _load();
    if (mounted) _say('PIN changed.');
  }

  Future<void> _turnOff() async {
    if (!await _runFlow(PinFlow.confirm)) return;
    try {
      await ref.read(appLockServiceProvider).remove();
    } catch (_) {
      if (mounted) _say('FlowSafe couldn\'t turn the lock off. Try again.');
      return;
    }
    ref.read(appLockControllerProvider.notifier).lockWasRemoved();
    await _load();
  }

  Future<void> _setBiometric(bool on) async {
    if (on) {
      // Anyone holding the open app must still know the PIN to add a shortcut.
      if (!await _runFlow(PinFlow.confirm)) return;
      final ok = await ref
          .read(biometricAuthProvider)
          .authenticate('Turn on fingerprint or face unlock');
      if (!ok) {
        if (mounted) _say('Fingerprint or face unlock was not turned on.');
        return;
      }
    }
    try {
      await ref.read(appLockServiceProvider).setBiometric(on);
    } catch (_) {
      if (mounted) _say('FlowSafe couldn\'t save that. Try again.');
    }
    await _load();
  }

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = _record != null;
    return Scaffold(
      appBar: const FlowSafeAppBar(title: 'App lock'),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                Insets.xl,
                Insets.md,
                Insets.xl,
                Insets.xxl,
              ),
              children: [
                if (_problem != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Insets.lg),
                    child: Text(
                      _problem!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                FlowSafeSectionCard(
                  tone: FlowSafeSectionTone.white,
                  padding: const EdgeInsets.all(Insets.sm),
                  child: Column(
                    children: [
                      if (!on)
                        FlowSafeListTile(
                          icon: Icons.lock_outline_rounded,
                          title: 'Turn on app lock',
                          subtitle: 'Ask for a 6-digit PIN to open FlowSafe.',
                          onTap: _problem == null ? _turnOn : null,
                        )
                      else ...[
                        FlowSafeListTile(
                          icon: Icons.password_rounded,
                          title: 'Change PIN',
                          onTap: _change,
                        ),
                        if (_biometricAvailable)
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: Insets.md,
                            ),
                            secondary: const Icon(Icons.fingerprint_rounded),
                            title: const Text('Fingerprint or face unlock'),
                            subtitle: const Text(
                              'A shortcut. You can always use your PIN too.',
                            ),
                            value: _record!.biometric,
                            onChanged: _setBiometric,
                          ),
                        FlowSafeListTile(
                          icon: Icons.lock_open_rounded,
                          iconBg: FlowSafeColors.lavenderChip,
                          iconColor: FlowSafeColors.iconAccentPurple,
                          title: 'Turn off app lock',
                          onTap: _turnOff,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Insets.lg),
                FlowSafeExpandableCard(
                  tone: FlowSafeSectionTone.mint,
                  icon: Icons.info_outline_rounded,
                  title: 'What this does',
                  summary: Text(
                    'Keeps people out if they pick up your unlocked phone. '
                    'It is not encryption. Forget the PIN and the only way '
                    'back in is erasing FlowSafe\'s data, so keep a backup.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  details: Text(
                    'It asks for your PIN when you open the app, and after '
                    '${appLockGrace.inSeconds} seconds away from the app, and '
                    'waits longer after repeated wrong tries.\n\n'
                    'It does not encrypt your records with the PIN. Your records are '
                    'stored encrypted on this phone, and that does not depend '
                    'on the PIN. If you use a fingerprint or face shortcut, any '
                    'fingerprint or face saved on this phone can open FlowSafe.'
                    '\n\n'
                    'If you forget your PIN, FlowSafe cannot recover it. Keep an '
                    'encrypted backup.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
    );
  }
}
