// lib/presentation/network/network_pro_home.dart
// NYIKA SOCIAL — Home premium violet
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

// ═══════════════════════ DESIGN TOKENS ═══════════════════════
class Ent {
  Ent._();
  static const Color violet = Color(0xFF7000B5);
  static const Color violetDeep = Color(0xFF45007A);
  static const Color violetLight = Color(0xFFA855F7);
  static const Color ink = Color(0xFF160B24);
  static const Color inkSoft = Color(0xFF2A1B3D);
  static const Color zinc = Color(0xFF6B607A);
  static const Color zincLight = Color(0xFFABA1B8);
  static const Color mist = Color(0xFFEDE7F5);
  static const Color gold = violet; // alias de compatibilité
  static const Color goldDeep = violetDeep; // alias de compatibilité
  static const Color live = Color(0xFFF43F5E);

  static const double rSm = 10, rMd = 16, rLg = 24, rPill = 40;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 40;

  static List<BoxShadow> shadow(Color base,
          {double a = .07, double blur = 18, double y = 6}) =>
      [
        BoxShadow(
            color: base.withValues(alpha: a),
            blurRadius: blur,
            offset: Offset(0, y)),
      ];

  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) =>
      isDark(c) ? const Color(0xFF0F0919) : const Color(0xFFF7F4FB);
  static Color card(BuildContext c) =>
      isDark(c) ? const Color(0xFF1B1229) : Colors.white;
  static Color textMain(BuildContext c) =>
      isDark(c) ? const Color(0xFFFAF7FF) : ink;
  static Color textSecondary(BuildContext c) => isDark(c) ? zincLight : zinc;

  static const Gradient brand = LinearGradient(
    colors: [violetLight, violet, violetDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const Gradient storyRing = brand;
}

// ═══════════════════════ PROVIDERS ═══════════════════════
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

// ═══════════════════════ COMPOSANTS PARTAGÉS ═══════════════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius, alpha, blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  const EntGlass({
    super.key,
    required this.child,
    this.radius = Ent.rLg,
    this.alpha = .85,
    this.blur = 18,
    this.padding,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? Ent.card(context)).withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Ent.violetLight.withValues(alpha: .18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive, showRing, ringSeen;

  const EntAvatar({
    super.key,
    required this.size,
    this.imageUrl,
    this.isLive = false,
    this.showRing = false,
    this.ringSeen = false,
  });

  @override
  Widget build(BuildContext context) {
    final ring = isLive || showRing;
    final fallback = Container(
      color: Ent.isDark(context) ? Ent.inkSoft : Ent.mist,
      child: Icon(Icons.person_rounded, size: size * .5, color: Ent.violetLight),
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring ? 2.5 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ringSeen && !isLive ? Ent.zincLight : null,
        gradient: isLive
            ? const LinearGradient(colors: [Ent.live, Ent.violet])
            : (ringSeen ? null : Ent.brand),
      ),
      child: Container(
        padding: EdgeInsets.all(ring ? 2 : 0),
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: Ent.card(context)),
        child: ClipOval(
          child: SizedBox.expand(
            child: (imageUrl?.isNotEmpty ?? false)
                ? CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => fallback,
                    errorWidget: (_, __, ___) => fallback,
                  )
                : fallback,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════ PAGE ═══════════════════════
class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});

  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final _navVisible = ValueNotifier<bool>(true);
  final List<dynamic> _suggestionPool = [];
  Timer? _scrollDebounce;
  Timer? _navStopTimer;
  Timer? _suggestionTimer;
  bool _loadingMore = false;
  int _shuffleCount = 0;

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
    _scrollDebounce?.cancel();
    _navStopTimer?.cancel();
    _suggestionTimer?.cancel();
    _scroll.dispose();
    _navVisible.dispose();
    super.dispose();
  }

  // ── Défilement : pagination + menu auto-masqué ──
  void _onScroll() {
    if (!_scroll.hasClients) return;
    final direction = _scroll.position.userScrollDirection;
    if (direction == ScrollDirection.reverse) _navVisible.value = false;
    if (direction == ScrollDirection.forward) _navVisible.value = true;

    _navStopTimer?.cancel();
    _navStopTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _navVisible.value = true;
    });

    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 150), _loadMore);
  }

  Future<void> _loadMore() async {
    if (!mounted || !_scroll.hasClients || _loadingMore) return;
    final position = _scroll.position;
    if (position.pixels < position.maxScrollExtent - 700) return;
    final notifier = ref.read(feedProvider.notifier);
    if (ref.read(feedProvider).isLoading || !notifier.hasMore) return;
    _loadingMore = true;
    try {
      await notifier.loadMore();
    } catch (e) {
      debugPrint('[Feed] loadMore: $e');
    } finally {
      _loadingMore = false;
    }
  }

  // ── Chargements ──
  Future<void> _loadFeed(String type) async {
    try {
      await ref
          .read(feedProvider.notifier)
          .loadFeed(feedType: type, force: true);
    } catch (e) {
      debugPrint('[Feed] load: $e');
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
      final data = await ref
          .read(networkServiceProvider)
          .getSuggestedConnections(limit: 30);
      if (!mounted) return;
      _suggestionPool
        ..clear()
        ..addAll(data);
      _shuffleSuggestions();

      _shuffleCount = 0;
      _suggestionTimer?.cancel();
      _suggestionTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
        _shuffleSuggestions();
        if (++_shuffleCount >= 10) timer.cancel();
      });
    } catch (e) {
      debugPrint('[Suggestions] $e');
    }
  }

  void _shuffleSuggestions() {
    if (!mounted) return;
    _suggestionPool.shuffle();
    ref.read(_suggestionsProvider.notifier).state =
        _suggestionPool.take(10).toList();
  }

  Future<void> _connect(dynamic user) async {
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    _suggestionPool.removeWhere((p) => p.id == user.id);
    ref.read(_suggestionsProvider.notifier).state =
        _suggestionPool.take(10).toList();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(user.id);
    } catch (e) {
      debugPrint('[Connect] $e');
      if (!mounted) return;
      _suggestionPool.insert(0, user);
      ref.read(_suggestionsProvider.notifier).state =
          _suggestionPool.take(10).toList();
      messenger.showSnackBar(const SnackBar(
          content: Text('Demande non envoyée. Réessayez.')));
    }
  }

  // ── Actions ──
  void _push(String path) {
    if (!mounted) return;
    try {
      context.push(path);
    } catch (e) {
      debugPrint('[Nav] $e');
    }
  }

  void _openChats() {
    HapticFeedback.selectionClick();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ChatListPage()));
  }

  void _createPost() {
    HapticFeedback.mediumImpact();
    CreatePostDialog.show(context);
  }

  Future<void> _createStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) {
      HapticFeedback.mediumImpact();
      await _loadStories();
    }
  }

  void _createSpace() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateAudioSpaceSheet(),
    );
  }

  void _viewStories(List<NetworkStory> stories) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => StoryViewer(stories: stories, initialIndex: 0)));
  }

  void _watchLive(Map<String, dynamic> s) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LiveViewerScreen(
        session: LiveSession(
          id: s['id']?.toString() ?? '',
          channelName: s['channel_name']?.toString() ?? '',
          title: s['title']?.toString() ?? 'Live',
          hostId: s['host_id']?.toString() ?? '',
          hostName: s['host_name']?.toString() ?? 'Hôte',
          hostAvatarUrl: s['host_avatar']?.toString(),
        ),
      ),
    ));
  }

  // ═══════════════════════ BUILD ═══════════════════════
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
          bottomNavigationBar: _bottomNav(l10n, unread),
          body: RefreshIndicator(
            color: Ent.violet,
            backgroundColor: Ent.card(context),
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics()),
              slivers: [
                _appBar(user.id, unread),
                SliverToBoxAdapter(
                    child: _composer(user.id, user.photoUrl)),
                SliverToBoxAdapter(
                    child: _stories(l10n, user.id, user.photoUrl,
                        lives.map((s) => '${s['host_id']}').toSet())),
                const SliverToBoxAdapter(child: AudioSpacesStrip()),
                SliverToBoxAdapter(child: _filters(l10n)),
                SliverToBoxAdapter(child: _discovery(l10n, lives)),
                feed.when(
                  loading: () => const SliverToBoxAdapter(child: _Shimmer()),
                  error: (e, _) => SliverToBoxAdapter(
                    child: _message(l10n,
                        l10n.t('network_error_generic', args: [e.toString()])),
                  ),
                  data: (posts) {
                    if (posts.isEmpty) {
                      return SliverToBoxAdapter(
                          child:
                              _message(l10n, l10n.t('network_empty_feed')));
                    }
                    return SliverList.builder(
                      itemCount: posts.length,
                      itemBuilder: (_, i) {
                        final post = posts[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: PostCard(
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
                          ),
                        );
                      },
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Barre du haut ──
  Widget _appBar(String uid, int unread) {
    return SliverAppBar(
      floating: true,
      snap: true,
      automaticallyImplyLeading: false,
      backgroundColor: Ent.card(context),
      surfaceTintColor: Colors.transparent,
      titleSpacing: 14,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              'assets/images/nyika_logo.png',
              width: 36,
              height: 36,
              errorBuilder: (_, __, ___) => Container(
                width: 36,
                height: 36,
                color: Ent.violet,
                child: const Icon(Icons.forum_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text.rich(TextSpan(
            style: TextStyle(fontSize: 21, color: Ent.textMain(context)),
            children: const [
              TextSpan(
                  text: 'Nyika',
                  style: TextStyle(
                      fontWeight: FontWeight.w900, color: Ent.violetLight)),
              TextSpan(
                  text: ' Social',
                  style: TextStyle(fontWeight: FontWeight.w400)),
            ],
          )),
        ]),
      ),
      actions: [
        _action(Icons.search_rounded, 'Rechercher',
            () => _push('/network/search')),
        _action(Icons.notifications_none_rounded, 'Notifications',
            () => _push('/network/notifications'),
            dot: true),
        _action(Icons.chat_bubble_outline_rounded, 'Discussions', _openChats,
            count: unread),
        GestureDetector(
          onTap: () => _push('/network/profile/$uid'),
          child: const Padding(
            padding: EdgeInsets.only(left: 4, right: 12),
            child: Icon(Icons.account_circle_rounded,
                size: 30, color: Ent.violetLight),
          ),
        ),
      ],
    );
  }

  Widget _badge(int count, Widget child, {bool dot = false}) {
    return Badge(
      isLabelVisible: dot || count > 0,
      backgroundColor: Ent.live,
      label: count > 0 ? Text(count > 99 ? '99+' : '$count') : null,
      child: child,
    );
  }

  Widget _action(IconData icon, String tooltip, VoidCallback onTap,
      {int count = 0, bool dot = false}) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
          backgroundColor: Ent.violet.withValues(alpha: .09)),
      icon: _badge(count, Icon(icon, size: 21, color: Ent.textMain(context)),
          dot: dot),
    );
  }

  // ── Zone de publication ──
  Widget _composer(String uid, String? photo) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: Ent.brand,
        borderRadius: BorderRadius.circular(Ent.rLg),
        boxShadow: Ent.shadow(Ent.violet, a: .35),
      ),
      child: Column(children: [
        Row(children: [
          GestureDetector(
            onTap: () => _push('/network/profile/$uid'),
            child: EntAvatar(size: 46, imageUrl: photo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _createPost,
              child: Container(
                height: 46,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(Ent.rPill),
                ),
                child: const Text('Quoi de neuf ?',
                    style: TextStyle(color: Colors.white, fontSize: 15)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _quick(Icons.edit_rounded, 'Publier', _createPost),
          _quick(Icons.auto_awesome_rounded, 'Story', _createStory),
          _quick(Icons.mic_rounded, 'Space', _createSpace),
        ]),
      ]),
    );
  }

  Widget _quick(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        icon: Icon(icon, size: 18),
        label: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  // ── Stories avec aperçu ──
  Widget _stories(AppLocalizations l10n, String uid, String? photo,
      Set<String> liveIds) {
    if (ref.watch(_loadingStoriesProvider)) {
      return const SizedBox(
          height: 196,
          child: Center(child: CircularProgressIndicator(color: Ent.violet)));
    }
    final mine = <NetworkStory>[];
    final others = <String, List<NetworkStory>>{};
    for (final s in ref.watch(_storiesProvider)) {
      if (s.userId == uid) {
        mine.add(s);
      } else {
        others.putIfAbsent(s.userId, () => []).add(s);
      }
    }
    final groups = others.entries.toList();

    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: groups.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          if (i == 0) {
            return EntStoryCard(
              isMe: true,
              hasStory: mine.isNotEmpty,
              isLive: liveIds.contains(uid),
              name: mine.isNotEmpty
                  ? l10n.t('network_your_story')
                  : l10n.t('network_create'),
              coverUrl: mine.isNotEmpty ? mine.first.imageUrl : photo,
              avatarUrl: mine.isNotEmpty ? mine.first.userAvatar : photo,
              onTap:
                  mine.isNotEmpty ? () => _viewStories(mine) : _createStory,
              onAdd: _createStory,
            );
          }
          final group = groups[i - 1];
          final first = group.value.first;
          return EntStoryCard(
            isMe: false,
            hasStory: true,
            isLive: liveIds.contains(group.key),
            name: first.userName.split(' ').first,
            coverUrl: first.imageUrl,
            avatarUrl: first.userAvatar,
            onTap: () => _viewStories(group.value),
          );
        },
      ),
    );
  }

  // ── Filtres ──
  Widget _filters(AppLocalizations l10n) {
    final current = ref.watch(_feedTypeProvider);
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        children: [
          for (final key in ['foryou', 'network', 'recent', 'popular'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(l10n.t('network_filter_$key')),
                selected: current == key,
                showCheckmark: false,
                selectedColor: Ent.violet,
                backgroundColor: Ent.card(context),
                side: BorderSide.none,
                shape: const StadiumBorder(),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: current == key
                      ? Colors.white
                      : Ent.textSecondary(context),
                ),
                onSelected: (_) {
                  if (current == key) return;
                  HapticFeedback.lightImpact();
                  ref.read(_feedTypeProvider.notifier).state = key;
                  _loadFeed(key);
                },
              ),
            ),
        ],
      ),
    );
  }

  // ── Découverte : lives + suggestions ──
  Widget _discovery(AppLocalizations l10n, List<Map<String, dynamic>> lives) {
    final people = ref.watch(_suggestionsProvider);
    if (people.isEmpty && lives.isEmpty) return const SizedBox.shrink();

    return Container(
      color: Ent.card(context),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(l10n.t('network_discover_title'),
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context))),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 154,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final s in lives)
                _personTile(
                  name: s['host_name']?.toString() ?? 'Hôte',
                  avatar: s['host_avatar']?.toString(),
                  isLive: true,
                  button: 'LIVE',
                  onTap: () => _watchLive(s),
                  onButton: () => _watchLive(s),
                ),
              for (final u in people)
                _personTile(
                  name: u.name,
                  avatar: u.avatar,
                  button: 'Connecter',
                  onTap: () => _push('/network/profile/${u.id}'),
                  onButton: () => _connect(u),
                ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _personTile({
    required String name,
    required String? avatar,
    required String button,
    required VoidCallback onTap,
    required VoidCallback onButton,
    bool isLive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 116,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Ent.violet.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(Ent.rMd),
        ),
        child: Column(children: [
          EntAvatar(size: 58, imageUrl: avatar, isLive: isLive, showRing: true),
          const SizedBox(height: 6),
          Text(name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: Ent.textMain(context))),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 30,
            child: FilledButton(
              onPressed: onButton,
              style: FilledButton.styleFrom(
                  backgroundColor: isLive ? Ent.live : Ent.violet,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero),
              child: Text(button,
                  maxLines: 1, style: const TextStyle(fontSize: 12)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _message(AppLocalizations l10n, String text) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(children: [
        const Icon(Icons.dynamic_feed_rounded,
            size: 44, color: Ent.violetLight),
        const SizedBox(height: 12),
        Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Ent.textSecondary(context))),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _refresh,
          style: FilledButton.styleFrom(
              backgroundColor: Ent.violet, foregroundColor: Colors.white),
          child: Text(l10n.t('common_refresh')),
        ),
      ]),
    );
  }

  // ── Partage ──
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
              messenger.showSnackBar(SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text(l10n.t('network_link_copied'))));
              try {
                await ref.read(networkServiceProvider).sharePost(postId);
              } catch (e) {
                debugPrint('[Share] $e');
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.close_rounded, color: Ent.zincLight),
            title: Text(l10n.t('common_close')),
            onTap: () => Navigator.pop(sheet),
          ),
        ]),
      ),
    );
  }

  // ── Navigation basse ──
  Widget _bottomNav(AppLocalizations l10n, int unread) {
    return ValueListenableBuilder<bool>(
      valueListenable: _navVisible,
      builder: (_, visible, child) => IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOutCubic,
          offset: visible ? Offset.zero : const Offset(0, 1.6),
          child: child,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: EntGlass(
            radius: 30,
            alpha: .94,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              _nav(Icons.home_rounded, l10n.t('network_nav_home'), () {
                if (!_scroll.hasClients) return;
                _scroll.animateTo(0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut);
              }, active: true),
              _nav(Icons.explore_outlined, l10n.t('network_nav_discover'),
                  () => _push('/network/discover')),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: l10n.t('network_nav_post'),
                    child: GestureDetector(
                      onTap: _createPost,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: Ent.brand,
                          shape: BoxShape.circle,
                          boxShadow: Ent.shadow(Ent.violet, a: .45),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
              ),
              _nav(Icons.mail_outline_rounded,
                  l10n.t('network_nav_messages'),
                  () => _push('/network/messages')),
              _nav(Icons.diversity_3_outlined,
                  l10n.t('network_nav_communities'),
                  () => _push('/network/communities')),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _nav(IconData icon, String label, VoidCallback onTap,
      {bool active = false}) {
    final color = active ? Ent.violetLight : Ent.textSecondary(context);
    return Expanded(
      child: InkResponse(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 3),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                  color: color)),
        ]),
      ),
    );
  }
}

