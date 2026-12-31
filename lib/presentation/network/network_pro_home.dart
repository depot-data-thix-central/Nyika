// NYIKA SOCIAL — Home vert & noir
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
import 'package:nyika_social/presentation/network/live/live_viewer_screen.dart';
import 'package:nyika_social/presentation/network/live/create_audio_space_sheet.dart';
import 'radar/radar_page.dart';

import 'widgets/create_post_dialog.dart';
import 'widgets/create_story_dialog.dart';
import 'widgets/post_card.dart';
import 'widgets/post_card_parts.dart'
    show PcVideoThumbTile, PcFullScreenVideoPlayer;
import 'widgets/story_viewer.dart';
import 'widgets/audio_spaces_strip.dart';

class Ent {
  Ent._();
  static const Color green = Color(0xFF10B873);
  static const Color greenDeep = Color(0xFF07875A);
  static const Color ink = Color(0xFF0B1410);
  static const Color inkSoft = Color(0xFF222A26);
  static const Color zinc = Color(0xFF5F6B65);
  static const Color zincLight = Color(0xFFA3ADA8);
  static const Color mist = Color(0xFFE1EAE5);
  static const Color gold = green;
  static const Color goldDeep = greenDeep;
  static const Color live = Color(0xFFEF4444);
  static const double rSm = 10, rMd = 16, rLg = 24, rPill = 40;
  static const double s1 = 4, s2 = 8, s3 = 12, s4 = 16, s5 = 24, s6 = 32;
  static const double hitMin = 40;

  static List<BoxShadow> shadow(Color base,
          {double a = .07, double blur = 14, double y = 4}) =>
      [BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y))];
  static bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
  static Color surface(BuildContext c) =>
      isDark(c) ? const Color(0xFF0B100D) : const Color(0xFFEFF4F1);
  static Color card(BuildContext c) => isDark(c) ? const Color(0xFF151A18) : Colors.white;
  static Color textMain(BuildContext c) => isDark(c) ? Colors.white : ink;
  static Color textSecondary(BuildContext c) => isDark(c) ? zincLight : zinc;
  static const Gradient storyRing = LinearGradient(colors: [green, greenDeep]);
}

final _storiesProvider = StateProvider<List<NetworkStory>>((ref) => []);
final _feedTypeProvider = StateProvider<String>((ref) => 'foryou');
final _suggestionsProvider = StateProvider<List<dynamic>>((ref) => []);

final activeLiveSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) =>
        Supabase.instance.client
            .from('live_sessions')
            .stream(primaryKey: ['id'])
            .eq('status', 'live')
            .limit(10));

Widget _net(String? url) {
  const fallback = ColoredBox(
      color: Ent.inkSoft,
      child: Center(child: Icon(Icons.person_rounded, color: Ent.green)));
  if (url == null || url.isEmpty) return fallback;
  return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => fallback,
      errorWidget: (_, __, ___) => fallback);
}

class EntGlass extends StatelessWidget {
  final Widget child;
  final double radius, alpha, blur;
  final EdgeInsetsGeometry? padding;
  final Color? tint;
  const EntGlass({super.key, required this.child, this.radius = Ent.rLg,
      this.alpha = .92, this.blur = 16, this.padding, this.tint});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
              padding: padding,
              color: (tint ?? Ent.card(context)).withValues(alpha: alpha),
              child: child),
        ),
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
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isLive
              ? Ent.live
              : (showRing && !ringSeen ? Ent.green : Ent.mist),
        ),
        child: ClipOval(child: SizedBox.expand(child: _net(imageUrl))),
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
              EntAvatar(size: 54, imageUrl: avatarUrl, isLive: isLive, showRing: hasStory),
              if (isMe)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: onAdd,
                    child: const CircleAvatar(
                        radius: 9,
                        backgroundColor: Ent.ink,
                        child: Icon(Icons.add, size: 14, color: Colors.white)),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Ent.textMain(context))),
          ]),
        ),
      );
}

class NetworkProHome extends ConsumerStatefulWidget {
  const NetworkProHome({super.key});
  @override
  ConsumerState<NetworkProHome> createState() => _NetworkProHomeState();
}

