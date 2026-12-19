// Renders a short promo video of Lumi and FlowSafe by stepping the real
// widgets frame by frame and piping the pixels to ffmpeg.
//
//   FFMPEG=path/to/ffmpeg.exe flutter test tool/brand/promo_video_test.dart
//
// Skipped when FFMPEG is not set. Output: docs/store-assets/flowsafe-promo.mp4
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flow_safe/widgets/lumi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brand.dart';

const _fps = 30;
const _seconds = 13.0;
const _ink = Color(0xFF2F3B2E);
const _sage = Color(0xFF647663);

double _win(double t, double a, double b, {double f = 0.45}) {
  if (t < a || t > b) return 0;
  if (t < a + f) return Curves.easeOut.transform((t - a) / f);
  if (t > b - f) return Curves.easeIn.transform((b - t) / f);
  return 1;
}

Widget _words(double t, double a, double b, String head, String sub) {
  final o = _win(t, a, b);
  return Opacity(
    opacity: o,
    child: Transform.translate(
      offset: Offset(0, (1 - o) * 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            head,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'DMSansBold',
              fontSize: 38,
              height: 1.15,
              color: _ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'DMSansMed',
              fontSize: 19,
              color: _sage,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _scene(double t) {
  final mood = t < 3
      ? LumiMood.wave
      : t < 6
      ? LumiMood.shy
      : t < 7.4
      ? LumiMood.curious
      : LumiMood.happy;
  final pulse = (t >= 7.4 ? 1 : 0) + (t >= 9.6 ? 1 : 0) + (t >= 11.2 ? 1 : 0);
  const tiles = [
    Color(0xFFFCF4F2),
    Color(0xFFF8E8EC),
    Color(0xFFF2D4DC),
    Color(0xFFD4A3AE),
    Color(0xFFA65D70),
    Color(0xFF8E4D5B),
  ];
  final pop = t < 7.4 ? 0.0 : ((t - 7.4) / 0.7).clamp(0.0, 1.0);
  final tilesO = _win(t, 6.0, 9.4);
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFBF8), Color(0xFFE4EEDF)],
      ),
    ),
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 150,
          child: Lumi(mood: mood, size: 330, pulse: pulse),
        ),
        Positioned(
          top: 520,
          left: 30,
          right: 30,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              _words(
                t,
                0.3,
                3.0,
                'Meet Lumi',
                'Your calm, private cycle companion',
              ),
              _words(
                t,
                3.0,
                6.0,
                'Private by design',
                'No account. No cloud. It stays on your phone.',
              ),
              _words(
                t,
                6.0,
                9.4,
                'Log in a few taps',
                'Flow, pain and notes. No typing needed.',
              ),
              _words(
                t,
                9.4,
                13.0,
                'FlowSafe',
                'Free · Private · Works offline',
              ),
            ],
          ),
        ),
        Positioned(
          top: 690,
          left: 40,
          right: 40,
          child: Opacity(
            opacity: tilesO,
            child: Row(
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Transform.scale(
                        scale: i == 2
                            ? 1 + 0.18 * Curves.elasticOut.transform(pop)
                            : 1,
                        child: Container(
                          height: 74,
                          decoration: BoxDecoration(
                            color: tiles[i],
                            borderRadius: BorderRadius.circular(18),
                            border: i == 2 && pop > 0
                                ? Border.all(color: _sage, width: 3)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 800,
          child: Opacity(
            opacity: _win(t, 9.4, 13.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: _sage,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Open source · Apache-2.0',
                style: TextStyle(
                  fontFamily: 'DMSansMed',
                  fontSize: 17,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

void main() {
  final ffmpeg = Platform.environment['FFMPEG'];
  testWidgets('promo video', skip: ffmpeg == null, (tester) async {
    await tester.runAsync(loadFonts);
    Lumi.idleMotionOverride = true;
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final key = GlobalKey();
    final time = ValueNotifier<double>(0);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(540, 960)),
          child: RepaintBoundary(
            key: key,
            child: ValueListenableBuilder<double>(
              valueListenable: time,
              builder: (_, t, _) => DefaultTextStyle(
                style: const TextStyle(decoration: TextDecoration.none),
                child: _scene(t),
              ),
            ),
          ),
        ),
      ),
    );

    final out = 'docs/store-assets/flowsafe-promo.mp4';
    final proc = await tester.runAsync(
      () => Process.start(ffmpeg!, [
        '-y',
        '-f',
        'rawvideo',
        '-pix_fmt',
        'rgba',
        '-s',
        '1080x1920',
        '-r',
        '$_fps',
        '-i',
        '-',
        '-c:v',
        'libx264',
        '-pix_fmt',
        'yuv420p',
        '-crf',
        '20',
        '-movflags',
        '+faststart',
        out,
      ]),
    );
    proc!.stderr.drain<void>();
    proc.stdout.drain<void>();
    final frames = (_seconds * _fps).round();
    for (var f = 0; f < frames; f++) {
      time.value = f / _fps;
      await tester.pump(const Duration(milliseconds: 1000 ~/ _fps));
      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        img.dispose();
        proc.stdin.add(data!.buffer.asUint8List());
        await proc.stdin.flush();
      });
    }
    await tester.runAsync(() async {
      await proc.stdin.close();
      await proc.exitCode;
    });
    Lumi.idleMotionOverride = null;
  }, timeout: const Timeout(Duration(minutes: 8)));
}
