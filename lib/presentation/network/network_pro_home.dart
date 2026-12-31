// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// NYIKA SOCIAL — Home violette COMPACTE
// ✅ Stories : forme RECTANGLE HAUT restaurée (anneau violet, +, LIVE)
// ✅ Bouton « Space » restauré dans le header (pilule violette, micro)
// ✅ Filtres visibles restaurés (pilule active violette)
// ✅ Composeur compact, feed bord à bord, nav flottante 4 icônes, chat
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
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';

import 'package:nyika_social/presentation/network/live/create_audio_space_sheet.dart';

// ════════════════════════════════════════════════════════════════════════════
// DESIGN TOKENS — NYIKA violet
// ════════════════════════════════════════════════════════════════════════════
class Ent {
  Ent._();

  static const Color violet     = Color(0xFF7C3AED);
  static const Color violetDeep = Color(0xFF6D28D9);
  static const Color violetSoft = Color(0xFFA78BFA);
  static const Color lavande    = Color(0xFFF1EDFA);
  static const Color fuchsia    = Color(0xFFD946EF);

  static const Color ink       = Color(0xFF17121F);
  static const Color inkSoft   = Color(0xFF241B3A);
  static const Color zinc      = Color(0xFF5B5470);
  static const Color zincLight = Color(0xFFA9A3BC);
  static const Color mist      = Color(0xFFE9E4F5);

