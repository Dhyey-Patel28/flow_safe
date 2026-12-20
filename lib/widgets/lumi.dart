import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/haptics/haptics_service.dart';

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

/// FlowSafe's companion. Playful instances are accessible buttons. Other
/// instances are decorative unless [semanticLabel] is supplied.
class Lumi extends StatefulWidget {
  const Lumi({
    super.key,
    this.mood = LumiMood.calm,
    this.size = 96,
    this.pulse = 0,
    this.playful = false,
    this.semanticLabel,
  });

  final LumiMood mood;
  final double size;

  /// Change this number to make Lumi bounce once (and sparkle if happy).
  final int pulse;

  /// When true, Lumi reacts to touch: its eyes follow your finger, a tap
  /// makes it giggle and hop, and dragging over it is petting.
  final bool playful;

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
  final ValueNotifier<Offset> _look = ValueNotifier(Offset.zero);
  Timer? _calm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      // Finish any expression change and avoid freezing halfway through a blink.
      _idle.reset();
      _bounce.reset();
      _mood.value = 1;
      _look.value = Offset.zero;
    } else if (Lumi._idleMotion) {
      if (!_idle.isAnimating) _idle.repeat();
    } else {
      _idle.stop();
    }
  }

  void _show(LumiMood m) {
    _from = _Face.lerp(_from, _to, _mood.value);
    _to = _Face.of(m);
    _reduced ? _mood.value = 1 : _mood.forward(from: 0);
  }

  void _lookAt(Offset local) {
    if (_reduced) return;
    final c = Offset(widget.size / 2, widget.size / 2);
    final d = (local - c) / (widget.size / 2);
    _look.value = Offset(d.dx.clamp(-1.0, 1.0), d.dy.clamp(-1.0, 1.0));
  }

  /// A tap or a stroke: giggle, hop, then settle back to the real mood.
  void _play({bool hop = true}) {
    // Pointer moves also arrive during scrolling. Only a tap merits feedback.
    if (hop) Haptics.selection(context);
    _show(LumiMood.happy);
    if (hop && !_reduced) _bounce.forward(from: 0);
    _calm?.cancel();
    _calm = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      _show(widget.mood);
    });
  }

  @override
  void didUpdateWidget(Lumi old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) _show(widget.mood);
    if (old.pulse != widget.pulse && !_reduced) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _calm?.cancel();
    _look.dispose();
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
            look: _look,
          ),
        ),
      ),
    );
    Widget out = body;
    if (widget.playful) {
      // Raw pointer events never enter the gesture arena, so a drag that
      // starts on Lumi still scrolls the page. Only a tap is claimed.
      out = Listener(
        onPointerDown: (e) => _lookAt(e.localPosition),
        onPointerMove: (e) {
          _lookAt(e.localPosition);
          if (!_reduced && (_calm == null || !_calm!.isActive)) {
            _play(hop: false);
          }
        },
        onPointerHover: (e) => _lookAt(e.localPosition),
        onPointerUp: (_) => _look.value = Offset.zero,
        onPointerCancel: (_) => _look.value = Offset.zero,
        child: MouseRegion(
          onExit: (_) => _look.value = Offset.zero,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _play,
            child: body,
          ),
        ),
      );
      return Semantics(
        label: widget.semanticLabel ?? 'Say hi to Lumi',
        button: true,
        onTap: _play,
        excludeSemantics: true,
        child: out,
      );
    }
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: out);
    return Semantics(label: label, image: true, child: out);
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

const _ink = Color(0xFF34443A);
const _sage = Color(0xFF5F7A5E);
const _leaf = Color(0xFF8DBB8A);
const _rose = Color(0xFFF4A9BC);
const _mintHi = Color(0xFFF6FDF1);
const _mintLo = Color(0xFFBFE0BB);
const _limb = Color(0xFFA9D0A5);

class _LumiPainter extends CustomPainter {
  _LumiPainter({
    required this.idle,
    required this.bounce,
    required this.mood,
    required this.from,
    required this.to,
    required this.moodName,
    required this.look,
  }) : super(repaint: Listenable.merge([idle, bounce, mood, look]));

  final AnimationController idle, bounce, mood;
  final _Face Function() from, to;
  final LumiMood moodName;
  final ValueNotifier<Offset> look;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final face = _Face.lerp(from(), to(), Curves.easeOut.transform(mood.value));
    final t = idle.isAnimating || idle.value > 0 ? idle.value : 0.12;
    final b = bounce.value;
    final bouncing = bounce.isAnimating;

