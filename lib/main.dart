import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Privacy-first rule:
  // No Firebase, no analytics, no automatic crash reporting,
  // no backend initialization, and no remote push setup.
  _registerBundledFontLicense();
  runApp(const ProviderScope(child: PrivateCycleApp()));
}

/// Bundled fonts are not pub packages, so their OFL license must be added to
/// the license page by hand.
void _registerBundledFontLicense() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/dm_sans/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['DM Sans'], text);
  });
}
