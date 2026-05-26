import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import 'router.dart' as app_router;
import 'theme.dart' as app_theme;

class PrivateCycleApp extends StatelessWidget {
  const PrivateCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: app_theme.PrivateCycleTheme.light(),
      darkTheme: app_theme.PrivateCycleTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: app_router.appRouter,
    );
  }
}