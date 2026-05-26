import 'package:flutter/material.dart';

import '../app/flow_safe_tokens.dart';

/// Soft animated skeleton shimmer for [AsyncValue.loading] states.
class FlowSafeSkeleton extends StatefulWidget {
  const FlowSafeSkeleton({
    super.key,
    this.height = 16,
    this.width = double.infinity,
    this.radius = Radii.sm,
  });

  final double height;
  final double width;
  final double radius;

  @override
  State<FlowSafeSkeleton> createState() => _FlowSafeSkeletonState();
}

class _FlowSafeSkeletonState extends State<FlowSafeSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disable = MediaQuery.disableAnimationsOf(context);
    final base = theme.colorScheme.surfaceContainerHigh;
    final highlight = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.06),
      base,
    );

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = disable ? 0.5 : _ctrl.value;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: Color.lerp(base, highlight, t),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Stack of skeleton bars to mimic a loading paragraph.
class FlowSafeSkeletonLines extends StatelessWidget {
  const FlowSafeSkeletonLines({
    super.key,
    this.count = 3,
    this.width = double.infinity,
  });

  final int count;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == count - 1 ? 0 : Insets.sm),
            child: FlowSafeSkeleton(
              height: 12,
              width: i == count - 1 ? width * 0.6 : width,
            ),
          ),
      ],
    );
  }
}

/// Skeleton block sized like a [FlowSafeSectionCard].
class FlowSafeSkeletonCard extends StatelessWidget {
  const FlowSafeSkeletonCard({super.key, this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return FlowSafeSkeleton(height: height, radius: Radii.xl);
  }
}
