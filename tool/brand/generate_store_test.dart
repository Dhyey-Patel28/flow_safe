// Composes store screenshots and the Play feature graphic from emulator
// captures. Run (PowerShell):
//   $env:SHOTS = "C:\path\to\captures"
//   flutter test tool/brand/generate_store_test.dart
// Captures needed: today, calendar, daysheet, insights, applock, summary (.png).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brand.dart';

class _Slide {
  const _Slide(this.file, this.title, this.sub, this.top, this.bottom);
  final String file, title, sub;
  final Color top, bottom;
}

const _slides = [
  _Slide(
    'today',
    'Log your day\nin a few taps',
    'Flow, pain and notes. No account.',
    Color(0xFFEFF4EB),
    Color(0xFFD3E1CE),
  ),
  _Slide(
    'calendar',
    'See your cycle\nat a glance',
    'Your estimated window, shown as a range.',
    Color(0xFFFCF1F4),
    Color(0xFFF1D6DE),
  ),
  _Slide(
    'daysheet',
    'Flow, pain\nand symptoms',
    'Only what you choose to record.',
    Color(0xFFF3F0F8),
    Color(0xFFDCD3EA),
  ),
  _Slide(
    'insights',
    'Honest estimates,\nnever one date',
    'Patterns from your own history.',
    Color(0xFFEDF4F8),
    Color(0xFFCFE2EC),
  ),
  _Slide(
    'applock',
    'Lock it with a PIN,\nfingerprint or face',
    'Your records stay encrypted on this phone.',
    Color(0xFFEFF4EB),
    Color(0xFFD3E1CE),
  ),
  _Slide(
    'summary',
    'Share a summary,\nonly if you choose',
    'Made on your phone. You decide who sees it.',
    Color(0xFFFCF1F4),
    Color(0xFFF1D6DE),
  ),
];

void _backdrop(Canvas c, Size s, _Slide sl) {
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), [
        sl.top,
        sl.bottom,
      ]),
  );
  c.drawCircle(
    Offset(s.width * 0.95, s.height * 0.10),
    s.width * 0.34,
    Paint()..color = const Color(0x55FFFFFF),
  );
  c.drawCircle(
    Offset(s.width * 0.02, s.height * 0.62),
    s.width * 0.30,
    Paint()..color = const Color(0x40FFFFFF),
  );
}

Future<ui.Image> _slide(_Slide sl, ui.Image shot, int w, int h) {
  return render(w, h, (c, s) {
    _backdrop(c, s, sl);
    final tp = text(
      sl.title,
      size: w * 0.072,
      color: ink,
      maxWidth: w * 0.88,
      align: TextAlign.center,
      height: 1.1,
    );
    tp.paint(c, Offset((w - tp.width) / 2, h * 0.055));
    final sp = text(
      sl.sub,
      size: w * 0.033,
      family: 'DMSansMed',
      color: inkSoft,
      maxWidth: w * 0.86,
      align: TextAlign.center,
    );
    sp.paint(c, Offset((w - sp.width) / 2, h * 0.055 + tp.height + w * 0.025));
    final pw = w * 0.80;
    final aspect = shot.height / shot.width;
    final ph = pw * aspect * 0.985;
    final top = h * 0.255;
    drawPhone(
      c,
      shot,
      Rect.fromLTWH((w - pw) / 2, top, pw, ph),
      bezel: w * 0.0125,
    );
  });
}

void main() {
  final dir = Platform.environment['SHOTS'];
  test(
    'store graphics',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await loadFonts();
      final shots = {
        for (final s in _slides) s.file: await loadImage('$dir/${s.file}.png'),
      };
      var i = 1;
      for (final sl in _slides) {
        final n = (i++).toString().padLeft(2, '0');
        await savePng(
          await _slide(sl, shots[sl.file]!, 1080, 1920),
          'docs/store-assets/play-screenshots/$n-${sl.file}.png',
        );
      }

      // Play feature graphic, 1024x500.
      final fg = await render(1024, 500, (c, s) {
        c.drawRect(
          Offset.zero & s,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(s.width, s.height),
              const [Color(0xFFFFFBF8), Color(0xFFDCE8D6)],
            ),
        );
        c.drawCircle(
          const Offset(900, 60),
          230,
          Paint()..color = const Color(0x66F6D6DE),
        );
        c.drawCircle(
          const Offset(640, 560),
          200,
          Paint()..color = const Color(0x55FFFFFF),
        );
        // Mini icon + wordmark.
        c.save();
        c.translate(64, 62);
        c.clipRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 64, 64),
            const Radius.circular(15),
          ),
        );
        paintIcon(c, 64);
        c.restore();
        text(
          'FlowSafe',
          size: 30,
          color: sageDark,
        ).paint(c, const Offset(142, 74));
        final h = text(
          'Private\nby design.',
          size: 74,
          maxWidth: 520,
          height: 1.04,
        );
        h.paint(c, const Offset(64, 160));
        text(
          'No account. No ads.\nStays on your phone.',
          size: 25,
          family: 'DMSansMed',
          color: inkSoft,
          maxWidth: 480,
          height: 1.3,
        ).paint(c, Offset(64, 160 + h.height + 22));
        // Two tilted phones bleeding off the bottom.
        void phone(ui.Image img, double x, double y, double w, double deg) {
          c.save();
          c.translate(x + w / 2, y);
          c.rotate(deg * math.pi / 180);
          c.translate(-w / 2, 0);
          drawPhone(
            c,
            img,
            Rect.fromLTWH(0, 0, w, w * img.height / img.width),
            bezel: 7,
          );
          c.restore();
        }

        phone(shots['calendar']!, 640, 92, 190, 5);
        phone(shots['today']!, 790, 44, 214, -3);
      });
      await savePng(fg, 'docs/store-assets/play-feature-graphic-1024x500.png');
    },
    skip: dir == null ? 'set SHOTS' : false,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
