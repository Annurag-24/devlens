import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/shell/presentation/shell_screen.dart';
import '../../features/overview/presentation/overview_screen.dart';
import '../../features/welcome/presentation/welcome_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/devices/presentation/devices_screen.dart';
import '../../features/network/presentation/network_screen.dart';
import '../../features/logs/presentation/logs_screen.dart';
import '../../features/database/presentation/database_screen.dart';
import '../../features/performance/presentation/performance_screen.dart';
import '../../features/timeline/presentation/timeline_screen.dart';
import '../../features/sessions/presentation/sessions_screen.dart';
import '../../features/plugins/presentation/plugins_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../settings/settings_provider.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.overview,
    redirect: (context, state) {
      final settings = ref.read(settingsProvider);
      final onboardingDone = settings.onboardingCompleted;
      final goingToOnboarding = state.matchedLocation == AppRoutes.onboarding;

      if (!onboardingDone && !goingToOnboarding) {
        return AppRoutes.onboarding;
      }
      if (onboardingDone && goingToOnboarding) {
        return AppRoutes.overview;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => ShellScreen(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.overview,
            builder: (context, state) => const OverviewScreen(),
          ),
          GoRoute(
            path: AppRoutes.welcome,
            builder: (context, state) => const WelcomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.devices,
            builder: (context, state) => const DevicesScreen(),
          ),
          GoRoute(
            path: AppRoutes.network,
            builder: (context, state) => const NetworkScreen(),
          ),
          GoRoute(
            path: AppRoutes.logs,
            builder: (context, state) => const LogsScreen(),
          ),
          GoRoute(
            path: AppRoutes.database,
            builder: (context, state) => const DatabaseScreen(),
          ),
          GoRoute(
            path: AppRoutes.performance,
            builder: (context, state) => const PerformanceScreen(),
          ),
          GoRoute(
            path: AppRoutes.timeline,
            builder: (context, state) => const TimelineScreen(),
          ),
          GoRoute(
            path: AppRoutes.sessions,
            builder: (context, state) => const SessionsScreen(),
          ),
          GoRoute(
            path: AppRoutes.plugins,
            builder: (context, state) => const PluginsScreen(),
          ),
          GoRoute(
            path: AppRoutes.search,
            builder: (context, state) => const SearchScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
});
