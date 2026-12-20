import 'package:flutter/material.dart';

import '../app/flow_safe_tokens.dart';

/// Fades and lifts its child in once, a little after the previous sibling
/// ([index] staggers it). Shows at once when the system asks for reduced
/// motion.
class FlowSafeEntrance extends StatefulWidget {
  const FlowSafeEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<FlowSafeEntrance> createState() => _FlowSafeEntranceState();
}

class _FlowSafeEntranceState extends State<FlowSafeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + widget.index * 70),
  );
  late final CurvedAnimation _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.index * 70 / (420 + widget.index * 70),
      1,
      curve: Motion.gentle,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Honour the setting even if it changes mid-animation.
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      _started = true;
      return;
    }
    if (_started) return;
    _started = true;
    _c.forward();
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final entering = !_c.isCompleted;
        return ExcludeFocus(
          excluding: entering,
          child: ExcludeSemantics(
            excluding: entering,
            child: IgnorePointer(
              ignoring: entering,
              child: Opacity(
                opacity: _t.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, (1 - _t.value) * 14),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
