import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodel/archive_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/repost_viewmodel.dart';
import '../widget/profile_header.dart';
import '../widget/profile_post_grid.dart';
import 'archive_view.dart';
import 'edit_profile_view.dart';
import 'follow_view.dart';
import 'profile_post_detail_view.dart';
import 'saved_posts_view.dart';
import 'settings_view.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedInUser = context.watch<LoginViewModel>().user;
    final allPosts = context.watch<HomeViewModel>().posts;
    final profileVm = context.watch<ProfileViewModel>();
    final repostVm = context.watch<RepostViewModel>();
    final archiveVm = context.watch<ArchiveViewModel>();

    final profile = profileVm.currentProfile(loggedInUser);
    final userPosts = profileVm
        .userPosts(loggedInUser, allPosts)
        .where((post) => !archiveVm.isArchived(post.id))
        .toList();
    final repostedPosts = repostVm.repostedPosts
        .where((post) => !archiveVm.isArchived(post.id))
        .toList();
    final combinedPosts = [
      ...repostedPosts,
      ...userPosts.where(
        (post) => !repostedPosts.any((repost) => repost.id == post.id),
      ),
    ];
    final avatarBytes = profileVm.avatarBytesFor(loggedInUser);
    final avatarUrl = profileVm.avatarNetworkUrl(
      profile,
      loggedInUser: loggedInUser,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            key: const Key('profile_archive_button'),
            tooltip: 'Arsip',
            icon: const Icon(Icons.archive_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ArchiveView()),
              );
            },
          ),
          IconButton(
            key: const Key('profile_saved_posts_button'),
            tooltip: 'Postingan Tersimpan',
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SavedPostsView()),
              );
            },
          ),
          IconButton(
            key: const Key('profile_settings_button'),
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsView()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileHeader(
                profile: profile,
                avatarBytes: avatarBytes,
                avatarUrl: avatarUrl,
                postCount: combinedPosts.length,
                onEditProfile: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditProfileView(),
                    ),
                  );
                },
                onOpenSettings: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SettingsView(),
                    ),
                  );
                },
                onTapFollowers: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FollowView(
                        userId: profile.id,
                        title: 'Pengikut',
                        initialType: 'followers',
                      ),
                    ),
                  );
                },
                onTapFollowing: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FollowView(
                        userId: profile.id,
                        title: 'Mengikuti',
                        initialType: 'following',
                      ),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ProfilePostGrid(
                posts: combinedPosts,
                onTapPost: (post) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfilePostDetailView(post: post),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