// ═══════════════════════ CARTE STORY ═══════════════════════
class EntStoryCard extends StatelessWidget {
  final bool isMe, hasStory, isLive;
  final String name;
  final String? coverUrl, avatarUrl;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  const EntStoryCard({
    super.key,
    required this.isMe,
    required this.hasStory,
    this.isLive = false,
    required this.name,
    this.coverUrl,
    this.avatarUrl,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final image = (coverUrl?.isNotEmpty ?? false) ? coverUrl : avatarUrl;
    const fallback = DecoratedBox(decoration: BoxDecoration(gradient: Ent.brand));

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Ent.rMd),
        child: SizedBox(
          width: 112,
          child: Stack(fit: StackFit.expand, children: [
            if (image?.isNotEmpty ?? false)
              CachedNetworkImage(
                imageUrl: image!,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              )
            else
              fallback,
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Ent.violetDeep.withValues(alpha: .9),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: EntAvatar(
                size: 36,
                imageUrl: avatarUrl,
                isLive: isLive,
                showRing: hasStory,
              ),
            ),
            if (isMe)
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: onAdd,
                  child: const CircleAvatar(
                    radius: 13,
                    backgroundColor: Ent.violet,
                    child: Icon(Icons.add, size: 18, color: Colors.white),
                  ),
                ),
              ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Text(
                isLive ? 'LIVE · $name' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ═══════════════════════ SHIMMER ═══════════════════════
class _Shimmer extends StatefulWidget {
  const _Shimmer();

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: .4, end: 1).animate(_controller),
      child: Column(children: [
        for (var i = 0; i < 3; i++)
          Container(
            height: 260,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(16),
            color: Ent.card(context),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const CircleAvatar(
                    radius: 21, backgroundColor: Color(0x337000B5)),
                const SizedBox(width: 12),
                Container(
                    width: 140, height: 12, color: const Color(0x337000B5)),
              ]),
              const SizedBox(height: 16),
              Expanded(child: Container(color: const Color(0x227000B5))),
            ]),
          ),
      ]),
    );
  }
}
