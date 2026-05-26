import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Privacy-first rule:
  // No Firebase, no analytics, no automatic crash reporting,
  // no backend initialization, and no remote push setup.
  runApp(const ProviderScope(child: PrivateCycleApp()));
}
