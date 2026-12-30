import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'nav.dart';
import 'presentation/common/nyika_social_shell.dart';
import 'presentation/network/network_pro_home.dart';
import 'presentation/chat/chat_list_page.dart';
import 'presentation/chat/call/call_page.dart';
import 'presentation/chat/call/call_history_page.dart';

class AppRouter {
  static GoRouter create({
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    return GoRouter(
      navigatorKey: navigatorKey ?? rootNavigatorKey,
      initialLocation: AppRoutes.network,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return NyikaSocialShell(
              navigationShell: navigationShell,
            );
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.network,
                  name: 'network',
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(
                    child: NetworkProHome(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.chat,
                  name: 'chat',
                  pageBuilder: (context, state) =>
                      const NoTransitionPage(
                    child: ChatListPage(),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.callOngoing,
          name: AppRoutes.callOngoingName,
          builder: (context, state) => const CallPage(),
        ),
        GoRoute(
          path: AppRoutes.callHistory,
          name: AppRoutes.callHistoryName,
          builder: (context, state) => const CallHistoryPage(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text(
            'Page introuvable : ${state.matchedLocation}',
          ),
        ),
      ),
    );
  }
}
