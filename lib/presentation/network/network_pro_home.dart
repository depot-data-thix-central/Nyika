// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// NYIKA SOCIAL — Home « Radar & Statut » (Design Noir/Vert Premium)
// Héro = STATUT · Radar = personnes autour · Reels · Stats · Actions rapides
// Stories · Fil en cartes arrondies · Nav pilule 5 boutons.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:nyika_social/core/theme/thix_design_policy.dart';
import 'package:nyika_social/models/network_story.dart';
import 'package:nyika_social/features/network/data/network_service_provider.dart';
import 'package:nyika_social/features/network/presentation/providers/feed_provider.dart';
import 'package:nyika_social/features/auth/presentation/providers/auth_controller.dart';
import 'package:nyika_social/l10n/app_localizations.dart';

import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/post_card_parts.dart';
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';

import 'package:nyika_social/presentation/network/live/create_audio_space_sheet.dart';

// ════════════════════════════════════════════════════════════════════════════
// DESIGN TOKENS — NOIR premium + VERT vivant
// ════════════════════════════════════════════════════════════════════════════
class Ent {
  Ent._();

  static const Color noir = Color(0xFF0A0A0B);
  static const Color noirSoft = Color(0xFF1F2023);
  static const Color green = Color(0xFF16A34A);
  static const Color greenDeep = Color(0xFF15803D);
  static const Color greenSoft = Color(0xFF4ADE80);

  static const Color ink = noir;
  static const Color inkSoft = noirSoft;
  static const Color zinc = Color(0xFF6B7280);
  static const Color zincLight = Color(0xFF9CA3AF);
  static const Color mist = Color(0xFFE5E7EB);

  static const Color live = Color(0xFFE5484D);
  static const Color success = green;

  // Alias compat (or/violet historiques → vert NYIKA)
  static const Color gold = green;
  static const Color goldDeep = greenDeep;
  static const Color violet = green;
  static const Color violetDeep = greenDeep;

  // Pastels des cartes Radar (maquette)
  static const Color rose = Color(0xFFFBE9EC);
  static const Color blue = Color(0xFFE8EDFB);
  static const Color mint = Color(0xFFE5F6EB);
  static const Color amber = Color(0xFFFDF3E0);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [green, greenDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;

  static List<BoxShadow> shadow(
    Color base, {
    double a = 0.05,
    double blur = 12,
    double y = 3,
  }) =>
      [
        BoxShadow(
          color: base.withValues(alpha: a),
          blurRadius: blur,
          offset: Offset(0, y),
        )
      ];

  static Color surface(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF0E0F11)
          : const Color(0xFFF3F4F6);
  static Color card(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF17181C)
          : Colors.white;
  static Color textMain(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFFF5F6F7)
          : noir;
  static Color textSecondary(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? zincLight : zinc;

  static const Gradient storyRing = LinearGradient(
    colors: [green, greenSoft, greenDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

String _t(AppLocalizations l10n, String key, String fb, {List<String>? args}) {
  final v = l10n.t(key, args: args);
  return (v.isEmpty || v == key) ? fb : v;
}

// ════════════════════════════════════════════════════════════════════════════
// PROVIDERS
// ════════════════════════════════════════════════════════════════════════════
final _storiesProvider = StateProvider<List<NetworkStory>>((ref) => []);
final _loadingStoriesProvider = StateProvider<bool>((ref) => true);
final _feedTypeProvider = StateProvider<String>((ref) => 'foryou');
final _suggestionsProvider = StateProvider<List<dynamic>>((ref) => []);
final _navVisibleProvider = StateProvider<bool>((ref) => true);

final activeLiveSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) async* {
  try {
    await for (final rows in Supabase.instance.client
        .from('live_sessions')
        .stream(primaryKey: ['id'])
        .eq('status', 'live')
        .limit(10)) {
      yield rows;
    }
  } catch (e) {
    debugPrint('[LiveSessions] stream unavailable: $e');
    yield const <Map<String, dynamic>>[];
  }
});

// ════════════════════════════════════════════════════════════════════════════
// VERRE DÉPOLI (compat)
// ════════════════════════════════════════════════════════════════════════════
class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  final double alpha;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;

  const EntGlass({
    super.key,
    required this.child,
    this.radius = Ent.rLg,
    this.alpha = 0.72,
    this.blur = 14,
    this.padding,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (tint ?? (isDark ? Ent.inkSoft : Colors.white))
                .withValues(alpha: isDark ? min(alpha, 0.85) : alpha),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.9),
              width: 1,
            ),
            boxShadow: Ent.shadow(Ent.noir, a: isDark ? 0.30 : 0.06),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// AVATAR CIRCULAIRE (compat)
// ════════════════════════════════════════════════════════════════════════════
class EntAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final bool isLive;
  final bool showRing;
  final bool ringSeen;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ringColor = isDark ? Colors.white.withValues(alpha: 0.14) : Ent.mist;

    Widget avatar = Container(
      width: size,
      height: size,
      padding: showRing ? const EdgeInsets.all(2) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: (showRing && !ringSeen && !isLive) ? Ent.storyRing : null,
        color: (showRing && !ringSeen && !isLive) ? null : ringColor,
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isLive ? Ent.live : (isDark ? Ent.inkSoft : Colors.white),
            width: 1.6,
          ),
        ),
        child: ClipOval(
          child: (imageUrl != null && imageUrl!.isNotEmpty)
              ? CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: Ent.surface(context)),
                  errorWidget: (_, __, ___) => Icon(
                    Icons.person_rounded,
                    size: size * 0.45,
                    color: Ent.zincLight,
                  ),
                )
              : Container(
                  color: Ent.surface(context),
                  child: Icon(
                    Icons.person_rounded,
                    size: size * 0.45,
                    color: Ent.zincLight,
                  ),
                ),
        ),
      ),
    );

    if (isLive) {
      return Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Ent.live, Color(0xFFB91C1C)]),
        ),
        child: avatar,
      );
    }
    return avatar;
  }
}

