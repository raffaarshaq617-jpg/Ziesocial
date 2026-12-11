import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodel/bookmark_viewmodel.dart';
import '../widget/empty_state.dart';
import '../widget/profile_post_grid.dart';
import 'saved_post_detail_view.dart';

/// Halaman "Postingan Tersimpan" berbentuk grid 3 kolom dengan empty state.
class SavedPostsView extends StatelessWidget {
  const SavedPostsView({super.key});

  @override
  Widget build(BuildContext context) {
    final bookmarkVm = context.watch<BookmarkViewModel>();
    final savedPosts = bookmarkVm.savedPosts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Postingan Tersimpan'),
      ),
      body: SafeArea(
        child: savedPosts.isEmpty
            ? const EmptyState(
                icon: Icons.bookmark_border,
                title: 'Belum ada postingan tersimpan',
                subtitle:
                    'Ketuk ikon simpan pada postingan untuk menyimpannya di sini.',
              )
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ProfilePostGrid(
                  posts: savedPosts,
                  onTapPost: (post) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SavedPostDetailView(post: post),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
