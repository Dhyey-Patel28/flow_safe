import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../features/app_lock/presentation/app_lock_gate.dart';
import '../widgets/flow_safe_illustration.dart';
import 'flow_safe_tokens.dart';
import 'providers.dart';
import 'router.dart' as app_router;
import 'startup_problem_screen.dart';
import 'theme.dart' as app_theme;

class PrivateCycleApp extends ConsumerWidget {
  const PrivateCycleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(reminderRefreshProvider);

    final lightTheme = app_theme.PrivateCycleTheme.light();
    final darkTheme = app_theme.PrivateCycleTheme.dark();

    return settings.when(
      // Show a problem as soon as one is known, even while retrying.
      skipError: false,
      skipLoadingOnRefresh: false,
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
        themeMode: ThemeMode.system,
        // The same PIN gate sits in front of recovery options.
        builder: (context, child) =>
            AppLockGate(child: child ?? const SizedBox.shrink()),
        home: StartupProblemScreen(
          error: error,
          onRetry: () => ref.invalidate(databaseProvider),
          onRecoveryDone: () => ref.invalidate(databaseProvider),
          onStartFresh: () async {
            // The same recovery mechanism as "Recovery options": every
            // related file is moved aside unchanged, nothing is deleted.
            await ref.read(recoveryServiceProvider).setAside();
            ref.invalidate(databaseProvider);
          },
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
          scrollBehavior: const _CalmScrollBehavior(),
          builder: (context, child) =>
              AppLockGate(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}

/// Android 12+ stretches content when a list is dragged past its end, which
/// warps text. Content stays still instead; scrolling is otherwise the same.
class _CalmScrollBehavior extends MaterialScrollBehavior {
  const _CalmScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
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
