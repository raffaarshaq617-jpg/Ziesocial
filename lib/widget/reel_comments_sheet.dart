import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/reel_model.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/reels_viewmodel.dart';
import 'app_avatar.dart';

class ReelCommentsSheet extends StatefulWidget {
  final String reelId;

  const ReelCommentsSheet({
    super.key,
    required this.reelId,
  });

  static Future<void> show(
    BuildContext context, {
    required String reelId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ReelCommentsSheet(reelId: reelId),
    );
  }

  @override
  State<ReelCommentsSheet> createState() => _ReelCommentsSheetState();
}

class _ReelCommentsSheetState extends State<ReelCommentsSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitComment() {
    final loggedInUser = context.read<LoginViewModel>().user;
    final profile =
        context.read<ProfileViewModel>().currentProfile(loggedInUser);

    final sent = context.read<ReelsViewModel>().addComment(
          reelId: widget.reelId,
          content: _controller.text,
          authorName: profile.name,
          username: profile.username,
        );

    if (!sent) return;

    _controller.clear();
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final reel = context.select<ReelsViewModel, ReelModel?>(
      (vm) => vm.findById(widget.reelId),
    );
    final colorScheme = Theme.of(context).colorScheme;
    final insets = MediaQuery.of(context).viewInsets;

    if (reel == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Reel tidak ditemukan.')),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Column(
          children: [
            const Gap(12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Gap(12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble_outline, size: 20),
                  const Gap(8),
                  Text(
                    'Komentar (${reel.commentCount})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: reel.comments.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 44,
                              color: colorScheme.outline,
                            ),
                            const Gap(10),
                            Text(
                              'Belum ada komentar.\nJadilah yang pertama berkomentar!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: reel.comments.length,
                      separatorBuilder: (_, _) => const Gap(12),
                      itemBuilder: (context, index) {
                        final comment = reel.comments[index];
                        final accent = Color(comment.avatarColorValue);
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppAvatar(
                              size: 36,
                              initials: comment.avatarInitials,
                              displayName: comment.authorName,
                              backgroundColor: accent.withValues(alpha: 0.16),
                              foregroundColor: accent,
                            ),
                            const Gap(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          comment.authorName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const Gap(6),
                                      Flexible(
                                        child: Text(
                                          '@${comment.username}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      const Gap(8),
                                      Text(
                                        comment.timeLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Gap(3),
                                  Text(
                                    comment.content,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submitComment(),
                      decoration: InputDecoration(
                        hintText: 'Tulis komentar...',
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const Gap(8),
                  IconButton.filled(
                    onPressed: _submitComment,
                    icon: const Icon(Icons.send_rounded),
                    tooltip: 'Kirim Komentar',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(42, 42),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
