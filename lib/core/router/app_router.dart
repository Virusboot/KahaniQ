import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/onboarding_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/character/character_detail_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/chat/chats_list_screen.dart';
import '../../features/creator/creator_profile_screen.dart';
import '../../features/creator/creator_studio_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/settings_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/store/store_screen.dart';
import '../../features/story/story_detail_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (context, state) => const SearchScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/chats',
              builder: (context, state) => const ChatsListScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/store',
              builder: (context, state) => const StoreScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/story/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => StoryDetailScreen(
        storyId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/character/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => CharacterDetailScreen(
        characterId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/chat/:storyId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => ChatScreen(
        storyId: state.pathParameters['storyId']!,
      ),
    ),
    GoRoute(
      path: '/profile',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/creator/:id',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => CreatorProfileScreen(
        creatorId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/creator-studio',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CreatorStudioScreen(),
    ),
  ],
);
