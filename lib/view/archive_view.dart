import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/post_model.dart';
import '../viewmodel/archive_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../widget/app_card.dart';
import '../widget/empty_state.dart';

/// Halaman "Arsip" yang menampilkan postingan terarsip beserta opsi Pulihkan.
class ArchiveView extends StatelessWidget {
  const ArchiveView({super.key});

  @override
  Widget build(BuildContext context) {
    final archiveVm = context.watch<ArchiveViewModel>();
    final archivedPosts = archiveVm.archivedPosts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip'),
      ),
      body: SafeArea(
        child: archivedPosts.isEmpty
            ? const EmptyState(
                icon: Icons.archive_outlined,
                title: 'Belum ada postingan diarsipkan',
                subtitle:
                    'Postingan yang kamu arsipkan melalui menu titik tiga akan tersimpan di sini.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: archivedPosts.length,
                separatorBuilder: (_, _) => const Gap(10),
                itemBuilder: (context, index) {
                  final post = archivedPosts[index];
                  return _ArchivedPostCard(
                    post: post,
                    index: index,
                    onRestore: () {
                      final homeVm = context.read<HomeViewModel>();
                      archiveVm.restorePost(post.id, homeVm: homeVm);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Postingan dipulihkan ke profil.'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _ArchivedPostCard extends StatelessWidget {
  final PostModel post;
  final int index;
  final VoidCallback onRestore;

  const _ArchivedPostCard({
    required this.post,
    required this.index,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final captionText = post.caption.trim().isNotEmpty
        ? post.caption.trim()
        : 'Postingan tanpa caption';

    return AppCard(
      margin: EdgeInsets.zero,
      borderRadius: 20,
      padding: const EdgeInsets.all(12),
      child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 64,
                height: 64,
                child: _buildThumbnail(colorScheme),
              ),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    captionText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (post.formattedDate.isNotEmpty) ...[
                    const Gap(4),
                    Text(
                      post.formattedDate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const Gap(8),
            FilledButton.tonal(
              key: Key('restore_post_${post.id}'),
              onPressed: onRestore,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Pulihkan'),
            ),
        ],
      ),
    );
  }

  Widget _buildThumbnail(ColorScheme colorScheme) {
    if (post.localImageBytes != null) {
      return Image.memory(
        post.localImageBytes!,
        fit: BoxFit.cover,
      );
    }
    if (post.image.trim().startsWith('assets/')) {
      return Image.asset(
        post.image.trim(),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackThumb(colorScheme),
      );
    }
    if (post.imageUrl.isNotEmpty) {
      return Image.network(
        post.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackThumb(colorScheme),
      );
    }
    return _fallbackThumb(colorScheme);
  }

  Widget _fallbackThumb(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.photo_outlined,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}
