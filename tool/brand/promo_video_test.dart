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
const _seconds = 19.0;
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

const _shots = ['today', 'calendar', 'insights', 'applock'];
final _imgs = <String, ui.Image>{};
// When each screen is on show, and its caption.
const _screens = [
  (
    name: 'today',
    a: 2.6,
    b: 6.6,
    head: 'Log in one tap',
    sub: 'No typing. No fuss.',
  ),
  (
    name: 'calendar',
    a: 6.6,
    b: 9.8,
    head: 'See your month',
    sub: 'Past days and a gentle estimate.',
  ),
  (
    name: 'insights',
    a: 9.8,
    b: 13.0,
    head: 'Honest estimates',
    sub: 'A range, never a promise.',
  ),
  (
    name: 'applock',
    a: 13.0,
    b: 16.0,
    head: 'Yours alone',
    sub: 'It stays on your phone.',
  ),
];

Widget _phone(double t) {
  final inA = _win(t, 2.6, 16.0, f: 0.7);
  final slide = (1 - inA) * 90;
  return Positioned(
    top: 230 + slide,
    child: Opacity(
      opacity: inA,
      child: Container(
        width: 276,
        height: 604,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF2B3329),
          borderRadius: BorderRadius.circular(38),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33233023),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final sc in _screens)
                Opacity(
                  opacity: _win(t, sc.a, sc.b, f: 0.35),
                  child: Transform.scale(
                    scale: 1.012,
                    child: RawImage(image: _imgs[sc.name], fit: BoxFit.fill),
                  ),
                ),
              // A finger tap on the "Light" tile.
              if (t > 3.9 && t < 4.7)
                Positioned(
                  left: 276 * 0.76 - 20 - 6,
                  top: 592 * 0.455 - 20,
                  child: Opacity(
                    opacity: 1 - ((t - 3.9) / 0.8),
                    child: Container(
                      width: 40 + (t - 3.9) * 60,
                      height: 40 + (t - 3.9) * 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _sage.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _scene(double t) {
  // Lumi greets you, steps aside while the app's own Lumi is on screen, then
  // perches on the phone with a different reaction for each screen.
  final mood = t < 2.6
      ? LumiMood.wave
      : t < 9.8
      ? LumiMood.curious
      : t < 13.0
      ? LumiMood.calm
      : t < 16.3
      ? LumiMood.shy
      : LumiMood.happy;
  final pulse = t >= 16.9 ? 1 : 0;
  final opacity = t < 2.8
      ? 1 - _ramp(t, 2.2, 2.8)
      : t < 16.3
      ? _ramp(t, 6.4, 7.0) * (1 - _ramp(t, 15.9, 16.3))
      : _ramp(t, 16.3, 16.9);
  final big = t < 2.8 || t >= 16.3;
  final perch = big ? 0.0 : 1.0;
  final size = 330 - perch * 200;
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
        _phone(t),
        Positioned(
          top: big ? 150 : 112,
          child: Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(perch * 90, 0),
              child: Lumi(mood: mood, size: size, pulse: pulse),
            ),
          ),
        ),
        Positioned(
          top: big ? 520 : 34,
          left: 30,
          right: 30,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              _words(
                t,
                0.3,
                2.6,
                'Hi, I\u2019m Lumi',
                'Your private cycle buddy',
              ),
              for (final sc in _screens)
                _words(t, sc.a + 0.2, sc.b, sc.head, sc.sub),
              _words(t, 16.3, 19.0, 'FlowSafe', 'Private. Calm. Yours.'),
            ],
          ),
        ),
      ],
    ),
  );
}

double _ramp(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

void main() {
  final ffmpeg = Platform.environment['FFMPEG'];
  testWidgets(
    'promo video',
    skip: ffmpeg == null || Platform.environment['SHOTS'] == null,
    (tester) async {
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

      await tester.runAsync(() async {
        for (final n in _shots) {
          _imgs[n] = await loadImage('${Platform.environment['SHOTS']}/$n.png');
        }
      });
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
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
