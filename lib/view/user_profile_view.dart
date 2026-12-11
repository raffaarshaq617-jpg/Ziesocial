import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/post_model.dart';
import '../model/search_model.dart';
import '../model/user_model.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import '../widget/app_card.dart';
import '../widget/empty_state.dart';
import '../widget/profile_post_grid.dart';
import 'follow_view.dart';
import 'profile_post_detail_view.dart';

class UserProfileView extends StatefulWidget {
  final SearchAccount account;

  const UserProfileView({
    super.key,
    required this.account,
  });

  @override
  State<UserProfileView> createState() => _UserProfileViewState();
}

class _UserProfileViewState extends State<UserProfileView> {
  late SearchAccount _localAccount = widget.account;

  SearchViewModel? _tryWatchSearchVm(BuildContext context) {
    try {
      return context.watch<SearchViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  BlockViewModel? _tryWatchBlockVm(BuildContext context) {
    try {
      return context.watch<BlockViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  UserModel? _tryReadCurrentUser(BuildContext context) {
    try {
      return context.read<LoginViewModel>().user;
    } on ProviderNotFoundException {
      return null;
    }
  }

  LoginViewModel? _tryReadLoginVm(BuildContext context) {
    try {
      return context.read<LoginViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  ProfileViewModel? _tryReadProfileVm(BuildContext context) {
    try {
      return context.read<ProfileViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _confirmAndBlock(
    BuildContext context,
    BlockViewModel blockVm,
    SearchAccount account,
    UserModel? currentUser,
  ) async {
    if (blockVm.isSelfAccount(
      targetId: account.id,
      targetUsername: account.username,
      currentUser: currentUser,
    )) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat memblokir akun sendiri.'),
          ),
        );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Blokir @${account.username}?'),
        content: const Text(
          'Akun yang diblokir akan hilang dari feed, story, pencarian, Explore, dan daftar chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_block_account_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Blokir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final blocked = blockVm.blockAccount(
      id: account.id,
      name: account.name,
      username: account.username,
      avatarInitials: account.avatarInitials,
      avatarColorValue: account.avatarColorValue,
      currentUser: currentUser,
    );

    if (blocked) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('@${account.username} telah diblokir.'),
            duration: const Duration(seconds: 2),
          ),
        );
      Navigator.of(context).pop();
    }
  }

  void _handleFollowTap(
    BuildContext context,
    SearchViewModel? searchVm,
    SearchAccount account,
    bool isSelf,
  ) {
    if (isSelf) return;

    final profileVm = _tryReadProfileVm(context);
    final loginVm = _tryReadLoginVm(context);
    final currentUser = loginVm?.user;

    final fromVm = searchVm?.findAccountById(account.id);
    if (fromVm != null && searchVm != null) {
      final wasFollowing = fromVm.isFollowing;
      searchVm.toggleFollowAccount(account.id);
      final updated = searchVm.findAccountById(account.id);
      if (updated != null && updated.isFollowing != wasFollowing) {
        profileVm?.adjustFollowingCount(
          currentUser,
          updated.isFollowing ? 1 : -1,
          loginViewModel: loginVm,
        );
      }
      return;
    }

    final wasFollowing = _localAccount.isFollowing;
    setState(() {
      if (_localAccount.isPrivate) {
        if (_localAccount.isFollowing) {
          _localAccount = _localAccount.copyWith(
            isFollowing: false,
            followersCount: _localAccount.followersCount > 0
                ? _localAccount.followersCount - 1
                : 0,
          );
        } else {
          _localAccount = _localAccount.copyWith(
            isFollowRequested: !_localAccount.isFollowRequested,
          );
        }
      } else {
        final next = !_localAccount.isFollowing;
        _localAccount = _localAccount.copyWith(
          isFollowing: next,
          followersCount: next
              ? _localAccount.followersCount + 1
              : (_localAccount.followersCount > 0
                  ? _localAccount.followersCount - 1
                  : 0),
        );
      }
    });

    if (_localAccount.isFollowing != wasFollowing) {
      profileVm?.adjustFollowingCount(
        currentUser,
        _localAccount.isFollowing ? 1 : -1,
        loginViewModel: loginVm,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchVm = _tryWatchSearchVm(context);
    final blockVm = _tryWatchBlockVm(context);
    final currentUser = _tryReadCurrentUser(context);
    final account = searchVm?.findAccountById(widget.account.id) ?? _localAccount;
    final isSelf = blockVm?.isSelfAccount(
          targetId: account.id,
          targetUsername: account.username,
          currentUser: currentUser,
        ) ??
        false;
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = Color(account.avatarColorValue);
    final isPrivateLocked = account.isPrivate && !account.isFollowing;

    final String followLabel;
    final IconData followIcon;
    final bool isOutlinedStyle;

    if (isPrivateLocked) {
      followLabel = account.isFollowRequested
          ? 'Permintaan Terkirim'
          : 'Minta Mengikuti';
      followIcon = account.isFollowRequested
          ? Icons.hourglass_top
          : Icons.person_add_outlined;
      isOutlinedStyle = account.isFollowRequested;
    } else {
      followLabel = account.isFollowing ? 'Mengikuti' : 'Ikuti';
      followIcon = account.isFollowing
          ? Icons.check
          : Icons.person_add_outlined;
      isOutlinedStyle = account.isFollowing;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('@${account.username}'),
        actions: [
          if (!isSelf && blockVm != null)
            PopupMenuButton<String>(
              key: const Key('user_profile_more_button'),
              icon: const Icon(Icons.more_vert),
              tooltip: 'Opsi Akun',
              onSelected: (value) {
                if (value == 'block') {
                  _confirmAndBlock(context, blockVm, account, currentUser);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem<String>(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block_outlined, size: 20, color: Colors.red),
                      Gap(8),
                      Text(
                        'Blokir',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppAvatar(
                          size: 76,
                          initials: account.avatarInitials,
                          displayName: account.name,
                          backgroundColor: accentColor.withValues(alpha: 0.16),
                          foregroundColor: accentColor,
                        ),
                        const Gap(14),
                        Expanded(
                          child: Row(
                            children: [
                              _AccountStat(
                                label: 'Postingan',
                                count: account.posts.length,
                              ),
                              const Gap(6),
                              _AccountStat(
                                label: 'Pengikut',
                                count: account.followersCount,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => FollowView(
                                        userId: account.id,
                                        title: 'Pengikut',
                                        initialType: 'followers',
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const Gap(6),
                              _AccountStat(
                                label: 'Mengikuti',
                                count: account.followingCount,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => FollowView(
                                        userId: account.id,
                                        title: 'Mengikuti',
                                        initialType: 'following',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(14),
                    Text(
                      account.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Gap(2),
                    Text(
                      '@${account.username}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (account.isPrivate) ...[
                      const Gap(8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 14,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const Gap(6),
                              Text(
                                'Akun Privat',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (!isSelf) ...[
                      const Gap(14),
                      SizedBox(
                        width: double.infinity,
                        child: isOutlinedStyle
                            ? OutlinedButton.icon(
                                key: const Key('user_profile_follow_button'),
                                onPressed: () => _handleFollowTap(
                                  context,
                                  searchVm,
                                  account,
                                  isSelf,
                                ),
                                icon: Icon(followIcon, size: 18),
                                label: Text(followLabel),
                              )
                            : FilledButton.icon(
                                key: const Key('user_profile_follow_button'),
                                onPressed: () => _handleFollowTap(
                                  context,
                                  searchVm,
                                  account,
                                  isSelf,
                                ),
                                icon: Icon(followIcon, size: 18),
                                label: Text(followLabel),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              if (isPrivateLocked)
                const Padding(
                  key: Key('user_profile_private_notice'),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Akun ini privat',
                    subtitle:
                        'Ikuti akun ini untuk melihat foto dan postingannya.',
                  ),
                )
              else
                ProfilePostGrid(
                  posts: account.posts,
                  onTapPost: (post) {
                    final withAuthor = post.author != null
                        ? post
                        : post.copyWith(
                            author: PostAuthor(
                              id: account.id,
                              username: account.username,
                              name: account.name,
                              isFollowing: account.isFollowing,
                              followersCount: account.followersCount,
                              followingCount: account.followingCount,
                            ),
                          );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfilePostDetailView(
                          post: withAuthor,
                          isOwner: isSelf,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountStat extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback? onTap;

  const _AccountStat({
    required this.label,
    required this.count,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: AppCard(
        margin: EdgeInsets.zero,
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        color: colorScheme.surfaceContainerLow,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$count',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            const Gap(2),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
