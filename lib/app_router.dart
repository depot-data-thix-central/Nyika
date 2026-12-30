// lib/app_router.dart
// ============================================================================
// APP ROUTER — THIX ID CENTRAL (CORE + NETWORK + CHAT + PROFIL UNIQUEMENT)
// ============================================================================

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:thix_id/services/session_snapshot.dart';

// === CORE, AUTH & MAIN ===
import 'package:thix_id/supabase/supabase_config.dart';
import 'package:thix_id/services/network_service.dart';
import 'package:thix_id/services/user_service.dart';
import 'package:thix_id/auth/auth_controller.dart';
import 'package:thix_id/nav.dart';
import 'package:thix_id/presentation/splash/thix_id_start_page.dart';
import 'package:thix_id/presentation/auth/scanner_activation_screen.dart';
import 'package:thix_id/presentation/home/home_page.dart';
import 'package:thix_id/presentation/auth/login_page.dart';
import 'package:thix_id/presentation/auth/personal_registration_page.dart';
import 'package:thix_id/presentation/auth/enterprise_registration_page.dart';
import 'package:thix_id/presentation/profile/public_profile_page.dart' as public_profile;
import 'package:thix_id/presentation/dashboard/user_dashboard_page.dart';
import 'package:thix_id/presentation/settings/settings_page.dart';
import 'package:thix_id/presentation/common/main_app_shell.dart';
import 'package:thix_id/presentation/settings/settings_account_status_screen.dart';
import 'package:thix_id/widgets/no_connection_overlay.dart';

// === THIX CHAT ===
import 'package:thix_id/models/chat/chat_conversation.dart';
import 'package:thix_id/presentation/chat/chat_list_page.dart';
import 'package:thix_id/presentation/chat/chat_screen.dart' as ThixChat;
import 'package:thix_id/presentation/chat/new_conversation_page.dart';
import 'package:thix_id/presentation/chat/screens/group_create_page.dart';
import 'package:thix_id/presentation/chat/screens/group_info_page.dart';
import 'package:thix_id/presentation/chat/screens/group_settings_page.dart';
import 'package:thix_id/presentation/chat/escalation/screens/escalate_conversation_page.dart';
import 'package:thix_id/presentation/chat/escalation/screens/handle_escalation_page.dart';
import 'package:thix_id/presentation/chat/escalation/screens/escalation_history_page.dart';
import 'package:thix_id/presentation/chat/escalation/screens/escalation_dashboard_page.dart';
import 'package:thix_id/presentation/chat/escalation/models/escalation_level.dart';
import 'package:thix_id/presentation/chat/escalation/screens/received_escalations_page.dart';
import 'package:thix_id/presentation/chat/call/call_page.dart';
import 'package:thix_id/presentation/chat/call/incoming_call_page.dart';
import 'package:thix_id/models/chat/call_invite.dart';
import 'package:thix_id/presentation/chat/connections_page.dart';
import 'package:thix_id/presentation/chat/profile/chat_profile_page.dart';
import 'package:thix_id/presentation/chat/settings/chat_settings_page.dart';
import 'package:thix_id/presentation/chat/settings/chat_appearance_settings.dart';
import 'package:thix_id/presentation/chat/settings/chat_privacy_settings.dart';
import 'package:thix_id/presentation/chat/settings/chat_notification_settings.dart';
import 'package:thix_id/presentation/chat/settings/chat_data_settings.dart';
import 'package:thix_id/presentation/chat/call/call_history_page.dart';