    final breathe = math.sin(t * 2 * math.pi) * 0.022;
    final hop = bouncing ? math.sin(b * math.pi) * 0.14 * (1 - b * 0.4) : 0.0;
    final squash = bouncing ? math.sin(b * math.pi * 2) * 0.06 * (1 - b) : 0.0;
    final blinkPhase = (t - 0.62) / 0.05;
    final blink = blinkPhase > 0 && blinkPhase < 1
        ? math.sin(blinkPhase * math.pi)
        : 0.0;
    final gaze = look.value;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.935),
        width: s * (0.56 - hop * 0.6),
        height: s * 0.065,
      ),
      Paint()
        ..color = const Color(0x1F233023)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
    );

    canvas.save();
    canvas.translate(s * 0.5, s * 0.92 - hop * s);
    canvas.rotate(face.tilt + gaze.dx * 0.05);
    canvas.scale(1 + breathe * -0.5 - squash, 1 + breathe + squash);
    canvas.translate(-s * 0.5, -s * 0.92);

    final cx = s * 0.5;
    final cy = s * 0.58;
    final rx = s * 0.36;
    final ry = s * 0.31;

    // Feet.
    for (final dx in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + dx * rx * 0.42, cy + ry * 0.97),
          width: s * 0.16,
          height: s * 0.085,
        ),
        Paint()..color = _limb,
      );
    }

    // Arms: little nubs at the sides; one waves.
    final w = math.sin(t * 2 * math.pi * 6) * 0.5 + 0.5;
    for (final side in [-1.0, 1.0]) {
      if (face.hands > 0.5) continue;
      final raised = side > 0 ? face.wave : 0.0;
      final base = Offset(cx + side * rx * 0.93, cy + ry * 0.18);
      final tip = Offset(
        cx + side * (rx + s * (0.035 + 0.03 * raised)),
        cy + ry * (0.28 - 0.62 * raised) - raised * w * s * 0.045,
      );
      canvas.drawLine(
        base,
        tip,
        Paint()
          ..color = _limb
          ..strokeWidth = s * 0.085
          ..strokeCap = StrokeCap.round,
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
          colors: [_mintHi, _mintLo],
        ).createShader(bodyRect),
    );
    canvas.drawOval(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.016
        ..color = _leaf,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * 0.45, cy - ry * 0.55),
        width: rx * 0.42,
        height: ry * 0.22,
      ),
      Paint()..color = const Color(0xB3FFFFFF),
    );

    // Cheeks.
    final cheek = Paint()..color = _rose.withValues(alpha: 0.8 * face.cheeks);
    for (final dx in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + dx * rx * 0.66, cy + ry * 0.30),
          width: s * 0.115,
          height: s * 0.07,
        ),
        cheek,
      );
    }

    // Eyes: big and glossy.
    final eyeY = cy + ry * 0.02;
    final eyeDx = rx * 0.37;
    final open = (face.eyeOpen * (1 - blink)).clamp(0.0, 1.3);
    for (final dx in [-1.0, 1.0]) {
      final ex = cx + dx * eyeDx;
      if (face.happyEyes > 0.02) {
        final arc = Path()
          ..moveTo(ex - s * 0.05, eyeY + s * 0.02)
          ..quadraticBezierTo(
            ex,
            eyeY - s * 0.07,
            ex + s * 0.05,
            eyeY + s * 0.02,
          );
        canvas.drawPath(
          arc,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.026
            ..color = _ink.withValues(alpha: face.happyEyes),
        );
      }
      if (face.hands > 0.02) {
        // Shy: eyes softly closed.
        canvas.drawPath(
          Path()
            ..moveTo(ex - s * 0.05, eyeY - s * 0.008)
            ..quadraticBezierTo(
              ex,
              eyeY + s * 0.05,
              ex + s * 0.05,
              eyeY - s * 0.008,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.026
            ..color = _ink.withValues(alpha: face.hands),
        );
      }
      final a = (1 - face.happyEyes) * (1 - face.hands);
      if (a > 0.02) {
        if (face.sleepy > 0.5) {
          canvas.drawLine(
            Offset(ex - s * 0.04, eyeY),
            Offset(ex + s * 0.04, eyeY),
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = s * 0.024
              ..color = _ink.withValues(alpha: a),
          );
        } else {
          final h = s * 0.125 * open.clamp(0.08, 1.3);
          final c = Offset(
            ex + gaze.dx * s * 0.018,
            eyeY + gaze.dy * s * 0.014,
          );
          canvas.drawOval(
            Rect.fromCenter(center: c, width: s * 0.09, height: h),
            Paint()..color = _ink.withValues(alpha: a),
          );
          if (open > 0.45) {
            canvas.drawCircle(
              c.translate(s * 0.012, -h * 0.24),
              s * 0.017,
              Paint()..color = Colors.white.withValues(alpha: a),
            );
            canvas.drawCircle(
              c.translate(-s * 0.014, h * 0.2),
              s * 0.008,
              Paint()..color = Colors.white.withValues(alpha: a * 0.8),
            );
          }
        }
      }
    }

    // Mouth: a tiny smile, or an open one when delighted.
    final my = cy + ry * 0.34;
    final smile = face.smile;
    canvas.drawPath(
      Path()
        ..moveTo(cx - s * 0.04, my)
        ..quadraticBezierTo(
          cx,
          my + s * (0.01 + 0.05 * smile),
          cx + s * 0.04,
          my,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.02
        ..color = _ink,
    );
    if (face.happyEyes > 0.5) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - s * 0.045, my)
          ..quadraticBezierTo(cx, my + s * 0.09, cx + s * 0.045, my)
          ..close(),
        Paint()..color = _rose.withValues(alpha: face.happyEyes),
      );
    }

    // Sprout.
    final sway = math.sin(t * 2 * math.pi * 2 + 1) * 0.1 + face.tilt * 0.5;
    canvas.save();
    canvas.translate(cx, cy - ry + s * 0.012);
    canvas.rotate(sway);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(s * 0.012, -s * 0.07, 0, -s * 0.12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.022
        ..color = _sage,
    );
    for (final side in [-1.0, 1.0]) {
      final leaf = Path()
        ..moveTo(0, -s * 0.105)
        ..quadraticBezierTo(
          side * s * 0.1,
          -s * 0.19,
          side * s * 0.125,
          -s * 0.1,
        )
        ..quadraticBezierTo(side * s * 0.055, -s * 0.07, 0, -s * 0.105);
      canvas.drawPath(leaf, Paint()..color = side < 0 ? _leaf : _sage);
    }
    canvas.restore();

    // Shy: little paws held up to the blushing cheeks.
    if (face.hands > 0.01) {
      final lift = Curves.easeOutBack.transform(face.hands.clamp(0.0, 1.0));
      for (final dx in [-1.0, 1.0]) {
        final base = Offset(cx + dx * rx * 0.93, cy + ry * 0.18);
        final c = Offset(
          cx + dx * rx * 0.80,
          cy + ry * 0.50 + (1 - lift) * s * 0.12,
        );
        canvas.drawLine(
          base,
          c,
          Paint()
            ..color = _limb
            ..strokeWidth = s * 0.085
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(c, s * 0.062, Paint()..color = _limb);
        canvas.drawCircle(
          c.translate(-s * 0.02, -s * 0.022),
          s * 0.016,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
      }
    }
    canvas.restore();

    if (face.sleepy > 0.5) {
      final zt = (t * 2) % 1;
      _drawZ(
        canvas,
        Offset(s * 0.82, s * (0.30 - zt * 0.08)),
        s * 0.07,
        1 - zt,
      );
    }

    // Hearts and sparkles when delighted.
    if (bouncing && face.happyEyes > 0.3) {
      final fade = (1 - b).clamp(0.0, 1.0);
      const spots = [
        Offset(0.12, 0.36),
        Offset(0.88, 0.32),
        Offset(0.78, 0.12),
      ];
      for (var i = 0; i < spots.length; i++) {
        final o = Offset(s * spots[i].dx, s * (spots[i].dy - b * 0.1));
        final r = s * 0.05 * (0.6 + 0.4 * math.sin(b * math.pi));
        i == 1
            ? _drawStar(canvas, o, r, fade)
            : _drawHeart(canvas, o, r * 1.3, fade);
      }
    }
  }

  void _drawHeart(Canvas c, Offset o, double r, double a) {
    final p = Path()
      ..moveTo(o.dx, o.dy + r)
      ..cubicTo(
        o.dx - r * 1.6,
        o.dy - r * 0.2,
        o.dx - r * 0.6,
        o.dy - r * 1.3,
        o.dx,
        o.dy - r * 0.4,
      )
      ..cubicTo(
        o.dx + r * 0.6,
        o.dy - r * 1.3,
        o.dx + r * 1.6,
        o.dy - r * 0.2,
        o.dx,
        o.dy + r,
      );
    c.drawPath(p, Paint()..color = _rose.withValues(alpha: a));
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
    c.drawPath(
      p,
      Paint()..color = const Color(0xFFF6C96B).withValues(alpha: a),
    );
  }

  void _drawZ(Canvas c, Offset o, double r, double a) {
    c.drawPath(
      Path()
        ..moveTo(o.dx - r, o.dy - r)
        ..lineTo(o.dx + r, o.dy - r)
        ..lineTo(o.dx - r, o.dy + r)
        ..lineTo(o.dx + r, o.dy + r),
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
