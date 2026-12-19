import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// How Lumi feels. Each mood changes the eyes, mouth, cheeks and pose.
enum LumiMood {
  /// Relaxed and breathing.
  calm,

  /// Delighted: closed smiling eyes, a bounce and sparkles when pulsed.
  happy,

  /// Head tilted, wide eyes.
  curious,

  /// Covers its eyes. Used where privacy is the point.
  shy,

  /// Heavy-lidded, for late evening.
  sleepy,

  /// Waves hello.
  wave,
}

/// FlowSafe's little companion: a soft moon-faced sprout. It is purely
/// decorative (hidden from screen readers unless [semanticLabel] is set),
/// draws everything itself (no assets), and stands still when the system
/// asks for reduced motion.
class Lumi extends StatefulWidget {
  const Lumi({
    super.key,
    this.mood = LumiMood.calm,
    this.size = 96,
    this.pulse = 0,
    this.semanticLabel,
  });

  final LumiMood mood;
  final double size;

  /// Change this number to make Lumi bounce once (and sparkle if happy).
  final int pulse;

  final String? semanticLabel;

  /// Tests and screenshots may set this to force the idle loop on or off.
  /// By default the loop is off under `flutter test`, so a looping ticker
  /// cannot stop `pumpAndSettle` from finishing.
  static bool? idleMotionOverride;

  static bool get _idleMotion =>
      idleMotionOverride ?? Platform.environment['FLUTTER_TEST'] != 'true';

  @override
  State<Lumi> createState() => _LumiState();
}

class _LumiState extends State<Lumi> with TickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _mood = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late _Face _from = _Face.of(widget.mood);
  late _Face _to = _Face.of(widget.mood);
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (Lumi._idleMotion && !_reduced) {
      if (!_idle.isAnimating) _idle.repeat();
    } else {
      _idle.stop();
    }
  }

  @override
  void didUpdateWidget(Lumi old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      _from = _Face.lerp(_from, _to, _mood.value);
      _to = _Face.of(widget.mood);
      _reduced ? _mood.value = 1 : _mood.forward(from: 0);
    }
    if (old.pulse != widget.pulse && !_reduced) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _bounce.dispose();
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = SizedBox.square(
      dimension: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _LumiPainter(
            idle: _idle,
            bounce: _bounce,
            mood: _mood,
            from: () => _from,
            to: () => _to,
            moodName: widget.mood,
          ),
        ),
      ),
    );
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: body);
    return Semantics(label: label, image: true, child: body);
  }
}

/// The numbers that describe an expression, so moods can blend smoothly.
class _Face {
  const _Face({
    required this.eyeOpen,
    required this.happyEyes,
    required this.smile,
    required this.cheeks,
    required this.hands,
    required this.tilt,
    required this.wave,
    required this.sleepy,
  });

  final double eyeOpen, happyEyes, smile, cheeks, hands, tilt, wave, sleepy;

  static _Face of(LumiMood m) => switch (m) {
    LumiMood.calm => const _Face(
      eyeOpen: 1,
      happyEyes: 0,
      smile: 0.55,
      cheeks: 0.55,
      hands: 0,
      tilt: 0,
      wave: 0,
      sleepy: 0,
    ),
    LumiMood.happy => const _Face(
      eyeOpen: 0,
      happyEyes: 1,
      smile: 1,
      cheeks: 1,
      hands: 0,
      tilt: 0,
      wave: 0,
      sleepy: 0,
    ),
    LumiMood.curious => const _Face(
      eyeOpen: 1.15,
      happyEyes: 0,
      smile: 0.15,
      cheeks: 0.5,
      hands: 0,
      tilt: 0.12,
      wave: 0,
      sleepy: 0,
    ),
    LumiMood.shy => const _Face(
      eyeOpen: 1,
      happyEyes: 0,
      smile: 0.6,
      cheeks: 1,
      hands: 1,
      tilt: -0.05,
      wave: 0,
      sleepy: 0,
    ),
    LumiMood.sleepy => const _Face(
      eyeOpen: 0.25,
      happyEyes: 0,
      smile: 0.2,
      cheeks: 0.5,
      hands: 0,
      tilt: -0.07,
      wave: 0,
      sleepy: 1,
    ),
    LumiMood.wave => const _Face(
      eyeOpen: 1,
      happyEyes: 0,
      smile: 0.9,
      cheeks: 0.8,
      hands: 0,
      tilt: 0,
      wave: 1,
      sleepy: 0,
    ),
  };

  static _Face lerp(_Face a, _Face b, double t) => _Face(
    eyeOpen: ui(a.eyeOpen, b.eyeOpen, t),
    happyEyes: ui(a.happyEyes, b.happyEyes, t),
    smile: ui(a.smile, b.smile, t),
    cheeks: ui(a.cheeks, b.cheeks, t),
    hands: ui(a.hands, b.hands, t),
    tilt: ui(a.tilt, b.tilt, t),
    wave: ui(a.wave, b.wave, t),
    sleepy: ui(a.sleepy, b.sleepy, t),
  );

