import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/calendar/presentation/calendar_screen.dart';
import '../features/crash_reports/presentation/crash_report_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/my_data/presentation/delete_data_screen.dart';
import '../features/my_data/presentation/export_screen.dart';
import '../features/my_data/presentation/import_screen.dart';
import '../features/my_data/presentation/my_data_screen.dart';
import '../features/my_data/presentation/privacy_check_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/privacy_promise_screen.dart';
import '../features/settings/presentation/app_lock_screen.dart';
import '../features/settings/presentation/local_backup_settings_screen.dart';
import '../features/settings/presentation/notification_settings_screen.dart';
import '../features/settings/presentation/private_session_mode_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/today/presentation/today_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/today',
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/privacy-promise',
      builder: (context, state) => const PrivacyPromiseScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) {
        return AppScaffold(child: child);
      },
      routes: [
        GoRoute(
          path: '/today',
          builder: (context, state) => const TodayScreen(),
        ),
        GoRoute(
          path: '/calendar',
          builder: (context, state) => const CalendarScreen(),
        ),
        GoRoute(
          path: '/insights',
          builder: (context, state) => const InsightsScreen(),
        ),
        GoRoute(
          path: '/my-data',
          builder: (context, state) => const MyDataScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/export',
      builder: (context, state) => const ExportScreen(),
    ),
    GoRoute(
      path: '/import',
      builder: (context, state) => const ImportScreen(),
    ),
    GoRoute(
      path: '/privacy-check',
      builder: (context, state) => const PrivacyCheckScreen(),
    ),
    GoRoute(
      path: '/delete-data',
      builder: (context, state) => const DeleteDataScreen(),
    ),
    GoRoute(
      path: '/app-lock',
      builder: (context, state) => const AppLockScreen(),
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationSettingsScreen(),
    ),
    GoRoute(
      path: '/private-session',
      builder: (context, state) => const PrivateSessionModeScreen(),
    ),
    GoRoute(
      path: '/local-backup',
      builder: (context, state) => const LocalBackupSettingsScreen(),
    ),
    GoRoute(
      path: '/crash-report',
      builder: (context, state) => const CrashReportScreen(),
    ),
  ],
);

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
      // ShellRoute `child` can receive loose constraints; expanding avoids a
      // zero-height body (blank tab) when nested with inner Scaffolds.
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