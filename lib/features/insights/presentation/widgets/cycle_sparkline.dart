import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/flow_safe_colors.dart';

/// A gentle sage line + dot sparkline showing the last [maxPoints] cycle
/// lengths. Renders an instructive empty state when fewer than two samples
/// are available.
class CycleSparkline extends StatelessWidget {
  const CycleSparkline({
    super.key,
    required this.lengths,
    this.maxPoints = 6,
    this.height = 96,
  });

  final List<int> lengths;
  final int maxPoints;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final values = lengths.length > maxPoints
        ? lengths.sublist(lengths.length - maxPoints)
        : List<int>.from(lengths);

    if (values.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            values.isEmpty
                ? 'Two cycles unlock this chart'
                : 'One more cycle unlocks this chart',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      label: 'Cycle lengths in days, oldest to newest: ${values.join(', ')}.',
      image: true,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          painter: _SparklinePainter(
            values: values,
            line: theme.colorScheme.primary,
            fill: theme.colorScheme.primary.withValues(
              alpha: isDark ? 0.18 : 0.12,
            ),
            axis: theme.colorScheme.outlineVariant,
            label: theme.colorScheme.onSurfaceVariant,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.line,
    required this.fill,
    required this.axis,
    required this.label,
    required this.textStyle,
  });

  final List<int> values;
  final Color line;
  final Color fill;
  final Color axis;
  final Color label;
  final TextStyle? textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final padding = const EdgeInsets.fromLTRB(28, 8, 8, 22);
    final chartRect = Rect.fromLTWH(
      padding.left,
      padding.top,
      size.width - padding.horizontal,
      size.height - padding.vertical,
    );

    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = (hi - lo).abs();
    final yPad = span < 2 ? 4.0 : 1.0;
    final yMin = (lo - yPad).floorToDouble();
    final yMax = (hi + yPad).ceilToDouble();

    final axisPaint = Paint()
      ..color = axis
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(chartRect.left, chartRect.bottom),
      Offset(chartRect.right, chartRect.bottom),
      axisPaint,
    );
    canvas.drawLine(
      Offset(chartRect.left, chartRect.top),
      Offset(chartRect.left, chartRect.bottom),
      axisPaint,
    );

    final n = values.length;
    final dx = chartRect.width / (n - 1);
    Offset map(int i) {
      final v = values[i].toDouble();
      final t = (v - yMin) / (yMax - yMin);
      return Offset(
        chartRect.left + dx * i,
        chartRect.bottom - chartRect.height * t,
      );
    }

    final fillPath = Path()..moveTo(chartRect.left, chartRect.bottom);
    for (var i = 0; i < n; i++) {
      fillPath.lineTo(map(i).dx, map(i).dy);
    }
    fillPath
      ..lineTo(chartRect.right, chartRect.bottom)
      ..close();

    canvas.drawPath(fillPath, Paint()..color = fill);

    final linePath = Path()..moveTo(map(0).dx, map(0).dy);
    for (var i = 1; i < n; i++) {
      linePath.lineTo(map(i).dx, map(i).dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = line
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    final dotPaint = Paint()..color = line;
    final dotInner = Paint()..color = FlowSafeColors.cream;
    for (var i = 0; i < n; i++) {
      canvas.drawCircle(map(i), 4.5, dotPaint);
      canvas.drawCircle(map(i), 2, dotInner);
    }

    // Y axis range labels.
    _drawText(
      canvas,
      '${yMax.round()}',
      Offset(0, chartRect.top - 6),
      textAlign: TextAlign.left,
    );
    _drawText(
      canvas,
      '${yMin.round()}',
      Offset(0, chartRect.bottom - 8),
      textAlign: TextAlign.left,
    );

    // X axis: count from oldest to newest.
    _drawText(
      canvas,
      '$n ago',
      Offset(chartRect.left - 4, chartRect.bottom + 4),
      textAlign: TextAlign.left,
    );
    _drawText(
      canvas,
      'now',
      Offset(chartRect.right - 22, chartRect.bottom + 4),
      textAlign: TextAlign.left,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required TextAlign textAlign,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
    )..layout(maxWidth: 60);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.line != line;
}

/// Small ring chart showing avg period duration as a portion of the typical
/// 3–7 day band (so 3 days reads as "short", 7+ as "long").
class PeriodDurationRing extends StatelessWidget {
  const PeriodDurationRing({super.key, required this.average, this.size = 88});

  final double? average;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The number and "days" must fit inside, so the ring grows with the text.
    final side =
        size * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.2);
    return SizedBox.square(
      dimension: side,
      child: CustomPaint(
        painter: _RingPainter(
          average: average,
          line: theme.colorScheme.primary,
          track: theme.colorScheme.primary.withValues(alpha: 0.15),
          band: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                average == null ? '—' : average!.toStringAsFixed(1),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'days',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.average,
    required this.line,
    required this.track,
    required this.band,
  });

  final double? average;
  final Color line;
  final Color track;
  final Color band;

  static const _maxDays = 10.0; // visual scale

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 6;
    final stroke = 8.0;

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, trackPaint);

    // Highlight the typical 3–7 day band as a subtle arc behind the value.
    final bandStart = (3 / _maxDays);
    final bandEnd = (7 / _maxDays);
    final bandPaint = Paint()
      ..color = band
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2 + 2 * math.pi * bandStart,
      2 * math.pi * (bandEnd - bandStart),
      false,
      bandPaint,
    );

    if (average != null) {
      final pct = (average!.clamp(0, _maxDays)) / _maxDays;
      final valuePaint = Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * pct,
        false,
        valuePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.average != average || oldDelegate.line != line;
}
