// lib/app_router.dart
// NYIKA SOCIAL — Router indépendant : Network + Chat + Calls.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nyika_social/nav.dart';

import 'package:nyika_social/auth/auth_controller.dart';
import 'package:nyika_social/supabase/supabase_config.dart';

import 'package:nyika_social/presentation/common/nyika_social_shell.dart';
import 'package:nyika_social/presentation/network/network_pro_home.dart';
import 'package:nyika_social/presentation/network/messages/conversations_list.dart';
import 'package:nyika_social/presentation/chat/chat_list_page.dart';
import 'package:nyika_social/presentation/chat/chat_screen.dart' as ThixChat;
import 'package:nyika_social/models/chat/chat_conversation.dart';

import 'package:nyika_social/presentation/auth/login_page.dart';

import 'package:nyika_social/presentation/chat/call/call_page.dart';
import 'package:nyika_social/presentation/chat/call/incoming_call_page.dart';
import 'package:nyika_social/presentation/chat/call/call_history_page.dart';
import 'package:nyika_social/models/chat/call_invite.dart';

class AppRouter {
  static GoRouter create({
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    // Le backend est initialisé dans main() AVANT runApp.
    // S'il a échoué (clés manquantes), on désactive la garde d'auth
    // pour éviter toute exception dans le redirect.
    final bool authReady = SupabaseConfig.isInitialized;

    return GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: AppRoutes.network,
      refreshListenable: authReady ? AuthController.instance : null,

      redirect: (context, state) {
        final location = state.matchedLocation;

        if (location == '/') return AppRoutes.network;
        if (!authReady) return null;

        final loggedIn = AuthController.instance.isAuthenticated;
        final goingToLogin = location == AppRoutes.login;

        if (!loggedIn && !goingToLogin) return AppRoutes.login;
        if (loggedIn && goingToLogin) return AppRoutes.network;
        return null;
      },

      errorBuilder: (context, state) => Scaffold(
        backgroundColor: const Color(0xFF0B1F36),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'NYIKA SOCIAL',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Page introuvable : ${state.matchedLocation}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.network),
                child: const Text('Retour au réseau'),
              ),
            ],
          ),
        ),
      ),

      routes: [
        GoRoute(
          path: '/',
          redirect: (_, __) => AppRoutes.network,
        ),

        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (_, __) => const LoginPage(),
        ),

        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return NyikaSocialShell(
              navigationShell: navigationShell,
            );
          },
          branches: [
            // ONGLET 1 : NETWORK
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.network,
                  name: 'network',
                  builder: (_, __) => const NetworkProHome(),
                  routes: [
                    GoRoute(
                      path: 'messages',
                      name: 'networkMessages',
                      builder: (_, __) => const ConversationsList(),
                    ),
                  ],
                ),
              ],
            ),

            // ONGLET 2 : CHAT
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.chat,
                  name: 'chat',
                  builder: (_, __) => const ChatListPage(),
                  routes: [
                    GoRoute(
                      path: ':conversationId',
                      name: 'chatConversation',
                      builder: (_, state) {
                        final id = state.pathParameters['conversationId']!;
                        final conversation =
                            state.extra as ChatConversation? ??
                            ChatConversation(
                              id: id,
                              isGroup: false,
                              participantIds: [],
                              updatedAt: DateTime.now(),
                            );

                        return ThixChat.ChatScreen(
                          conversationId: id,
                          conversation: conversation,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        // APPELS
        GoRoute(
          path: AppRoutes.callIncoming,
          name: AppRoutes.callIncomingName,
          builder: (_, state) => IncomingCallPage(
            invite: state.extra as CallInvite,
          ),
        ),

        GoRoute(
          path: AppRoutes.callOngoing,
          name: AppRoutes.callOngoingName,
          builder: (_, __) => const CallPage(),
        ),

        GoRoute(
          path: AppRoutes.callHistory,
          name: AppRoutes.callHistoryName,
          builder: (_, __) => const CallHistoryPage(),
        ),
      ],
    );
  }
}
