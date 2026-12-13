import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/views/auth_view.dart';
import '../../features/library/views/band_detail_view.dart';
import '../../features/library/views/library_view.dart';
import '../../features/library/views/player_detail_view.dart';
import '../../features/library/views/song_detail_view.dart';
import '../../features/library/views/song_editor_view.dart';
import '../../features/log/views/log_view.dart';
import '../../features/queue/views/queue_view.dart';
import '../../features/studio/views/studio_view.dart';
import '../state/spirals_store.dart';
import '../theme/spirals_theme.dart';
import 'adaptive_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createSpiralsRouter(SpiralsStore store) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/queue',
    refreshListenable: store,
    redirect: (context, state) {
      if (store.isBootstrapping) return null;
      final onAuth = state.matchedLocation == '/auth';
      if (!store.isSignedIn) {
        return onAuth ? null : '/auth';
      }
      if (onAuth) return '/queue';
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        builder: (context, state) => AuthView(store: store),
      ),
      GoRoute(
        path: '/library/add-song',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => SongEditorView(store: store),
      ),
      GoRoute(
        path: '/library/edit-song/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => SongEditorView(
          store: store,
          existingSongId: state.pathParameters['id'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          if (store.isBootstrapping) {
            return const Scaffold(
              backgroundColor: SpiralsColors.canvas,
              body: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: SpiralsColors.accent,
                ),
              ),
            );
          }
          return AdaptiveShell(
            navigationShell: navigationShell,
            store: store,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/queue',
                builder: (context, state) => QueueView(store: store),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => LibraryView(store: store),
                routes: [
                  GoRoute(
                    path: 'song/:id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => SongDetailView(
                      store: store,
                      songId: state.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'band/:id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => BandDetailView(
                      store: store,
                      bandId: state.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'player/:id',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => PlayerDetailView(
                      store: store,
                      playerId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/studio',
                builder: (context, state) => StudioView(store: store),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/log',
                builder: (context, state) => LogView(store: store),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
