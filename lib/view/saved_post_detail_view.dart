import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/post_model.dart';
import '../viewmodel/bookmark_viewmodel.dart';
import '../widget/post_card.dart';

/// Halaman detail untuk postingan yang dibuka dari "Postingan Tersimpan".
class SavedPostDetailView extends StatelessWidget {
  final PostModel post;

  const SavedPostDetailView({
    super.key,
    required this.post,
  });

  @override
  Widget build(BuildContext context) {
    final bookmarkVm = context.watch<BookmarkViewModel>();
    final isSaved = bookmarkVm.isSaved(post.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tersimpan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: PostCard(
            post: post,
            isSaved: isSaved,
            onSave: () {
              final savedNow = bookmarkVm.toggleSave(post);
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
          ),
        ),
      ),
    );
  }
}
