// lib/app_router.dart
// ============================================================================
// APP ROUTER — NYIKA SOCIAL (Network + Chat + Calls)
// NetworkProHome = page d'entrée principale, plein écran (pas de shell visible).
// Toutes les routes THIX sont conservées ; les pages non extraites dans Nyika
// (splash, inscriptions, dashboard, settings globaux) sont redirigées.
// ============================================================================

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nyika_social/services/session_snapshot.dart';
import 'package:nyika_social/supabase/supabase_config.dart';
import 'package:nyika_social/auth/auth_controller.dart';
import 'package:nyika_social/nav.dart';

// === AUTH ===
import 'package:nyika_social/presentation/auth/login_page.dart';

// === THIX NETWORK ===
import 'package:nyika_social/presentation/network/network_pro_home.dart';
import 'package:nyika_social/presentation/network/search_network_page.dart';
import 'package:nyika_social/presentation/network/notifications/notifications_page.dart';
import 'package:nyika_social/presentation/network/messages/conversations_list.dart';
import 'package:nyika_social/presentation/network/connections_list_page.dart';
import 'package:nyika_social/presentation/network/community_detail_page.dart';
import 'package:nyika_social/presentation/network/communities_list_page.dart';
import 'package:nyika_social/presentation/network/create_community_page.dart';
import 'package:nyika_social/presentation/network/post_detail_page.dart';
import 'package:nyika_social/presentation/network/profile_page.dart';
import 'package:nyika_social/presentation/network/profile_settings_page.dart';
import 'package:nyika_social/presentation/network/blocked_users_page.dart';
import 'package:nyika_social/presentation/network/discover_tab.dart';
import 'package:nyika_social/presentation/network/story_viewer_screen.dart';
import 'package:nyika_social/presentation/network/comments_page.dart';
import 'package:nyika_social/presentation/network/followers_list_page.dart';
import 'package:nyika_social/presentation/network/following_list_page.dart';

// === THIX CHAT ===
import 'package:nyika_social/models/chat/chat_conversation.dart';
import 'package:nyika_social/presentation/chat/chat_list_page.dart';
import 'package:nyika_social/presentation/chat/chat_screen.dart' as ThixChat;
import 'package:nyika_social/presentation/chat/new_conversation_page.dart';
import 'package:nyika_social/presentation/chat/screens/group_create_page.dart';
import 'package:nyika_social/presentation/chat/screens/group_info_page.dart';
import 'package:nyika_social/presentation/chat/screens/group_settings_page.dart';
import 'package:nyika_social/presentation/chat/escalation/screens/escalate_conversation_page.dart';
import 'package:nyika_social/presentation/chat/escalation/screens/handle_escalation_page.dart';
import 'package:nyika_social/presentation/chat/escalation/screens/escalation_history_page.dart';
import 'package:nyika_social/presentation/chat/escalation/screens/escalation_dashboard_page.dart';
import 'package:nyika_social/presentation/chat/escalation/screens/received_escalations_page.dart';
import 'package:nyika_social/presentation/chat/escalation/models/escalation_level.dart';
import 'package:nyika_social/presentation/chat/connections_page.dart';
import 'package:nyika_social/presentation/chat/profile/chat_profile_page.dart';
import 'package:nyika_social/presentation/chat/settings/chat_settings_page.dart';
import 'package:nyika_social/presentation/chat/settings/chat_appearance_settings.dart';
import 'package:nyika_social/presentation/chat/settings/chat_privacy_settings.dart';
import 'package:nyika_social/presentation/chat/settings/chat_notification_settings.dart';
import 'package:nyika_social/presentation/chat/settings/chat_data_settings.dart';

// === APPELS ===
import 'package:nyika_social/presentation/chat/call/call_page.dart';
import 'package:nyika_social/presentation/chat/call/incoming_call_page.dart';
import 'package:nyika_social/presentation/chat/call/call_history_page.dart';
import 'package:nyika_social/models/chat/call_invite.dart';