  static double ui(double a, double b, double t) => a + (b - a) * t;
}

const _ink = Color(0xFF3B4B3A);
const _sage = Color(0xFF647663);
const _leaf = Color(0xFF86A084);
const _rose = Color(0xFFF0B7C4);
const _hand = Color(0xFF9DB59B);

class _LumiPainter extends CustomPainter {
  _LumiPainter({
    required this.idle,
    required this.bounce,
    required this.mood,
    required this.from,
    required this.to,
    required this.moodName,
  }) : super(repaint: Listenable.merge([idle, bounce, mood]));

  final AnimationController idle, bounce, mood;
  final _Face Function() from, to;
  final LumiMood moodName;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final face = _Face.lerp(from(), to(), Curves.easeOut.transform(mood.value));
    // A resting pose that still looks alive when nothing is animating.
    final t = idle.isAnimating || idle.value > 0 ? idle.value : 0.12;
    final b = bounce.value;
    final bouncing = bounce.isAnimating;

    final breathe = math.sin(t * 2 * math.pi) * 0.022;
    final hop = bouncing ? math.sin(b * math.pi) * 0.13 * (1 - b * 0.4) : 0.0;
    final squash = bouncing ? math.sin(b * math.pi * 2) * 0.05 * (1 - b) : 0.0;
    final blinkPhase = (t - 0.62) / 0.05;
    final blink = blinkPhase > 0 && blinkPhase < 1
        ? math.sin(blinkPhase * math.pi)
        : 0.0;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.905),
        width: s * (0.50 - hop * 0.5),
        height: s * 0.07,
      ),
      Paint()
        ..color = const Color(0x1F233023)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
    );

    canvas.save();
    canvas.translate(s * 0.5, s * 0.88 - hop * s);
    canvas.rotate(face.tilt);
    canvas.scale(1 + breathe * -0.5 - squash, 1 + breathe + squash);
    canvas.translate(-s * 0.5, -s * 0.88);

    final cx = s * 0.5;
    final cy = s * 0.60;
    final rx = s * 0.315;
    final ry = s * 0.285;

    // Waving arm (behind the body edge).
    if (face.wave > 0.01) {
      final w = math.sin(t * 2 * math.pi * 6) * 0.5 + 0.5;
      final hand = Offset(cx + rx + s * 0.07, cy - ry * 0.55 - w * s * 0.07);
      final arm = Paint()
        ..color = _hand
        ..strokeWidth = s * 0.075
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(cx + rx * 0.82, cy - ry * 0.1), hand, arm);
      canvas.drawCircle(hand, s * 0.058, Paint()..color = _hand);
      canvas.drawCircle(
        hand.translate(-s * 0.016, -s * 0.018),
        s * 0.016,
        Paint()..color = Colors.white.withValues(alpha: 0.45),
      );
    }

    // Body.
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFD9E7D3)],
        ).createShader(bodyRect),
    );
    canvas.drawOval(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014
        ..color = _leaf.withValues(alpha: 0.85),
    );
    // A soft highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * 0.42, cy - ry * 0.5),
        width: rx * 0.5,
        height: ry * 0.28,
      ),
      Paint()..color = const Color(0x99FFFFFF),
    );

    // Cheeks.
    final cheek = Paint()..color = _rose.withValues(alpha: 0.75 * face.cheeks);
    for (final dx in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + dx * rx * 0.62, cy + ry * 0.22),
          width: s * 0.105,
          height: s * 0.068,
        ),
        cheek,
      );
    }

    // Eyes.
    final eyeY = cy - ry * 0.02;
    final eyeDx = rx * 0.36;
    final open = (face.eyeOpen * (1 - blink)).clamp(0.0, 1.3);
    final eyePaint = Paint()..color = _ink;
    for (final dx in [-1.0, 1.0]) {
      final ex = cx + dx * eyeDx;
      if (face.happyEyes > 0.02) {
        final arc = Path()
          ..moveTo(ex - s * 0.04, eyeY + s * 0.012)
          ..quadraticBezierTo(
            ex,
            eyeY - s * 0.05,
            ex + s * 0.04,
            eyeY + s * 0.012,
          );
        canvas.drawPath(
          arc,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.02
            ..color = _ink.withValues(alpha: face.happyEyes),
        );
      }
      if (face.happyEyes < 0.98 && face.hands < 0.9) {
        final a = (1 - face.happyEyes) * (1 - face.hands);
        final h = s * 0.052 * open.clamp(0.08, 1.3);
        if (face.sleepy > 0.5) {
          canvas.drawLine(
            Offset(ex - s * 0.03, eyeY),
            Offset(ex + s * 0.03, eyeY),
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = s * 0.018
              ..color = _ink.withValues(alpha: a),
          );
        } else {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(ex, eyeY),
              width: s * 0.05,
              height: h,
            ),
            eyePaint..color = _ink.withValues(alpha: a),
          );
          // A tiny catch-light.
          if (open > 0.5) {
            canvas.drawCircle(
              Offset(ex + s * 0.009, eyeY - h * 0.2),
              s * 0.01,
              Paint()..color = Colors.white.withValues(alpha: a),
            );
          }
        }
      }
    }

    // Mouth.
    final my = cy + ry * 0.30;
    final smile = face.smile;
    final mouth = Path()
      ..moveTo(cx - s * 0.04, my)
      ..quadraticBezierTo(
        cx,
        my + s * (0.01 + 0.045 * smile),
        cx + s * 0.04,
        my,
      );
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.018
        ..color = _ink,
    );
    if (face.happyEyes > 0.5) {
      // An open smile.
      canvas.drawPath(
        Path()
          ..moveTo(cx - s * 0.04, my)
          ..quadraticBezierTo(cx, my + s * 0.07, cx + s * 0.04, my)
          ..close(),
        Paint()..color = _rose.withValues(alpha: 0.9 * face.happyEyes),
      );
    }

    // Sprout.
    final sway = math.sin(t * 2 * math.pi * 2 + 1) * 0.1 + face.tilt * 0.5;
    canvas.save();
    canvas.translate(cx, cy - ry + s * 0.012);
    canvas.rotate(sway);
    final stem = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(s * 0.012, -s * 0.07, 0, -s * 0.12);
    canvas.drawPath(
      stem,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.02
        ..color = _sage,
    );
    for (final side in [-1.0, 1.0]) {
      final leaf = Path()
        ..moveTo(0, -s * 0.105)
        ..quadraticBezierTo(
          side * s * 0.09,
          -s * 0.17,
          side * s * 0.11,
          -s * 0.095,
        )
        ..quadraticBezierTo(side * s * 0.05, -s * 0.07, 0, -s * 0.105);
      canvas.drawPath(leaf, Paint()..color = side < 0 ? _leaf : _sage);
    }
    canvas.restore();

    // Hands over the eyes.
    if (face.hands > 0.01) {
      final lift = Curves.easeOutBack.transform(face.hands.clamp(0.0, 1.0));
      final y = eyeY + (1 - lift) * s * 0.28;
      for (final dx in [-1.0, 1.0]) {
        final c = Offset(cx + dx * eyeDx * 1.12, y + s * 0.012);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(dx * 0.22);
        final paw = Rect.fromCenter(
          center: Offset.zero,
          width: s * 0.17,
          height: s * 0.125,
        );
        canvas.drawOval(paw, Paint()..color = _hand);
        canvas.drawOval(
          paw,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.012
            ..color = _sage.withValues(alpha: 0.5),
        );
        // Two little finger lines.
        for (final f in [-0.022, 0.022]) {
          canvas.drawLine(
            Offset(s * f, -s * 0.044),
            Offset(s * f, -s * 0.012),
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = s * 0.009
              ..color = _sage.withValues(alpha: 0.55),
          );
        }
        canvas.drawCircle(
          Offset(-s * 0.04, -s * 0.022),
          s * 0.014,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
        canvas.restore();
      }
    }
    canvas.restore();

    // Sleepy "z".
    if (face.sleepy > 0.5) {
      final zt = (t * 2) % 1;
      _drawZ(
        canvas,
        Offset(s * 0.80, s * (0.30 - zt * 0.08)),
        s * 0.07,
        1 - zt,
      );
    }

    // Sparkles when delighted.
    if (bouncing && face.happyEyes > 0.3) {
      final fade = (1 - b).clamp(0.0, 1.0);
      for (final p in const [
        Offset(0.14, 0.34),
        Offset(0.88, 0.30),
        Offset(0.80, 0.10),
      ]) {
        _drawStar(
          canvas,
          Offset(s * p.dx, s * (p.dy - b * 0.06)),
          s * 0.05 * (0.6 + 0.4 * math.sin(b * math.pi)),
          fade,
        );
      }
    }
  }

  void _drawStar(Canvas c, Offset o, double r, double a) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final ang = i * math.pi / 4;
      final rad = i.isEven ? r : r * 0.35;
      final pt = o + Offset(math.cos(ang), math.sin(ang)) * rad;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    p.close();
    c.drawPath(p, Paint()..color = _rose.withValues(alpha: 0.95 * a));
  }

  void _drawZ(Canvas c, Offset o, double r, double a) {
    final p = Path()
      ..moveTo(o.dx - r, o.dy - r)
      ..lineTo(o.dx + r, o.dy - r)
      ..lineTo(o.dx - r, o.dy + r)
      ..lineTo(o.dx + r, o.dy + r);
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = r * 0.34
        ..color = _sage.withValues(alpha: a.clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(_LumiPainter old) => old.moodName != moodName;
}
