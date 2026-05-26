import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../widgets/flow_safe_illustration.dart';
import 'flow_safe_tokens.dart';
import 'providers.dart';
import 'router.dart' as app_router;
import 'theme.dart' as app_theme;

class PrivateCycleApp extends ConsumerWidget {
  const PrivateCycleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);

    final lightTheme = app_theme.PrivateCycleTheme.light();
    final darkTheme = app_theme.PrivateCycleTheme.dark();

    return settings.when(
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.system,
        home: const _SplashScreen(),
      ),
      error: (error, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(Insets.xxl),
              child: Text(
                'Could not start FlowSafe.\n$error',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
      data: (_) {
        final router = ref.watch(app_router.routerProvider);
        return MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.system,
          routerConfig: router,
        );
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlowSafeIllustrationView(
              FlowSafeIllustration.welcome,
              size: 120,
            ),
            const SizedBox(height: Insets.lg),
            Text(AppConstants.appName, style: theme.textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}