// ============================================================================
// NO TRANSITION PAGE (const — nécessaire pour les const NoTransitionPage(...))
// ============================================================================
class NoTransitionPage<T> extends Page<T> {
  final Widget child;
  const NoTransitionPage({required this.child, super.key});
  @override
  Route<T> createRoute(BuildContext context) => PageRouteBuilder<T>(
        settings: this,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (c, a, s) => child,
        transitionsBuilder: (c, a, s, ch) => ch,
      );
}

// ============================================================================
// RÉSEAU GLOBAL + ÉTAT BACKEND SUPABASE
// ============================================================================
const String kNoConnectionPath = '/no-connection';

class AppConnectivity extends ChangeNotifier {
  AppConnectivity._();
  static final AppConnectivity instance = AppConnectivity._();

  bool _offline = false;
  bool _started = false;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  bool get offline => _offline;
  bool get backendDown => false;
  bool get localOffline => _offline;

  void start() {
    if (_started) return;
    _started = true;
    unawaited(_check());
    _sub = Connectivity().onConnectivityChanged.listen(_apply);
  }

  Future<void> _check() async {
    try {
      _apply(await Connectivity().checkConnectivity());
    } catch (_) {}
  }

  void _apply(List<ConnectivityResult> results) {
    final off = results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
    if (off != _offline) {
      _offline = off;
      notifyListeners();
    }
  }

  void markBackendDown() {
    debugPrint('[AppConnectivity] markBackendDown ignoré');
  }

  Future<bool> markBackendUp() async {
    try {
      if (!SupabaseConfig.isInitialized) {
        await SupabaseConfig.initialize().timeout(const Duration(seconds: 10));
      }
      await Supabase.instance.client
          .from('profiles')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 5));

      try {
        await AuthController.instance.init().timeout(const Duration(seconds: 10));
      } catch (_) {}

      _offline = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AppConnectivity] backend injoignable: $e');
      return false;
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}

class _NoConnectionPage extends StatefulWidget {
  const _NoConnectionPage();

  @override
  State<_NoConnectionPage> createState() => _NoConnectionPageState();
}

class _NoConnectionPageState extends State<_NoConnectionPage> {
  bool _loading = false;

  Future<void> _retry() async {
    setState(() => _loading = true);
    final ok = await AppConnectivity.instance.markBackendUp();
    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      final logged = AuthController.instance.isAuthenticated;
      context.go(logged ? AppRoutes.network : AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conn = AppConnectivity.instance;
    final message = conn.localOffline
        ? 'Pas d’accès Internet'
        : 'Serveur inaccessible';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A2F5C),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.white54, size: 64),
              const SizedBox(height: 20),
              const Text(
                'NYIKA SOCIAL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : TextButton(
                      onPressed: _retry,
                      child: const Text(
                        'Réessayer',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// APP ROUTER
// ============================================================================
class AppRouter {
  static GoRouter create({
    Listenable? extraRefreshListenable,
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    final auth = AuthController.instance;
    AppConnectivity.instance.start();

    final refresh = Listenable.merge([
      extraRefreshListenable ?? auth,
      AppConnectivity.instance,
    ]);

    String profileOrNetwork() {
      final uid = auth.currentUser?.id;
      return (uid != null && uid.isNotEmpty)
          ? AppRoutes.networkProfile(uid)
          : AppRoutes.network;
    }

    return GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: AppRoutes.network,
      refreshListenable: refresh,

      errorBuilder: (context, state) => Scaffold(
        backgroundColor: const Color(0xFF0B3D91),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'NYIKA SOCIAL',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Route non trouvée: ${state.matchedLocation}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.network),
                child: const Text('Accueil'),
              ),
            ],
          ),
        ),
      ),