class _NetworkProHomeState extends ConsumerState<NetworkProHome>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();
  final _navVisible = ValueNotifier<bool>(true);
  Timer? _navTimer;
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
    _navTimer?.cancel();
    _scroll.dispose();
    _navVisible.dispose();
    super.dispose();
  }

  void _onScroll() {
    final p = _scroll.position;
    if (p.userScrollDirection == ScrollDirection.reverse) _navVisible.value = false;
    if (p.userScrollDirection == ScrollDirection.forward) _navVisible.value = true;
    _navTimer?.cancel();
    _navTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) _navVisible.value = true;
    });
    if (p.pixels >= p.maxScrollExtent - 700 && !_loadingMore) {
      final feed = ref.read(feedProvider.notifier);
      if (!ref.read(feedProvider).isLoading && feed.hasMore) {
        _loadingMore = true;
        feed.loadMore().whenComplete(() => _loadingMore = false);
      }
    }
  }

  Future<void> _safe(Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      debugPrint('[Home] $e');
    }
  }

  Future<void> _loadFeed(String type) => _safe(() async {
        await ref.read(feedProvider.notifier).loadFeed(feedType: type, force: true);
      });

  Future<void> _loadStories() => _safe(() async {
        final data = await ref.read(networkServiceProvider).getActiveStories();
        if (mounted) ref.read(_storiesProvider.notifier).state = data;
      });

  Future<void> _reload() async {
    if (!mounted) return;
    await _loadFeed(ref.read(_feedTypeProvider));
    if (!mounted) return;
    await Future.wait([
      _loadStories(),
      _safe(() async {
        final data = await ref
            .read(networkServiceProvider)
            .getSuggestedConnections(limit: 30);
        if (mounted) {
          ref.read(_suggestionsProvider.notifier).state =
              (List<dynamic>.from(data)..shuffle()).take(10).toList();
        }
      }),
    ]);
  }

  Future<void> _refresh() async {
    ref.invalidate(activeLiveSessionsProvider);
    await _reload();
  }

  Future<void> _connect(dynamic user) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(networkServiceProvider).sendConnectionRequest(user.id);
      if (!mounted) return;
      ref.read(_suggestionsProvider.notifier).state = ref
          .read(_suggestionsProvider)
          .where((p) => p.id != user.id)
          .toList();
      messenger.showSnackBar(const SnackBar(content: Text('Demande envoyée')));
    } catch (e) {
      debugPrint('[Connect] $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Demande non envoyée. Réessayez.')));
    }
  }

  void _push(String path) => context.push(path);
  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  void _chats() => _open(const ChatListPage());
  void _radar() => _open(const RadarPage());
  void _post() => CreatePostDialog.show(context);
  void _view(List<NetworkStory> s) => _open(StoryViewer(stories: s, initialIndex: 0));

  Future<void> _story() async {
    final ok = await CreateStoryDialog.show(context);
    if (ok == true && mounted) await _loadStories();
  }

  void _space() => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CreateAudioSpaceSheet());

  void _live(Map<String, dynamic> s) => _open(LiveViewerScreen(
        session: LiveSession(
          id: s['id']?.toString() ?? '',
          channelName: s['channel_name']?.toString() ?? '',
          title: s['title']?.toString() ?? 'Live',
          hostId: s['host_id']?.toString() ?? '',
          hostName: s['host_name']?.toString() ?? 'Hôte',
          hostAvatarUrl: s['host_avatar']?.toString(),
        ),
      ));

  void _menu(String uid) => showModalBottomSheet(
        context: context,
        showDragHandle: true,
        builder: (sheet) {
          Widget item(IconData i, String t, VoidCallback go) => ListTile(
              leading: Icon(i, color: Ent.green),
              title: Text(t),
              onTap: () {
                Navigator.pop(sheet);
                go();
              });
          return SafeArea(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                item(Icons.person_outline, 'Mon profil', () => _push('/network/profile/$uid')),
                item(Icons.search, 'Rechercher', () => _push('/network/search')),
                item(Icons.groups_outlined, 'Groupes', () => _push('/network/communities')),
                item(Icons.mail_outline, 'Messages', () => _push('/network/messages')),
                item(Icons.mic_none, 'Créer un Space', _space),
              ]),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    if (user == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: Ent.green)));
    }
    final feed = ref.watch(feedProvider);
    final posts = feed.value ?? [];
    final unread = ref.watch(chatListProvider.select((s) => s.totalUnread));
    final lives = ref.watch(activeLiveSessionsProvider).value ??
        const <Map<String, dynamic>>[];
    final stories = ref.watch(_storiesProvider);
    final people = ref.watch(_suggestionsProvider);
    final type = ref.watch(_feedTypeProvider);

    final mine = stories.where((s) => s.userId == user.id).toList();
    final grouped = <String, List<NetworkStory>>{};
    for (final s in stories.where((s) => s.userId != user.id)) {
      grouped.putIfAbsent(s.userId, () => []).add(s);
    }
    final groups = grouped.values.toList();
    final reels = [
      for (final p in posts)
        if (p.videoUrls.isNotEmpty) p
    ];
    final name = (user.displayName ?? '').trim().split(' ').first;
    final hello = DateTime.now().hour < 18 ? 'Bonjour' : 'Bonsoir';
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(primary: Ent.green)),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go('/');
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: Ent.surface(context),
          bottomNavigationBar: _nav(unread, user.id),
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: Ent.green,
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _box(Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      _round(Icons.menu_rounded, () => _menu(user.id)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('$hello, $name',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Ent.textMain(context))),
                              Text('Qui allez-vous rencontrer ?',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Ent.textSecondary(context))),
                            ]),
                      ),
                      _round(Icons.notifications_none_rounded,
                          () => _push('/network/notifications'),
                          dot: true),
                    ]),
                  )),
                  _box(_hero(groups, mine)),
                  _box(SizedBox(
                    height: 84,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      itemCount: groups.length + 1,
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return EntStoryCard(
                              isMe: true,
                              hasStory: mine.isNotEmpty,
                              name: l10n.t('network_your_story'),
                              avatarUrl: user.photoUrl,
                              onTap: mine.isEmpty ? _story : () => _view(mine),
                              onAdd: _story);
                        }
                        final g = groups[i - 1];
                        return EntStoryCard(
                            isMe: false,
                            hasStory: true,
                            name: g.first.userName.split(' ').first,
                            avatarUrl: g.first.userAvatar,
                            onTap: () => _view(g));
                      },
                    ),
                  )),
                  _box(Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(children: [
                      _stat('$unread', 'Non lus', _chats),
                      _stat('${lives.length}', 'En direct',
                          lives.isEmpty ? null : () => _live(lives.first)),
                      _stat('${stories.length}', 'Statuts',
                          groups.isEmpty ? null : () => _view(groups.first)),
                    ]),
                  )),
                  _title('Explorer Nyika'),
                  _box(_row(136, [
                    _feature(Icons.radar_rounded, 'Radar', 'Autour de vous',
                        const Color(0xFFD5F5E5), _radar),
                    _feature(Icons.mic_rounded, 'Space', 'Parlez en direct',
                        const Color(0xFFFDE3E3), _space),
                    _feature(Icons.groups_rounded, 'Groupes', 'Vos communautés',
                        const Color(0xFFDFE9FF), () => _push('/network/communities')),
                    _feature(Icons.explore_rounded, 'Découvrir', 'Nouveautés',
                        const Color(0xFFFFF0CF), () => _push('/network/discover')),
                  ])),
                  const SliverToBoxAdapter(child: AudioSpacesStrip()),
                  if (people.isNotEmpty) ...[
                    _title('Connectez-vous'),
                    _box(_row(148, [for (final u in people) _person(u)])),
                  ],
                  if (reels.isNotEmpty) ...[
                    _title('Reels'),
                    _box(_row(190, [
                      for (final p in reels)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(Ent.rMd),
                          child: PcVideoThumbTile(
                            videoUrl: p.videoUrls.first,
                            width: 112,
                            height: 190,
                            onTap: () => _open(PcFullScreenVideoPlayer(
                                videoUrl: p.videoUrls.first)),
                          ),
                        ),
                    ])),
                  ],
                  _title('Fil d’actualité'),
                  _box(_row(38, [
                    for (final k in ['foryou', 'network', 'recent', 'popular'])
                      ChoiceChip(
                        label: Text(l10n.t('network_filter_$k')),
                        selected: type == k,
                        showCheckmark: false,
                        selectedColor: Ent.ink,
                        labelStyle: TextStyle(
                            color: type == k ? Colors.white : Ent.textMain(context)),
                        onSelected: (_) {
                          ref.read(_feedTypeProvider.notifier).state = k;
                          _loadFeed(k);
                        },
                      ),
                  ])),
                  feed.when(
                    loading: () => _box(const LinearProgressIndicator(color: Ent.green)),
                    error: (e, _) => _box(_empty(
                        l10n, l10n.t('network_error_generic', args: ['$e']))),
                    data: (items) => items.isEmpty
                        ? _box(_empty(l10n, l10n.t('network_empty_feed')))
                        : SliverList.builder(
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final post = items[i];
                              return PostCard(
                                key: ValueKey(post.id),
                                post: post,
                                currentProfileId: user.id,
                                isFirst: i == 0,
                                onLike: null,
                                onComment: () => _push('/network/comments/${post.id}'),
                                onShare: () => _share(l10n, '${post.id}'),
                                onDelete: () => ref
                                    .read(feedProvider.notifier)
                                    .deletePost(post.id),
                                onRefresh: null,
                              );
                            },
                          ),
                  ),
                  _box(const SizedBox(height: 100)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _box(Widget child) => SliverToBoxAdapter(child: child);

  Widget _title(String t) => _box(Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
        child: Text(t,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Ent.textMain(context))),
      ));

  Widget _row(double height, List<Widget> children) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => children[i],
        ),
      );

  Widget _round(IconData icon, VoidCallback onTap, {bool dot = false}) =>
      IconButton(
        onPressed: onTap,
        style: IconButton.styleFrom(backgroundColor: Ent.card(context)),
        icon: Badge(
            isLabelVisible: dot,
            backgroundColor: Ent.live,
            child: Icon(icon, color: Ent.textMain(context))),
      );

  // Grande carte : les statuts, à faire glisser
  Widget _hero(List<List<NetworkStory>> groups, List<NetworkStory> mine) {
    final all = [if (mine.isNotEmpty) mine, ...groups];
    return SizedBox(
      height: 300,
      child: PageView.builder(
        itemCount: all.isEmpty ? 1 : all.length,
        itemBuilder: (_, i) {
          final g = all.isEmpty ? null : all[i];
          final s = g?.first;
          return GestureDetector(
            onTap: g == null ? _story : () => _view(g),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                  color: Ent.ink, borderRadius: BorderRadius.circular(Ent.rLg)),
              child: Stack(fit: StackFit.expand, children: [
                if (s != null)
                  _net(s.imageUrl.isNotEmpty ? s.imageUrl : s.userAvatar),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xE60B1410)]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(s == null ? 'Partagez votre moment' : s.userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: _story,
                          style: FilledButton.styleFrom(
                              backgroundColor: Ent.green,
                              foregroundColor: Ent.ink),
                          icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                          label: const Text('Publier un statut'),
                        ),
                      ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _stat(String value, String label, VoidCallback? onTap) => Expanded(
        child: Card(
          color: Ent.card(context),
          elevation: 0,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Ent.greenDeep)),
                Text(label,
                    style: TextStyle(fontSize: 11, color: Ent.textSecondary(context))),
              ]),
            ),
          ),
        ),
      );

  Widget _feature(IconData icon, String title, String sub, Color tint,
          VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: tint, borderRadius: BorderRadius.circular(Ent.rMd)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Ent.ink),
            const Spacer(),
            Text(title,
                style: const TextStyle(fontWeight: FontWeight.w800, color: Ent.ink)),
            Text(sub,
                maxLines: 2,
                style: const TextStyle(fontSize: 11, color: Ent.zinc)),
          ]),
        ),
      );

  Widget _person(dynamic u) => GestureDetector(
        onTap: () => _push('/network/profile/${u.id}'),
        child: Container(
          width: 108,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: Ent.card(context),
              borderRadius: BorderRadius.circular(Ent.rMd)),
          child: Column(children: [
            EntAvatar(size: 54, imageUrl: u.avatar, showRing: true),
            const SizedBox(height: 6),
            Text(u.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Ent.textMain(context))),
            const Spacer(),
            FilledButton(
              onPressed: () => _connect(u),
              style: FilledButton.styleFrom(
                  backgroundColor: Ent.ink, foregroundColor: Colors.white),
              child: const Text('Connecter', style: TextStyle(fontSize: 11)),
            ),
          ]),
        ),
      );

  Widget _empty(AppLocalizations l10n, String text) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text(text, textAlign: TextAlign.center),
          TextButton(onPressed: _refresh, child: Text(l10n.t('common_refresh'))),
        ]),
      );

  void _share(AppLocalizations l10n, String id) {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.link_rounded, color: Ent.green),
          title: Text(l10n.t('network_copy_link')),
          onTap: () async {
            Navigator.pop(sheet);
            await Clipboard.setData(
                ClipboardData(text: 'https://thix.id/network/post/$id'));
            messenger.showSnackBar(
                SnackBar(content: Text(l10n.t('network_link_copied'))));
            if (mounted) {
              await _safe(() async {
                await ref.read(networkServiceProvider).sharePost(id);
              });
            }
          },
        ),
      ),
    );
  }

  Widget _nav(int unread, String uid) {
    Widget item(IconData icon, VoidCallback onTap, String tip, {int count = 0}) =>
        IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: Icon(icon, color: Ent.textMain(context))),
        );
    return ValueListenableBuilder<bool>(
      valueListenable: _navVisible,
      builder: (_, visible, child) => IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            offset: visible ? Offset.zero : const Offset(0, 1.6),
            child: child),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 10),
          child: EntGlass(
            radius: 36,
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                item(Icons.home_rounded, () {
                  _scroll.animateTo(0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut);
                }, 'Accueil'),
                item(Icons.radar_rounded, _radar, 'Radar'),
                IconButton.filled(
                  tooltip: 'Publier',
                  onPressed: _post,
                  style: IconButton.styleFrom(
                      backgroundColor: Ent.ink,
                      foregroundColor: Ent.green,
                      minimumSize: const Size(50, 50)),
                  icon: const Icon(Icons.add_rounded, size: 28),
                ),
                item(Icons.chat_bubble_outline_rounded, _chats, 'Chat', count: unread),
                item(Icons.person_outline_rounded,
                    () => _push('/network/profile/$uid'), 'Profil'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
