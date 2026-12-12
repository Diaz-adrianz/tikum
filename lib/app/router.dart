import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tikum/app/shell.dart';
import 'package:tikum/features/auth/presentation/login_screen.dart';
import 'package:tikum/features/auth/presentation/onboarding_screen.dart';
import 'package:tikum/features/auth/presentation/splash_screen.dart';
import 'package:tikum/features/auth/providers/auth_providers.dart';
import 'package:tikum/features/calendar/presentation/calendar_screen.dart';
import 'package:tikum/features/events/presentation/event_detail_screen.dart';
import 'package:tikum/features/events/presentation/event_form_screen.dart';
import 'package:tikum/features/explore/presentation/explore_screen.dart';
import 'package:tikum/features/map/presentation/map_screen.dart';
import 'package:tikum/features/profile/presentation/profile_form_screen.dart';
import 'package:tikum/features/profile/presentation/profile_screen.dart';
import 'package:tikum/features/profile/providers/profile_providers.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const calendar = '/calendar';
  static const map = '/map';
  static const explore = '/explore';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const eventNew = '/events/new';
  static const eventDetail = '/events/:id';
  static String eventEdit(String id) => '/events/$id/edit';
  static String event(String id) => '/events/$id';
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref
    ..listen(authStateProvider, (_, _) => refresh.value++)
    ..listen(myProfileProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == AppRoutes.splash) {
        return null;
      }

      if (ref.read(currentUserProvider) == null) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      final profileState = ref.read(myProfileProvider);
      final profile = profileState.value;
      if (profile == null) {
        // Loading or failed. The current screen owns the retry UI.
        return null;
      }

      if (profile.isComplete) {
        const signedInOnly = {
          AppRoutes.home,
          AppRoutes.login,
          AppRoutes.onboarding,
        };
        return signedInOnly.contains(location) ? AppRoutes.calendar : null;
      }

      return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.calendar,
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.map,
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        builder: (context, state) =>
            const ProfileFormScreen(isOnboarding: false),
      ),
      GoRoute(
        path: AppRoutes.eventNew,
        builder: (context, state) => const EventFormScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.eventDetail}/edit',
        builder: (context, state) =>
            EventFormScreen(eventId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.eventDetail,
        builder: (context, state) =>
            EventDetailScreen(eventId: state.pathParameters['id']!),
      ),
    ],
  );
});