// === THIX NETWORK ===
import 'package:thix_id/presentation/network/network_pro_home.dart';
import 'package:thix_id/presentation/network/search_network_page.dart';
import 'package:thix_id/presentation/network/notifications/notifications_page.dart';
import 'package:thix_id/presentation/network/messages/conversations_list.dart';
import 'package:thix_id/presentation/network/messages/chat_screen.dart' as network_chat;
import 'package:thix_id/presentation/network/connections_list_page.dart';
import 'package:thix_id/presentation/network/community_detail_page.dart';
import 'package:thix_id/presentation/network/communities_list_page.dart';
import 'package:thix_id/presentation/network/create_community_page.dart';
import 'package:thix_id/presentation/network/post_detail_page.dart';
import 'package:thix_id/presentation/network/profile_page.dart';
import 'package:thix_id/presentation/network/profile_settings_page.dart';
import 'package:thix_id/presentation/network/blocked_users_page.dart';
import 'package:thix_id/presentation/network/discover_tab.dart';
import 'package:thix_id/presentation/network/story_viewer_screen.dart';
import 'package:thix_id/presentation/network/comments_page.dart';
import 'package:thix_id/presentation/network/followers_list_page.dart';
import 'package:thix_id/presentation/network/following_list_page.dart';

// ============================================================================
// NO TRANSITION PAGE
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
      context.go(logged ? AppRoutes.home : AppRoutes.login);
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
        body: Stack(
          fit: StackFit.expand,
          children: [
            const NoConnectionOverlay(),
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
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
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// APP ROUTER
// ============================================================================
class AppRouter {
  static GoRouter create(
    AuthController auth, {
    Listenable? extraRefreshListenable,
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    AppConnectivity.instance.start();
    final refresh = Listenable.merge([
      extraRefreshListenable ?? auth,
      AppConnectivity.instance,
    ]);

    return GoRouter(
      navigatorKey: navigatorKey,
      initialLocation: AppRoutes.home,
      refreshListenable: refresh,

      errorBuilder: (context, state) => Scaffold(
        backgroundColor: const Color(0xFF0B3D91),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'THIX ID CENTRAL',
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
                onPressed: () => context.go(AppRoutes.home),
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
            return auth.isAuthenticated ? AppRoutes.home : AppRoutes.login;
          }

          if (offline && loc != kNoConnectionPath) {
            return '$kNoConnectionPath?from=${Uri.encodeComponent(state.uri.toString())}';
          }
          if (offline) return null;

          final isLoginPage = loc == AppRoutes.login;
          final isStartPage = loc == AppRoutes.start;
          final isRegPage =
              loc == AppRoutes.personalReg || loc == AppRoutes.enterpriseReg;
          const accountStatusPath = '/settings/account-status';
          final isAccountStatusRoute = loc == accountStatusPath;

          final isPublic = isStartPage ||
              isLoginPage ||
              isRegPage ||
              loc == AppRoutes.publicProfile;

          final logged = auth.isAuthenticated;
          final currentUser = auth.currentUser;

          if (!logged) {
            if (offline && hasSnapshot && !isPublic) {
              return '$kNoConnectionPath?from=${Uri.encodeComponent(state.uri.toString())}';
            }
            return isPublic ? null : AppRoutes.login;
          }

          if (currentUser == null) {
            if (isLoginPage || isStartPage) return AppRoutes.home;
            return null;
          }

          final rawLifecycle = currentUser.accountStatus?.toLowerCase();
          final isDeactivated = rawLifecycle == 'deactivated' ||
              currentUser.isDeactivated == true;
          final isPendingDeletion = rawLifecycle == 'pending_deletion' ||
              currentUser.isPendingDeletion == true;
          final isLifecycleBlocked = isDeactivated || isPendingDeletion;

          final regStatus =
              currentUser.registrationStatus?.trim().toLowerCase() ?? '';
          final isRegistrationCompleted =
              regStatus == 'active' || regStatus == 'completed';
          final needsOnboarding =
              regStatus.isNotEmpty && !isRegistrationCompleted;

          final targetDashboard = AppRoutes.userDashboard;
          final resumeRegistration = '${AppRoutes.personalReg}?step=3';

          if (isLifecycleBlocked) {
            if (isAccountStatusRoute || isLoginPage || isStartPage) return null;
            return accountStatusPath;
          }

          if (isAccountStatusRoute) return targetDashboard;

          if (isLoginPage || isStartPage) {
            if (isRegistrationCompleted) return targetDashboard;
            return resumeRegistration;
          }

          if (isRegPage && isRegistrationCompleted) {
            if (registrationFinalStepActive) return null;
            return targetDashboard;
          }

          if (!isRegPage && !isAccountStatusRoute && needsOnboarding) {
            return resumeRegistration;
          }

          return null;
        } catch (e) {
          debugPrint('GoRouter redirect error: $e');
          return null;
        }
      },

      routes: [
        // ═══════════════════════════════════════════════════════════════════
        // CORE MINIMAL (Auth, Splash, Paramètres, No-Connection)
        // ═══════════════════════════════════════════════════════════════════
        GoRoute(path: AppRoutes.start,              name: 'start',         pageBuilder: (_, __) => const NoTransitionPage(child: ThixIdStartPage())),
        GoRoute(path: AppRoutes.login,              name: 'login',         pageBuilder: (_, __) => const NoTransitionPage(child: LoginPage())),
        GoRoute(path: AppRoutes.personalReg,        name: 'personalReg',   pageBuilder: (_, state) => NoTransitionPage(child: PersonalRegistrationPage(initialStep: int.tryParse(state.uri.queryParameters['step'] ?? '') ?? 1))),
        GoRoute(path: AppRoutes.enterpriseReg,      name: 'enterpriseReg', pageBuilder: (_, __) => const NoTransitionPage(child: EnterpriseRegistrationPage())),
        GoRoute(path: AppRoutes.publicProfile,      name: 'publicProfile', pageBuilder: (_, state) => NoTransitionPage(child: public_profile.PublicProfilePage(initialThixId: state.uri.queryParameters['thixId']))),
        GoRoute(path: '/user/dashboard',            redirect: (_, __) => AppRoutes.userDashboard),
        GoRoute(path: '/user-dashboard',            redirect: (_, __) => AppRoutes.userDashboard),
        GoRoute(path: '/scanner_activation',        builder: (_, __) => const ScannerActivationScreen()),
        GoRoute(path: '/connections',               name: 'connections',   pageBuilder: (_, __) => const NoTransitionPage(child: ConnectionsPage())),
        GoRoute(path: AppRoutes.settings,           name: 'settings',      pageBuilder: (_, __) => const NoTransitionPage(child: SettingsPage())),
        GoRoute(path: AppRoutes.profile,            name: 'profile',       pageBuilder: (_, __) => const NoTransitionPage(child: ProfilePage())),
        GoRoute(path: '/settings/account-status',   name: 'accountStatus', pageBuilder: (_, __) => const NoTransitionPage(child: SettingsAccountStatusScreen())),
        GoRoute(path: kNoConnectionPath,            name: 'noConnection',  pageBuilder: (_, __) => const NoTransitionPage(child: _NoConnectionPage())),

        // ═══════════════════════════════════════════════════════════════════
        // MAIN APP SHELL (Home, Network, Chat, Profil/Dashboard)
        // ═══════════════════════════════════════════════════════════════════
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => MainAppShell(navigationShell: navigationShell),
          branches: [
            // TAB 1 : HOME
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.home, name: 'home', pageBuilder: (_, __) => const NoTransitionPage(child: HomePagePremium())),
            ]),

            // TAB 2 : NETWORK
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.network,
                name: 'network',
                pageBuilder: (_, __) => const NoTransitionPage(child: NetworkProHome()),
                routes: [
                  GoRoute(path: 'search',                 name: 'networkSearch',          pageBuilder: (_, __) => const NoTransitionPage(child: SearchNetworkPage())),
                  GoRoute(path: 'notifications',          name: 'networkNotifications',   pageBuilder: (_, __) => const NoTransitionPage(child: NotificationsPage())),
                  GoRoute(path: 'messages',               name: 'networkMessages',        pageBuilder: (_, __) => const NoTransitionPage(child: ConversationsList())),
                  GoRoute(path: 'chat/:userId',           name: 'networkChat',            pageBuilder: (_, state) => NoTransitionPage(child: network_chat.ChatScreen(userId: state.pathParameters['userId']!, userName: state.extra is String ? state.extra as String : (state.extra is Map ? (state.extra as Map)['userName'] ?? 'Discussion' : 'Discussion'), userAvatar: state.extra is Map ? (state.extra as Map)['userAvatar'] : null))),
                  GoRoute(path: 'connections',            name: 'networkConnections',     pageBuilder: (_, __) => const NoTransitionPage(child: ConnectionsListPage())),
                  GoRoute(path: 'profile-settings',       name: 'networkProfileSettings', pageBuilder: (_, __) => const NoTransitionPage(child: ProfileSettingsPage())),
                  GoRoute(path: 'blocked',                name: 'networkBlockedUsers',    pageBuilder: (_, __) => const NoTransitionPage(child: BlockedUsersPage())),
                  GoRoute(path: 'discover',               name: 'networkDiscover',        pageBuilder: (_, __) => const NoTransitionPage(child: DiscoverTab())),
                  GoRoute(path: 'communities',            name: 'networkCommunities',     pageBuilder: (_, __) => const NoTransitionPage(child: CommunitiesListPage())),
                  GoRoute(path: 'community/create',       name: 'networkCommunityCreate', pageBuilder: (_, __) => const NoTransitionPage(child: CreateCommunityPage())),
                  GoRoute(path: 'community/:communityId', name: 'networkCommunityDetail', pageBuilder: (_, state) => NoTransitionPage(child: CommunityDetailPage(communityId: state.pathParameters['communityId']!))),
                  GoRoute(path: 'story/:storyId',         name: 'networkStoryViewer',     pageBuilder: (_, state) => NoTransitionPage(child: StoryViewerScreen(storyId: state.pathParameters['storyId']!))),
                  GoRoute(path: 'comments/:postId',       name: 'networkComments',        pageBuilder: (_, state) => NoTransitionPage(child: CommentsPage(postId: state.pathParameters['postId']!, currentProfileId: Supabase.instance.client.auth.currentUser?.id ?? ''))),
                  GoRoute(path: 'post/:postId',           name: 'networkPostDetail',      pageBuilder: (_, state) => NoTransitionPage(child: PostDetailPage(postId: state.pathParameters['postId']!, currentProfileId: auth.currentUser?.id ?? ''))),
                  GoRoute(path: 'profile/:userId',        name: 'networkProfile',         pageBuilder: (_, state) => NoTransitionPage(child: ProfilePage(userId: state.pathParameters['userId']!))),
                  GoRoute(path: 'followers/:uid',         name: 'networkFollowers',       pageBuilder: (_, state) => NoTransitionPage(child: FollowersListPage(userId: state.pathParameters['uid']!))),
                  GoRoute(path: 'following/:uid',         name: 'networkFollowing',       pageBuilder: (_, state) => NoTransitionPage(child: FollowingListPage(userId: state.pathParameters['uid']!))),
                ],
              ),
            ]),

            // TAB 3 : CHAT
            StatefulShellBranch(routes: [
              GoRoute(
                path: AppRoutes.chat,
                name: 'chat',
                pageBuilder: (_, __) => const NoTransitionPage(child: ChatListPage()),
                routes: [
                  GoRoute(path: 'new',                                         name: 'chat_new',               pageBuilder: (_, __) => const NoTransitionPage(child: NewConversationPage())),
                  GoRoute(path: 'group/create',                                name: 'group_create',           pageBuilder: (_, __) => const NoTransitionPage(child: GroupCreatePage())),
                  GoRoute(path: 'group/:groupId/info',                         name: 'group_info',             pageBuilder: (_, state) => NoTransitionPage(child: GroupInfoPage(groupId: state.pathParameters['groupId']!))),
                  GoRoute(path: 'group/:groupId/settings',                     name: 'group_settings',         pageBuilder: (_, state) => NoTransitionPage(child: GroupSettingsPage(groupId: state.pathParameters['groupId']!))),
                  GoRoute(path: 'profile/:userId',                             name: 'chatProfile',            pageBuilder: (_, state) => NoTransitionPage(child: ChatProfilePage(userId: state.pathParameters['userId']!))),
                  GoRoute(
                    path: 'settings',
                    name: 'chatSettings',
                    pageBuilder: (_, __) => const NoTransitionPage(child: ChatSettingsPage()),
                    routes: [
                      GoRoute(path: 'appearance',    name: 'chatAppearance',    pageBuilder: (_, __) => const NoTransitionPage(child: ChatAppearanceSettings())),
                      GoRoute(path: 'privacy',       name: 'chatPrivacy',       pageBuilder: (_, __) => const NoTransitionPage(child: ChatPrivacySettings())),
                      GoRoute(path: 'notifications', name: 'chatNotifications', pageBuilder: (_, __) => const NoTransitionPage(child: ChatNotificationSettings())),
                      GoRoute(path: 'data',          name: 'chatData',          pageBuilder: (_, __) => const NoTransitionPage(child: ChatDataSettings())),
                    ],
                  ),
                  GoRoute(path: 'escalate/:conversationId',                    name: 'chatEscalate',           pageBuilder: (_, state) => NoTransitionPage(child: EscalateConversationPage(conversationId: state.pathParameters['conversationId']!, fromAgentId: state.uri.queryParameters['agentId'] ?? '', fromAgentName: state.uri.queryParameters['agentName']))),
                  GoRoute(path: 'escalation/handle/:escalationId',             name: 'chatEscalationHandle',   pageBuilder: (_, state) => NoTransitionPage(child: HandleEscalationPage(escalationId: state.pathParameters['escalationId']!, agentId: state.uri.queryParameters['agentId'] ?? ''))),
                  GoRoute(path: 'escalation/history/:conversationId',          name: 'chatEscalationHistory',  pageBuilder: (_, state) => NoTransitionPage(child: EscalationHistoryPage(conversationId: state.pathParameters['conversationId']!))),
                  GoRoute(path: 'escalation/dashboard',                        name: 'chatEscalationDashboard', pageBuilder: (_, state) => NoTransitionPage(child: EscalationDashboardPage(agentId: state.uri.queryParameters['agentId'] ?? '', agentLevel: EscalationLevel.values[(int.tryParse(state.uri.queryParameters['level'] ?? '0') ?? 0).clamp(0, EscalationLevel.values.length - 1)]))),
                  GoRoute(path: 'escalation/received',                         name: 'chatEscalationReceived', pageBuilder: (_, __) => const NoTransitionPage(child: ReceivedEscalationsPage())),
                  GoRoute(path: ':conversationId',                             name: 'chat_conversation',      pageBuilder: (_, state) => NoTransitionPage(child: ThixChat.ChatScreen(conversationId: state.pathParameters['conversationId']!, conversation: (state.extra as ChatConversation?) ?? ChatConversation(id: state.pathParameters['conversationId']!, isGroup: false, participantIds: [], updatedAt: DateTime.now())))),
                ],
              ),
            ]),

            // TAB 4 : PROFIL / DASHBOARD
            StatefulShellBranch(routes: [
              GoRoute(path: AppRoutes.userDashboard, name: 'userDashboard', pageBuilder: (_, __) => const NoTransitionPage(child: ThixUserDashboardPage())),
            ]),
          ],
        ),

        // ═══════════════════════════════════════════════════════════════════
        // APPELS (liés au Chat)
        // ═══════════════════════════════════════════════════════════════════
        GoRoute(path: AppRoutes.callIncoming, name: AppRoutes.callIncomingName, builder: (c, s) => IncomingCallPage(invite: s.extra as CallInvite)),
        GoRoute(path: AppRoutes.callOngoing,  name: AppRoutes.callOngoingName,  builder: (c, s) => const CallPage()),
        GoRoute(path: AppRoutes.callHistory,  name: AppRoutes.callHistoryName,  builder: (c, s) => const CallHistoryPage()),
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
