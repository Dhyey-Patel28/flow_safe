import 'package:flow_safe/widgets/flow_safe_entrance.dart';
import 'package:flow_safe/widgets/lumi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  _playful();
  _regressions();
  tearDown(() => Lumi.idleMotionOverride = null);

  testWidgets(
    'every mood draws without error and is hidden from screen readers',
    (tester) async {
      for (final m in LumiMood.values) {
        await tester.pumpWidget(_host(Lumi(mood: m, size: 120)));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      handle.dispose();
    },
  );

  testWidgets('a label makes it an image for screen readers', (tester) async {
    await tester.pumpWidget(_host(const Lumi(semanticLabel: 'Lumi, smiling')));
    expect(find.bySemanticsLabel('Lumi, smiling'), findsOneWidget);
  });

  testWidgets('it idles under normal motion and stands still when reduced', (
    tester,
  ) async {
    Lumi.idleMotionOverride = true;
    await tester.pumpWidget(_host(const Lumi()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(_host(const Lumi(), reduce: true));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a pulse bounces once and then settles', (tester) async {
    Lumi.idleMotionOverride = false;
    await tester.pumpWidget(_host(const Lumi(mood: LumiMood.happy)));
    await tester.pumpWidget(_host(const Lumi(mood: LumiMood.happy, pulse: 1)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });
}

void _playful() {
  testWidgets('a playful Lumi giggles when tapped, then settles', (
    tester,
  ) async {
    Lumi.idleMotionOverride = false;
    await tester.pumpWidget(_host(const Lumi(playful: true, size: 120)));
    await tester.tap(find.byType(Lumi));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);
    // The bounce ends before the timer starts the return to the resting mood.
    await tester.pump(const Duration(milliseconds: 1300));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    Lumi.idleMotionOverride = null;
  });
}

void _regressions() {
  testWidgets('reducing motion during play stops all motion immediately', (
    tester,
  ) async {
    Lumi.idleMotionOverride = true;
    const lumi = Lumi(playful: true);
    await tester.pumpWidget(_host(lumi));
    await tester.tap(find.byType(Lumi));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpWidget(_host(lumi, reduce: true));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('entrance gates focus and semantics until visible', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final entrance = FlowSafeEntrance(
      index: 2,
      child: TextButton(
        focusNode: focus,
        onPressed: () {},
        child: const Text('Log'),
      ),
    );
    await tester.pumpWidget(_host(entrance));
    await tester.pump(const Duration(milliseconds: 200));
    expect(focus.canRequestFocus, isFalse);
    expect(find.bySemanticsLabel('Log'), findsNothing);
    await tester.pumpWidget(_host(entrance, reduce: true));
    expect(focus.canRequestFocus, isTrue);
    expect(find.bySemanticsLabel('Log'), findsOneWidget);
  });

  testWidgets('dragging on a playful Lumi still scrolls the page', (
    tester,
  ) async {
    Lumi.idleMotionOverride = false;
    final c = ScrollController();
    addTearDown(c.dispose);
    final haptics = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
        return null;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: c,
            children: [
              const Lumi(playful: true, size: 200),
              for (var i = 0; i < 20; i++) const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.byType(Lumi), const Offset(0, -150));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(c.offset, greaterThan(100));
    expect(haptics, isEmpty);
    Lumi.idleMotionOverride = null;
  });

  testWidgets('a playful Lumi is a labelled button for screen readers', (
    tester,
  ) async {
    final h = tester.ensureSemantics();
    await tester.pumpWidget(_host(const Lumi(playful: true)));
    expect(find.bySemanticsLabel(RegExp('Lumi')), findsOneWidget);
    h.dispose();
  });

  testWidgets('entrance content ignores taps until it has arrived', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: FlowSafeEntrance(
          child: GestureDetector(
            key: const Key('box'),
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 100),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('box')), warnIfMissed: false);
    expect(taps, 0);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('box')));
    expect(taps, 1);
  });
}
