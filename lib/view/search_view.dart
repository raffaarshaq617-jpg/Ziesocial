import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/search_model.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import 'user_profile_view.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final currentQuery = context.read<SearchViewModel>().rawQuery;
    _searchController = TextEditingController(text: currentQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectHistoryItem(String term) {
    _searchController.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
    context.read<SearchViewModel>().submitSearch(term);
  }

  void _clearInput() {
    _searchController.clear();
    context.read<SearchViewModel>().clearQuery();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: vm.onQueryChanged,
            onSubmitted: vm.submitSearch,
            decoration: InputDecoration(
              hintText: 'Cari akun atau postingan...',
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest,
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: vm.hasQuery
                  ? IconButton(
                      onPressed: _clearInput,
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'Hapus pencarian',
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              isDense: true,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: !vm.hasQuery
            ? _buildHistorySection(context, vm)
            : _buildResultsSection(context, vm),
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context, SearchViewModel vm) {
    final colorScheme = Theme.of(context).colorScheme;
    final history = vm.history;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Riwayat pencarian',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              if (history.isNotEmpty)
                TextButton(
                  onPressed: vm.clearHistory,
                  child: const Text('Hapus semua'),
                ),
            ],
          ),
        ),
        Expanded(
          child: history.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history,
                          size: 48,
                          color: colorScheme.outline,
                        ),
                        const Gap(10),
                        Text(
                          'Belum ada riwayat pencarian',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const Gap(4),
                        Text(
                          'Ketik nama akun, username, atau kata kunci postingan.',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final term = history[index];
                    return ListTile(
                      leading: Icon(
                        Icons.history,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        term,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        onPressed: () => vm.removeHistoryItem(term),
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: 'Hapus $term',
                      ),
                      onTap: () => _selectHistoryItem(term),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildResultsSection(BuildContext context, SearchViewModel vm) {
    final waitingInitialDebounce = vm.isDebouncing && vm.activeQuery.isEmpty;
    final blockVm = context.watch<BlockViewModel>();
    final filteredAccounts = vm.accountResults
        .where(
          (a) => !blockVm.isBlocked(userId: a.id, username: a.username),
        )
        .toList();
    final filteredPosts = vm.postResults
        .where(
          (p) => !blockVm.isBlocked(
            userId: p.accountId,
            username: p.authorUsername,
          ),
        )
        .toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: 'Akun (${filteredAccounts.length})'),
              Tab(text: 'Postingan (${filteredPosts.length})'),
            ],
          ),
          if (vm.isDebouncing) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: waitingInitialDebounce
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    children: [
                      _buildAccountResults(context, vm, filteredAccounts),
                      _buildPostResults(context, vm, filteredPosts),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountResults(
    BuildContext context,
    SearchViewModel vm,
    List<SearchAccount> accounts,
  ) {
    if (accounts.isEmpty) {
      return _SearchEmptyState(
        icon: Icons.person_search_outlined,
        title: 'Akun tidak ditemukan',
        subtitle:
            'Tidak ada akun yang cocok dengan "${vm.activeQuery}".',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: accounts.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final account = accounts[index];
        final accentColor = Color(account.avatarColorValue);

        return ListTile(
          leading: AppAvatar(
            size: 44,
            initials: account.avatarInitials,
            displayName: account.name,
            backgroundColor: accentColor.withValues(alpha: 0.16),
            foregroundColor: accentColor,
          ),
          title: Text(
            account.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '@${account.username} • ${account.followersCount} pengikut',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            vm.addToHistory(vm.rawQuery);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => UserProfileView(account: account),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPostResults(
    BuildContext context,
    SearchViewModel vm,
    List<SearchPostItem> posts,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    if (posts.isEmpty) {
      return _SearchEmptyState(
        icon: Icons.image_search_outlined,
        title: 'Postingan tidak ditemukan',
        subtitle:
            'Tidak ada postingan yang cocok dengan "${vm.activeQuery}".',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: posts.length,
      separatorBuilder: (_, _) => const Gap(10),
      itemBuilder: (context, index) {
        final post = posts[index];
        final accentColor = Color(post.avatarColorValue);

        return Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Color(post.cardColorValue),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.photo_outlined,
                    size: 28,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppAvatar(
                            size: 22,
                            initials: post.avatarInitials,
                            displayName: post.authorName,
                            backgroundColor:
                                accentColor.withValues(alpha: 0.16),
                            foregroundColor: accentColor,
                          ),
                          const Gap(6),
                          Expanded(
                            child: Text(
                              '${post.authorName} (@${post.authorUsername})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const Gap(6),
                      Text(
                        post.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Gap(4),
                      Text(
                        post.timeLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SearchEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colorScheme.outline),
            const Gap(12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Gap(6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
