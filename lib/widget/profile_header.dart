import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/user_model.dart';
import 'app_avatar.dart';
import 'app_card.dart';

class ProfileHeader extends StatelessWidget {
  final UserModel profile;
  final Uint8List? avatarBytes;
  final String? avatarUrl;
  final int postCount;
  final VoidCallback onEditProfile;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onTapFollowers;
  final VoidCallback? onTapFollowing;

  const ProfileHeader({
    super.key,
    required this.profile,
    this.avatarBytes,
    this.avatarUrl,
    required this.postCount,
    required this.onEditProfile,
    this.onOpenSettings,
    this.onTapFollowers,
    this.onTapFollowing,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final displayName = profile.name.trim().isNotEmpty
        ? profile.name.trim()
        : 'Pengguna';
    final displayUsername = profile.username.trim().isNotEmpty
        ? '@${profile.username.trim()}'
        : '@pengguna';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(
                size: 76,
                imageBytes: avatarBytes,
                imageUrl: avatarUrl,
                fallbackIcon: Icons.person,
              ),
              const Gap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Gap(2),
                    Text(
                      displayUsername,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile.isPrivate) ...[
                      const Gap(8),
                      Container(
                        key: const Key('profile_private_badge'),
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
                              Icons.lock_outline_rounded,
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
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Gap(14),
          // 3 kartu kecil statistik profil
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Postingan',
                  count: postCount,
                ),
              ),
              const Gap(8),
              Expanded(
                child: _StatCard(
                  key: const Key('profile_followers_stat'),
                  label: 'Pengikut',
                  count: profile.followersCount,
                  onTap: onTapFollowers,
                ),
              ),
              const Gap(8),
              Expanded(
                child: _StatCard(
                  key: const Key('profile_following_stat'),
                  label: 'Mengikuti',
                  count: profile.followingCount,
                  onTap: onTapFollowing,
                ),
              ),
            ],
          ),
          const Gap(14),
          if (onOpenSettings == null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onEditProfile,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Profil'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEditProfile,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text(
                      'Edit Profil',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const Gap(8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('profile_header_settings_button'),
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text(
                      'Pengaturan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback? onTap;

  const _StatCard({
    super.key,
    required this.label,
    required this.count,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$count',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const Gap(2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
