import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../core/network.dart';
import '../model/comment_model.dart';
import '../model/post_model.dart';
import '../model/search_model.dart';
import '../viewmodel/comment_viewmodel.dart';
import '../viewmodel/home_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/search_viewmodel.dart';
import '../widget/app_avatar.dart';
import '../widget/empty_state.dart';
import 'profile_view.dart';
import 'user_profile_view.dart';

/// Bottom sheet yang menampilkan komentar dan form tambah komentar.
/// Panggil via [CommentSheet.show].
class CommentSheet extends StatefulWidget {
  final int postId;
  final int? postAuthorId;
  final int initialCommentCount;

  /// Dipanggil ketika jumlah komentar berubah (agar PostCard bisa update seketika)
  final void Function(int newCount)? onCountChanged;

  const CommentSheet({
    super.key,
    required this.postId,
    this.postAuthorId,
    required this.initialCommentCount,
    this.onCountChanged,
  });

  /// Tampilkan bottom sheet komentar
  static Future<int?> show(
    BuildContext context, {
    required int postId,
    int? postAuthorId,
    required int initialCommentCount,
    void Function(int newCount)? onCountChanged,
    List<CommentModel>? initialComments,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ChangeNotifierProvider(
        create: (_) => CommentViewModel(
          context.read<ApiClient>(),
          postId: postId,
          initialComments: initialComments,
        )..fetchComments(),
        child: CommentSheet(
          postId: postId,
          postAuthorId: postAuthorId,
          initialCommentCount: initialCommentCount,
          onCountChanged: onCountChanged,
        ),
      ),
    );
  }

  @override
  State<CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<CommentSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _currentCount = 0;

