// app_router.dart — Selfex navigation
// PRD.md §5: Core User Flows

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_screen.dart';
import '../../features/camera/presentation/camera_screen.dart';
import '../../features/timeline/presentation/timeline_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/timeline/presentation/memory_detail_screen.dart';
import '../../features/auth/data/auth_repository_impl.dart';

// Named routes
abstract class AppRoutes {
  static const splash = '/';
  static const auth = '/auth';
  static const camera = '/camera';
  static const timeline = '/timeline';
  static const search = '/search';
  static const settings = '/settings';
  static const memoryDetail = '/memory/:id';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final isLoggedIn = authRepo.currentUser != null;
      final isGoingToAuth = state.matchedLocation == AppRoutes.auth;

      if (!isLoggedIn && !isGoingToAuth) {
        return AppRoutes.auth;
      }
      if (isLoggedIn && isGoingToAuth) {
        return AppRoutes.camera;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        redirect: (context, state) => AppRoutes.camera,
      ),
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const AuthScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.camera,
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const CameraScreen(),
        ),
        routes: [
          GoRoute(
            path: 'timeline',
            pageBuilder: (context, state) => _slideUpTransition(
              state,
              const TimelineScreen(),
            ),
          ),
          GoRoute(
            path: 'search',
            pageBuilder: (context, state) => _fadeTransition(
              state,
              const SearchScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => _fadeTransition(
          state,
          const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/memory/:id',
        pageBuilder: (context, state) {
          final memoryId = state.pathParameters['id']!;
          return _heroTransition(state, MemoryDetailScreen(memoryId: memoryId));
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF0D0F12),
      body: Center(
        child: Text(
          'Page not found: ${state.error}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
    ),
  );
});

CustomTransitionPage<void> _fadeTransition(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOut,
        ),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        ),
      );
    },
    transitionDuration: const Duration(milliseconds: 300),
  );
}

CustomTransitionPage<void> _slideUpTransition(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        )),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 350),
  );
}

CustomTransitionPage<void> _heroTransition(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 250),
  );
}
