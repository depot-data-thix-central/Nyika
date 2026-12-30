import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'nav.dart';
import 'presentation/common/nyika_social_shell.dart';

// NETWORK
import 'presentation/network/network_pro_home.dart';
import 'presentation/network/search_network_page.dart';
import 'presentation/network/notifications/notifications_page.dart';
import 'presentation/network/messages/conversations_list.dart';
import 'presentation/network/connections_list_page.dart';
import 'presentation/network/profile_page.dart';
import 'presentation/network/profile_settings_page.dart';
import 'presentation/network/blocked_users_page.dart';
import 'presentation/network/discover_tab.dart';
import 'presentation/network/communities_list_page.dart';
import 'presentation/network/create_community_page.dart';
import 'presentation/network/community_detail_page.dart';
import 'presentation/network/story_viewer_screen.dart';
import 'presentation/network/comments_page.dart';
import 'presentation/network/post_detail_page.dart';
import 'presentation/network/followers_list_page.dart';
import 'presentation/network/following_list_page.dart';

// CHAT
import 'presentation/chat/chat_list_page.dart';
import 'presentation/chat/chat_screen.dart' as thix_chat;
import 'presentation/chat/new_conversation_page.dart';
import 'presentation/chat/screens/group_create_page.dart';
import 'presentation/chat/screens/group_info_page.dart';
import 'presentation/chat/screens/group_settings_page.dart';
import 'presentation/chat/profile/chat_profile_page.dart';
import 'presentation/chat/settings/chat_settings_page.dart';
import 'presentation/chat/escalation/screens/escalate_conversation_page.dart';
import 'presentation/chat/escalation/screens/handle_escalation_page.dart';
import 'presentation/chat/escalation/screens/escalation_history_page.dart';
import 'presentation/chat/escalation/screens/escalation_dashboard_page.dart';
import 'presentation/chat/escalation/screens/received_escalations_page.dart';

// CALLS
import 'presentation/chat/call/call_page.dart';
import 'presentation/chat/call/incoming_call_page.dart';
import 'presentation/chat/call/call_history_page.dart';
import 'models/chat/call_invite.dart';

