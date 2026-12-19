// Renders the app icon set. Run:  flutter test tool/brand/generate_icons_test.dart
// Output goes straight into the Android and iOS resource folders and into
// docs/store-assets/.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'brand.dart';

Future<ui.Image> _icon(int px, {double k = 1, double corner = 0}) =>
    render(px, px, (c, s) => paintIcon(c, s.width, k: k, corner: corner));

void main() {
  test('icons', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const res = 'android/app/src/main/res';

    // Android legacy launcher icons (rounded square).
    const legacy = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final e in legacy.entries) {
      await savePng(
        await _icon(e.value, k: 0.9, corner: 0.2),
        '$res/mipmap-${e.key}/ic_launcher.png',
        alpha: true,
      );
    }
    // Adaptive layers: 108 dp canvas, mark kept inside the 66 dp safe zone.
    const adaptive = {
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    };
    for (final e in adaptive.entries) {
      final px = e.value;
      await savePng(
        await render(px, px, (c, s) => paintIconMark(c, s.width, k: 0.80)),
        '$res/mipmap-${e.key}/ic_launcher_foreground.png',
        alpha: true,
      );
      await savePng(
        await render(px, px, (c, s) => paintIconBackground(c, s.width)),
        '$res/mipmap-${e.key}/ic_launcher_background.png',
      );
      await savePng(
        await render(
          px,
          px,
          (c, s) => paintIconMark(c, s.width, k: 0.80, mono: true),
        ),
        '$res/mipmap-${e.key}/ic_launcher_monochrome.png',
        alpha: true,
      );
    }
    final xml = Directory('$res/mipmap-anydpi-v26')
      ..createSync(recursive: true);
    File('${xml.path}/ic_launcher.xml').writeAsStringSync(
      '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''',
    );

    // iOS: every size listed in Contents.json, fully opaque, square corners.
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents =
        jsonDecode(File('$ios/Contents.json').readAsStringSync())
            as Map<String, dynamic>;
    final done = <String>{};
    for (final img in contents['images'] as List) {
      final name = img['filename'] as String?;
      if (name == null || !done.add(name)) continue;
      final size = double.parse((img['size'] as String).split('x').first);
      final scale = int.parse((img['scale'] as String).replaceAll('x', ''));
      final px = (size * scale).round();
      await savePng(await _icon(px), '$ios/$name');
    }

    // Store listing icons.
    await savePng(await _icon(512), 'docs/store-assets/play-icon-512.png');
    await savePng(
      await _icon(1024),
      'docs/store-assets/app-store-icon-1024.png',
    );
    await savePng(
      await _icon(1024, k: 1, corner: 0.2237),
      'docs/store-assets/icon-preview-rounded.png',
      alpha: true,
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