  @override
  void initState() {
    super.initState();
    _currentCount = widget.initialCommentCount;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komentar tidak boleh kosong.')),
      );
      return;
    }

    if (text.length > CommentViewModel.maxCommentLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Komentar maksimal 300 karakter.'),
        ),
      );
      return;
    }

    final user = context.read<LoginViewModel>().user;
    ProfileViewModel? profileVm;
    try {
      profileVm = context.read<ProfileViewModel>();
    } on ProviderNotFoundException {
      profileVm = null;
    }
    final profile = profileVm?.currentProfile(user);
    final isLocalPost = widget.postId <= 0;

    if (user == null && !isLocalPost) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    final vm = context.read<CommentViewModel>();
    if (vm.isSending) return;

    final newCount = await vm.addComment(
      userId: profile?.id ?? user?.id ?? 0,
      content: text,
      authorName: profile?.name ?? user?.name ?? 'Pengguna',
      authorUsername: profile?.username ?? user?.username ?? 'pengguna',
    );
    if (!mounted) return;

    if (newCount != null) {
      _controller.clear();
      _focusNode.unfocus();
      setState(() => _currentCount = newCount);

      widget.onCountChanged?.call(newCount);
      try {
        context.read<HomeViewModel>().updateCommentCount(widget.postId, newCount);
      } on ProviderNotFoundException {
        // Opsional jika CommentSheet dibuka terisolasi.
      }
      _scrollToBottom();
    } else {
      final error = vm.errorMessage ?? 'Gagal mengirim komentar. Coba lagi.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  bool _canDeleteComment(CommentModel comment, int? currentUserId) {
    final effectiveUserId = currentUserId ?? 0;
    final isCommentOwner =
        comment.author?.id != null && comment.author!.id == effectiveUserId;
    final isPostOwner =
        widget.postAuthorId != null && widget.postAuthorId == effectiveUserId;

    if (widget.postId <= 0) {
      return isCommentOwner || isPostOwner;
    }
    if (currentUserId == null) return false;
    return isCommentOwner || isPostOwner;
  }

  Future<void> _delete(CommentModel comment) async {
    final user = context.read<LoginViewModel>().user;
    if (!_canDeleteComment(comment, user?.id)) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Komentar'),
        content: const Text('Yakin ingin menghapus komentar ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm_delete_comment_button'),
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final vm = context.read<CommentViewModel>();
    final newCount = await vm.deleteComment(
      commentId: comment.id,
      userId: user?.id ?? 0,
    );

    if (!mounted) return;

    if (newCount != null) {
      setState(() => _currentCount = newCount);
      widget.onCountChanged?.call(newCount);
      try {
        context.read<HomeViewModel>().updateCommentCount(widget.postId, newCount);
      } on ProviderNotFoundException {
        // Opsional jika CommentSheet dibuka terisolasi.
      }
    }
  }

  void _openCommentAuthorProfile(PostAuthor? author) {
    if (author == null) return;
    final loggedInUser = context.read<LoginViewModel>().user;
    final currentProfile =
        context.read<ProfileViewModel>().currentProfile(loggedInUser);

    if (author.id == currentProfile.id ||
        (author.username.isNotEmpty &&
            author.username.toLowerCase() ==
                currentProfile.username.toLowerCase())) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileView()),
      );
      return;
    }

    SearchViewModel? searchVm;
    try {
      searchVm = context.read<SearchViewModel>();
    } on ProviderNotFoundException {
      searchVm = null;
    }

    final existing = searchVm?.findAccountByUsername(author.username);
    final displayName = author.name.trim().isNotEmpty
        ? author.name.trim()
        : (author.username.isNotEmpty ? author.username : 'Pengguna');
    final parts = displayName.split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : displayName[0].toUpperCase();

    final account = existing ??
        SearchAccount(
          id: author.id,
          name: displayName,
          username: author.username.isNotEmpty ? author.username : 'pengguna',
          avatarInitials: initials,
          avatarColorValue: 0xFF0F9D8A,
          followersCount: author.followersCount,
          followingCount: author.followingCount,
          posts: const [],
        );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileView(account: account),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<LoginViewModel>().user;
    final vm = context.watch<CommentViewModel>();
    final insets = MediaQuery.of(context).viewInsets;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          widget.onCountChanged?.call(_currentCount);
        }
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: insets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              const Gap(12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Gap(12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                    const Gap(8),
                    Text(
                      'Komentar ($_currentCount)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),
              const Divider(),

              Expanded(
                child: _buildCommentList(vm, user?.id),
              ),

              const Divider(height: 1),

              _buildInput(vm, user),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommentList(CommentViewModel vm, int? currentUserId) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.errorMessage != null && vm.comments.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Gagal memuat komentar',
        subtitle: vm.errorMessage!,
        action: FilledButton.icon(
          onPressed: () => vm.fetchComments(),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    if (vm.comments.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => vm.fetchComments(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
              child: const EmptyState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Belum ada komentar',
                subtitle: 'Jadilah yang pertama berkomentar!',
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => vm.fetchComments(),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: vm.comments.length,
        separatorBuilder: (_, _) => const Gap(12),
        itemBuilder: (context, idx) {
          final c = vm.comments[idx];
          final canDelete = _canDeleteComment(c, currentUserId);
          final name = c.author?.name.isNotEmpty == true
              ? c.author!.name
              : (c.author?.username ?? 'Pengguna');
          final username = c.author?.username ?? '';

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                size: 36,
                imageUrl: c.author?.avatarUrl,
                displayName: name,
                onTap: () => _openCommentAuthorProfile(c.author),
              ),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: InkWell(
                            key: Key('comment_author_${c.id}'),
                            onTap: () => _openCommentAuthorProfile(c.author),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (username.isNotEmpty) ...[
                                  const Gap(4),
                                  Text(
                                    '@$username',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const Gap(6),
                        Text(
                          c.formattedTime,
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (canDelete)
                          InkWell(
                            key: Key('delete_comment_${c.id}'),
                            onTap: () => _delete(c),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Gap(2),
                    Text(c.content, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInput(CommentViewModel vm, dynamic user) {
    final canComment = user != null || widget.postId <= 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('comment_input_field'),
              controller: _controller,
              focusNode: _focusNode,
              enabled: canComment && !vm.isSending,
              maxLength: CommentViewModel.maxCommentLength,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: canComment
                    ? 'Tambahkan komentar (maks. 300 karakter)...'
                    : 'Login untuk berkomentar',
                counterText: '',
                filled: true,
                fillColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                isDense: true,
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          const Gap(8),
          vm.isSending
              ? const SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : IconButton.filled(
                  key: const Key('comment_send_button'),
                  onPressed: canComment ? _send : null,
                  icon: const Icon(Icons.send_rounded),
                  tooltip: 'Kirim Komentar',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(40, 40),
                  ),
                ),
        ],
      ),
    );
  }
}
