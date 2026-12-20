import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../widgets/flow_safe_illustration.dart';
import '../application/app_lock_controller.dart';
import 'lock_screen.dart';

/// How long FlowSafe can be out of sight before it asks for the PIN again.
/// Short enough to protect a phone left on a table, long enough that picking
/// a backup file or answering a message does not lock you out.
const appLockGrace = Duration(seconds: 30);

/// Wraps the whole app. While locked, the app underneath stays mounted (so
/// nothing is lost) but is hidden from sight, touch, focus and screen
/// readers. It is also covered whenever the app is not in front, so the
/// app switcher does not show records.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
    this.grace = appLockGrace,
    this.now = DateTime.now,
  });

  final Widget child;
  final Duration grace;
  final DateTime Function() now;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  DateTime? _leftAt;
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null) {
        final away = widget.now().difference(left);
        // A clock moved backwards counts as "away too long".
        if (away.isNegative || away >= widget.grace) {
          ref.read(appLockControllerProvider.notifier).lockIfEnabled();
        }
      }
      setState(() => _away = false);
    } else {
      // Anything shown as a snackbar (for example "Heavy logged") must not
      // linger into the app switcher or the lock screen.
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      _leftAt ??= widget.now();
      setState(() => _away = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = ref.watch(appLockControllerProvider);
    final locked = phase == LockPhase.locked || phase == LockPhase.unavailable;
    final hidden = locked || phase == LockPhase.checking;
    // Only an open lock needs the cover: a locked one already has its screen.
    final cover = _away && phase == LockPhase.unlocked;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Covered screens stop their tickers, so animations do not keep
        // scheduling frames behind the lock.
        TickerMode(
          enabled: !(hidden || cover),
          child: ExcludeFocus(
            excluding: hidden || cover,
            child: ExcludeSemantics(
              excluding: hidden || cover,
              child: IgnorePointer(
                ignoring: hidden || cover,
                child: widget.child,
              ),
            ),
          ),
        ),
        if (locked)
          // Its own messenger: the app's snackbars can never appear here.
          ScaffoldMessenger(
            child: LockScreen(
              key: ValueKey(
                '$phase-${ref.read(appLockControllerProvider.notifier).session}',
              ),
              unavailable: phase == LockPhase.unavailable,
            ),
          )
        else if (hidden || cover)
          const _PrivacyCover(),
      ],
    );
  }
}

class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlowSafeIllustrationView(
              FlowSafeIllustration.welcome,
              size: 120,
            ),
            const SizedBox(height: 16),
            Text(
              AppConstants.appName,
              style: theme.textTheme.titleLarge?.copyWith(
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
