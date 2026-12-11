import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/explore_model.dart';

/// Grid bergaya masonry/mosaik 2 kolom dengan kombinasi ukuran kotak.
class ExploreMasonryGrid extends StatelessWidget {
  final List<ExplorePostModel> posts;
  final void Function(ExplorePostModel post) onTapPost;

  const ExploreMasonryGrid({
    super.key,
    required this.posts,
    required this.onTapPost,
  });

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.explore_off_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.outline,
              ),
              const Gap(12),
              Text(
                'Belum ada postingan di kategori ini',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    final leftColumn = <ExplorePostModel>[];
    final rightColumn = <ExplorePostModel>[];
    double leftHeight = 0;
    double rightHeight = 0;

    for (final post in posts) {
      final estimatedHeight = 1.0 / post.aspectRatio;
      if (leftHeight <= rightHeight) {
        leftColumn.add(post);
        leftHeight += estimatedHeight;
      } else {
        rightColumn.add(post);
        rightHeight += estimatedHeight;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: [
                for (int i = 0; i < leftColumn.length; i++) ...[
                  if (i > 0) const Gap(10),
                  _ExploreMasonryTile(
                    post: leftColumn[i],
                    onTap: () => onTapPost(leftColumn[i]),
                  ),
                ],
              ],
            ),
          ),
          const Gap(10),
          Expanded(
            child: Column(
              children: [
                for (int i = 0; i < rightColumn.length; i++) ...[
                  if (i > 0) const Gap(10),
                  _ExploreMasonryTile(
                    post: rightColumn[i],
                    onTap: () => onTapPost(rightColumn[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreMasonryTile extends StatelessWidget {
  final ExplorePostModel post;
  final VoidCallback onTap;

  const _ExploreMasonryTile({
    required this.post,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('explore_tile_${post.id}'),
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: post.aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                post.imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Color(post.avatarColorValue).withValues(alpha: 0.2),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.image_outlined,
                          color: Color(post.avatarColorValue),
                        ),
                        const Gap(4),
                        Text(
                          post.category.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '@${post.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Gap(4),
                      Icon(
                        post.isLiked ? Icons.favorite : Icons.favorite_border,
                        size: 13,
                        color: post.isLiked ? Colors.redAccent : Colors.white,
                      ),
                      const Gap(3),
                      Text(
                        '${post.likeCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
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
}
