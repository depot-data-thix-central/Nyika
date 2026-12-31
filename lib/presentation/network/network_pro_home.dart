// lib/presentation/network/network_pro_home.dart
// NYIKA SOCIAL — Home compact
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:nyika_social/models/network_story.dart';
import 'package:nyika_social/data/models/live/live_model.dart';
import 'package:nyika_social/features/network/data/network_service_provider.dart';
import 'package:nyika_social/features/network/presentation/providers/feed_provider.dart';
import 'package:nyika_social/features/auth/presentation/providers/auth_controller.dart';
import 'package:nyika_social/l10n/app_localizations.dart';
import 'package:nyika_social/presentation/chat/chat_list_page.dart';
import 'package:nyika_social/presentation/chat/providers/chat_list_provider.dart';

import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';

import 'package:nyika_social/presentation/network/live/live_viewer_screen.dart';
import 'package:nyika_social/presentation/network/live/create_audio_space_sheet.dart';

// ═══════════════ TOKENS ═══════════════
class Ent {
  Ent._();
  static const Color violet = Color(0xFF5B21D9);
  static const Color violetDeep = Color(0xFF36067A);
  static const Color violetLight = Color(0xFF9B5CF6);
  static const Color ink = Color(0xFF150B2E);
  static const Color inkSoft = Color(0xFF2A1B3D);
  static const Color zinc = Color(0xFF6B647D);
  static const Color zincLight = Color(0xFFABA1B8);
  static const Color mist = Color(0xFFF1ECFC);
  static const Color gold = violet;
  static const Color goldDeep = violetDeep;
  static const Color live = Color(0xFFEC2F7B);
  static const double rSm = 8, rMd = 12, rLg = 18, rPill = 40;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 40;

  static List<BoxShadow> shadow(Color base,
          {double a = .08, double blur = 14, double y = 4}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];

  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) =>
      isDark(c) ? const Color(0xFF0F0919) : const Color(0xFFF1ECFC);
  static Color card(BuildContext c) => isDark(c) ? const Color(0xFF1B1229) : Colors.white;
  static Color soft(BuildContext c) => isDark(c) ? inkSoft : mist;
  static Color textMain(BuildContext c) => isDark(c) ? const Color(0xFFFAF7FF) : ink;
  static Color textSecondary(BuildContext c) => isDark(c) ? zincLight : zinc;

  static const Gradient brand = LinearGradient(
      colors: [violetDeep, violet],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight);
  static const Gradient storyRing = LinearGradient(colors: [violetLight, violet]);
}

// ═══════════════ PROVIDERS ═══════════════
final _storiesProvider = StateProvider<List<NetworkStory>>((ref) => []);
final _loadingStoriesProvider = StateProvider<bool>((ref) => true);
final _feedTypeProvider = StateProvider<String>((ref) => 'foryou');
final _suggestionsProvider = StateProvider<List<dynamic>>((ref) => []);

final activeLiveSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  try {
    return Supabase.instance.client
        .from('live_sessions')
        .stream(primaryKey: ['id'])
        .eq('status', 'live')
        .limit(10);
  } catch (e) {
    debugPrint('[LiveSessions] $e');
    return Stream.value(const <Map<String, dynamic>>[]);
  }
});

// ═══════════════ COMPOSANTS ═══════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius, alpha, blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  const EntGlass({super.key, required this.child, this.radius = Ent.rLg,
      this.alpha = .9, this.blur = 16, this.padding, this.tint});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            color: (tint ?? Ent.card(context)).withValues(alpha: alpha),
            child: child,
          ),
        ),
      );
}

Widget _netImage(String? url) {
  const fallback = ColoredBox(
    color: Ent.violet,
    child: Center(child: Icon(Icons.person_rounded, color: Colors.white70)),
  );
  if (url == null || url.isEmpty) return fallback;
  return CachedNetworkImage(
    imageUrl: url,
    fit: BoxFit.cover,
    placeholder: (_, __) => fallback,
    errorWidget: (_, __, ___) => fallback,
  );
}

