import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/network.dart';
import '../model/post_model.dart';
import '../model/search_model.dart';
import '../model/user_model.dart';
import '../view/chat_list_view.dart';
import '../view/comment_view.dart';
import '../view/create_post_view.dart';
import '../view/edit_post_view.dart';
import '../view/explore_view.dart';
import '../view/hapus_postingan_view.dart';
import '../view/login_view.dart';
import '../view/notification_view.dart';
import '../view/profile_view.dart';
import '../view/reels_view.dart';
import '../view/search_view.dart';
import '../view/user_profile_view.dart';
import '../viewmodel/archive_viewmodel.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/bookmark_viewmodel.dart';
import '../viewmodel/chat_viewmodel.dart';
import '../viewmodel/follow_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/notification_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/repost_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import '../widget/empty_state.dart';
import '../widget/floating_nav_bar.dart';
import '../widget/post_card.dart';
import '../widget/repost_sheet.dart';
import '../widget/story_bar.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPosts();
    });
  }

  void _loadPosts() {
    final user = context.read<LoginViewModel>().user;
    context.read<HomeViewModel>().fetchPosts(currentUserId: user?.id);
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Sesi kamu akan dihapus dan kamu harus login kembali untuk masuk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_logout_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await context.read<LoginViewModel>().logout();
    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginView(),
      ),
      (route) => false,
    );
  }

  Future<void> _navigateToCreatePost() async {
    final user = context.read<LoginViewModel>().user;
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const CreatePostView(),
      ),
    );

    // Refresh daftar postingan dari server hanya jika tidak berasal dari fallback lokal baru
    if (mounted && user != null && created != true) {
      _loadPosts();
    }
  }

  Future<void> _navigateToEditPost(PostModel post) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditPostView(post: post),
      ),
    );

    if (updated == true && mounted) {
      _loadPosts();
    }
  }

  Future<void> _handleDeletePost(PostModel post) async {
    final user = context.read<LoginViewModel>().user;
    final isLocalPost = post.id <= 0;
    if (!isLocalPost && (user == null || post.author?.id != user.id)) return;

    final confirm = await HapusPostinganDialog.show(context);
    if (confirm != true || !mounted) return;

    final homeVm = context.read<HomeViewModel>();
    final profileVm = context.read<ProfileViewModel>();
    final success = await homeVm.deletePost(
      postId: post.id,
      userId: user?.id ?? 0,
    );

    if (!mounted) return;

    if (success) {
      profileVm.removeCreatedPost(post.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Postingan berhasil dihapus')),
      );
    } else {
      final error = homeVm.errorMessage ?? 'Gagal menghapus postingan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _handleFollow(PostAuthor? author) {
    if (author == null) return;

    final currentUser = context.read<LoginViewModel>().user;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Silakan login terlebih dahulu untuk mengikuti akun.'),
          action: SnackBarAction(
            label: 'LOGIN',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginView()),
              );
            },
          ),
        ),
      );
      return;
    }

    if (currentUser.id == author.id) return;

    final followVm = context.read<FollowViewModel>();
    final homeVm = context.read<HomeViewModel>();

    followVm.toggleFollow(
      followerId: currentUser.id,
      targetUserId: author.id,
      currentStatus: author.isFollowing,
      onOptimisticUpdate: (newStatus) {
        homeVm.updateAuthorFollowStatus(author.id, newStatus);
      },
      onError: (errorMessage) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
      },
    );
  }

  void _handleLike(int postId) {
    final user = context.read<LoginViewModel>().user;
    debugPrint('HomeView._handleLike clicked for post: $postId, currentUser: ${user?.username} (${user?.id})');

    if (user == null && postId > 0) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Silakan login terlebih dahulu untuk menyukai postingan.'),
          action: SnackBarAction(
            label: 'LOGIN',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginView()),
              );
            },
          ),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    context.read<HomeViewModel>().toggleLike(
      postId: postId,
      userId: user?.id ?? 0,
    );
  }

  Future<void> _handleComment(PostModel post) async {
    final newCount = await CommentSheet.show(
      context,
      postId: post.id,
      postAuthorId: post.author?.id,
      initialCommentCount: post.commentCount,
      onCountChanged: (count) {
        if (mounted) {
          context.read<HomeViewModel>().updateCommentCount(post.id, count);
        }
      },
    );
    if (newCount != null && mounted) {
      context.read<HomeViewModel>().updateCommentCount(post.id, newCount);
    }
  }

  Future<void> _showLikesBottomSheet(int postId) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder<Map<String, dynamic>>(
          future: _apiClient.get(ApiConstants.likesList(postId)),
          builder: (context, snapshot) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Gap(12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Gap(12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.red, size: 20),
                      const Gap(8),
                      Text(
                        'Menyukai Postingan',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'Gagal memuat daftar like: ${ApiClient.formatError(snapshot.error!)}',
                      ),
                    ),
                  )
                else ...[
                  Builder(
                    builder: (context) {
                      final list = (snapshot.data?['data'] as List?) ?? [];
                      if (list.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'Belum ada yang menyukai postingan ini.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        );
                      }
                      return Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final item = Map<String, dynamic>.from(list[idx] as Map);
                            final name = item['name']?.toString() ?? 'Pengguna';
                            final username = item['username']?.toString() ?? '';
                            return ListTile(
                              leading: AppAvatar(
                                size: 40,
                                displayName: name,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                              title: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: username.isNotEmpty
                                  ? Text('@$username')
                                  : null,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
                const Gap(16),
              ],
            );
          },
        );
      },
    );
  }

  int _unreadChatCount(BuildContext context, BlockViewModel blockVm) {
    try {
      final chatVm = context.watch<ChatViewModel>();
      return chatVm.conversations
          .where((c) => !blockVm.isBlocked(username: c.contactUsername))
          .fold<int>(0, (sum, c) => sum + c.unreadCount);
    } on ProviderNotFoundException {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeVm = context.watch<HomeViewModel>();
    final user = context.watch<LoginViewModel>().user;
    final unreadNotifCount =
        context.watch<NotificationViewModel>().unreadCount;
    final blockVm = context.watch<BlockViewModel>();
    final unreadChatCount = _unreadChatCount(context, blockVm);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        titleSpacing: 10,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(
                  child: Text(
                    'ZieSocial',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const Gap(4),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
            if (user != null)
              Text(
                '@${user.username}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchView()),
              );
            },
            icon: const Icon(Icons.search, size: 21),
            tooltip: 'Cari',
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.all(2),
              minimumSize: const Size(30, 32),
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationView()),
              );
            },
            icon: Badge.count(
              count: unreadNotifCount,
              isLabelVisible: unreadNotifCount > 0,
              child: const Icon(Icons.notifications_outlined, size: 21),
            ),
            tooltip: 'Notifikasi',
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.all(2),
              minimumSize: const Size(30, 32),
            ),
          ),
          if (user == null)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginView()),
                );
              },
              style: TextButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              icon: const Icon(Icons.login, size: 16),
              label: const Text('Login', style: TextStyle(fontSize: 12)),
            )
          else ...[
            IconButton(
              onPressed: () {
                homeVm.fetchPosts(currentUserId: user.id);
              },
              icon: const Icon(Icons.refresh, size: 20),
              tooltip: 'Muat ulang',
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
                minimumSize: const Size(30, 32),
              ),
            ),
            IconButton(
              key: const Key('home_logout_button'),
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout, size: 20),
              tooltip: 'Logout',
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.all(2),
                minimumSize: const Size(30, 32),
              ),
            ),
          ],
          const Gap(4),
        ],
      ),
      body: Column(
        children: [
          const StoryBar(),
          const Divider(height: 1),
          Expanded(child: _buildBody(homeVm, user)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreatePost,
        tooltip: 'Buat Postingan Baru',
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.add_photo_alternate_outlined),
      ),
      bottomNavigationBar: FloatingNavBar(
        currentIndex: 0,
        items: [
          const FloatingNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            tooltip: 'Beranda',
          ),
          const FloatingNavItem(
            icon: Icons.explore_outlined,
            activeIcon: Icons.explore_rounded,
            tooltip: 'Jelajahi',
          ),
          const FloatingNavItem(
            icon: Icons.video_collection_outlined,
            activeIcon: Icons.video_collection_rounded,
            tooltip: 'Reels',
          ),
          FloatingNavItem(
            icon: Icons.chat_bubble_outline,
            activeIcon: Icons.chat_bubble_rounded,
            tooltip: 'Pesan',
            badgeCount: unreadChatCount,
          ),
          const FloatingNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            tooltip: 'Profil',
          ),
        ],
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExploreView()),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReelsView()),
            );
          } else if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatListView()),
            );
          } else if (index == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileView()),
            );
          }
        },
      ),
    );
  }

  Widget _buildBody(HomeViewModel vm, UserModel? user) {
    // 1. Loading State
    if (vm.isLoading && vm.posts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            Gap(16),
            Text('Memuat postingan...'),
          ],
        ),
      );
    }

    // 2. Error State
    if (vm.hasError && vm.posts.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat data',
        subtitle: vm.errorMessage ?? 'Terjadi kesalahan.',
        action: FilledButton.icon(
          onPressed: () => vm.fetchPosts(currentUserId: user?.id),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    // 3. Empty State
    if (vm.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => vm.refreshPosts(currentUserId: user?.id),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.55,
              child: EmptyState(
                icon: Icons.feed_outlined,
                title: 'Belum Ada Postingan',
                subtitle: 'Jadilah yang pertama membuat postingan di ZieSocial!',
                action: FilledButton.icon(
                  onPressed: _navigateToCreatePost,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Buat Postingan'),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 4. Data List State with Pull-to-refresh
    final followVm = context.watch<FollowViewModel>();
    final bookmarkVm = context.watch<BookmarkViewModel>();
    final archiveVm = context.watch<ArchiveViewModel>();
    final blockVm = context.watch<BlockViewModel>();
    final visiblePosts = vm.posts.where((post) {
      if (blockVm.isBlocked(
        userId: post.author?.id,
        username: post.author?.username,
      )) {
        return false;
      }
      if (post.quotedPost != null &&
          blockVm.isBlocked(
            userId: post.quotedPost!.author?.id,
            username: post.quotedPost!.author?.username,
          )) {
        return false;
      }
      return true;
    }).toList();
    return RefreshIndicator(
      onRefresh: () => vm.refreshPosts(currentUserId: user?.id),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 100),
        itemCount: visiblePosts.length,
        itemBuilder: (context, index) {
          final post = visiblePosts[index];
          final currentId = user?.id ?? 0;
          final isOwner = (user != null && post.author?.id == user.id) ||
              (post.id <= 0 && (post.author?.id ?? 0) == currentId);
          final isFollowLoading =
              post.author != null && followVm.isUserLoading(post.author!.id);
          final saved = bookmarkVm.isSaved(post.id);

          return PostCard(
            post: post,
            isOwner: isOwner,
            isSaved: saved,
            onLike: () => _handleLike(post.id),
            onShowLikes: () => _showLikesBottomSheet(post.id),
            onComment: () => _handleComment(post),
            onRepost: () => _handleRepost(post),
            onArchive: isOwner
                ? () {
                    archiveVm.archivePost(post, homeVm: vm);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Postingan diarsipkan.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                  }
                : null,
            onSave: () {
              final nowSaved = bookmarkVm.toggleSave(post);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      nowSaved
                          ? 'Postingan disimpan.'
                          : 'Dihapus dari postingan tersimpan.',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
            onAuthorTap: post.author != null
                ? () => _openAuthorProfile(post, isOwner)
                : null,
            onEdit: isOwner ? () => _navigateToEditPost(post) : null,
            onDelete: isOwner ? () => _handleDeletePost(post) : null,
            onFollow: !isOwner ? () => _handleFollow(post.author) : null,
            isFollowLoading: isFollowLoading,
          );
        },
      ),
    );
  }

  void _openAuthorProfile(PostModel post, bool isOwner) {
    if (isOwner) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileView()),
      );
      return;
    }

    final author = post.author;
    if (author == null) return;

    final searchVm = context.read<SearchViewModel>();
    final homeVm = context.read<HomeViewModel>();
    final existing = searchVm.findAccountByUsername(author.username);

    final SearchAccount account;
    if (existing != null) {
      account = existing;
    } else {
      final displayName = author.name.trim().isNotEmpty
          ? author.name.trim()
          : (author.username.isNotEmpty ? author.username : 'Pengguna');
      final parts = displayName.split(RegExp(r'\s+'));
      final initials = parts.length >= 2
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : displayName.substring(0, 1).toUpperCase();
      final authorPosts = homeVm.posts
          .where((p) => p.author?.id == author.id && p.quotedPost == null)
          .toList();

      account = SearchAccount(
        id: author.id,
        name: displayName,
        username: author.username.isNotEmpty ? author.username : 'pengguna',
        avatarInitials: initials,
        avatarColorValue: 0xFF5E35B1,
        followersCount: 120 + (author.id % 500),
        followingCount: 45 + (author.id % 120),
        posts: authorPosts.isNotEmpty ? authorPosts : [post],
      );
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileView(account: account),
      ),
    );
  }

  void _handleRepost(PostModel post) {
    final homeVm = context.read<HomeViewModel>();
    final repostVm = context.read<RepostViewModel>();
    final loggedInUser = context.read<LoginViewModel>().user;
    final profile = context.read<ProfileViewModel>().currentProfile(loggedInUser);
    final targetId = post.quotedPost?.id ?? post.id;

    if (post.isReposted || repostVm.isReposted(targetId)) {
      repostVm.cancelRepost(post, homeVm);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Repost dibatalkan.'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RepostSheet(
        post: post,
        onDirectRepost: () {
          repostVm.repost(post, homeVm);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('Berhasil me-repost postingan.'),
                duration: Duration(seconds: 2),
              ),
            );
        },
        onQuoteRepost: (comment) {
          repostVm.quoteRepost(
            post: post,
            comment: comment,
            authorId: profile.id,
            authorName: profile.name,
            username: profile.username,
            authorAvatar: loggedInUser?.avatar,
            homeVm: homeVm,
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('Kutip repost berhasil diposting.'),
                duration: Duration(seconds: 2),
              ),
            );
        },
      ),
    );
  }
}
