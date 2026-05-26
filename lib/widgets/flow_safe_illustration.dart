import 'package:flutter/material.dart';

import '../app/flow_safe_colors.dart';

/// Named illustration variants. Each variant is a self-contained
/// [CustomPainter] composition of soft sage curves, dots, and chips so we
/// don't need any external assets.
enum FlowSafeIllustration { welcome, privacy, calendar, done, empty }

/// Renders a small soft sage illustration sized to its parent. Defaults to
/// a square aspect; pass [size] to constrain explicitly.
class FlowSafeIllustrationView extends StatelessWidget {
  const FlowSafeIllustrationView(
    this.variant, {
    super.key,
    this.size,
    this.tint,
  });

  final FlowSafeIllustration variant;
  final double? size;

  /// Override for the primary curve color. Defaults to sage.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = _Palette(
      primary: tint ?? (isDark ? FlowSafeColors.darkSage : FlowSafeColors.sage),
      soft: isDark
          ? FlowSafeColors.darkSurfaceContainerHigh
          : FlowSafeColors.predictionIconBg,
      cream: isDark
          ? FlowSafeColors.darkSurfaceContainer
          : FlowSafeColors.creamSurfaceDim,
      accent: isDark
          ? FlowSafeColors.darkSage.withValues(alpha: 0.6)
          : FlowSafeColors.sageMuted,
    );

    final painter = _IllustrationPainter(variant: variant, palette: palette);

    final box = SizedBox.square(
      dimension: size ?? double.infinity,
      child: CustomPaint(painter: painter),
    );

    if (size != null) return box;
    return AspectRatio(aspectRatio: 1, child: box);
  }
}

class _Palette {
  const _Palette({
    required this.primary,
    required this.soft,
    required this.cream,
    required this.accent,
  });

  final Color primary;
  final Color soft;
  final Color cream;
  final Color accent;
}

class _IllustrationPainter extends CustomPainter {
  _IllustrationPainter({required this.variant, required this.palette});

