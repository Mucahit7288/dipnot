import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/screens/alarm_ringing_screen.dart';
import '../../presentation/screens/auth_screen.dart';
import '../../presentation/screens/kvkk_screen.dart';
import '../../presentation/screens/library_screen.dart';
import '../../presentation/screens/note_detail_screen.dart';
import '../../presentation/screens/settings_screen.dart';
import '../../presentation/screens/source_detail_screen.dart';
import '../../presentation/screens/today_screen.dart';
import '../../presentation/shell/app_shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/today',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: 'source/:sourceId',
                    builder: (context, state) => SourceDetailScreen(
                      sourceId: state.pathParameters['sourceId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/note/:noteId',
        builder: (context, state) => NoteDetailScreen(
          noteId: state.pathParameters['noteId']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/kvkk',
        builder: (context, state) => const KvkkScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/alarm/:taskId',
        builder: (context, state) => AlarmRingingScreen(
          taskId: state.pathParameters['taskId']!,
        ),
      ),
    ],
  );
});