  static const Color live    = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);

  // Alias compat (or THIX → violet NYIKA)
  static const Color gold     = violet;
  static const Color goldDeep = violetDeep;

  static const LinearGradient brandGradient = LinearGradient(
    colors: [violet, Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const double rSm = 10, rMd = 14, rLg = 16, rXl = 20, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 36;

  static List<BoxShadow> shadow(Color base,
          {double a = 0.05, double blur = 12, double y = 3}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];

  static Color surface(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF0E0A1F)
          : const Color(0xFFF6F4FB);
  static Color card(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFF171130)
          : Colors.white;
  static Color textMain(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark
          ? const Color(0xFFF5F3FF)
          : ink;
  static Color textSecondary(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? zincLight : zinc;

  /// Anneau « story non vue » — violet NYIKA
  static const Gradient storyRing = LinearGradient(
    colors: [violet, fuchsia, violetDeep],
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
final _navVisibleProvider = StateProvider<bool>((ref) => true);

final activeLiveSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) async* {
  // PGRST205 / RLS / réseau : erreurs ASYNCHRONES → liste vide, jamais de crash.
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
// VERRE DÉPOLI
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
            boxShadow: Ent.shadow(Ent.violetDeep, a: isDark ? 0.30 : 0.06),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// AVATAR CIRCULAIRE — anneau story violet / LIVE rouge / neutre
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
                  errorWidget: (_, __, ___) => Icon(Icons.person_rounded,
                      size: size * 0.45, color: Ent.zincLight),
                )
              : Container(
                  color: Ent.surface(context),
                  child: Icon(Icons.person_rounded,
                      size: size * 0.45, color: Ent.zincLight),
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

// ════════════════════════════════════════════════════════════════════════════
// ANNEAU POINTILLÉ VIOLET (avatar du composeur)
// ════════════════════════════════════════════════════════════════════════════
class _DashedRing extends StatelessWidget {
  final double size;
  final Widget child;
  final Color color;
  final double stroke;

  const _DashedRing({
    required this.size,
    required this.child,
    this.color = Ent.violet,
    this.stroke = 1.6,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DashedRingPainter(color, stroke),
        child: Center(child: child),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double stroke;
  _DashedRingPainter(this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..addOval(Rect.fromLTWH(
          stroke / 2, stroke / 2, size.width - stroke, size.height - stroke));
    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final len = (dist + dash <= metric.length) ? dash : metric.length - dist;
        canvas.drawPath(metric.extractPath(dist, dist + len), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter old) =>
      old.color != color || old.stroke != stroke;
}

class _AvatarImage extends StatelessWidget {
  final double size;
  final String? url;
  const _AvatarImage({required this.size, this.url});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: (url != null && url!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Ent.lavande),
                errorWidget: (_, __, ___) => Container(
                  color: Ent.lavande,
                  child: Icon(Icons.person_rounded,
                      size: size * 0.5, color: Ent.zincLight),
                ),
              )
            : Container(
                color: Ent.lavande,
                child: Icon(Icons.person_rounded,
                    size: size * 0.5, color: Ent.zincLight),
              ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// LOGO NYIKA — bulle violette « N »
// ════════════════════════════════════════════════════════════════════════════
class _NyikaLogo extends StatelessWidget {
  final double size;
  const _NyikaLogo({this.size = 30});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + 3,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: 0,
            left: size * 0.16,
            child: Transform.rotate(
              angle: 0.7,
              child: Container(
                width: size * 0.22,
                height: size * 0.22,
                decoration: BoxDecoration(
                  color: Ent.violet,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: Ent.brandGradient,
              borderRadius: BorderRadius.circular(size * 0.30),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: Ent.shadow(Ent.violetDeep, a: 0.30, blur: 8, y: 2),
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
        ],
      ),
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
  DateTime? _lastRefreshTime;
  static const _refreshCooldown = Duration(seconds: 60);
  bool _isLoadingMore = false;
  Timer? _scrollDebounce;
  Timer? _navStopTimer;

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
    await _loadStories();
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

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    final feedType = ref.read(_feedTypeProvider);
    await ref
        .read(feedProvider.notifier)
        .loadFeed(feedType: feedType, force: true);
    _lastRefreshTime = DateTime.now();
    await _loadStories();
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

  // ✅ Space restauré : création d'un Audio Space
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

  Future<void> _openComments(String postId) async =>
      _safePush('/network/comments/$postId');

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollDebounce?.cancel();
    _navStopTimer?.cancel();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════
  // FEUILLE D'OPTIONS — raccourcis (Découvrir / Messages / Communautés)
  // ══════════════════════════════════════════════════════════════════════
  void _openHomeOptions(AppLocalizations l10n) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => EntGlass(
        radius: 22,
        alpha: 0.97,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ent.s4, Ent.s3, Ent.s4, Ent.s3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Ent.zincLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: Ent.s3),
                Text(
                  _t(l10n, 'nyika_feed_options', 'Explorer Nyika'),
                  style: ThixPolicy.titleStyle.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: Ent.textMain(ctx),
                  ),
                ),
                const SizedBox(height: Ent.s2),
                _sheetLink(ctx, Icons.explore_rounded,
                    _t(l10n, 'network_nav_discover', 'Découvrir'), () {
                  Navigator.pop(ctx);
                  _safePush('/network/discover');
                }),
                _sheetLink(ctx, Icons.mail_outline_rounded,
                    _t(l10n, 'network_nav_messages', 'Messages'), () {
                  Navigator.pop(ctx);
                  _safePush('/network/messages');
                }),
                _sheetLink(ctx, Icons.diversity_3_outlined,
                    _t(l10n, 'network_nav_communities', 'Communautés'), () {
                  Navigator.pop(ctx);
                  _safePush('/network/communities');
                }),
                _sheetLink(ctx, Icons.mic_rounded, 'Space audio', () {
                  Navigator.pop(ctx);
                  _openCreateAudioSpace();
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetLink(
      BuildContext ctx, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Ent.violet.withValues(alpha: 0.10),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: Ent.violet),
      ),
      title: Text(
        label,
        style: ThixPolicy.bodyStyle.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
          color: Ent.textMain(ctx),
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded,
          size: 20, color: Ent.textSecondary(ctx)),
      onTap: onTap,
    );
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

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: Ent.surface(context),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _NyikaLogo(size: 44),
              const SizedBox(height: Ent.s3),
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Ent.violet),
              ),
            ],
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        isDark ? Colors.white.withValues(alpha: 0.06) : Ent.mist;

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
            // Bandeau dégradé violet
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? const [
                            Color(0xFF4C1D95),
                            Color(0xFF1E1B4B),
                            Color(0xFF0E0A1F),
                          ]
                        : const [
                            Color(0xFF8B5CF6),
                            Color(0xFFC4B5FD),
                            Color(0xFFF6F4FB),
                          ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            RefreshIndicator(
              color: Ent.violet,
              backgroundColor: Ent.card(context),
              onRefresh: _onRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                slivers: [
                  _buildAppBar(l10n),

                  // ── Stories : forme RECTANGLE HAUT (restaurée) ──
                  SliverToBoxAdapter(
                    child: _buildStories(l10n, currentUser.id, liveHostIds,
                        currentUser.photoUrl),
                  ),

                  // ── Composeur compact ──
                  SliverToBoxAdapter(
                    child: _buildComposer(
                        l10n, currentUser.photoUrl, currentUser.id),
                  ),

                  // ── Filtres visibles (restaurés) ──
                  SliverToBoxAdapter(child: _buildSegmentedFilters(l10n)),

                  const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  const SliverToBoxAdapter(child: SizedBox(height: Ent.s1)),

                  // ── FEED BORD À BORD ──
                  feedAsync.when(
                    loading: () => SliverToBoxAdapter(
                        child: _buildShimmerFeed(context, dividerColor)),
                    error: (e, _) => SliverToBoxAdapter(
                      child: _feedMessageCard(
                        icon: Icons.error_outline_rounded,
                        color: Ent.live,
                        text: _t(l10n, 'network_error_generic', 'Erreur : $e',
                            args: ['$e']),
                      ),
                    ),
                    data: (posts) {
                      if (posts.isEmpty) {
                        return SliverToBoxAdapter(child: _buildEmpty(l10n));
                      }
                      return SliverList.builder(
                        itemCount: posts.length,
                        itemBuilder: (c, i) {
                          final post = posts[i];
                          return Column(
                            children: [
                              if (i > 0)
                                Container(height: 1, color: dividerColor),
                              ColoredBox(
                                color: Ent.card(context),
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
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              ),
            ),

            // Nav flottante compacte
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

  // ══════════════════════════════════════════════════════════════════════
  // APP BAR — logo + Nyika Social + ✅ SPACE + cloche + chat
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildAppBar(AppLocalizations l10n) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      floating: true,
      snap: true,
      centerTitle: false,
      toolbarHeight: 54,
      titleSpacing: Ent.s3,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            color: (isDark ? Ent.ink : Colors.white)
                .withValues(alpha: isDark ? 0.35 : 0.22),
          ),
        ),
      ),
      title: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _NyikaLogo(size: 30),
            const SizedBox(width: Ent.s2),
            Text(
              'Nyika Social',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: isDark ? Colors.white : Ent.ink,
              ),
            ),
          ],
        ),
      ),
      actions: [
        // ✅ Bouton SPACE restauré (pilule violette, micro)
        _SpaceButton(onTap: _openCreateAudioSpace),
        const SizedBox(width: 6),
        _HeaderCircleBtn(
          icon: Icons.notifications_rounded,
          badge: true,
          onTap: () => _safePush('/network/notifications'),
        ),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(right: Ent.s3),
          child: _HeaderCircleBtn(
            icon: Icons.chat_bubble_rounded,
            iconColor: Ent.violet,
            onTap: _openChat,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // STORIES — ✅ FORME RECTANGLE HAUT restaurée (compacte, violette)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildStories(AppLocalizations l10n, String currentUserId,
      Set<String> liveHostIds, String? avatarUrl) {
    final loading = ref.watch(_loadingStoriesProvider);
    final stories = ref.watch(_storiesProvider);

    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Ent.s2),
        child: SizedBox(
          height: 148,
          child: _Shimmer(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(width: Ent.s2),
              itemBuilder: (_, __) => Container(
                width: 104,
                decoration: BoxDecoration(
                  color: Ent.mist,
                  borderRadius: BorderRadius.circular(Ent.rMd),
                ),
              ),
            ),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Ent.s2),
      child: SizedBox(
        height: 148,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
          itemCount: others.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: Ent.s2),
          itemBuilder: (c, i) {
            if (i == 0) {
              final myAvatar =
                  myStories.isNotEmpty ? myStories.first.userAvatar : avatarUrl;
              return EntStoryCard(
                isMe: true,
                hasStory: myStories.isNotEmpty,
                isLive: liveHostIds.contains(currentUserId),
                name: myStories.isNotEmpty
                    ? _t(l10n, 'network_your_story', 'Ta story')
                    : _t(l10n, 'network_create', 'Créer'),
                coverUrl: myStories.isNotEmpty
                    ? (myStories.first.imageUrl.isNotEmpty
                        ? myStories.first.imageUrl
                        : myStories.first.userAvatar)
                    : avatarUrl,
                avatarUrl: myAvatar,
                onTap: myStories.isNotEmpty
                    ? () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) =>
                            StoryViewer(stories: myStories, initialIndex: 0)))
                    : _openCreateStory,
                onAdd: _openCreateStory,
              );
            }
            final userId = others[i - 1];
            final userStories = grouped[userId]!;
            final first = userStories.first;
            return EntStoryCard(
              isMe: false,
              hasStory: true,
              isLive: liveHostIds.contains(userId),
              name: first.userName.split(' ').first,
              coverUrl: first.imageUrl.isNotEmpty
                  ? first.imageUrl
                  : first.userAvatar,
              avatarUrl: first.userAvatar,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      StoryViewer(stories: userStories, initialIndex: 0))),
            );
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // COMPOSEUR compact — « Quoi de neuf ? » + Photo / IA / Vidéo / Publier
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildComposer(
      AppLocalizations l10n, String? avatarUrl, String currentUserId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? Ent.inkSoft : Ent.lavande;

    return Container(
      margin: const EdgeInsets.fromLTRB(Ent.s3, Ent.s2, Ent.s3, Ent.s2),
      padding: const EdgeInsets.all(Ent.s2 + 2),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rLg),
        boxShadow: Ent.shadow(Ent.violetDeep,
            a: isDark ? 0.30 : 0.06, blur: 12, y: 4),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _safePush('/network/profile/$currentUserId'),
                child: _DashedRing(
                  size: 40,
                  child: _AvatarImage(size: 32, url: avatarUrl),
                ),
              ),
              const SizedBox(width: Ent.s2),
              Expanded(
                child: GestureDetector(
                  onTap: _openCreatePost,
                  child: Container(
                    height: 34,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(Ent.rPill),
                    ),
                    child: Text(
                      _t(l10n, 'network_quick_post_hint', 'Quoi de neuf ?'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.bodyStyle.copyWith(
                        color: Ent.textSecondary(context),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _ComposerCircleBtn(
                icon: Icons.sentiment_satisfied_alt_rounded,
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerCircleBtn(
                icon: Icons.tune_rounded,
                onTap: () => _openHomeOptions(l10n),
              ),
            ],
          ),
          const SizedBox(height: Ent.s2),
          Row(
            children: [
              _ComposerChip(
                icon: Icons.image_rounded,
                label: _t(l10n, 'nyika_composer_photo', 'Photo'),
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.auto_awesome_rounded,
                label: 'IA',
                onTap: _openCreatePost,
              ),
              const SizedBox(width: 6),
              _ComposerChip(
                icon: Icons.videocam_rounded,
                label: _t(l10n, 'nyika_composer_video', 'Vidéo'),
                onTap: _openCreatePost,
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  CreatePostDialog.show(context);
                },
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: Ent.s4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Ent.violet,
                    borderRadius: BorderRadius.circular(Ent.rPill),
                    boxShadow: Ent.shadow(Ent.violet, a: 0.30, blur: 8, y: 2),
                  ),
                  child: Text(
                    _t(l10n, 'nyika_composer_publish', 'Publier'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // FILTRES — ✅ segmented control restauré (pilule active violette)
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildSegmentedFilters(AppLocalizations l10n) {
    final feedType = ref.watch(_feedTypeProvider);
    final filters = {
      'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
      'network': _t(l10n, 'network_filter_network', 'Réseau'),
      'recent': _t(l10n, 'network_filter_recent', 'Récents'),
      'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
    };
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Ent.s3, 0, Ent.s3, Ent.s2),
      child: EntGlass(
        radius: Ent.rPill,
        alpha: isDark ? 0.6 : 0.75,
        padding: const EdgeInsets.all(3),
        child: Row(
          children: filters.entries.map((e) {
            final active = feedType == e.key;
            return Expanded(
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
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    gradient: active ? Ent.brandGradient : null,
                    borderRadius: BorderRadius.circular(Ent.rPill),
                    boxShadow: active
                        ? Ent.shadow(Ent.violet, a: 0.35, blur: 8, y: 2)
                        : null,
                  ),
                  child: Text(
                    e.value,
                    textAlign: TextAlign.center,
                    style: ThixPolicy.bodySmallStyle.copyWith(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                      letterSpacing: 0.1,
                      color: active ? Colors.white : Ent.textSecondary(context),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // ÉTATS DU FIL (bord à bord)
  // ══════════════════════════════════════════════════════════════════════
  Widget _feedMessageCard(
      {required IconData icon, required Color color, required String text}) {
    return ColoredBox(
      color: Ent.card(context),
      child: Padding(
        padding: const EdgeInsets.all(Ent.s5),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: Ent.s2),
            Text(
              text,
              textAlign: TextAlign.center,
              style: ThixPolicy.bodyStyle.copyWith(
                color: Ent.textSecondary(context),
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerFeed(BuildContext context, Color dividerColor) {
    return _Shimmer(
      child: Column(
        children: List.generate(
          2,
          (i) => Column(
            children: [
              if (i > 0) Container(height: 1, color: dividerColor),
              ColoredBox(
                color: Ent.card(context),
                child: Padding(
                  padding: const EdgeInsets.all(Ent.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                              color: Ent.mist, shape: BoxShape.circle),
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
                                    borderRadius: BorderRadius.circular(5)),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                height: 8,
                                width: 84,
                                decoration: BoxDecoration(
                                    color: Ent.mist,
                                    borderRadius: BorderRadius.circular(4)),
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: Ent.s3),
                      Container(
                        height: 9,
                        decoration: BoxDecoration(
                            color: Ent.mist,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 9,
                        width: 200,
                        decoration: BoxDecoration(
                            color: Ent.mist,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                      const SizedBox(height: Ent.s3),
                      Container(
                        height: 150,
                        decoration: BoxDecoration(
                            color: Ent.mist,
                            borderRadius: BorderRadius.circular(Ent.rMd)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return ColoredBox(
      color: Ent.card(context),
      child: Padding(
        padding: const EdgeInsets.all(Ent.s5),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(Ent.s4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Ent.violet.withValues(alpha: 0.08),
              ),
              child:
                  const Icon(Icons.feed_outlined, size: 26, color: Ent.violet),
            ),
            const SizedBox(height: Ent.s2),
            Text(
              _t(l10n, 'network_empty_feed', 'Rien à afficher pour le moment'),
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
                foregroundColor: Ent.violet,
                side: BorderSide(color: Ent.violet.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Ent.rPill)),
                padding: const EdgeInsets.symmetric(
                    horizontal: Ent.s3, vertical: 6),
                textStyle:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              label: Text(_t(l10n, 'common_refresh', 'Actualiser')),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // SHARE SHEET
  // ══════════════════════════════════════════════════════════════════════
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
                    color: Ent.violet.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.link_rounded, color: Ent.violet, size: 18),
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
                        backgroundColor: Ent.violetDeep,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(Ent.rPill)),
                        content:
                            Text(_t(l10n, 'network_link_copied', 'Lien copié')),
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
                  child:
                      const Icon(Icons.close_rounded, color: Ent.zinc, size: 18),
                ),
                title: Text(
                  _t(l10n, 'common_close', 'Fermer'),
                  style: ThixPolicy.bodyStyle.copyWith(
                      color: Ent.textMain(context), fontSize: 13.5),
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

  // ══════════════════════════════════════════════════════════════════════
  // NAV FLOTTANTE compacte — 4 icônes, actif en cercle violet
  // ══════════════════════════════════════════════════════════════════════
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
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: Ent.s2),
                  decoration: BoxDecoration(
                    color: Ent.card(context),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: Ent.shadow(Ent.violetDeep,
                        a: isDark ? 0.45 : 0.16, blur: 20, y: 6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _NavIcon(
                        icon: Icons.article_rounded,
                        active: true,
                        onTap: () => _scrollController.animateTo(0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut),
                      ),
                      const SizedBox(width: 6),
                      _NavIcon(
                        icon: Icons.chat_bubble_outline_rounded,
                        active: false,
                        onTap: _openChat,
                      ),
                      const SizedBox(width: 6),
                      _NavIcon(
                        icon: Icons.search_rounded,
                        active: false,
                        onTap: () => _safePush('/network/search'),
                      ),
                      const SizedBox(width: 6),
                      _NavIcon(
                        icon: Icons.person_rounded,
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

/// ✅ Bouton « Space » restauré — pilule violette, micro, ouvre CreateAudioSpaceSheet.
class _SpaceButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SpaceButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Space',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            gradient: Ent.brandGradient,
            borderRadius: BorderRadius.circular(Ent.rPill),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.45), width: 1),
            boxShadow: Ent.shadow(Ent.violet, a: 0.30, blur: 8, y: 2),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mic_rounded, size: 14, color: Colors.white),
              SizedBox(width: 5),
              Text(
                'Space',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton circulaire du header (cloche / chat).
class _HeaderCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badge;
  final Color? iconColor;

  const _HeaderCircleBtn({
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
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Colors.white,
          shape: BoxShape.circle,
          boxShadow: Ent.shadow(Ent.violetDeep, a: 0.12, blur: 8, y: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon,
                size: 18, color: iconColor ?? (isDark ? Colors.white : Ent.ink)),
            if (badge)
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Ent.violet,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isDark ? Ent.inkSoft : Colors.white, width: 1.2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// ✅ Carte story — FORME RECTANGLE HAUT (comme l'ancien design),
/// compacte (104×148), anneau violet, dégradé violet en bas, « + », LIVE.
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
          boxShadow: Ent.shadow(Ent.violetDeep,
              a: isDark ? 0.35 : 0.10, blur: 10, y: 3),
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
                      Ent.violetDeep.withValues(alpha: 0.75),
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
                      color: Ent.violet,
                      border: Border.all(color: Colors.white, width: 1.6),
                    ),
                    child: const Icon(Icons.add_rounded,
                        size: 12, color: Colors.white),
                  ),
                ),
              ),
            if (isLive)
              Positioned(
                top: Ent.s2,
                right: Ent.s2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Ent.live,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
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
                  shadows: const [Shadow(color: Colors.black45, blurRadius: 4)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Petit bouton circulaire du composeur (emoji / options).
class _ComposerCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ComposerCircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Ent.lavande,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: isDark ? Colors.white : Ent.ink),
      ),
    );
  }
}

/// Chip Photo / IA / Vidéo.
class _ComposerChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ComposerChip(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: Ent.s2 + 2),
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Ent.lavande,
          borderRadius: BorderRadius.circular(Ent.rPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: isDark ? Colors.white : Ent.ink),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Ent.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icône de nav : cercle violet si active.
class _NavIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _NavIcon(
      {required this.icon, required this.active, required this.onTap});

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
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: active ? Ent.violet : Colors.transparent,
          shape: BoxShape.circle,
          boxShadow: active
              ? Ent.shadow(Ent.violet, a: 0.38, blur: 10, y: 3)
              : null,
        ),
        child: Icon(
          icon,
          size: 20,
          color: active ? Colors.white : (isDark ? Colors.white : Ent.ink),
        ),
      ),
    );
  }
}

/// Shimmer lavande.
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
            final slide =
                Tween<double>(begin: -1.2, end: 2.2).transform(_c.value);
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: isDark
                  ? const [
                      Color(0xFF171130),
                      Color(0xFF241B3A),
                      Color(0xFF171130)
                    ]
                  : const [
                      Color(0xFFF1EDFA),
                      Colors.white,
                      Color(0xFFF1EDFA)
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