class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive, showRing, ringSeen;
  const EntAvatar({super.key, required this.size, this.imageUrl,
      this.isLive = false, this.showRing = false, this.ringSeen = false});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(isLive || showRing ? 2 : 1),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isLive ? Ent.live : (showRing && !ringSeen ? null : Ent.mist),
          gradient: !isLive && showRing && !ringSeen ? Ent.storyRing : null,
        ),
        child: Container(
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(shape: BoxShape.circle, color: Ent.card(context)),
          child: ClipOval(child: SizedBox.expand(child: _netImage(imageUrl))),
        ),
      );
}

class EntStoryCard extends StatelessWidget {
  final bool isMe, hasStory, isLive;
  final String name;
  final String? coverUrl, avatarUrl;
  final VoidCallback onTap;
  final VoidCallback? onAdd;
  const EntStoryCard({super.key, required this.isMe, required this.hasStory,
      this.isLive = false, required this.name, this.coverUrl, this.avatarUrl,
      required this.onTap, this.onAdd});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 66,
          child: Column(children: [
            Stack(children: [
              EntAvatar(size: 56, imageUrl: avatarUrl, isLive: isLive, showRing: hasStory),
              if (isMe)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: onAdd,
                    child: const CircleAvatar(
                      radius: 9,
                      backgroundColor: Ent.violet,
                      child: Icon(Icons.add, size: 14, color: Colors.white),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            Text(isLive ? 'LIVE · $name' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Ent.textMain(context))),
          ]),
        ),
      );
}

