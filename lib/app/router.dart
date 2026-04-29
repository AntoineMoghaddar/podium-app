import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Screens
import '../features/splash/splash_screen.dart';
import '../features/splash/thinking_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/system_login_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/auth/system_ready_screen.dart';
import '../features/home/home_screen.dart';
import '../features/hq/hq_screen.dart';
import '../features/race/track_selection_screen.dart';
import '../features/race/qualifying_screen.dart';
import '../features/race/live_race_screen.dart';
import '../features/race/race_performance_screen.dart';
import '../features/telemetry/telemetry_list_screen.dart';
import '../features/telemetry/telemetry_detail_screen.dart';
import '../features/flags/flag_alert_screen.dart';
import '../features/mail/mail_inbox_screen.dart';
import '../features/mail/mail_detail_screen.dart';
import '../features/achievements/achievements_screen.dart';
import '../features/team/team_screen.dart';
import '../features/team/hire_intro_screen.dart';
import '../features/team/hire_questionnaire_screen.dart';
import '../features/team/hire_results_screen.dart';
import '../features/settings/personal_settings_screen.dart';
import '../features/settings/system_settings_screen.dart';
import '../features/settings/subscription_screen.dart';

// Providers
import '../data/repositories/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isAuth = ref.read(authProvider) != null;
      final loc = state.matchedLocation;

      // Allow these routes without auth
      const publicRoutes = ['/splash', '/welcome', '/sign-in', '/sign-up'];
      if (publicRoutes.contains(loc)) return null;

      // Profile setup requires auth but is allowed before profile is complete
      if (loc == '/profile-setup') {
        return isAuth ? null : '/welcome';
      }

      // Redirect unauthenticated users
      if (!isAuth) return '/welcome';

      return null;
    },
    routes: [
      // ── Splash / Boot ──
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/splash/thinking',
        builder: (_, __) => const ThinkingScreen(),
      ),

      // ── Auth ──
      GoRoute(
        path: '/welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (_, __) => const SystemLoginScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (_, __) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (_, __) => const SystemReadyScreen(),
      ),
      // Keep old routes as aliases for compatibility
      GoRoute(
        path: '/system-login',
        redirect: (_, __) => '/sign-in',
      ),
      GoRoute(
        path: '/system-ready',
        redirect: (_, __) => '/profile-setup',
      ),

      // ── Home ──
      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeScreen(),
      ),

      // ── HQ ──
      GoRoute(
        path: '/hq',
        builder: (_, __) => const HqScreen(),
      ),

      // ── Race ──
      GoRoute(
        path: '/race/tracks',
        builder: (_, __) => const TrackSelectionScreen(),
      ),
      GoRoute(
        path: '/race/qualifying',
        builder: (_, __) => const QualifyingScreen(),
      ),
      GoRoute(
        path: '/race/live',
        builder: (_, __) => const LiveRaceScreen(),
      ),
      GoRoute(
        path: '/race/performance',
        builder: (_, __) => const RacePerformanceScreen(),
      ),

      // ── Telemetry ──
      GoRoute(
        path: '/telemetry/sessions',
        builder: (_, __) => const TelemetryListScreen(),
      ),
      GoRoute(
        path: '/telemetry/detail/:sessionId/:metric',
        builder: (_, state) => TelemetryDetailScreen(
          sessionId: state.pathParameters['sessionId']!,
          metric: state.pathParameters['metric']!,
        ),
      ),

      // ── Flags ──
      GoRoute(
        path: '/flags/:flagType',
        builder: (_, state) => FlagAlertScreen(
          flagTypeStr: state.pathParameters['flagType']!,
        ),
      ),

      // ── Mail ──
      GoRoute(
        path: '/mail',
        builder: (_, __) => const MailInboxScreen(),
      ),
      GoRoute(
        path: '/mail/:id',
        builder: (_, state) => MailDetailScreen(
          messageId: state.pathParameters['id']!,
        ),
      ),

      // ── Achievements ──
      GoRoute(
        path: '/achievements',
        builder: (_, __) => const AchievementsScreen(),
      ),

      // ── Team ──
      GoRoute(
        path: '/team',
        builder: (_, __) => const TeamScreen(),
      ),
      GoRoute(
        path: '/team/hire/intro',
        builder: (_, __) => const HireIntroScreen(),
      ),
      GoRoute(
        path: '/team/hire/questionnaire',
        builder: (_, __) => const HireQuestionnaireScreen(),
      ),
      GoRoute(
        path: '/team/hire/results',
        builder: (_, __) => const HireResultsScreen(),
      ),

      // ── Settings ──
      GoRoute(
        path: '/settings/personal',
        builder: (_, __) => const PersonalSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/system',
        builder: (_, __) => const SystemSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/subscription',
        builder: (_, __) => const SubscriptionScreen(),
      ),
    ],
  );
});