      redirect: (context, state) {
        try {
          final loc = state.matchedLocation;
          final snapshot = SessionSnapshot.load();
          final hasSnapshot = snapshot != null;

          final connectivity = AppConnectivity.instance;
          final offline = connectivity.offline;
          final supabaseReady = SupabaseConfig.isInitialized;

          if (offline && hasSnapshot && loc != kNoConnectionPath) {
            return '$kNoConnectionPath?from=${Uri.encodeComponent(state.uri.toString())}';
          }

          if (!offline && loc == kNoConnectionPath) {
            final from = state.uri.queryParameters['from'];
            if (from != null &&
                from.startsWith('/') &&
                !from.startsWith('//') &&
                !from.startsWith(kNoConnectionPath)) {
              if (supabaseReady) {
                unawaited(AuthController.instance.init());
                return from;
              }
            }
            return auth.isAuthenticated ? AppRoutes.network : AppRoutes.login;
          }

          if (offline && loc != kNoConnectionPath) {
            return '$kNoConnectionPath?from=${Uri.encodeComponent(state.uri.toString())}';
          }
          if (offline) return null;

          // Backend non initialisé (clés manquantes) : pas de garde d'auth.
          if (!supabaseReady) return null;

          final isLoginPage = loc == AppRoutes.login;
          final logged = auth.isAuthenticated;

          if (!logged) return isLoginPage ? null : AppRoutes.login;
          if (isLoginPage) return AppRoutes.network;

          return null;
        } catch (e) {
          debugPrint('GoRouter redirect error: $e');
          return null;
        }
      },

      routes: [
        // ═══════════════════════════════════════════════════════════════
        // CORE — routes THIX conservées, pages non extraites → redirections
        // ═══════════════════════════════════════════════════════════════
        GoRoute(path: '/', redirect: (_, __) => AppRoutes.network),
        GoRoute(path: AppRoutes.start, name: 'start', redirect: (_, __) => AppRoutes.network),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          pageBuilder: (_, __) => const NoTransitionPage(child: LoginPage()),
        ),
        // Inscriptions / scanner / statut compte : non extraits dans Nyika.
        GoRoute(path: AppRoutes.personalReg, name: 'personalReg', redirect: (_, __) => AppRoutes.login),
        GoRoute(path: AppRoutes.enterpriseReg, name: 'enterpriseReg', redirect: (_, __) => AppRoutes.login),
        GoRoute(path: '/scanner_activation', redirect: (_, __) => AppRoutes.network),
        GoRoute(path: '/settings/account-status', name: 'accountStatus', redirect: (_, __) => AppRoutes.network),
        GoRoute(path: AppRoutes.publicProfile, name: 'publicProfile', redirect: (_, __) => AppRoutes.network),
        // Dashboard / profil / settings globaux → équivalents Network.
        GoRoute(path: AppRoutes.userDashboard, name: 'userDashboard', redirect: (_, __) => profileOrNetwork()),
        GoRoute(path: '/user/dashboard', redirect: (_, __) => profileOrNetwork()),
        GoRoute(path: '/user-dashboard', redirect: (_, __) => profileOrNetwork()),
        GoRoute(path: AppRoutes.profile, name: 'profile', redirect: (_, __) => profileOrNetwork()),
        GoRoute(path: AppRoutes.settings, name: 'settings', redirect: (_, __) => AppRoutes.networkProfileSettings),
        GoRoute(
          path: '/connections',
          name: 'connections',
          pageBuilder: (_, __) => const NoTransitionPage(child: ConnectionsPage()),
        ),
        GoRoute(
          path: kNoConnectionPath,
          name: 'noConnection',
          pageBuilder: (_, __) => const NoTransitionPage(child: _NoConnectionPage()),
        ),

