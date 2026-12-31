// lib/presentation/network/network_pro_home.dart
// ─────────────────────────────────────────────────────────────────────────────
// NYIKA SOCIAL — Home « Violet Premium » (maquette)
// Bandeau dégradé violet, logo bulle N, stories rondes (anneau pointillé),
// composeur intégré (Photo / IA / Vidéo / Publier), feed en cartes arrondies,
// nav flottante 4 icônes. Rupture totale avec l'ancien design THIX PRO.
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
// DESIGN TOKENS — NYIKA (maquette violette)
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

  // Alias de compatibilité (l'or THIX devient le violet NYIKA)
  static const Color gold     = violet;
  static const Color goldDeep = violetDeep;

  static const LinearGradient brandGradient = LinearGradient(
    colors: [violet, Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const double rSm = 10, rMd = 14, rLg = 20, rXl = 24, rPill = 28;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 40;

  static List<BoxShadow> shadow(Color base,
          {double a = 0.05, double blur = 14, double y = 4}) =>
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

  static const Gradient storyRing = LinearGradient(
    colors: [violet, fuchsia, violetDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

// ════════════════════════════════════════════════════════════════════════════
// HELPERS
// ════════════════════════════════════════════════════════════════════════════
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
// AVATAR CIRCULAIRE (compat publique)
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
      padding: showRing ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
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
            width: 2,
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
        padding: const EdgeInsets.all(2.5),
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
// ANNEAU POINTILLÉ VIOLET (maquette : « Ta story » + avatar composeur)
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
    this.stroke = 2,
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
    const dash = 6.0, gap = 5.0;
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

/// Image d'avatar brute, ronde, avec repli personne.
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
  const _NyikaLogo({this.size = 40});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + 4,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Petite pointe de bulle (bas-gauche)
          Positioned(
            bottom: 0,
            left: size * 0.16,
            child: Transform.rotate(
              angle: 0.7,
              child: Container(
                width: size * 0.24,
                height: size * 0.24,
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
              border: Border.all(color: Colors.white, width: 2.4),
              boxShadow: Ent.shadow(Ent.violetDeep, a: 0.35, blur: 10, y: 3),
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
  // FEUILLE D'OPTIONS — filtres du fil + raccourcis (fonctions conservées)
  // ══════════════════════════════════════════════════════════════════════
  void _openHomeOptions(AppLocalizations l10n) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => EntGlass(
        radius: 26,
        alpha: 0.97,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ent.s5, Ent.s3, Ent.s5, Ent.s4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Ent.zincLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: Ent.s4),
                Text(
                  _t(l10n, 'nyika_feed_options', 'Votre fil'),
                  style: ThixPolicy.titleStyle.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Ent.textMain(ctx),
                  ),
                ),
                const SizedBox(height: Ent.s3),
                Wrap(
                  spacing: Ent.s2,
                  runSpacing: Ent.s2,
                  children: {
                    'foryou': _t(l10n, 'network_filter_foryou', 'Pour vous'),
                    'network': _t(l10n, 'network_filter_network', 'Réseau'),
                    'recent': _t(l10n, 'network_filter_recent', 'Récents'),
                    'popular': _t(l10n, 'network_filter_popular', 'Populaires'),
                  }.entries.map((e) {
                    final active = ref.read(_feedTypeProvider) == e.key;
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (active) return;
                        ref.read(_feedTypeProvider.notifier).state = e.key;
                        ref
                            .read(feedProvider.notifier)
                            .loadFeed(feedType: e.key, force: true);
                        _lastRefreshTime = DateTime.now();
                        HapticFeedback.lightImpact();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Ent.s4, vertical: Ent.s2 + 2),
                        decoration: BoxDecoration(
                          color: active ? Ent.violet : Ent.lavande,
                          borderRadius: BorderRadius.circular(Ent.rPill),
                        ),
                        child: Text(
                          e.value,
                          style: ThixPolicy.bodySmallStyle.copyWith(
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : Ent.ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: Ent.s4),
                Divider(height: 1, color: Ent.mist),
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
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const CreateAudioSpaceSheet(),
                  );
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
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Ent.violet.withValues(alpha: 0.10),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 19, color: Ent.violet),
      ),
      title: Text(
        label,
        style: ThixPolicy.bodyStyle.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 14.5,
          color: Ent.textMain(ctx),
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded,
          color: Ent.textSecondary(ctx)),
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

    final liveSessions =
        ref.watch(activeLiveSessionsProvider).valueOrNull ??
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
              const _NyikaLogo(size: 56),
              const SizedBox(height: Ent.s4),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Ent.violet),
              ),
            ],
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            // ── Bandeau dégradé violet (maquette) ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 340,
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

                  // ── Stories rondes ──
                  SliverToBoxAdapter(
                    child: _buildStories(
                        l10n, currentUser.id, liveHostIds, currentUser.photoUrl),
                  ),

                  // ── Composeur intégré ──
                  SliverToBoxAdapter(
                    child: _buildComposer(l10n, currentUser.photoUrl,
                        currentUser.id),
                  ),

                  // Strip Spaces : invisible tant qu'aucun space n'est live
                  const SliverToBoxAdapter(child: AudioSpacesStrip()),

                  const SliverToBoxAdapter(child: SizedBox(height: Ent.s2)),

                  // ── Feed en cartes arrondies ──
                  feedAsync.when(
                    loading: () =>
                        SliverToBoxAdapter(child: _buildShimmerFeed(context)),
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
                          return Container(
                            margin: const EdgeInsets.fromLTRB(
                                Ent.s4, Ent.s2, Ent.s4, Ent.s3),
                            decoration: BoxDecoration(
                              color: Ent.card(context),
                              borderRadius: BorderRadius.circular(Ent.rXl),
                              boxShadow: Ent.shadow(Ent.violetDeep,
                                  a: isDark ? 0.30 : 0.06, blur: 18, y: 6),
                            ),
                            clipBehavior: Clip.antiAlias,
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
                  const SliverToBoxAdapter(child: SizedBox(height: 140)),
                ],
              ),
            ),

            // ── Nav flottante 4 icônes (maquette) ──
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
  // APP BAR — logo bulle + « Nyika Social » + cloche + Messenger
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
      toolbarHeight: 68,
      titleSpacing: Ent.s4,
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
            const _NyikaLogo(size: 38),
            const SizedBox(width: Ent.s3),
            Text(
              'Nyika Social',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: isDark ? Colors.white : Ent.ink,
              ),
            ),
          ],
        ),
      ),
      actions: [
        _HeaderCircleBtn(
          icon: Icons.notifications_rounded,
          badge: true,
          onTap: () => _safePush('/network/notifications'),
        ),
        const SizedBox(width: Ent.s2 + 2),
        Padding(
          padding: const EdgeInsets.only(right: Ent.s4),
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
  // STORIES — avatars ronds, anneau pointillé « Ta story », badge LIVE
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildStories(AppLocalizations l10n, String currentUserId,
      Set<String> liveHostIds, String? avatarUrl) {
    final loading = ref.watch(_loadingStoriesProvider);
    final stories = ref.watch(_storiesProvider);

    if (loading) {
      return SizedBox(
        height: 118,
        child: _Shimmer(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Ent.s4),
            itemCount: 6,
            separatorBuilder: (_, __) => const SizedBox(width: Ent.s3),
            itemBuilder: (_, __) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                      color: Ent.mist, shape: BoxShape.circle),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 52,
                  height: 9,
                  decoration: BoxDecoration(
                      color: Ent.mist, borderRadius: BorderRadius.circular(5)),
                ),
              ],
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

    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Ent.s4),
        itemCount: others.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: Ent.s3),
        itemBuilder: (c, i) {
          if (i == 0) {
            final myAvatar =
                myStories.isNotEmpty ? myStories.first.userAvatar : avatarUrl;
            return _StoryBubble(
              label: _t(l10n, 'network_your_story', 'Ta story'),
              imageUrl: myAvatar,
              isMe: true,
              isLive: liveHostIds.contains(currentUserId),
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
          return _StoryBubble(
            label: first.userName.split(' ').first,
            imageUrl: first.userAvatar,
            isMe: false,
            isLive: liveHostIds.contains(userId),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) =>
                    StoryViewer(stories: userStories, initialIndex: 0))),
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // COMPOSEUR — « Partager une idée… » + Photo / IA / Vidéo / Publier
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildComposer(
      AppLocalizations l10n, String? avatarUrl, String currentUserId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chipBg = isDark ? Ent.inkSoft : Ent.lavande;

    return Container(
      margin: const EdgeInsets.fromLTRB(Ent.s4, Ent.s3, Ent.s4, Ent.s2),
      padding: const EdgeInsets.all(Ent.s3 + 2),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rXl),
        boxShadow: Ent.shadow(Ent.violetDeep,
            a: isDark ? 0.30 : 0.07, blur: 18, y: 6),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _safePush('/network/profile/$currentUserId'),
                child: _DashedRing(
                  size: 52,
                  child: _AvatarImage(size: 42, url: avatarUrl),
                ),
              ),
              const SizedBox(width: Ent.s3),
              Expanded(
                child: GestureDetector(
                  onTap: _openCreatePost,
                  child: Container(
                    height: 44,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: Ent.s4),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(Ent.rPill),
                    ),
                    child: Text(
                      _t(l10n, 'network_quick_post_hint', 'Partager une idée...'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ThixPolicy.bodyStyle.copyWith(
                        color: Ent.textSecondary(context),
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Ent.s2),
              _ComposerCircleBtn(
                icon: Icons.sentiment_satisfied_alt_rounded,
                onTap: _openCreatePost,
              ),
              const SizedBox(width: Ent.s2),
              _ComposerCircleBtn(
                icon: Icons.tune_rounded,
                onTap: () => _openHomeOptions(l10n),
              ),
            ],
          ),
          const SizedBox(height: Ent.s3),
          Row(
            children: [
              _ComposerChip(
                icon: Icons.image_rounded,
                label: _t(l10n, 'nyika_composer_photo', 'Photo'),
                onTap: _openCreatePost,
              ),
              const SizedBox(width: Ent.s2),
              _ComposerChip(
                icon: Icons.auto_awesome_rounded,
                label: 'IA',
                onTap: _openCreatePost,
              ),
              const SizedBox(width: Ent.s2),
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
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: Ent.s5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Ent.violet,
                    borderRadius: BorderRadius.circular(Ent.rPill),
                    boxShadow: Ent.shadow(Ent.violet, a: 0.35, blur: 10, y: 3),
                  ),
                  child: Text(
                    _t(l10n, 'nyika_composer_publish', 'Publier'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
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
  // ÉTATS DU FIL
  // ══════════════════════════════════════════════════════════════════════
  Widget _feedMessageCard(
      {required IconData icon, required Color color, required String text}) {
    return Container(
      margin: const EdgeInsets.all(Ent.s4),
      padding: const EdgeInsets.all(Ent.s5),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rXl),
        boxShadow: Ent.shadow(Ent.violetDeep, a: 0.06, blur: 18, y: 6),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: Ent.s3),
          Text(
            text,
            textAlign: TextAlign.center,
            style: ThixPolicy.bodyStyle.copyWith(
              color: Ent.textSecondary(context),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerFeed(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _Shimmer(
      child: Column(
        children: List.generate(
          2,
          (i) => Container(
            margin:
                const EdgeInsets.fromLTRB(Ent.s4, Ent.s2, Ent.s4, Ent.s3),
            padding: const EdgeInsets.all(Ent.s4),
            decoration: BoxDecoration(
              color: Ent.card(context),
              borderRadius: BorderRadius.circular(Ent.rXl),
              boxShadow: Ent.shadow(Ent.violetDeep,
                  a: isDark ? 0.30 : 0.06, blur: 18, y: 6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                        color: Ent.mist, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: Ent.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 13,
                          width: 150,
                          decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(6)),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 9,
                          width: 100,
                          decoration: BoxDecoration(
                              color: Ent.mist,
                              borderRadius: BorderRadius.circular(5)),
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: Ent.s4),
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                      color: Ent.mist, borderRadius: BorderRadius.circular(5)),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  width: 240,
                  decoration: BoxDecoration(
                      color: Ent.mist, borderRadius: BorderRadius.circular(5)),
                ),
                const SizedBox(height: Ent.s4),
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                      color: Ent.mist,
                      borderRadius: BorderRadius.circular(Ent.rLg)),
                ),
                const SizedBox(height: Ent.s3),
                Row(children: [
                  Container(
                    width: 72,
                    height: 30,
                    decoration: BoxDecoration(
                        color: Ent.mist,
                        borderRadius: BorderRadius.circular(Ent.rPill)),
                  ),
                  const SizedBox(width: Ent.s2),
                  Container(
                    width: 72,
                    height: 30,
                    decoration: BoxDecoration(
                        color: Ent.mist,
                        borderRadius: BorderRadius.circular(Ent.rPill)),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.all(Ent.s4),
      padding: const EdgeInsets.all(Ent.s6),
      decoration: BoxDecoration(
        color: Ent.card(context),
        borderRadius: BorderRadius.circular(Ent.rXl),
        boxShadow: Ent.shadow(Ent.violetDeep, a: 0.06, blur: 18, y: 6),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(Ent.s5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Ent.violet.withValues(alpha: 0.08),
            ),
            child:
                const Icon(Icons.feed_outlined, size: 30, color: Ent.violet),
          ),
          const SizedBox(height: Ent.s3),
          Text(
            _t(l10n, 'network_empty_feed', 'Rien à afficher pour le moment'),
            style: ThixPolicy.bodyStyle.copyWith(
              color: Ent.textSecondary(context),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: Ent.s4),
          OutlinedButton.icon(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            style: OutlinedButton.styleFrom(
              foregroundColor: Ent.violet,
              side: BorderSide(color: Ent.violet.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Ent.rPill)),
              padding: const EdgeInsets.symmetric(
                  horizontal: Ent.s4, vertical: Ent.s2),
            ),
            label: Text(_t(l10n, 'common_refresh', 'Actualiser')),
          ),
        ],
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
        radius: 26,
        alpha: 0.97,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: Ent.s3),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Ent.zincLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: Ent.s2),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(Ent.s2),
                  decoration: BoxDecoration(
                    color: Ent.violet.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.link_rounded, color: Ent.violet, size: 20),
                ),
                title: Text(
                  _t(l10n, 'network_copy_link', 'Copier le lien'),
                  style: ThixPolicy.bodyStyle.copyWith(
                    color: Ent.textMain(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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
                leading: Container(
                  padding: const EdgeInsets.all(Ent.s2),
                  decoration: BoxDecoration(
                    color: Ent.zincLight.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.close_rounded, color: Ent.zinc, size: 20),
                ),
                title: Text(
                  _t(l10n, 'common_close', 'Fermer'),
                  style: ThixPolicy.bodyStyle.copyWith(
                      color: Ent.textMain(context), fontSize: 14),
                ),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: Ent.s3),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // NAV FLOTTANTE — pilule blanche, 4 icônes, actif en cercle violet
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
              padding: const EdgeInsets.only(bottom: 16),
              child: Center(
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
                  decoration: BoxDecoration(
                    color: Ent.card(context),
                    borderRadius: BorderRadius.circular(34),
                    boxShadow: Ent.shadow(Ent.violetDeep,
                        a: isDark ? 0.45 : 0.16, blur: 24, y: 8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Fil (actif) — cercle violet
                      _NavIcon(
                        icon: Icons.article_rounded,
                        active: true,
                        onTap: () => _scrollController.animateTo(0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut),
                      ),
                      const SizedBox(width: Ent.s2),
                      _NavIcon(
                        icon: Icons.chat_bubble_outline_rounded,
                        active: false,
                        onTap: _openChat,
                      ),
                      const SizedBox(width: Ent.s2),
                      _NavIcon(
                        icon: Icons.search_rounded,
                        active: false,
                        onTap: () => _safePush('/network/search'),
                      ),
                      const SizedBox(width: Ent.s2),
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

/// Bouton circulaire blanc du header (cloche / Messenger).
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
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Colors.white,
          shape: BoxShape.circle,
          boxShadow: Ent.shadow(Ent.violetDeep, a: 0.14, blur: 10, y: 3),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon,
                size: 21,
                color: iconColor ?? (isDark ? Colors.white : Ent.ink)),
            if (badge)
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Ent.violet,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isDark ? Ent.inkSoft : Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bulle story : pointillé violet (moi) / anneau blanc (autres) / LIVE rouge.
class _StoryBubble extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final bool isMe;
  final bool isLive;
  final VoidCallback onTap;
  final VoidCallback? onAdd;

  const _StoryBubble({
    required this.label,
    required this.imageUrl,
    required this.isMe,
    required this.isLive,
    required this.onTap,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget core = _AvatarImage(size: 64, url: imageUrl);

    Widget ring;
    if (isLive) {
      ring = Container(
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Ent.live, Color(0xFFB91C1C)]),
        ),
        child: core,
      );
    } else if (isMe) {
      ring = _DashedRing(size: 76, child: core);
    } else {
      ring = Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? Ent.inkSoft : Colors.white,
          boxShadow: Ent.shadow(Ent.violetDeep, a: 0.12, blur: 8, y: 2),
        ),
        child: core,
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 78,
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
                    right: 0,
                    child: GestureDetector(
                      onTap: onAdd,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Ent.violet,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: isDark ? Ent.inkSoft : Colors.white,
                              width: 2),
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: 15, color: Colors.white),
                      ),
                    ),
                  ),
                if (isLive)
                  Positioned(
                    bottom: -4,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Ent.live,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Ent.s2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: ThixPolicy.captionStyle.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Ent.ink,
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
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Ent.lavande,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 20, color: isDark ? Colors.white : Ent.ink),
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
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: Ent.s3),
        decoration: BoxDecoration(
          color: isDark ? Ent.inkSoft : Ent.lavande,
          borderRadius: BorderRadius.circular(Ent.rPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: isDark ? Colors.white : Ent.ink),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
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

/// Icône de nav : cercle violet si active, sinon icône noire.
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
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: active ? Ent.violet : Colors.transparent,
          shape: BoxShape.circle,
          boxShadow: active
              ? Ent.shadow(Ent.violet, a: 0.40, blur: 12, y: 4)
              : null,
        ),
        child: Icon(
          icon,
          size: 23,
          color: active
              ? Colors.white
              : (isDark ? Colors.white : Ent.ink),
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
