import 'dart:math' as math;
import 'package:flow_safe/app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double ratio(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final entry in {
    'light': PrivateCycleTheme.light(),
    'dark': PrivateCycleTheme.dark(),
  }.entries) {
    final s = entry.value.colorScheme;
    test('${entry.key}: main text pairs reach 4.5:1', () {
      final pairs = {
        'onSurface/surface': (s.onSurface, s.surface),
        'onSurfaceVariant/surface': (s.onSurfaceVariant, s.surface),
        'onPrimary/primary': (s.onPrimary, s.primary),
        'onError/error': (s.onError, s.error),
        'error/surface': (s.error, s.surface),
        'primary/surface': (s.primary, s.surface),
      };
      final low = <String>[];
      pairs.forEach((name, p) {
        final r = ratio(p.$1, p.$2);
        if (r < 4.5) low.add('$name ${r.toStringAsFixed(2)}');
      });
      expect(low, isEmpty);
    });
  }
}