        // ═══════════════════════════════════════════════════════════════
        // SHELL TRANSPARENT — pas de barre en bas (NetworkProHome a la sienne).
        // indexedStack conserve l'état de navigation de chaque branche.
        // ═══════════════════════════════════════════════════════════════
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => navigationShell,
          branches: [
            // ── BRANCHE 1 : NETWORK (page d'entrée) ──
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.network,
                name: 'network',
                pageBuilder: (_, __) => const NoTransitionPage(child: NetworkProHome()),
                routes: [
                  GoRoute(path: 'search', name: 'networkSearch', pageBuilder: (_, __) => const NoTransitionPage(child: SearchNetworkPage())),
                  GoRoute(path: 'notifications', name: 'networkNotifications', pageBuilder: (_, __) => const NoTransitionPage(child: NotificationsPage())),
                  GoRoute(path: 'messages', name: 'networkMessages', pageBuilder: (_, __) => const NoTransitionPage(child: ConversationsList())),
                  // messages/chat_screen.dart importe dart:io (incompatible Web)
                  // → on garde le chemin, il ouvre la nouvelle conversation THIX Chat.
                  GoRoute(path: 'chat/:userId', name: 'networkChat', redirect: (_, __) => AppRoutes.chatNew),
                  GoRoute(path: 'connections', name: 'networkConnections', pageBuilder: (_, __) => const NoTransitionPage(child: ConnectionsListPage())),
                  GoRoute(path: 'profile-settings', name: 'networkProfileSettings', pageBuilder: (_, __) => const NoTransitionPage(child: ProfileSettingsPage())),
                  GoRoute(path: 'blocked', name: 'networkBlockedUsers', pageBuilder: (_, __) => const NoTransitionPage(child: BlockedUsersPage())),
                  GoRoute(path: 'discover', name: 'networkDiscover', pageBuilder: (_, __) => const NoTransitionPage(child: DiscoverTab())),
                  GoRoute(path: 'communities', name: 'networkCommunities', pageBuilder: (_, __) => const NoTransitionPage(child: CommunitiesListPage())),
                  GoRoute(path: 'community/create', name: 'networkCommunityCreate', pageBuilder: (_, __) => const NoTransitionPage(child: CreateCommunityPage())),
                  GoRoute(path: 'community/:communityId', name: 'networkCommunityDetail', pageBuilder: (_, state) => NoTransitionPage(child: CommunityDetailPage(communityId: state.pathParameters['communityId']!))),
                  GoRoute(path: 'story/:storyId', name: 'networkStoryViewer', pageBuilder: (_, state) => NoTransitionPage(child: StoryViewerScreen(storyId: state.pathParameters['storyId']!))),
                  GoRoute(path: 'comments/:postId', name: 'networkComments', pageBuilder: (_, state) => NoTransitionPage(child: CommentsPage(postId: state.pathParameters['postId']!, currentProfileId: auth.currentUser?.id ?? ''))),
                  GoRoute(path: 'post/:postId', name: 'networkPostDetail', pageBuilder: (_, state) => NoTransitionPage(child: PostDetailPage(postId: state.pathParameters['postId']!, currentProfileId: auth.currentUser?.id ?? ''))),
                  GoRoute(path: 'profile/:userId', name: 'networkProfile', pageBuilder: (_, state) => NoTransitionPage(child: ProfilePage(userId: state.pathParameters['userId']!))),
                  GoRoute(path: 'followers/:uid', name: 'networkFollowers', pageBuilder: (_, state) => NoTransitionPage(child: FollowersListPage(userId: state.pathParameters['uid']!))),
                  GoRoute(path: 'following/:uid', name: 'networkFollowing', pageBuilder: (_, state) => NoTransitionPage(child: FollowingListPage(userId: state.pathParameters['uid']!))),
                ],
              ),
            ]),

            // ── BRANCHE 2 : CHAT ──
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.chat,
                name: 'chat',
                pageBuilder: (_, __) => const NoTransitionPage(child: ChatListPage()),
                routes: [
                  GoRoute(path: 'new', name: 'chat_new', pageBuilder: (_, __) => const NoTransitionPage(child: NewConversationPage())),
                  GoRoute(path: 'group/create', name: 'group_create', pageBuilder: (_, __) => const NoTransitionPage(child: GroupCreatePage())),
                  GoRoute(path: 'group/:groupId/info', name: 'group_info', pageBuilder: (_, state) => NoTransitionPage(child: GroupInfoPage(groupId: state.pathParameters['groupId']!))),
                  GoRoute(path: 'group/:groupId/settings', name: 'group_settings', pageBuilder: (_, state) => NoTransitionPage(child: GroupSettingsPage(groupId: state.pathParameters['groupId']!))),
                  GoRoute(path: 'profile/:userId', name: 'chatProfile', pageBuilder: (_, state) => NoTransitionPage(child: ChatProfilePage(userId: state.pathParameters['userId']!))),
                  GoRoute(
                    path: 'settings',
                    name: 'chatSettings',
                    pageBuilder: (_, __) => const NoTransitionPage(child: ChatSettingsPage()),
                    routes: [
                      GoRoute(path: 'appearance', name: 'chatAppearance', pageBuilder: (_, __) => const NoTransitionPage(child: ChatAppearanceSettings())),
                      GoRoute(path: 'privacy', name: 'chatPrivacy', pageBuilder: (_, __) => const NoTransitionPage(child: ChatPrivacySettings())),
                      GoRoute(path: 'notifications', name: 'chatNotifications', pageBuilder: (_, __) => const NoTransitionPage(child: ChatNotificationSettings())),
                      GoRoute(path: 'data', name: 'chatData', pageBuilder: (_, __) => const NoTransitionPage(child: ChatDataSettings())),
                    ],
                  ),
                  GoRoute(path: 'escalate/:conversationId', name: 'chatEscalate', pageBuilder: (_, state) => NoTransitionPage(child: EscalateConversationPage(conversationId: state.pathParameters['conversationId']!, fromAgentId: state.uri.queryParameters['agentId'] ?? '', fromAgentName: state.uri.queryParameters['agentName']))),
                  GoRoute(path: 'escalation/handle/:escalationId', name: 'chatEscalationHandle', pageBuilder: (_, state) => NoTransitionPage(child: HandleEscalationPage(escalationId: state.pathParameters['escalationId']!, agentId: state.uri.queryParameters['agentId'] ?? ''))),
                  GoRoute(path: 'escalation/history/:conversationId', name: 'chatEscalationHistory', pageBuilder: (_, state) => NoTransitionPage(child: EscalationHistoryPage(conversationId: state.pathParameters['conversationId']!))),
                  GoRoute(path: 'escalation/dashboard', name: 'chatEscalationDashboard', pageBuilder: (_, state) => NoTransitionPage(child: EscalationDashboardPage(agentId: state.uri.queryParameters['agentId'] ?? '', agentLevel: EscalationLevel.values[(int.tryParse(state.uri.queryParameters['level'] ?? '0') ?? 0).clamp(0, EscalationLevel.values.length - 1)]))),
                  GoRoute(path: 'escalation/received', name: 'chatEscalationReceived', pageBuilder: (_, __) => const NoTransitionPage(child: ReceivedEscalationsPage())),
                  GoRoute(path: ':conversationId', name: 'chat_conversation', pageBuilder: (_, state) => NoTransitionPage(child: ThixChat.ChatScreen(conversationId: state.pathParameters['conversationId']!, conversation: (state.extra as ChatConversation?) ?? ChatConversation(id: state.pathParameters['conversationId']!, isGroup: false, participantIds: [], updatedAt: DateTime.now())))),
                ],
              ),
            ]),
          ],
        ),

        // ═══════════════════════════════════════════════════════════════
        // APPELS
        // ═══════════════════════════════════════════════════════════════
        GoRoute(path: AppRoutes.callIncoming, name: AppRoutes.callIncomingName, builder: (c, s) => IncomingCallPage(invite: s.extra as CallInvite)),
        GoRoute(path: AppRoutes.callOngoing, name: AppRoutes.callOngoingName, builder: (c, s) => const CallPage()),
        GoRoute(path: AppRoutes.callHistory, name: AppRoutes.callHistoryName, builder: (c, s) => const CallHistoryPage()),
        GoRoute(
          path: '/conversation/:conversationId',
          name: 'conversationStandalone',
          pageBuilder: (_, state) => NoTransitionPage(
            child: ThixChat.ChatScreen(
              conversationId: state.pathParameters['conversationId']!,
              conversation: (state.extra as ChatConversation?) ??
                  ChatConversation(
                    id: state.pathParameters['conversationId']!,
                    isGroup: false,
                    participantIds: [],
                    updatedAt: DateTime.now(),
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

extension GoRouterBackHelpers on BuildContext {
  void popOrGo(String fallbackLocation) {
    final router = GoRouter.of(this);
    if (router.canPop()) {
      pop();
      return;
    }
    go(fallbackLocation);
  }
}