// ═══════════════ PAGE ═══════════════
class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});
  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final _navVisible = ValueNotifier<bool>(true);
  final List<dynamic> _pool = [];
  Timer? _debounce, _navTimer, _shuffleTimer;
  bool _loadingMore = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _navTimer?.cancel();
    _shuffleTimer?.cancel();
    _scroll.dispose();
    _navVisible.dispose();
    super.dispose();
  }

  // ── Défilement ──
  void _onScroll() {
    final dir = _scroll.position.userScrollDirection;
    if (dir == ScrollDirection.reverse) _navVisible.value = false;
    if (dir == ScrollDirection.forward) _navVisible.value = true;
    _navTimer?.cancel();
    _navTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _navVisible.value = true;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), _loadMore);
  }

  Future<void> _loadMore() async {
    if (!mounted || !_scroll.hasClients || _loadingMore) return;
    if (_scroll.position.pixels < _scroll.position.maxScrollExtent - 700) return;
    final feed = ref.read(feedProvider.notifier);
    if (ref.read(feedProvider).isLoading || !feed.hasMore) return;
    _loadingMore = true;
    try {
      await feed.loadMore();
    } catch (e) {
      debugPrint('[Feed] $e');
    } finally {
      _loadingMore = false;
    }
  }

  // ── Données ──
  Future<void> _loadFeed(String type) async {
    try {
      await ref.read(feedProvider.notifier).loadFeed(feedType: type, force: true);
    } catch (e) {
      debugPrint('[Feed] $e');
    }
  }

  Future<void> _reload() async {
    if (!mounted) return;
    await _loadFeed(ref.read(_feedTypeProvider));
    if (!mounted) return;
    await Future.wait([_loadStories(), _loadSuggestions()]);
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    ref.invalidate(activeLiveSessionsProvider);
    await _reload();
  }

  Future<void> _loadStories() async {
    try {
      final data = await ref.read(networkServiceProvider).getActiveStories();
      if (mounted) ref.read(_storiesProvider.notifier).state = data;
    } catch (e) {
      debugPrint('[Stories] $e');
    }
    if (mounted) ref.read(_loadingStoriesProvider.notifier).state = false;
  }

  Future<void> _loadSuggestions() async {
    try {
      final data =
          await ref.read(networkServiceProvider).getSuggestedConnections(limit: 30);
      if (!mounted) return;
      _pool
        ..clear()
        ..addAll(data)
        ..shuffle();
      _publishPool();
      _shuffleTimer?.cancel();
      _shuffleTimer = Timer.periodic(const Duration(minutes: 1), (t) {
        if (!mounted || t.tick > 10) return t.cancel();
        _pool.shuffle();
        _publishPool();
      });
    } catch (e) {
      debugPrint('[Suggestions] $e');
    }
  }

  void _publishPool() =>
      ref.read(_suggestionsProvider.notifier).state = _pool.take(10).toList();

  Future<void> _connect(dynamic user) async {
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    _pool.removeWhere((p) => p.id == user.id);
    _publishPool();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(user.id);
    } catch (e) {
      debugPrint('[Connect] $e');
      if (!mounted) return;
      _pool.insert(0, user);
      _publishPool();
      messenger.showSnackBar(
          const SnackBar(content: Text('Demande non envoyée. Réessayez.')));
    }
  }

  // ── Actions ──
  void _push(String path) {
    try {
      context.push(path);
    } catch (e) {
      debugPrint('[Nav] $e');
    }
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  void _openChats() => _open(const ChatListPage());
  void _viewStories(List<NetworkStory> s) =>
      _open(StoryViewer(stories: s, initialIndex: 0));

  void _createPost() {
    HapticFeedback.mediumImpact();
    CreatePostDialog.show(context);
  }

  Future<void> _createStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) await _loadStories();
  }

  void _createSpace() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const CreateAudioSpaceSheet(),
      );

  void _watchLive(Map<String, dynamic> s) => _open(LiveViewerScreen(
        session: LiveSession(
          id: s['id']?.toString() ?? '',
          channelName: s['channel_name']?.toString() ?? '',
          title: s['title']?.toString() ?? 'Live',
          hostId: s['host_id']?.toString() ?? '',
          hostName: s['host_name']?.toString() ?? 'Hôte',
          hostAvatarUrl: s['host_avatar']?.toString(),
        ),
      ));

  // ═══════════════ BUILD ═══════════════
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    if (user == null) {
      return Scaffold(
        backgroundColor: Ent.surface(context),
        body: const Center(child: CircularProgressIndicator(color: Ent.violet)),
      );
    }
    final feed = ref.watch(feedProvider);
    final unread = ref.watch(chatListProvider.select((s) => s.totalUnread));
    final lives = ref.watch(activeLiveSessionsProvider).value ??
        const <Map<String, dynamic>>[];
    final theme = Theme.of(context);
    final firstName = (user.displayName ?? '').trim().split(' ').first;

    return Theme(
      data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(primary: Ent.violet)),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go('/');
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: Ent.surface(context),
          bottomNavigationBar: _bottomNav(l10n, unread, user.id),
          body: RefreshIndicator(
            color: Ent.violet,
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _appBar(user.id, user.photoUrl, unread),
                SliverToBoxAdapter(child: _hero(firstName)),
                SliverToBoxAdapter(
                    child: _stories(l10n, user.id, user.photoUrl,
                        lives.map((s) => '${s['host_id']}').toSet())),
                const SliverToBoxAdapter(child: AudioSpacesStrip()),
                SliverToBoxAdapter(child: _network(l10n, lives)),
                SliverToBoxAdapter(child: _filters(l10n)),
                feed.when(
                  loading: () => const SliverToBoxAdapter(
                    child: LinearProgressIndicator(color: Ent.violet),
                  ),
                  error: (e, _) => SliverToBoxAdapter(
                      child: _message(l10n,
                          l10n.t('network_error_generic', args: [e.toString()]))),
                  data: (posts) => posts.isEmpty
                      ? SliverToBoxAdapter(
                          child: _message(l10n, l10n.t('network_empty_feed')))
                      // Publications bord à bord : ni marge, ni séparateur ajouté
                      : SliverList.builder(
                          itemCount: posts.length,
                          itemBuilder: (_, i) {
                            final post = posts[i];
                            return PostCard(
                              key: ValueKey(post.id),
                              post: post,
                              currentProfileId: user.id,
                              isFirst: i == 0,
                              onLike: null,
                              onComment: () =>
                                  _push('/network/comments/${post.id}'),
                              onShare: () => _share(l10n, '${post.id}'),
                              onDelete: () => ref
                                  .read(feedProvider.notifier)
                                  .deletePost(post.id),
                              onRefresh: null,
                            );
                          },
                        ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 90)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── En-tête ──
  Widget _appBar(String uid, String? photo, int unread) => SliverAppBar(
        pinned: true,
        automaticallyImplyLeading: false,
        backgroundColor: Ent.violetDeep,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        toolbarHeight: 52,
        titleSpacing: 12,
        title: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/images/nyika_logo.png',
                width: 28,
                height: 28,
                errorBuilder: (_, __, ___) => const Icon(Icons.forum_rounded,
                    color: Colors.white, size: 22)),
          ),
          const SizedBox(width: 8),
          const Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('Nyika Social',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
        actions: [
          _headerButton(Icons.mic_none_rounded, 'Space', _createSpace),
          _headerButton(Icons.notifications_none_rounded, 'Notifications',
              () => _push('/network/notifications'),
              dot: true),
          _headerButton(Icons.chat_bubble_outline_rounded, 'Discussions',
              _openChats,
              count: unread),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 10),
            child: GestureDetector(
              onTap: () => _push('/network/profile/$uid'),
              child: EntAvatar(size: 30, imageUrl: photo),
            ),
          ),
        ],
      );

  Widget _badge(int count, Widget child, {bool dot = false}) => Badge(
        isLabelVisible: dot || count > 0,
        backgroundColor: Ent.live,
        label: count > 0 ? Text(count > 99 ? '99+' : '$count') : null,
        child: child,
      );

  Widget _headerButton(IconData icon, String tip, VoidCallback onTap,
          {int count = 0, bool dot = false}) =>
      IconButton(
        tooltip: tip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        icon: _badge(count, Icon(icon, size: 21, color: Colors.white), dot: dot),
      );

  Widget _hero(String firstName) => Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        decoration: const BoxDecoration(
          gradient: Ent.brand,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(Ent.rLg)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(firstName.isEmpty ? 'Bonjour' : 'Bonjour, $firstName',
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _push('/network/search'),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Ent.card(context),
                borderRadius: BorderRadius.circular(Ent.rMd),
              ),
              child: Row(children: [
                const Icon(Icons.search_rounded, size: 18, color: Ent.violetLight),
                const SizedBox(width: 8),
                Text('Rechercher sur Nyika…',
                    style: TextStyle(
                        fontSize: 13, color: Ent.textSecondary(context))),
              ]),
            ),
          ),
        ]),
      );

  // ── Stories ──
  Widget _stories(
      AppLocalizations l10n, String uid, String? photo, Set<String> liveIds) {
    if (ref.watch(_loadingStoriesProvider)) {
      return const SizedBox(
          height: 88,
          child: Center(child: CircularProgressIndicator(color: Ent.violet)));
    }
    final mine = <NetworkStory>[];
    final others = <String, List<NetworkStory>>{};
    for (final s in ref.watch(_storiesProvider)) {
      s.userId == uid
          ? mine.add(s)
          : others.putIfAbsent(s.userId, () => []).add(s);
    }
    final groups = others.entries.toList();
    return SizedBox(
      height: 88,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        itemCount: groups.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return EntStoryCard(
              isMe: true,
              hasStory: mine.isNotEmpty,
              isLive: liveIds.contains(uid),
              name: mine.isNotEmpty
                  ? l10n.t('network_your_story')
                  : l10n.t('network_create'),
              avatarUrl: photo,
              onTap: mine.isNotEmpty ? () => _viewStories(mine) : _createStory,
              onAdd: _createStory,
            );
          }
          final g = groups[i - 1];
          return EntStoryCard(
            isMe: false,
            hasStory: true,
            isLive: liveIds.contains(g.key),
            name: g.value.first.userName.split(' ').first,
            avatarUrl: g.value.first.userAvatar,
            onTap: () => _viewStories(g.value),
          );
        },
      ),
    );
  }

  // ── Réseau : lives + suggestions ──
  Widget _network(AppLocalizations l10n, List<Map<String, dynamic>> lives) {
    final people = ref.watch(_suggestionsProvider);
    if (people.isEmpty && lives.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 132,
      color: Ent.card(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(8),
        children: [
          for (final s in lives)
            _person(
              name: s['host_name']?.toString() ?? 'Hôte',
              image: s['host_avatar']?.toString(),
              button: 'LIVE',
              color: Ent.live,
              onTap: () => _watchLive(s),
              onButton: () => _watchLive(s),
            ),
          for (final u in people)
            _person(
              name: u.name,
              image: u.avatar,
              button: 'Connecter',
              onTap: () => _push('/network/profile/${u.id}'),
              onButton: () => _connect(u),
            ),
        ],
      ),
    );
  }

  Widget _person(
          {required String name,
          required String? image,
          required String button,
          required VoidCallback onTap,
          required VoidCallback onButton,
          Color color = Ent.violet}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 92,
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Ent.soft(context),
            borderRadius: BorderRadius.circular(Ent.rMd),
          ),
          child: Column(children: [
            EntAvatar(size: 46, imageUrl: image, showRing: true),
            const SizedBox(height: 4),
            Text(name.split(' ').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Ent.textMain(context))),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 26,
              child: FilledButton(
                onPressed: onButton,
                style: FilledButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: Text(button,
                    maxLines: 1, style: const TextStyle(fontSize: 11)),
              ),
            ),
          ]),
        ),
      );

  // ── Filtres + raccourcis compacts ──
  Widget _filters(AppLocalizations l10n) {
    final current = ref.watch(_feedTypeProvider);
    return Container(
      height: 44,
      color: Ent.card(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(8, 6, 2, 6),
        children: [
          for (final key in ['foryou', 'network', 'recent', 'popular'])
            _chip(l10n.t('network_filter_$key'), current == key, () {
              if (current == key) return;
              ref.read(_feedTypeProvider.notifier).state = key;
              _loadFeed(key);
            }),
          _chip(l10n.t('network_nav_communities'), false,
              () => _push('/network/communities')),
          _chip(l10n.t('network_nav_messages'), false,
              () => _push('/network/messages')),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Ent.violet : Ent.soft(context),
            borderRadius: BorderRadius.circular(Ent.rPill),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : Ent.textSecondary(context))),
        ),
      );

  Widget _message(AppLocalizations l10n, String text) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(color: Ent.textSecondary(context))),
          const SizedBox(height: 8),
          TextButton(onPressed: _refresh, child: Text(l10n.t('common_refresh'))),
        ]),
      );

  void _share(AppLocalizations l10n, String postId) {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Ent.card(context),
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.link_rounded, color: Ent.violetLight),
            title: Text(l10n.t('network_copy_link')),
            onTap: () async {
              Navigator.pop(sheet);
              await Clipboard.setData(
                  ClipboardData(text: 'https://thix.id/network/post/$postId'));
              if (!mounted) return;
              messenger.showSnackBar(
                  SnackBar(content: Text(l10n.t('network_link_copied'))));
              try {
                await ref.read(networkServiceProvider).sharePost(postId);
              } catch (e) {
                debugPrint('[Share] $e');
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.close_rounded),
            title: Text(l10n.t('common_close')),
            onTap: () => Navigator.pop(sheet),
          ),
        ]),
      ),
    );
  }

  // ── Navigation ──
  Widget _bottomNav(AppLocalizations l10n, int unread, String uid) =>
      ValueListenableBuilder<bool>(
        valueListenable: _navVisible,
        builder: (_, visible, child) => IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            offset: visible ? Offset.zero : const Offset(0, 1.6),
            child: child,
          ),
        ),
        child: SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Ent.violetDeep,
              borderRadius: BorderRadius.circular(28),
              boxShadow: Ent.shadow(Ent.violetDeep, a: .3),
            ),
            child: Row(children: [
              _nav(Icons.home_rounded, l10n.t('network_nav_home'), () {
                _scroll.animateTo(0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut);
              }, active: true),
              _nav(Icons.explore_outlined, l10n.t('network_nav_discover'),
                  () => _push('/network/discover')),
              _nav(Icons.add_circle_rounded, l10n.t('network_nav_post'), _createPost),
              _nav(Icons.chat_bubble_outline_rounded, 'Chat', _openChats,
                  count: unread),
              _nav(Icons.person_outline_rounded, 'Profil',
                  () => _push('/network/profile/$uid')),
            ]),
          ),
        ),
      );

  Widget _nav(IconData icon, String label, VoidCallback onTap,
      {bool active = false, int count = 0}) {
    final color = active ? Ent.violet : Colors.white;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _badge(count, Icon(icon, color: color, size: 20)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
      ),
    );
  }
}
