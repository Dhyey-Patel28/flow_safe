// Drawing helpers for FlowSafe's icon and store graphics. Offline, no assets
// beyond the bundled DM Sans fonts. Used by the generators in this folder.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

const sageDark = Color(0xFF4A5E49);
const sageMid = Color(0xFF647663);
const sageLight = Color(0xFF86A084);
const cream = Color(0xFFFFFBF8);
const roseSoft = Color(0xFFF6D6DE);
const roseDeep = Color(0xFFE3A9B8);
const ink = Color(0xFF2F3D2E);
const inkSoft = Color(0xFF5A6B58);

Future<void> loadFonts() async {
  Future<void> load(String family, String file) async {
    final bytes = await File('assets/fonts/dm_sans/$file').readAsBytes();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await load('DMSansBold', 'DMSans-Bold.ttf');
  await load('DMSansMed', 'DMSans-Medium.ttf');
  await load('DMSansReg', 'DMSans-Regular.ttf');
}

// ---- PNG encoding (so alpha can be left out where a store forbids it) ----

final _crcTable = () {
  final t = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
    }
    t[n] = c;
  }
  return t;
}();

int _crc(List<int> data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

Uint8List encodePng(int w, int h, Uint8List rgba, {required bool alpha}) {
  final ch = alpha ? 4 : 3;
  final raw = Uint8List((w * ch + 1) * h);
  for (var y = 0; y < h; y++) {
    final o = y * (w * ch + 1);
    raw[o] = 0;
    for (var x = 0; x < w; x++) {
      final s = (y * w + x) * 4;
      final d = o + 1 + x * ch;
      raw[d] = rgba[s];
      raw[d + 1] = rgba[s + 1];
      raw[d + 2] = rgba[s + 2];
      if (alpha) raw[d + 3] = rgba[s + 3];
    }
  }
  final out = BytesBuilder();
  void chunk(String type, List<int> data) {
    final len = ByteData(4)..setUint32(0, data.length);
    out.add(len.buffer.asUint8List());
    final td = [...type.codeUnits, ...data];
    out.add(td);
    final crc = ByteData(4)..setUint32(0, _crc(td));
    out.add(crc.buffer.asUint8List());
  }

  out.add([137, 80, 78, 71, 13, 10, 26, 10]);
  final ihdr = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);
  chunk('IHDR', ihdr.buffer.asUint8List());
  chunk('IDAT', ZLibCodec(level: 9).encode(raw));
  chunk('IEND', const []);
  return out.toBytes();
}

Future<ui.Image> render(
  int w,
  int h,
  void Function(Canvas canvas, Size size) draw,
) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  draw(canvas, Size(w.toDouble(), h.toDouble()));
  return rec.endRecording().toImage(w, h);
}

Future<void> savePng(ui.Image image, String path, {bool alpha = false}) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  final bytes = encodePng(
    image.width,
    image.height,
    data!.buffer.asUint8List(),
    alpha: alpha,
  );
  final f = File(path)..createSync(recursive: true);
  f.writeAsBytesSync(bytes);
}

Future<ui.Image> loadImage(String path) async {
  final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
  return (await codec.getNextFrame()).image;
}

// ---- The icon ----

void paintIconBackground(Canvas c, double s) {
  final rect = Rect.fromLTWH(0, 0, s, s);
  c.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(s, s), const [
        sageLight,
        sageDark,
      ]),
  );
  c.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.radial(Offset(s * 0.30, s * 0.22), s * 0.85, [
        const Color(0x38FFFFFF),
        const Color(0x00FFFFFF),
      ]),
  );
}

