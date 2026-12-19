import 'package:flutter/material.dart';

import 'lumi.dart';

/// Named scenes. Each one is Lumi, FlowSafe's companion, in the mood that
/// suits the moment (see [Lumi]).
enum FlowSafeIllustration { welcome, privacy, calendar, done, empty }

/// Lumi in the mood for [variant], sized to its parent (square) unless
/// [size] is given.
class FlowSafeIllustrationView extends StatelessWidget {
  const FlowSafeIllustrationView(this.variant, {super.key, this.size});

  final FlowSafeIllustration variant;
  final double? size;

  static LumiMood moodFor(FlowSafeIllustration v) => switch (v) {
    FlowSafeIllustration.welcome => LumiMood.wave,
    FlowSafeIllustration.privacy => LumiMood.shy,
    FlowSafeIllustration.calendar => LumiMood.curious,
    FlowSafeIllustration.done => LumiMood.happy,
    FlowSafeIllustration.empty => LumiMood.curious,
  };

  @override
  Widget build(BuildContext context) {
    final lumi = LayoutBuilder(
      builder: (context, box) {
        final side = size ?? box.biggest.shortestSide;
        return Center(
          child: Lumi(mood: moodFor(variant), size: side.isFinite ? side : 120),
        );
      },
    );
    if (size != null) return SizedBox.square(dimension: size, child: lumi);
    return AspectRatio(aspectRatio: 1, child: lumi);
  }
}
