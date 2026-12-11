import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/explore_model.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/explore_viewmodel.dart';
import '../widget/explore_masonry_grid.dart';
import 'explore_detail_view.dart';
import 'search_view.dart';

/// Halaman Explore dengan kolom pencarian, chip kategori, grid masonry/mosaik,
/// dan pull-to-refresh untuk mengacak urutan postingan.
class ExploreView extends StatelessWidget {
  const ExploreView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExploreViewModel>();
    final blockVm = context.watch<BlockViewModel>();
    final colorScheme = Theme.of(context).colorScheme;
    final posts = vm.filteredPosts
        .where((post) => !blockVm.isBlocked(username: post.username))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Kolom pencarian di atas yang menuju fitur Pencarian
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Material(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.65,
                ),
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const Key('explore_search_bar'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SearchView()),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          size: 20,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const Gap(10),
                        Expanded(
                          child: Text(
                            'Cari akun atau postingan...',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Baris chip kategori
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: ExploreCategory.values.length,
                separatorBuilder: (_, _) => const Gap(8),
                itemBuilder: (context, index) {
                  final category = ExploreCategory.values[index];
                  final selected = vm.selectedCategory == category;
                  return ChoiceChip(
                    key: Key('explore_chip_${category.name}'),
                    label: Text(category.label),
                    selected: selected,
                    onSelected: (_) => vm.selectCategory(category),
                    showCheckmark: false,
                  );
                },
              ),
            ),
            const Gap(4),
            const Divider(height: 1),

            // Grid masonry/mosaik dengan pull-to-refresh
            Expanded(
              child: RefreshIndicator(
                onRefresh: vm.shufflePosts,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ExploreMasonryGrid(
                    posts: posts,
                    onTapPost: (post) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExploreDetailView(
                            postId: post.id,
                            initialPost: post,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
