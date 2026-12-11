import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/post_model.dart';
import 'app_avatar.dart';
import 'app_card.dart';
import 'follow_button.dart';

class PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback? onLike;
  final VoidCallback? onShowLikes;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onArchive;
  final VoidCallback? onComment;
  final VoidCallback? onRepost;
  final VoidCallback? onSave;
  final VoidCallback? onAuthorTap;
  final VoidCallback? onFollow;
  final bool? isSaved;
  final bool isFollowLoading;
  final bool isOwner;

  const PostCard({
    super.key,
    required this.post,
    this.onLike,
    this.onShowLikes,
    this.onEdit,
    this.onDelete,
    this.onArchive,
    this.onComment,
    this.onRepost,
    this.onSave,
    this.onAuthorTap,
    this.onFollow,
    this.isSaved,
    this.isFollowLoading = false,
    this.isOwner = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final author = post.author;
    final avatarUrl = author?.avatarUrl;
    final displayName = author?.name.isNotEmpty == true
        ? author!.name
        : (author?.username.isNotEmpty == true ? author!.username : 'Pengguna');
    final username = author?.username ?? '';
    final saved = isSaved ?? post.isSaved;
    final maxPhotoHeight =
        (MediaQuery.sizeOf(context).height * 0.72).clamp(360.0, 680.0);

    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (post.repostedByLabel != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const Gap(6),
                  Expanded(
                    child: Text(
                      post.repostedByLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                    ),
                  ),
                ],
              ),
            ),

          // 1. Header: Squircle Avatar, Nama, Username, dan Waktu
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: Key('post_author_${post.id}'),
                    onTap: onAuthorTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Row(
                      children: [
                        AppAvatar(
                          size: 42,
                          imageUrl: avatarUrl,
                          displayName: displayName,
                        ),
                        const Gap(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (username.isNotEmpty ||
                                  post.formattedDate.isNotEmpty)
                                Text(
                                  [
                                    if (username.isNotEmpty) '@$username',
                                    if (post.formattedDate.isNotEmpty)
                                      post.formattedDate,
                                    if (post.isEdited) 'diedit',
                                  ].join(' • '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isOwner && onFollow != null) ...[
                  const Gap(8),
                  FollowButton(
                    isFollowing: author?.isFollowing ?? false,
                    isLoading: isFollowLoading,
                    onPressed: onFollow,
                  ),
                ],
                if (isOwner &&
                    (onEdit != null || onDelete != null || onArchive != null))
                  PopupMenuButton<String>(
                    key: Key('post_more_options_${post.id}'),
                    icon: const Icon(Icons.more_vert_rounded),
                    tooltip: 'Opsi Postingan',
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit?.call();
                      } else if (value == 'archive') {
                        onArchive?.call();
                      } else if (value == 'delete') {
                        onDelete?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (onEdit != null)
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 20),
                              Gap(8),
                              Text('Edit Postingan'),
                            ],
                          ),
                        ),
                      if (onArchive != null)
                        const PopupMenuItem<String>(
                          value: 'archive',
                          child: Row(
                            children: [
                              Icon(Icons.archive_outlined, size: 20),
                              Gap(8),
                              Text('Arsipkan'),
                            ],
                          ),
                        ),
                      if (onDelete != null)
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: Colors.red,
                              ),
                              Gap(8),
                              Text(
                                'Hapus Postingan',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),

          // 2. Gambar Postingan (tampil penuh tanpa terpotong)
          if (post.localImageBytes != null)
            GestureDetector(
              onDoubleTap: onLike,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: maxPhotoHeight,
                ),
                width: double.infinity,
                color: colorScheme.surfaceContainerLow,
                child: Image.memory(
                  post.localImageBytes!,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            )
          else if (post.imageUrl.isNotEmpty)
            GestureDetector(
              onDoubleTap: onLike,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: maxPhotoHeight,
                ),
                width: double.infinity,
                color: colorScheme.surfaceContainerLow,
                child: Image.network(
                  post.imageUrl,
                  headers: post.imageUrl.contains('ngrok')
                      ? const {'ngrok-skip-browser-warning': 'true'}
                      : null,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    final total = loadingProgress.expectedTotalBytes;
                    final loaded = loadingProgress.cumulativeBytesLoaded;
                    return SizedBox(
                      height: 240,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: total != null ? loaded / total : null,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      color: colorScheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            size: 48,
                            color: colorScheme.outline,
                          ),
                          const Gap(8),
                          Text(
                            'Gagal memuat gambar',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

          // 3. Tombol Interaksi (Like beranimasi, Comment, Repost, Simpan, Share)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                InkWell(
                  key: Key('post_like_${post.id}'),
                  onTap: onLike,
                  onLongPress: onShowLikes,
                  borderRadius: BorderRadius.circular(20),
                  splashColor: colorScheme.secondary.withValues(alpha: 0.16),
                  highlightColor: colorScheme.secondary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedScale(
                          scale: post.isLiked ? 1.15 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: Icon(
                            post.isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 23,
                            color: post.isLiked
                                ? colorScheme.secondary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Gap(6),
                        Text(
                          '${post.likeCount}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: post.isLiked
                                ? colorScheme.secondary
                                : colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(4),
                InkWell(
                  key: Key('post_comment_${post.id}'),
                  onTap: onComment,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 21,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const Gap(6),
                        Text(
                          '${post.commentCount}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(4),
                InkWell(
                  key: Key('post_repost_${post.id}'),
                  onTap: onRepost,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.repeat_rounded,
                          size: 21,
                          color: post.isReposted
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        const Gap(6),
                        Text(
                          '${post.repostCount}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: post.isReposted
                                ? colorScheme.primary
                                : colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  key: Key('post_bookmark_${post.id}'),
                  icon: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_border,
                    size: 21,
                    color: saved
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  tooltip: 'Simpan',
                  onPressed: onSave,
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.all(2),
                    minimumSize: const Size(28, 32),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20),
                  onPressed: () {},
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.all(2),
                    minimumSize: const Size(28, 32),
                  ),
                ),
              ],
            ),
          ),

          // 4. Caption Postingan
          if (post.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 14, right: 14, bottom: 14),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurface,
                  ),
                  children: [
                    TextSpan(
                      text: '$displayName ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: post.caption),
                  ],
                ),
              ),
            ),

          // 5. Pratinjau Postingan yang Dikutip (Quote Repost)
          if (post.quotedPost != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${post.quotedPost!.author?.name.isNotEmpty == true ? post.quotedPost!.author!.name : 'Pengguna'}'
                      '${post.quotedPost!.author?.username.isNotEmpty == true ? ' (@${post.quotedPost!.author!.username})' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (post.quotedPost!.caption.isNotEmpty) ...[
                      const Gap(4),
                      Text(
                        post.quotedPost!.caption,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
