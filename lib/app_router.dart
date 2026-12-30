// lib/app_router.dart
// NYIKA SOCIAL — Navigation indépendante de THIX HUB

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nyika_social/nav.dart';
import 'package:nyika_social/presentation/common/nyika_social_shell.dart';

import 'package:nyika_social/presentation/network/network_pro_home.dart';
import 'package:nyika_social/presentation/network/messages/conversations_list.dart';

import 'package:nyika_social/presentation/chat/chat_list_page.dart';
import 'package:nyika_social/presentation/chat/chat_screen.dart' as thix_chat;
import 'package:nyika_social/models/chat/chat_conversation.dart';

import 'package:nyika_social/presentation/chat/call/call_page.dart';
import 'package:nyika_social/presentation/chat/call/incoming_call_page.dart';
import 'package:nyika_social/presentation/chat/call/call_history_page.dart';
import 'package:nyika_social/models/chat/call_invite.dart';

class AppRouter {
  AppRouter._();

  static GoRouter create({
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    return GoRouter(
      navigatorKey: navigatorKey ?? rootNavigatorKey,
      initialLocation: '/network',

      redirect: (context, state) {
        if (state.matchedLocation == '/') return '/network';
        return null;
      },

      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('NYIKA SOCIAL')),
        body: Center(
          child: Text(
            'Page introuvable : ${state.matchedLocation}',
            textAlign: TextAlign.center,
          ),
        ),
      ),

      routes: [
        GoRoute(
          path: '/',
          redirect: (_, __) => '/network',
        ),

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
                  path: '/network',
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

            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/chat',
                  name: 'chat',
                  builder: (_, __) => const ChatListPage(),
                  routes: [
                    GoRoute(
                      path: ':conversationId',
                      name: 'chatDetail',
                      builder: (context, state) {
                        final conversation =
                            state.extra as ChatConversation?;

                        if (conversation == null) {
                          return const _MissingConversationPage();
                        }

                        return thix_chat.ChatScreen(
                          conversationId:
                              state.pathParameters['conversationId']!,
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

        GoRoute(
          path: '/call/ongoing',
          name: 'callOngoing',
          builder: (_, __) => const CallPage(),
        ),

        GoRoute(
          path: '/call/incoming',
          name: 'callIncoming',
          builder: (context, state) {
            final invite = state.extra as CallInvite?;

            if (invite == null) {
              return const _MissingCallInvitePage();
            }

            return IncomingCallPage(invite: invite);
          },
        ),

        GoRoute(
          path: '/call/history',
          name: 'callHistory',
          builder: (_, __) => const CallHistoryPage(),
        ),
      ],
    );
  }
}

class _MissingConversationPage extends StatelessWidget {
  const _MissingConversationPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Conversation indisponible. Ouvre-la depuis la liste Chat.'),
      ),
    );
  }
}

class _MissingCallInvitePage extends StatelessWidget {
  const _MissingCallInvitePage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Invitation d’appel indisponible.'),
      ),
    );
  }
}
