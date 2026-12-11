import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/post_model.dart';
import '../viewmodel/archive_viewmodel.dart';
import '../viewmodel/bookmark_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../widget/post_card.dart';
import 'comment_view.dart';
import 'edit_post_view.dart';
import 'hapus_postingan_view.dart';

/// Halaman detail postingan milik sendiri saat dibuka dari grid Profil,
/// menyediakan Edit, Hapus (dengan konfirmasi), Arsipkan, Simpan, Like, dan Komentar.
class ProfilePostDetailView extends StatelessWidget {
  final PostModel post;
  final bool isOwner;

  const ProfilePostDetailView({
    super.key,
    required this.post,
    this.isOwner = true,
  });

  PostModel _resolveLivePost(
    BuildContext context,
    ProfileViewModel profileVm,
    HomeViewModel homeVm,
  ) {
    final inFeed = homeVm.posts.where((p) => p.id == post.id);
    if (inFeed.isNotEmpty) return inFeed.first;

    final inCreated = profileVm.createdPosts.where((p) => p.id == post.id);
    if (inCreated.isNotEmpty) return inCreated.first;

    return post;
  }

  @override
  Widget build(BuildContext context) {
    final archiveVm = context.watch<ArchiveViewModel>();
    final bookmarkVm = context.watch<BookmarkViewModel>();
    final homeVm = context.watch<HomeViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final loggedInUser = context.watch<LoginViewModel>().user;

    final livePost = _resolveLivePost(context, profileVm, homeVm);
    final isSaved = bookmarkVm.isSaved(livePost.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Postingan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: PostCard(
            post: livePost,
            isOwner: isOwner,
            isSaved: isSaved,
            onLike: () {
              homeVm.toggleLike(
                postId: livePost.id,
                userId: loggedInUser?.id ?? 0,
              );
            },
            onComment: () {
              CommentSheet.show(
                context,
                postId: livePost.id,
                postAuthorId: livePost.author?.id ?? loggedInUser?.id ?? 0,
                initialCommentCount: livePost.commentCount,
                onCountChanged: (count) {
                  homeVm.updateCommentCount(livePost.id, count);
                },
              );
            },
            onSave: () {
              final savedNow = bookmarkVm.toggleSave(livePost);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      savedNow
                          ? 'Postingan disimpan.'
                          : 'Dihapus dari postingan tersimpan.',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
            onEdit: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditPostView(post: livePost),
                ),
              );
            },
            onArchive: () {
              archiveVm.archivePost(livePost, homeVm: homeVm);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Postingan diarsipkan.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              Navigator.of(context).pop();
            },
            onDelete: () async {
              final confirm = await HapusPostinganDialog.show(context);
              if (confirm != true || !context.mounted) return;
              final success = await homeVm.deletePost(
                postId: livePost.id,
                userId: loggedInUser?.id ?? 0,
              );
              if (!context.mounted) return;
              if (success) {
                profileVm.removeCreatedPost(livePost.id);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('Postingan berhasil dihapus')),
                  );
                Navigator.of(context).pop();
              }
            },
          ),
        ),
      ),
    );
  }
}
