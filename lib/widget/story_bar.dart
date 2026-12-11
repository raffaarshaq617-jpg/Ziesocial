import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../model/story_model.dart';
import '../view/create_story_view.dart';
import '../view/story_viewer_view.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/story_viewmodel.dart';
import 'app_avatar.dart';

class StoryBar extends StatelessWidget {
  const StoryBar({super.key});

  void _openStory(BuildContext context, UserStoryGroup group) {
    if (!group.hasStories) {
      if (group.isOwn) {
        _openCreateStory(context);
      }
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoryViewerView(initialUserId: group.userId),
      ),
    );
  }

  void _openCreateStory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateStoryView(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allGroups = context.watch<StoryViewModel>().storyGroups;
    final blockVm = context.watch<BlockViewModel>();
    final groups = allGroups
        .where((g) => g.isOwn || !blockVm.isBlocked(username: g.username))
        .toList();

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: groups.length,
        separatorBuilder: (_, _) => const Gap(10),
        itemBuilder: (context, index) {
          final group = groups[index];
          return _StoryAvatarItem(
            group: group,
            onTap: () => _openStory(context, group),
            onAddTap: group.isOwn ? () => _openCreateStory(context) : null,
          );
        },
      ),
    );
  }
}

class _StoryAvatarItem extends StatelessWidget {
  final UserStoryGroup group;
  final VoidCallback onTap;
  final VoidCallback? onAddTap;

  const _StoryAvatarItem({
    required this.group,
    required this.onTap,
    this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accentColor = Color(group.avatarColorValue);
    final showUnviewedRing = group.hasStories && group.hasUnviewed;
    final showViewedRing = group.hasStories && !group.hasUnviewed;

    BoxDecoration ringDecoration;
    if (showUnviewedRing) {
      ringDecoration = BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AppTheme.primaryTeal,
      );
    } else if (showViewedRing) {
      ringDecoration = BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.grey.shade400,
      );
    } else {
      ringDecoration = BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: colorScheme.outlineVariant,
      );
    }

    return SizedBox(
      width: 72,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  key: Key('story_ring_${group.userId}'),
                  padding: EdgeInsets.all(group.hasStories ? 2.8 : 2.0),
                  decoration: ringDecoration,
                  child: Container(
                    padding: const EdgeInsets.all(2.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: colorScheme.surface,
                    ),
                    child: AppAvatar(
                      size: 50,
                      initials: group.avatarInitials,
                      displayName: group.name,
                      backgroundColor: accentColor.withValues(alpha: 0.16),
                      foregroundColor: accentColor,
                    ),
                  ),
                ),
                if (group.isOwn)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      key: const Key('add_own_story_button'),
                      onTap: onAddTap,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.surface,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.add,
                          size: 14,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const Gap(5),
            Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight:
                        showUnviewedRing ? FontWeight.w600 : FontWeight.normal,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