  final FlowSafeIllustration variant;
  final _Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    switch (variant) {
      case FlowSafeIllustration.welcome:
        _paintWelcome(canvas, size);
        break;
      case FlowSafeIllustration.privacy:
        _paintPrivacy(canvas, size);
        break;
      case FlowSafeIllustration.calendar:
        _paintCalendar(canvas, size);
        break;
      case FlowSafeIllustration.done:
        _paintDone(canvas, size);
        break;
      case FlowSafeIllustration.empty:
        _paintEmpty(canvas, size);
        break;
    }
  }

  void _paintWelcome(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;

    final softPaint = Paint()..color = palette.soft;
    canvas.drawCircle(c, r, softPaint);

    final accentPaint = Paint()..color = palette.accent;
    canvas.drawCircle(c.translate(-r * 0.55, -r * 0.4), r * 0.18, accentPaint);
    canvas.drawCircle(
      c.translate(r * 0.6, r * 0.45),
      r * 0.12,
      accentPaint..color = palette.accent.withValues(alpha: 0.6),
    );

    // Heart-ish soft drop in the center.
    final dropPaint = Paint()..color = palette.primary;
    final dropPath = Path()
      ..moveTo(c.dx, c.dy - r * 0.55)
      ..cubicTo(
        c.dx - r * 0.55,
        c.dy - r * 0.2,
        c.dx - r * 0.4,
        c.dy + r * 0.4,
        c.dx,
        c.dy + r * 0.55,
      )
      ..cubicTo(
        c.dx + r * 0.4,
        c.dy + r * 0.4,
        c.dx + r * 0.55,
        c.dy - r * 0.2,
        c.dx,
        c.dy - r * 0.55,
      )
      ..close();
    canvas.drawPath(dropPath, dropPaint);
  }

  void _paintPrivacy(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;

    canvas.drawCircle(c, r, Paint()..color = palette.soft);

    // Shield silhouette
    final shield = Paint()..color = palette.primary;
    final w = r * 0.95;
    final h = r * 1.15;
    final top = c.dy - h * 0.45;
    final path = Path()
      ..moveTo(c.dx, top)
      ..cubicTo(
        c.dx - w * 0.55,
        top + h * 0.05,
        c.dx - w * 0.55,
        top + h * 0.35,
        c.dx - w * 0.55,
        top + h * 0.55,
      )
      ..cubicTo(c.dx - w * 0.55, top + h * 0.85, c.dx, top + h, c.dx, top + h)
      ..cubicTo(
        c.dx + w * 0.55,
        top + h * 0.85,
        c.dx + w * 0.55,
        top + h * 0.55,
        c.dx + w * 0.55,
        top + h * 0.55,
      )
      ..cubicTo(
        c.dx + w * 0.55,
        top + h * 0.35,
        c.dx + w * 0.55,
        top + h * 0.05,
        c.dx,
        top,
      )
      ..close();
    canvas.drawPath(path, shield);

    // Check inside.
    final check = Paint()
      ..color = palette.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - w * 0.22, c.dy + h * 0.0)
        ..lineTo(c.dx - w * 0.05, c.dy + h * 0.18)
        ..lineTo(c.dx + w * 0.28, c.dy - h * 0.18),
      check,
    );
  }

  void _paintCalendar(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.4;
    canvas.drawCircle(c, r, Paint()..color = palette.soft);

    // Card with dots.
    final cardRect = Rect.fromCenter(
      center: c.translate(0, r * 0.06),
      width: r * 1.4,
      height: r * 1.2,
    );
    final card = RRect.fromRectAndRadius(cardRect, const Radius.circular(14));
    canvas.drawRRect(card, Paint()..color = palette.cream);

    // Header strip.
    final header = RRect.fromRectAndCorners(
      Rect.fromLTWH(cardRect.left, cardRect.top, cardRect.width, r * 0.28),
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
    );
    canvas.drawRRect(header, Paint()..color = palette.primary);

    final dot = Paint()..color = palette.accent;
    final dotR = r * 0.06;
    final cellW = cardRect.width / 5;
    final cellH = (cardRect.height - r * 0.28) / 3;
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 5; col++) {
        final cx = cardRect.left + cellW * (col + 0.5);
        final cy = cardRect.top + r * 0.28 + cellH * (row + 0.5);
        if (row == 1 && (col == 1 || col == 2 || col == 3)) {
          canvas.drawCircle(Offset(cx, cy), dotR, dot);
        } else {
          canvas.drawCircle(
            Offset(cx, cy),
            dotR * 0.6,
            Paint()..color = palette.cream.withValues(alpha: 0.0),
          );
        }
      }
    }
  }

  void _paintDone(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(c, r, Paint()..color = palette.soft);
    canvas.drawCircle(c, r * 0.62, Paint()..color = palette.primary);

    final check = Paint()
      ..color = palette.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.13
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.25, c.dy + r * 0.04)
        ..lineTo(c.dx - r * 0.06, c.dy + r * 0.22)
        ..lineTo(c.dx + r * 0.32, c.dy - r * 0.18),
      check,
    );
  }

  void _paintEmpty(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(c, r, Paint()..color = palette.soft);

    // A leaf shape: two opposing arcs forming an eye-like leaf.
    final leaf = Paint()..color = palette.primary;
    final path = Path()
      ..moveTo(c.dx - r * 0.55, c.dy)
      ..quadraticBezierTo(c.dx, c.dy - r * 0.55, c.dx + r * 0.55, c.dy)
      ..quadraticBezierTo(c.dx, c.dy + r * 0.55, c.dx - r * 0.55, c.dy)
      ..close();
    canvas.drawPath(path, leaf);

    final stem = Paint()
      ..color = palette.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(c.dx - r * 0.4, c.dy),
      Offset(c.dx + r * 0.4, c.dy),
      stem,
    );
  }

  @override
  bool shouldRepaint(covariant _IllustrationPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.palette.primary != palette.primary;
  }
}
