import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../viewmodel/archive_viewmodel.dart';
import '../viewmodel/block_viewmodel.dart';
import '../viewmodel/bookmark_viewmodel.dart';
import '../viewmodel/login_viewmodel.dart';
import '../viewmodel/profile_viewmodel.dart';
import '../viewmodel/theme_viewmodel.dart';
import 'archive_view.dart';
import 'blocked_accounts_view.dart';
import 'saved_posts_view.dart';

/// Halaman Pengaturan untuk ZieSocial (Mode Gelap, Akun Privat, Tersimpan).
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  Future<void> _handlePrivateSwitch(
    BuildContext context, {
    required bool nextValue,
  }) async {
    final loginVm = context.read<LoginViewModel>();
    final profileVm = context.read<ProfileViewModel>();
    final loggedInUser = loginVm.user;

    if (!nextValue) {
      await profileVm.setPrivateAccount(
        loggedInUser,
        false,
        loginViewModel: loginVm,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Aktifkan Akun Privat?'),
          content: const Text(
            'Jika akun bersifat privat, hanya pengikut yang kamu setujui yang dapat melihat postingan kamu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('confirm_private_account_button'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Aktifkan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await profileVm.setPrivateAccount(
        loggedInUser,
        true,
        loginViewModel: loginVm,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedCount = context.watch<BookmarkViewModel>().savedPosts.length;
    final archivedCount = context.watch<ArchiveViewModel>().archivedPosts.length;
    final blockedCount = context.watch<BlockViewModel>().blockedAccounts.length;
    final themeVm = context.watch<ThemeViewModel>();
    final loggedInUser = context.watch<LoginViewModel>().user;
    final profile = context.watch<ProfileViewModel>().currentProfile(loggedInUser);
    final isPrivate = profile.isPrivate;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          'Mode Tampilan',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                      Text(
                        themeVm.currentLabel,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Terang', key: Key('theme_mode_light')),
                          icon: Icon(Icons.light_mode_outlined, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Gelap', key: Key('theme_mode_dark')),
                          icon: Icon(Icons.dark_mode_outlined, size: 18),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text(
                            'Ikuti Sistem',
                            key: Key('theme_mode_system'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          icon: Icon(Icons.brightness_auto_outlined, size: 18),
                        ),
                      ],
                      selected: {themeVm.themeMode},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          themeVm.setThemeMode(selection.first);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SwitchListTile(
              key: const Key('settings_private_account_switch'),
              secondary: Icon(
                isPrivate ? Icons.lock : Icons.lock_outline,
              ),
              title: const Text('Akun Privat'),
              subtitle: Text(
                isPrivate
                    ? 'Hanya pengikut yang disetujui dapat melihat postinganmu'
                    : 'Siapa saja dapat melihat profil dan postinganmu',
              ),
              value: isPrivate,
              onChanged: (value) => _handlePrivateSwitch(
                context,
                nextValue: value,
              ),
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('settings_saved_posts_tile'),
              leading: const Icon(Icons.bookmark_outline),
              title: const Text('Postingan Tersimpan'),
              subtitle: Text(
                savedCount > 0
                    ? '$savedCount postingan disimpan'
                    : 'Belum ada postingan tersimpan',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (savedCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$savedCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SavedPostsView()),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('settings_archive_tile'),
              leading: const Icon(Icons.archive_outlined),
              title: const Text('Arsip'),
              subtitle: Text(
                archivedCount > 0
                    ? '$archivedCount postingan diarsipkan'
                    : 'Belum ada postingan diarsipkan',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (archivedCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$archivedCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ArchiveView()),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              key: const Key('settings_blocked_accounts_tile'),
              leading: const Icon(Icons.block_outlined),
              title: const Text('Akun Diblokir'),
              subtitle: Text(
                blockedCount > 0
                    ? '$blockedCount akun diblokir'
                    : 'Belum ada akun diblokir',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (blockedCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$blockedCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BlockedAccountsView(),
                  ),
                );
              },
            ),
            const Divider(height: 1),
          ],
        ),
      ),
    );
  }
}
