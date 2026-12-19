// Renders a contact sheet of Lumi's moods for design review.
// flutter test tool/brand/lumi_sheet_test.dart  -> build/lumi_sheet.png
import 'package:flow_safe/widgets/lumi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brand.dart';

void main() {
  testWidgets('lumi sheet', (tester) async {
    Lumi.idleMotionOverride = false;
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: RepaintBoundary(
            key: key,
            child: Container(
              color: const Color(0xFFFFFBF8),
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in LumiMood.values)
                    Lumi(
                      mood: m,
                      size: 200,
                      pulse: m == LumiMood.happy ? 1 : 0,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 330));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 1.5);
      await savePng(img, 'build/lumi_sheet.png');
    });
    Lumi.idleMotionOverride = null;
  });
}
