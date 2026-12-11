import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/post_model.dart';

class ProfilePostGrid extends StatelessWidget {
  final List<PostModel> posts;
  final void Function(PostModel post)? onTapPost;

  const ProfilePostGrid({
    super.key,
    required this.posts,
    this.onTapPost,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (posts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.grid_on_outlined,
                size: 48,
                color: colorScheme.outline,
              ),
              const Gap(12),
              Text(
                'Belum ada postingan',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Gap(4),
              Text(
                'Postingan yang Anda buat akan muncul di sini.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(2),
      itemCount: posts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final post = posts[index];
        final rawImage = post.image.trim();
        final imageUrl = post.imageUrl;

        final Widget baseTile = post.localImageBytes != null
            ? Container(
                color: colorScheme.surfaceContainerHighest,
                child: Image.memory(
                  post.localImageBytes!,
                  fit: BoxFit.cover,
                ),
              )
            : (rawImage.startsWith('assets/')
            ? Container(
                color: colorScheme.surfaceContainerHighest,
                child: Image.asset(
                  rawImage,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _LocalPostPlaceholder(index: index, caption: post.caption),
                ),
              )
            : (imageUrl.isNotEmpty
                ? Container(
                    color: colorScheme.surfaceContainerHighest,
                    child: Image.network(
                      imageUrl,
                      headers: imageUrl.contains('ngrok')
                          ? const {'ngrok-skip-browser-warning': 'true'}
                          : null,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _LocalPostPlaceholder(
                            index: index,
                            caption: post.caption,
                          ),
                    ),
                  )
                : _LocalPostPlaceholder(index: index, caption: post.caption)));

        final Widget tileContent = post.repostedByLabel == null
            ? baseTile
            : Stack(
                fit: StackFit.expand,
                children: [
                  baseTile,
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.72),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.repeat, size: 11, color: Colors.white),
                          const Gap(3),
                          Expanded(
                            child: Text(
                              post.repostedByLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );

        if (onTapPost == null) {
          return tileContent;
        }

        return InkWell(
          key: Key('grid_post_${post.id}'),
          onTap: () => onTapPost!(post),
          child: tileContent,
        );
      },
    );
  }
}

class _LocalPostPlaceholder extends StatelessWidget {
  final int index;
  final String caption;

  const _LocalPostPlaceholder({
    required this.index,
    required this.caption,
  });

  static const List<List<Color>> _lightPalettes = [
    [Color(0xFFEDE7F6), Color(0xFFD1C4E9)],
    [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
    [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
    [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
    [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
    [Color(0xFFE0F7FA), Color(0xFFB2EBF2)],
  ];

  static const List<List<Color>> _darkPalettes = [
    [Color(0xFF1A222D), Color(0xFF243040)],
    [Color(0xFF19262B), Color(0xFF22363E)],
    [Color(0xFF1C2722), Color(0xFF263830)],
    [Color(0xFF26212C), Color(0xFF332B3D)],
    [Color(0xFF1B2430), Color(0xFF253244)],
    [Color(0xFF172729), Color(0xFF1F383B)],
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palettes = isDark ? _darkPalettes : _lightPalettes;
    final palette = palettes[index % palettes.length];
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: palette,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_outlined,
            size: 28,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          if (caption.trim().isNotEmpty) ...[
            const Gap(4),
            Text(
              caption.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