/// The mark: a cream moon with a keyhole, on a thin cycle ring with one rose
/// day marker. [k] scales it about the centre (adaptive icons need it
/// smaller). With [mono] it is a single opaque colour on transparent.
void paintIconMark(Canvas c, double s, {double k = 1, bool mono = false}) {
  final cx = s / 2, cy = s / 2;
  c.save();
  c.translate(cx, cy);
  c.scale(k);
  final u = s; // design unit
  final ringR = 0.36 * u;
  final moonR = 0.225 * u;
  const black = Color(0xFF000000);

  // Ring.
  c.drawCircle(
    Offset.zero,
    ringR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.018 * u
      ..color = mono ? black : cream.withValues(alpha: 0.55),
  );
  // Rose day marker on the ring.
  final a = -math.pi * 0.28;
  final dot = Offset(math.cos(a) * ringR, math.sin(a) * ringR);
  if (!mono) {
    c.drawCircle(
      dot,
      0.075 * u,
      Paint()
        ..color = roseSoft.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }
  c.drawCircle(
    dot,
    0.044 * u,
    mono
        ? (Paint()..color = black)
        : (Paint()
            ..shader = ui.Gradient.radial(
              dot.translate(-0.012 * u, -0.014 * u),
              0.06 * u,
              const [roseSoft, roseDeep],
            )),
  );

  // Moon with shadow.
  if (!mono) {
    c.drawCircle(
      Offset(0, 0.016 * u),
      moonR,
      Paint()
        ..color = const Color(0x40233023)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.03 * u),
    );
  }
  final moon = Path()
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: moonR));
  // Keyhole.
  final oy = -0.016 * u;
  final key = Path()
    ..addOval(
      Rect.fromCircle(center: Offset(0, oy - 0.03 * u), radius: 0.05 * u),
    )
    ..moveTo(-0.027 * u, oy - 0.012 * u)
    ..lineTo(0.027 * u, oy - 0.012 * u)
    ..lineTo(0.047 * u, oy + 0.1 * u)
    ..lineTo(-0.047 * u, oy + 0.1 * u)
    ..close();
  if (mono) {
    c.drawPath(
      Path.combine(PathOperation.difference, moon, key),
      Paint()..color = black,
    );
  } else {
    c.drawPath(
      moon,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, -moonR),
          Offset(0, moonR),
          const [Color(0xFFFFFFFF), Color(0xFFF6EFE9)],
        ),
    );
    c.drawPath(key, Paint()..color = sageDark);
  }
  c.restore();
}

/// A full icon at [s] pixels: background plus mark.
void paintIcon(Canvas c, double s, {double k = 1, double corner = 0}) {
  if (corner > 0) {
    c.save();
    c.clipRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, s, s),
        Radius.circular(corner * s),
      ),
    );
  }
  paintIconBackground(c, s);
  paintIconMark(c, s, k: k);
  if (corner > 0) c.restore();
}

// ---- Text and phone helpers ----

TextPainter text(
  String s, {
  required double size,
  String family = 'DMSansBold',
  Color color = ink,
  double? maxWidth,
  TextAlign align = TextAlign.left,
  double height = 1.12,
  double letterSpacing = 0,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: family,
        fontSize: size,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      ),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth ?? double.infinity);
  return tp;
}

/// Draws [shot] inside a phone body occupying [body]. The picture is clipped
/// to a rounded screen; [bleed] lets the bottom run off-canvas.
void drawPhone(Canvas c, ui.Image shot, Rect body, {double bezel = 14}) {
  final radius = Radius.circular(body.width * 0.115);
  final rr = RRect.fromRectAndRadius(body, radius);
  c.drawRRect(
    rr.shift(const Offset(0, 26)),
    Paint()
      ..color = const Color(0x40233023)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 38),
  );
  c.drawRRect(rr, Paint()..color = const Color(0xFF2A322A));
  c.drawRRect(
    rr.deflate(2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF47524A),
  );
  final screen = RRect.fromRectAndRadius(
    body.deflate(bezel),
    Radius.circular(body.width * 0.115 - bezel * 0.6),
  );
  c.save();
  c.clipRRect(screen);
  // Trim the emulator's thin outline from the capture.
  const trim = 6.0;
  final src = Rect.fromLTWH(
    trim,
    trim,
    shot.width - 2 * trim,
    shot.height - 2 * trim,
  );
  final scale = screen.width / src.width;
  final dst = Rect.fromLTWH(
    screen.left,
    screen.top,
    src.width * scale,
    src.height * scale,
  );
  c.drawImageRect(shot, src, dst, Paint()..filterQuality = FilterQuality.high);
  c.restore();
  // Camera dot.
  c.drawCircle(
    Offset(body.center.dx, body.top + bezel + body.width * 0.035),
    body.width * 0.016,
    Paint()..color = const Color(0xFF111611),
  );
}
