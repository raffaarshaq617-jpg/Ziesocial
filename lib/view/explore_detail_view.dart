import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/explore_model.dart';
import '../viewmodel/explore_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import 'user_profile_view.dart';

/// Halaman detail postingan Explore dengan akses menuju profil penulis.
class ExploreDetailView extends StatelessWidget {
  final String postId;
  final ExplorePostModel initialPost;

  const ExploreDetailView({
    super.key,
    required this.postId,
    required this.initialPost,
  });

  void _openAuthorProfile(
    BuildContext context,
    ExploreViewModel exploreVm,
    ExplorePostModel post,
  ) {
    final searchVm = context.read<SearchViewModel>();
    final existingAccount = searchVm.findAccountByUsername(post.username);
    final account = existingAccount ?? exploreVm.buildUserAccount(post);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileView(account: account),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exploreVm = context.watch<ExploreViewModel>();
    final post = exploreVm.findById(postId) ?? initialPost;
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = Color(post.avatarColorValue);
    final initials = post.authorName.trim().isNotEmpty
        ? post.authorName.trim()[0].toUpperCase()
        : 'U';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Postingan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: const Key('explore_detail_author'),
                onTap: () => _openAuthorProfile(context, exploreVm, post),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      AppAvatar(
                        size: 40,
                        initials: initials,
                        displayName: post.authorName,
                        backgroundColor: accentColor.withValues(alpha: 0.16),
                        foregroundColor: accentColor,
                      ),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '@${post.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(8),
                      Text(
                        'Lihat Profil',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 520),
                child: Container(
                  width: double.infinity,
                  color: colorScheme.surfaceContainerLow,
                  child: Image.asset(
                    post.imageAsset,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return SizedBox(
                        height: 220,
                        child: Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 64,
                            color: colorScheme.outline,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                child: Row(
                  children: [
                    InkWell(
                      key: const Key('explore_detail_like'),
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => exploreVm.toggleLike(post.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              post.isLiked
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: post.isLiked
                                  ? Colors.red
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const Gap(6),
                            Text(
                              '${post.likeCount} suka',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Chip(
                      label: Text(post.category.label),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                    children: [
                      TextSpan(
                        text: '@${post.username} ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: post.caption),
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