class AppRouter {
  static GoRouter create({
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    return GoRouter(
      navigatorKey: navigatorKey ?? rootNavigatorKey,
      initialLocation: AppRoutes.network,
      routes: [
        GoRoute(
          path: '/',
          redirect: (_, __) => AppRoutes.network,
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
                  pageBuilder: (_, __) => const NoTransitionPage(
                    child: NetworkProHome(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'search',
                      name: 'networkSearch',
                      builder: (_, __) => const SearchNetworkPage(),
                    ),
                    GoRoute(
                      path: 'notifications',
                      name: 'networkNotifications',
                      builder: (_, __) => const NotificationsPage(),
                    ),
                    GoRoute(
                      path: 'messages',
                      name: 'networkMessages',
                      builder: (_, __) => const ConversationsList(),
                    ),
                    GoRoute(
                      path: 'connections',
                      name: 'networkConnections',
                      builder: (_, __) => const ConnectionsListPage(),
                    ),
                    GoRoute(
                      path: 'connections',
                      name: 'connections',
                      builder: (_, __) => const ConnectionsListPage(),
                    ),
                    GoRoute(
                      path: 'profile-settings',
                      name: 'networkProfileSettings',
                      builder: (_, __) => const ProfileSettingsPage(),
                    ),
                    GoRoute(
                      path: 'blocked',
                      name: 'networkBlockedUsers',
                      builder: (_, __) => const BlockedUsersPage(),
                    ),
                    GoRoute(
                      path: 'discover',
                      name: 'networkDiscover',
                      builder: (_, __) => const DiscoverTab(),
                    ),
                    GoRoute(
                      path: 'communities',
                      name: 'networkCommunities',
                      builder: (_, __) => const CommunitiesListPage(),
                    ),
                    GoRoute(
                      path: 'community/create',
                      name: 'networkCommunityCreate',
                      builder: (_, __) => const CreateCommunityPage(),
                    ),
                    GoRoute(
                      path: 'community/:communityId',
                      name: 'networkCommunityDetail',
                      builder: (context, state) => CommunityDetailPage(
                        state.pathParameters['communityId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'story/:storyId',
                      name: 'networkStoryViewer',
                      builder: (context, state) => StoryViewerScreen(
                        state.pathParameters['storyId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'comments/:postId',
                      name: 'networkComments',
                      builder: (context, state) => CommentsPage(
                        state.pathParameters['postId']!,
                        currentProfileId: '',
                      ),
                    ),
                    GoRoute(
                      path: 'post/:postId',
                      name: 'networkPostDetail',
                      builder: (context, state) => PostDetailPage(
                        state.pathParameters['postId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'profile/:userId',
                      name: 'networkProfile',
                      builder: (context, state) => ProfilePage(
                        state.pathParameters['userId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'followers/:uid',
                      name: 'networkFollowers',
                      builder: (context, state) => FollowersListPage(
                        userId: state.pathParameters['uid']!,
                      ),
                    ),
                    GoRoute(
                      path: 'following/:uid',
                      name: 'networkFollowing',
                      builder: (context, state) => FollowingListPage(
                        userId: state.pathParameters['uid']!,
                      ),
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
                  pageBuilder: (_, __) => const NoTransitionPage(
                    child: ChatListPage(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'new',
                      name: 'chat_new',
                      builder: (_, __) => const NewConversationPage(),
                    ),
                    GoRoute(
                      path: 'group/create',
                      name: 'group_create',
                      builder: (_, __) => const GroupCreatePage(),
                    ),
                    GoRoute(
                      path: 'group/:groupId/info',
                      name: 'group_info',
                      builder: (context, state) => GroupInfoPage(
                        state.pathParameters['groupId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'group/:groupId/settings',
                      name: 'group_settings',
                      builder: (context, state) => GroupSettingsPage(
                        state.pathParameters['groupId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'profile/:userId',
                      name: 'chatProfile',
                      builder: (context, state) => ChatProfilePage(
                        state.pathParameters['userId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'settings',
                      name: 'chatSettings',
                      builder: (_, __) => const ChatSettingsPage(),
                    ),
                    GoRoute(
                      path: 'settings',
                      name: 'chat_settings',
                      builder: (_, __) => const ChatSettingsPage(),
                    ),
                    GoRoute(
                      path: 'escalate/:conversationId',
                      name: 'chatEscalate',
                      builder: (context, state) => EscalateConversationPage(
                        state.pathParameters['conversationId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'escalation/handle/:escalationId',
                      name: 'chatEscalationHandle',
                      builder: (context, state) => HandleEscalationPage(
                        state.pathParameters['escalationId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'escalation/history/:conversationId',
                      name: 'chatEscalationHistory',
                      builder: (context, state) => EscalationHistoryPage(
                        state.pathParameters['conversationId']!,
                      ),
                    ),
                    GoRoute(
                      path: 'escalation/received',
                      name: 'chatEscalationReceived',
                      builder: (_, __) => const ReceivedEscalationsPage(),
                    ),
                    GoRoute(
                      path: 'escalation/dashboard',
                      name: 'chatEscalationDashboard',
                      builder: (context, state) => EscalationDashboardPage(
                        agentId: state.uri.queryParameters['agentId'] ?? '',
                        agentLevel: state.uri.queryParameters['agentLevel'] ?? '',
                      ),
                    ),
                    GoRoute(
                      path: ':conversationId',
                      name: 'chat_conversation',
                      builder: (context, state) => thix_chat.ChatScreen(
                        state.pathParameters['conversationId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        GoRoute(
          path: '/call/incoming',
          name: AppRoutes.callIncomingName,
          builder: (context, state) => IncomingCallPage(
            invite: state.extra as CallInvite,
          ),
        ),
        GoRoute(
          path: '/call/ongoing',
          name: AppRoutes.callOngoingName,
          builder: (_, __) => const CallPage(),
        ),
        GoRoute(
          path: '/call/history',
          name: AppRoutes.callHistoryName,
          builder: (_, __) => const CallHistoryPage(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text('Page introuvable : ${state.matchedLocation}'),
        ),
      ),
    );
  }
}
