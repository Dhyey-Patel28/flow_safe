import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/app_lock/presentation/app_lock_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/calendar/presentation/history_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/my_data/presentation/appointment_summary_screen.dart';
import '../features/calendar/presentation/log_range_screen.dart';
import '../features/settings/presentation/reminder_screen.dart';
import '../features/my_data/presentation/privacy_policy_screen.dart';
import '../features/my_data/presentation/backup_password_screen.dart';
import '../features/my_data/presentation/delete_data_screen.dart';
import '../features/my_data/presentation/export_screen.dart';
import '../features/my_data/presentation/import_screen.dart';
import '../features/my_data/presentation/my_data_screen.dart';
import '../features/my_data/presentation/privacy_check_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/privacy_promise_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/today/presentation/today_screen.dart';
import 'flow_safe_tokens.dart';
import 'providers.dart';

/// Riverpod-managed [GoRouter] that redirects to onboarding on first run and
/// applies a gentle fade-through transition between pages.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/today',
    refreshListenable: refresh,
    redirect: (context, state) {
      final settings = ref.read(appSettingsProvider).value;
      final completed = settings?.onboardingCompleted ?? false;
      final loc = state.matchedLocation;
      // Restore is reachable before onboarding so someone who deleted their
      // data, or set up a new phone, can bring a backup back first.
      final inOnboarding =
          loc.startsWith('/onboarding') ||
          loc.startsWith('/privacy-promise') ||
          loc == '/import';

      // No redirect the other way: a restore started from Welcome completes
      // onboarding, and sending /onboarding to /today here would also drop
      // the restore screen pushed on top of it, hiding "Restore complete"
      // and its Undo. Onboarding and that screen navigate on their own.
      if (!completed && !inOnboarding) return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        pageBuilder: _fadePage((_) => const OnboardingScreen()),
      ),
      GoRoute(
        path: '/privacy-promise',
        pageBuilder: _fadePage((_) => const PrivacyPromiseScreen()),
      ),
      ShellRoute(
        builder: (context, state, child) => AppScaffold(child: child),
        routes: [
          GoRoute(
            path: '/today',
            pageBuilder: _fadePage((_) => const TodayScreen()),
          ),
          GoRoute(
            path: '/calendar',
            pageBuilder: _fadePage((_) => const CalendarScreen()),
          ),
          GoRoute(
            path: '/insights',
            pageBuilder: _fadePage((_) => const InsightsScreen()),
          ),
          GoRoute(
            path: '/my-data',
            pageBuilder: _fadePage((_) => const MyDataScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: _fadePage((_) => const SettingsScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/appointment-summary',
        pageBuilder: _fadePage((_) => const AppointmentSummaryScreen()),
      ),
      GoRoute(
        path: '/privacy-policy',
        pageBuilder: _fadePage((_) => const PrivacyPolicyScreen()),
      ),
      GoRoute(
        path: '/history',
        pageBuilder: _fadePage((_) => const HistoryScreen()),
      ),
      GoRoute(
        path: '/log-range',
        pageBuilder: _fadePage((_) => const LogRangeScreen()),
      ),
      GoRoute(
        path: '/reminder',
        pageBuilder: _fadePage((_) => const ReminderScreen()),
      ),
      GoRoute(
        path: '/app-lock',
        pageBuilder: _fadePage((_) => const AppLockScreen()),
      ),
      GoRoute(
        path: '/export',
        pageBuilder: _fadePage((_) => const ExportScreen()),
      ),
      GoRoute(
        path: '/export/backup',
        pageBuilder: _fadePage((_) => const BackupPasswordScreen()),
      ),
      GoRoute(
        path: '/import',
        pageBuilder: (context, state) => _fadePage(
          (_) => ImportScreen(
            fromWelcome: state.uri.queryParameters['from'] == 'welcome',
          ),
        )(context, state),
      ),
      GoRoute(
        path: '/privacy-check',
        pageBuilder: _fadePage((_) => const PrivacyCheckScreen()),
      ),
      GoRoute(
        path: '/delete-data',
        pageBuilder: _fadePage((_) => const DeleteDataScreen()),
      ),
    ],
  );
});

/// Bridges the [appSettingsProvider] stream into a [Listenable] so go_router
/// re-runs `redirect` whenever settings change (e.g. after onboarding).
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    _sub = ref.listen<dynamic>(
      appSettingsProvider,
      (_, _) => notifyListeners(),
    );
  }

  late final ProviderSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

GoRouterPageBuilder _fadePage(WidgetBuilder builder) {
  return (context, state) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: builder(context),
      transitionDuration: Motion.base,
      reverseTransitionDuration: Motion.fast,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final disable = MediaQuery.disableAnimationsOf(context);
        if (disable) return child;
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Motion.gentle),
          child: child,
        );
      },
    );
  };
}

class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.child});

  final Widget child;

  int _currentIndex(String location) {
    if (location.startsWith('/calendar')) return 1;
    if (location.startsWith('/insights')) return 2;
    if (location.startsWith('/my-data')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();

    return Scaffold(
      body: SizedBox.expand(child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex(location),
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              context.go('/today');
              break;
            case 1:
              context.go('/calendar');
              break;
            case 2:
              context.go('/insights');
              break;
            case 3:
              context.go('/my-data');
              break;
            case 4:
              context.go('/settings');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            selectedIcon: Icon(Icons.show_chart_rounded),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield_rounded),
            label: 'My Data',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