/// Carte story rectangle haut (compat)
class EntStoryCard extends StatelessWidget {
  final bool isMe;
  final bool hasStory;
  final bool isLive;
  final String name;
  final String? coverUrl;
  final String? avatarUrl;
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
    final bg = (coverUrl != null && coverUrl!.isNotEmpty)
        ? coverUrl
        : (avatarUrl != null && avatarUrl!.isNotEmpty ? avatarUrl : null);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 104,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Ent.rMd),
          boxShadow: Ent.shadow(
            Ent.noir,
            a: isDark ? 0.35 : 0.10,
            blur: 10,
            y: 3,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Ent.rMd),
                child: bg != null
                    ? CachedNetworkImage(
                        imageUrl: bg,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            Container(color: Ent.surface(context)),
                        errorWidget: (_, __, ___) =>
                            Container(color: Ent.surface(context)),
                      )
                    : Container(color: Ent.surface(context)),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Ent.rMd),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Ent.noir.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: Ent.s2,
              left: Ent.s2,
              child: EntAvatar(
                size: 30,
                imageUrl: avatarUrl,
                isLive: isLive,
                showRing: !isMe && !isLive,
              ),
            ),
            if (isMe)
              Positioned(
                top: 24,
                left: 24,
                child: GestureDetector(
                  onTap: onAdd,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Ent.green,
                      border: Border.all(color: Colors.white, width: 1.6),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: Ent.s2 + 2,
              left: Ent.s2 + 2,
              right: Ent.s2 + 2,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ThixPolicy.captionStyle.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  shadows: const [
                    Shadow(color: Colors.black45, blurRadius: 4),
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

// ════════════════════════════════════════════════════════════════════════════
// LOGO NYIKA — carré noir, N blanc, point vert
// ════════════════════════════════════════════════════════════════════════════
class _NyikaLogo extends StatelessWidget {
  final double size;
  const _NyikaLogo({this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Ent.noir,
            borderRadius: BorderRadius.circular(size * 0.28),
            boxShadow: Ent.shadow(Ent.noir, a: 0.25, blur: 8, y: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            'N',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: size * 0.52,
              height: 1,
            ),
          ),
        ),
        Positioned(
          top: -2,
          right: -2,
          child: Container(
            width: size * 0.26,
            height: size * 0.26,
            decoration: BoxDecoration(
              color: Ent.green,
              shape: BoxShape.circle,
              border: Border.all(color: Ent.surface(context), width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE
// ════════════════════════════════════════════════════════════════════════════
class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});

  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _radarKey = GlobalKey();
  DateTime? _lastRefreshTime;
  static const _refreshCooldown = Duration(seconds: 60);
  bool _isLoadingMore = false;
  bool _scanning = false;
  int _activeNav = 0;
  Timer? _scrollDebounce;
  Timer? _navStopTimer;
  Timer? _suggestionTimer;
  int _suggestionRefreshCount = 0;
  static const int _maxSuggestions = 100;
  static const int _maxSuggestionRefreshes = 10;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;

    _scrollDebounce?.cancel();
    _scrollDebounce = Timer(const Duration(milliseconds: 150), () {
      if (pos.pixels >= pos.maxScrollExtent - 700 && !_isLoadingMore) {
        final notifier = ref.read(feedProvider.notifier);
        if (!ref.read(feedProvider).isLoading && notifier.hasMore) {
          _isLoadingMore = true;
          notifier.loadMore().whenComplete(() {
            if (mounted) _isLoadingMore = false;
          });
        }
      }
      final dir = pos.userScrollDirection;
      final navVisible = ref.read(_navVisibleProvider.notifier);
      if (dir == ScrollDirection.reverse) {
        if (navVisible.state) navVisible.state = false;
      } else if (dir == ScrollDirection.forward) {
        if (!navVisible.state) navVisible.state = true;
      }
    });

    _navStopTimer?.cancel();
    _navStopTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        final navVisible = ref.read(_navVisibleProvider.notifier);
        if (!navVisible.state) navVisible.state = true;
      }
    });
  }

  Future<void> _init() async {
    final now = DateTime.now();
    final needsRefresh = _lastRefreshTime == null ||
        now.difference(_lastRefreshTime!) > _refreshCooldown;
    final feedType = ref.read(_feedTypeProvider);
    await ref
        .read(feedProvider.notifier)
        .loadFeed(feedType: feedType, force: needsRefresh);
    if (needsRefresh) _lastRefreshTime = now;
    await Future.wait([_loadStories(), _loadSuggestions()]);
  }

  Future<void> _loadStories() async {
    try {
      final data = await ref.read(networkServiceProvider).getActiveStories();
      ref.read(_storiesProvider.notifier).state = data;
      ref.read(_loadingStoriesProvider.notifier).state = false;
    } catch (e) {
      debugPrint('[Stories] Load error: $e');
      ref.read(_loadingStoriesProvider.notifier).state = false;
    }
  }

  Future<void> _loadSuggestions() async {
    try {
      final data = await ref
          .read(networkServiceProvider)
          .getSuggestedConnections(limit: 30);
      final current = ref.read(_suggestionsProvider);
      final merged = [...current, ...data].take(_maxSuggestions).toList();
      ref.read(_suggestionsProvider.notifier).state = merged;
      _shuffleSuggestions();
      _suggestionTimer?.cancel();
      if (_suggestionRefreshCount < _maxSuggestionRefreshes) {
        _suggestionTimer = Timer.periodic(const Duration(minutes: 1), (_) {
          _suggestionRefreshCount++;
          if (_suggestionRefreshCount >= _maxSuggestionRefreshes) {
            _suggestionTimer?.cancel();
          } else {
            _shuffleSuggestions();
          }
        });
      }
    } catch (e) {
      debugPrint('[Suggestions] Load error: $e');
    }
  }

  void _shuffleSuggestions() {
    final suggestions = ref.read(_suggestionsProvider);
    if (suggestions.isEmpty || !mounted) return;
    final list = List<dynamic>.from(suggestions)..shuffle(Random());
    ref.read(_suggestionsProvider.notifier).state = list.take(10).toList();
  }

  Future<void> _scanRadar() async {
    if (_scanning) return;
    HapticFeedback.mediumImpact();
    setState(() => _scanning = true);
    ref.read(_suggestionsProvider.notifier).state = [];
    await _loadSuggestions();
    await Future.delayed(const Duration(milliseconds: 700));
    if (mounted) setState(() => _scanning = false);
  }

  Future<void> _connect(dynamic u) async {
    final id = '${u.id}';
    final name = '${u.name}'.split(' ').first;
    HapticFeedback.selectionClick();
    ref.read(_suggestionsProvider.notifier).state =
        ref.read(_suggestionsProvider).where((s) => '${s.id}' != id).toList();
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Ent.green,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Ent.rPill),
          ),
          content: Text('Demande envoyée à $name'),
        ),
      );
    } catch (e) {
      debugPrint('[Radar] connect error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Ent.live,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Ent.rPill),
            ),
            content: const Text('Connexion impossible. Réessayez.'),
          ),
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    final feedType = ref.read(_feedTypeProvider);
    await ref
        .read(feedProvider.notifier)
        .loadFeed(feedType: feedType, force: true);
    _lastRefreshTime = DateTime.now();
    await Future.wait([_loadStories(), _loadSuggestions()]);
    ref.invalidate(activeLiveSessionsProvider);
  }

  Future<void> _openCreateStory() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) {
      HapticFeedback.mediumImpact();
      await _loadStories();
    }
  }

  void _openCreatePost() {
    HapticFeedback.selectionClick();
    CreatePostDialog.show(context);
  }

  void _openCreateAudioSpace() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateAudioSpaceSheet(),
    );
  }

  void _safePush(String path) {
    if (!mounted) return;
    try {
      context.push(path);
    } catch (e) {
      debugPrint('[Nav] Push error: $e');
    }
  }

  void _openChat() {
    HapticFeedback.selectionClick();
    try {
      context.go('/chat');
    } catch (e) {
      debugPrint('[Nav] Chat error: $e');
    }
  }

  void _scrollToRadar() {
    setState(() => _activeNav = 1);
    final ctx = _radarKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
        alignment: 0.08,
      );
    }
  }

  Future<void> _openComments(String postId) async =>
      _safePush('/network/comments/$postId');

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollDebounce?.cancel();
    _navStopTimer?.cancel();
    _suggestionTimer?.cancel();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final authAsync = ref.watch(authControllerProvider);
    final feedAsync = ref.watch(feedProvider);
    final currentUser = authAsync.valueOrNull;

    final liveSessions = ref.watch(activeLiveSessionsProvider).valueOrNull ??
        const <Map<String, dynamic>>[];
    final liveHostIds = liveSessions
        .map((s) => s['host_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final feedPosts = feedAsync.valueOrNull ?? const [];

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: Ent.surface(context),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _NyikaLogo(size: 52),
              const SizedBox(height: Ent.s3),
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Ent.green,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go('/');
      },
      child: Scaffold(
        backgroundColor: Ent.surface(context),
        body: Stack(
          children: [
            RefreshIndicator(
              color: Ent.green,
              backgroundColor: Ent.card(context),
              onRefresh: _onRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(l10n, currentUser.displayName),
                  ),
                  SliverToBoxAdapter(
                    child: _buildHeroStatut(
                      l10n,
                      currentUser.id,
                      currentUser.photoUrl,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildStatsChips(
                      liveSessions.length,
                      ref.watch(_suggestionsProvider).length,
                      ref.watch(_storiesProvider).length,
                    ),
                  ),
                  SliverToBoxAdapter(child: _buildQuickActions(l10n)),
                  SliverToBoxAdapter(
                    child: _buildStoriesRow(
                      l10n,
                      currentUser.id,
                      liveHostIds,
                      currentUser.photoUrl,
                    ),
                  ),
                  SliverToBoxAdapter(child: _buildRadar(l10n, liveHostIds)),
                  if (feedPosts.any((p) => p.hasVideos && p.videoUrls.isNotEmpty))
                    SliverToBoxAdapter(child: _buildReels(l10n, feedPosts)),
                  const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  SliverToBoxAdapter(child: _buildFeedHeader(l10n)),
                  feedAsync.when(
                    loading: () => SliverToBoxAdapter(
                      child: _buildShimmerFeed(context),
                    ),
                    error: (e, _) => SliverToBoxAdapter(
                      child: _feedCard(
                        child: Padding(
                          padding: const EdgeInsets.all(Ent.s5),
                          child: Center(
                            child: Text(
                              _t(
                                l10n,
                                'network_error_generic',
                                'Erreur : $e',
                                args: ['$e'],
                              ),
                              style: ThixPolicy.bodyStyle.copyWith(
                                color: Ent.live,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    data: (posts) {
                      if (posts.isEmpty) {
                        return SliverToBoxAdapter(
                          child: _feedCard(child: _buildEmpty(l10n)),
                        );
                      }
                      return SliverList.builder(
                        itemCount: posts.length,
                        itemBuilder: (c, i) {
                          final post = posts[i];
                          return _feedCard(
                            child: PostCard(
                              key: ValueKey(post.id),
                              post: post,
                              currentProfileId: currentUser.id,
                              isFirst: i == 0,
                              onLike: null,
                              onComment: () => _openComments(post.id),
                              onShare: () => _showShareSheet(l10n, post),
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
            Consumer(
              builder: (context, ref, _) {
                final visible = ref.watch(_navVisibleProvider);
                return Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildBottomNav(currentUser.id, visible),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rXl),
        boxShadow: Ent.shadow(Ent.noir, a: 0.06, blur: 14, y: 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _buildHeader(AppLocalizations l10n, String? displayName) {
    final first = (displayName ?? '').trim().split(' ').first;
    final hour = DateTime.now().hour;
    final hello = hour < 18
        ? _t(l10n, 'nyika_hello_day', 'Bonjour')
        : _t(l10n, 'nyika_hello_evening', 'Bonsoir');
    final top = MediaQuery.of(context).padding.top;

    return Padding(
      padding: EdgeInsets.fromLTRB(Ent.s4, top + Ent.s2, Ent.s4, Ent.s2),
      child: Row(
        children: [
          const _NyikaLogo(size: 38),
          const SizedBox(width: Ent.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  first.isEmpty ? hello : '$hello, $first',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Ent.textMain(context),
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  _t(
                    l10n,
                    'nyika_header_sub',
                    'Prêt à partager votre journée ?',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Ent.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          _CircleBtn(
            icon: Icons.notifications_none_rounded,
            badge: true,
            onTap: () => _safePush('/network/notifications'),
          ),
          const SizedBox(width: Ent.s2),
          _CircleBtn(
            icon: Icons.chat_bubble_outline_rounded,
            iconColor: Ent.green,
            onTap: _openChat,
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStatut(
    AppLocalizations l10n,
    String currentUserId,
    String? avatarUrl,
  ) {
    final stories = ref.watch(_storiesProvider);
    final myStories = stories.where((s) => s.userId == currentUserId).toList();
    final hasStory = myStories.isNotEmpty;
    final cover = hasStory
        ? (myStories.first.imageUrl.isNotEmpty
            ? myStories.first.imageUrl
            : myStories.first.userAvatar)
        : avatarUrl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: GestureDetector(
        onTap: hasStory
            ? () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        StoryViewer(stories: myStories, initialIndex: 0),
                  ),
                )
            : _openCreateStory,
        child: Container(
          height: 250,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: Ent.shadow(Ent.noir, a: 0.18, blur: 20, y: 8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover != null && cover.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: cover,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: Ent.noir),
                  errorWidget: (_, __, ___) => Container(color: Ent.noir),
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Ent.noir, Ent.noirSoft, Color(0xFF14532D)],
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Ent.noir.withValues(alpha: 0.25),
                      Colors.transparent,
                      Ent.noir.withValues(alpha: 0.72),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(Ent.rPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Ent.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        hasStory
                            ? _t(l10n, 'nyika_statut_live', 'Statut en ligne')
                            : _t(
                                l10n,
                                'nyika_statut_idle',
                                'Aucun statut actif',
                              ),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Ent.noir,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Connectez',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      'Partagez',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Ent.greenSoft,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      'Créez',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _t(
                        l10n,
                        'nyika_hero_sub',
                        'Votre statut atteint tout votre réseau, en direct.',
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: hasStory
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => StoryViewer(
                                    stories: myStories,
                                    initialIndex: 0,
                                  ),
                                ),
                              )
                          : _openCreateStory,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(Ent.rPill),
                          boxShadow: Ent.shadow(
                            Ent.noir,
                            a: 0.3,
                            blur: 10,
                            y: 3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: const BoxDecoration(
                                color: Ent.noir,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                hasStory
                                    ? Icons.play_arrow_rounded
                                    : Icons.add_photo_alternate_outlined,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Text(
                              hasStory
                                  ? _t(
                                      l10n,
                                      'nyika_hero_cta_view',
                                      'Voir ma story',
                                    )
                                  : _t(
                                      l10n,
                                      'nyika_hero_cta_post',
                                      'Publier un statut',
                                    ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Ent.noir,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsChips(int lives, int radar, int stories) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          _StatChip(
            icon: Icons.videocam_rounded,
            color: Ent.live,
            value: '$lives',
            label: 'Lives en cours',
          ),
          const SizedBox(width: 8),
          _StatChip(
            icon: Icons.group_outlined,
            color: Ent.green,
            value: '$radar',
            label: 'Profils radar',
          ),
          const SizedBox(width: 8),
          _StatChip(
            icon: Icons.star_rounded,
            color: const Color(0xFFF59E0B),
            value: '$stories',
            label: 'Stories actives',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          _QuickAction(
            icon: Icons.edit_note_rounded,
            bg: Ent.rose,
            fg: const Color(0xFFB42318),
            label: _t(l10n, 'nyika_qa_post', 'Publier'),
            onTap: _openCreatePost,
          ),
          const SizedBox(width: 8),
          _QuickAction(
            icon: Icons.photo_camera_rounded,
            bg: Ent.blue,
            fg: const Color(0xFF3538CD),
            label: _t(l10n, 'nyika_qa_story', 'Story'),
            onTap: _openCreateStory,
          ),
          const SizedBox(width: 8),
          _QuickAction(
            icon: Icons.mic_rounded,
            bg: Ent.mint,
            fg: Ent.greenDeep,
            label: 'Space',
            onTap: _openCreateAudioSpace,
          ),
          const SizedBox(width: 8),
          _QuickAction(
            icon: Icons.radar_rounded,
            bg: Ent.amber,
            fg: const Color(0xFFB54708),
            label: _t(l10n, 'nyika_qa_radar', 'Radar'),
            onTap: _scanRadar,
          ),
        ],
      ),
    );
  }

  Widget _buildStoriesRow(
    AppLocalizations l10n,
    String currentUserId,
    Set<String> liveHostIds,
    String? avatarUrl,
  ) {
    final loading = ref.watch(_loadingStoriesProvider);
    final stories = ref.watch(_storiesProvider);
    if (loading) {
      return SizedBox(
        height: 86,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: 6,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: Ent.mist,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 40,
                height: 8,
                decoration: BoxDecoration(
                  color: Ent.mist,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final myStories = stories.where((s) => s.userId == currentUserId).toList();
    final Map<String, List<NetworkStory>> grouped = {};
    for (final s in stories) {
      if (s.userId != currentUserId) {
        grouped.putIfAbsent(s.userId, () => []).add(s);
      }
    }
    final others = grouped.keys.toList();

    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: others.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (c, i) {
          if (i == 0) {
            final myAvatar =
                myStories.isNotEmpty ? myStories.first.userAvatar : avatarUrl;
            return _StoryDot(
              label: _t(l10n, 'nyika_you', 'Vous'),
              imageUrl: myAvatar,
              isMe: true,
              isLive: liveHostIds.contains(currentUserId),
              onTap: myStories.isNotEmpty
                  ? () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StoryViewer(
                            stories: myStories,
                            initialIndex: 0,
                          ),
                        ),
                      )
                  : _openCreateStory,
              onAdd: _openCreateStory,
            );
          }
          final userId = others[i - 1];
          final userStories = grouped[userId]!;
          final first = userStories.first;
          return _StoryDot(
            label: first.userName.split(' ').first,
            imageUrl: first.userAvatar,
            isMe: false,
            isLive: liveHostIds.contains(userId),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    StoryViewer(stories: userStories, initialIndex: 0),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRadar(AppLocalizations l10n, Set<String> liveHostIds) {
    final suggestions = ref.watch(_suggestionsProvider);
    const pastels = [Ent.rose, Ent.blue, Ent.mint, Ent.amber];
    const fgs = [
      Color(0xFFB42318),
      Color(0xFF3538CD),
      Color(0xFF15803D),
      Color(0xFFB54708),
    ];

    return Container(
      key: _radarKey,
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Ent.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    size: 15,
                    color: Ent.green,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _t(l10n, 'nyika_radar_title', 'Radar autour de vous'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Ent.textMain(context),
                    letterSpacing: -0.2,
                  ),
                ),
                const Spacer(),
                _scanning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Ent.green,
                        ),
                      )
                    : GestureDetector(
                        onTap: _scanRadar,
                        child: Text(
                          _t(l10n, 'nyika_radar_scan', 'Scanner'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Ent.green,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 178,
            child: suggestions.isEmpty
                ? Center(
                    child: Text(
                      _scanning
                          ? _t(
                              l10n,
                              'nyika_radar_scanning',
                              'Scan en cours…',
                            )
                          : _t(
                              l10n,
                              'nyika_radar_empty',
                              'Lancez un scan pour trouver des profils',
                            ),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Ent.textSecondary(context),
                      ),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: suggestions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (c, i) {
                      final u = suggestions[i];
                      final name = '${u.name}';
                      final avatar = u.avatar as String?;
                      final id = '${u.id}';
                      final pastel = pastels[i % pastels.length];
                      final fg = fgs[i % fgs.length];
                      final isLive = liveHostIds.contains(id);
                      return GestureDetector(
                        onTap: () => _safePush('/network/profile/$id'),
                        child: Container(
                          width: 178,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: pastel,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      Icons.person_search_rounded,
                                      size: 15,
                                      color: fg,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: isLive ? Ent.live : Ent.green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Ent.noir,
                                ),
                              ),
                              Text(
                                isLive
                                    ? _t(
                                        l10n,
                                        'nyika_radar_live',
                                        'En live maintenant',
                                      )
                                    : _t(
                                        l10n,
                                        'nyika_radar_near',
                                        'Suggestion proche',
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Ent.noir.withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  EntAvatar(size: 26, imageUrl: avatar),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isLive ? 'LIVE' : 'NYIKA',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                        color: isLive
                                            ? Ent.live
                                            : Ent.greenDeep,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _connect(u),
                                    child: Text(
                                      _t(
                                        l10n,
                                        'nyika_radar_connect',
                                        'Connecter',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Ent.noir,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () => _connect(u),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.add_rounded,
                                        size: 15,
                                        color: Ent.noir,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildReels(AppLocalizations l10n, List<dynamic> posts) {
    final reels =
        posts.where((p) => p.hasVideos && p.videoUrls.isNotEmpty).take(10).toList();
    if (reels.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Ent.noir,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.movie_filter_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _t(l10n, 'nyika_reels', 'Reels'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _safePush('/network/discover'),
                child: Text(
                  _t(l10n, 'nyika_see_all', 'Tout voir'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Ent.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 186,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: reels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final post = reels[i];
              final url = post.videoUrls.first as String;
              final caption = pcPlainText('${post.content}').split('\n').first;
              return GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PcFullScreenVideoPlayer(videoUrl: url),
                  ),
                ),
                child: Container(
                  width: 112,
                  decoration: BoxDecoration(
                    color: Ent.noir,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: Ent.shadow(
                      Ent.noir,
                      a: 0.18,
                      blur: 10,
                      y: 4,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PcVideoThumbTile(
                        videoUrl: url,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PcFullScreenVideoPlayer(videoUrl: url),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                pcCount(post.likesCount as int),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 8,
                        child: Text(
                          caption.isEmpty ? 'Reel' : caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeedHeader(AppLocalizations l10n) {
    final feedType = ref.watch(_feedTypeProvider);
    final filters = {
      'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
      'network': _t(l10n, 'network_filter_network', 'Réseau'),
      'recent': _t(l10n, 'network_filter_recent', 'Récents'),
      'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(l10n, 'nyika_feed_title', "Fil d'actualité"),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Ent.textMain(context),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: filters.entries.map((e) {
                final active = feedType == e.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      if (active) return;
                      ref.read(_feedTypeProvider.notifier).state = e.key;
                      ref
                          .read(feedProvider.notifier)
                          .loadFeed(feedType: e.key, force: true);
                      _lastRefreshTime = DateTime.now();
                      HapticFeedback.lightImpact();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? Ent.noir : Ent.card(context),
                        borderRadius: BorderRadius.circular(Ent.rPill),
                        border: Border.all(
                          color: active ? Ent.noir : Ent.mist,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : Ent.textSecondary(context),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerFeed(BuildContext context) {
    return _Shimmer(
      child: Column(
        children: List.generate(
          2,
          (i) => Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            padding: const EdgeInsets.all(Ent.s4),
            decoration: BoxDecoration(
              color: Ent.card(context),
              borderRadius: BorderRadius.circular(Ent.rXl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Ent.mist,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: Ent.s2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 11,
                            width: 130,
                            decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 8,
                            width: 84,
                            decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Ent.s3),
                Container(
                  height: 9,
                  decoration: BoxDecoration(
                    color: Ent.mist,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  height: 9,
                  width: 200,
                  decoration: BoxDecoration(
                    color: Ent.mist,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: Ent.s3),
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Ent.mist,
                    borderRadius: BorderRadius.circular(Ent.rMd),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(Ent.s5),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(Ent.s4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Ent.green.withValues(alpha: 0.10),
            ),
            child: const Icon(
              Icons.feed_outlined,
              size: 26,
              color: Ent.green,
            ),
          ),
          const SizedBox(height: Ent.s2),
          Text(
            _t(
              l10n,
              'network_empty_feed',
              'Rien à afficher pour le moment',
            ),
            style: ThixPolicy.bodyStyle.copyWith(
              color: Ent.textSecondary(context),
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: Ent.s3),
          OutlinedButton.icon(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 15),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ent.green,
              side: BorderSide(
                color: Ent.green.withValues(alpha: 0.35),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Ent.rPill),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: Ent.s3,
                vertical: 6,
              ),
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            label: Text(_t(l10n, 'common_refresh', 'Actualiser')),
          ),
        ],
      ),
    );
  }

  void _showShareSheet(AppLocalizations l10n, dynamic post) {
    final link = 'https://thix.id/network/post/${post.id}';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => EntGlass(
        radius: 22,
        alpha: 0.97,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Ent.s3),
              Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: Ent.zincLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: Ent.s2),
              ListTile(
                dense: true,
                leading: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Ent.green.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.link_rounded,
                    color: Ent.green,
                    size: 18,
                  ),
                ),
                title: Text(
                  _t(l10n, 'network_copy_link', 'Copier le lien'),
                  style: ThixPolicy.bodyStyle.copyWith(
                    color: Ent.textMain(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  try {
                    await ref
                        .read(networkServiceProvider)
                        .sharePost('${post.id}');
                  } catch (e) {
                    debugPrint('[Share] Error: $e');
                  }
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: Ent.noir,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Ent.rPill),
                        ),
                        content: Text(
                          _t(l10n, 'network_link_copied', 'Lien copié'),
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                dense: true,
                leading: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Ent.zincLight.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Ent.zinc,
                    size: 18,
                  ),
                ),
                title: Text(
                  _t(l10n, 'common_close', 'Fermer'),
                  style: ThixPolicy.bodyStyle.copyWith(
                    color: Ent.textMain(context),
                    fontSize: 13.5,
                  ),
                ),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: Ent.s2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav(String currentUserId, bool visible) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOutCubic,
      offset: visible ? Offset.zero : const Offset(0, 1.8),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Center(
                child: Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: isDark ? Ent.noirSoft : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: Ent.shadow(
                      Ent.noir,
                      a: isDark ? 0.5 : 0.16,
                      blur: 22,
                      y: 8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PillNav(
                        icon: Icons.home_rounded,
                        active: _activeNav == 0,
                        onTap: () {
                          setState(() => _activeNav = 0);
                          _scrollController.animateTo(
                            0,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOut,
                          );
                        },
                      ),
                      const SizedBox(width: 6),
                      _PillNav(
                        icon: Icons.radar_rounded,
                        active: _activeNav == 1,
                        onTap: _scrollToRadar,
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: _openCreatePost,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Ent.noir,
                            shape: BoxShape.circle,
                            boxShadow: Ent.shadow(
                              Ent.noir,
                              a: 0.35,
                              blur: 12,
                              y: 4,
                            ),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _PillNav(
                        icon: Icons.chat_bubble_outline_rounded,
                        active: false,
                        onTap: _openChat,
                      ),
                      const SizedBox(width: 6),
                      _PillNav(
                        icon: Icons.person_outline_rounded,
                        active: false,
                        onTap: () =>
                            _safePush('/network/profile/$currentUserId'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// COMPOSANTS
// ════════════════════════════════════════════════════════════════════════════
class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badge;
  final Color? iconColor;

  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.badge = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: isDark ? Ent.noirSoft : Colors.white,
          shape: BoxShape.circle,
          boxShadow: Ent.shadow(Ent.noir, a: 0.10, blur: 8, y: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color: iconColor ?? (isDark ? Colors.white : Ent.noir),
            ),
            if (badge)
              Positioned(
                top: 9,
                right: 10,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Ent.live,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? Ent.noirSoft : Colors.white,
                      width: 1.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatChip({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Ent.card(context),
          borderRadius: BorderRadius.circular(16),
          boxShadow: Ent.shadow(Ent.noir, a: 0.05, blur: 10, y: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Ent.textMain(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: Ent.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Ent.card(context),
            borderRadius: BorderRadius.circular(16),
            boxShadow: Ent.shadow(Ent.noir, a: 0.05, blur: 10, y: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: fg),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Ent.textMain(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryDot extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final bool isMe;
  final bool isLive;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  const _StoryDot({
    required this.label,
    required this.imageUrl,
    required this.isMe,
    required this.isLive,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    Widget core = ClipOval(
      child: SizedBox(
        width: 50,
        height: 50,
        child: (imageUrl != null && imageUrl!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Ent.mist),
                errorWidget: (_, __, ___) => Container(
                  color: Ent.mist,
                  child: const Icon(
                    Icons.person_rounded,
                    size: 24,
                    color: Ent.zincLight,
                  ),
                ),
              )
            : Container(
                color: Ent.mist,
                child: const Icon(
                  Icons.person_rounded,
                  size: 24,
                  color: Ent.zincLight,
                ),
              ),
      ),
    );
    Widget ring = isLive
        ? Container(
            padding: const EdgeInsets.all(2.5),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Ent.live, Color(0xFFB91C1C)],
              ),
            ),
            child: core,
          )
        : Container(
            padding: const EdgeInsets.all(2.5),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: Ent.storyRing,
            ),
            child: core,
          );
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 58,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ring,
                if (isMe)
                  Positioned(
                    bottom: 0,
                    right: -2,
                    child: GestureDetector(
                      onTap: onAdd,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Ent.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Ent.surface(context),
                            width: 1.6,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Ent.textMain(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillNav extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _PillNav({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: active
              ? (isDark ? Colors.white : Ent.noir)
              : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 21,
          color: active
              ? (isDark ? Ent.noir : Colors.white)
              : (isDark
                  ? Colors.white70
                  : Ent.noir.withValues(alpha: 0.75)),
        ),
      ),
    );
  }
}

class _Shimmer extends StatefulWidget {
  final Widget child;
  const _Shimmer({required this.child});

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide = Tween<double>(begin: -1.2, end: 2.2).transform(
              _c.value,
            );
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: isDark
                  ? const [
                      Color(0xFF17181C),
                      Color(0xFF232428),
                      Color(0xFF17181C),
                    ]
                  : const [
                      Color(0xFFF3F4F6),
                      Colors.white,
                      Color(0xFFF3F4F6),
                    ],
              stops: [slide - 0.25, slide, slide + 0.25],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
