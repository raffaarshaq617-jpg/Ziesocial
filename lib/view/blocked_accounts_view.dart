import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodel/block_viewmodel.dart';
import '../widget/app_avatar.dart';
import '../widget/empty_state.dart';

/// Halaman "Akun Diblokir" di Pengaturan dengan opsi "Buka Blokir" dan empty state.
class BlockedAccountsView extends StatelessWidget {
  const BlockedAccountsView({super.key});

  @override
  Widget build(BuildContext context) {
    final blockVm = context.watch<BlockViewModel>();
    final accounts = blockVm.blockedAccounts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Akun Diblokir'),
      ),
      body: SafeArea(
        child: accounts.isEmpty
            ? const EmptyState(
                icon: Icons.block_outlined,
                title: 'Belum ada akun diblokir',
                subtitle:
                    'Akun yang kamu blokir dari halaman profil akan muncul di daftar ini.',
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: accounts.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                itemBuilder: (context, index) {
                  final account = accounts[index];
                  final accentColor = Color(account.avatarColorValue);

                  return ListTile(
                    key: Key('blocked_account_${account.username}'),
                    leading: AppAvatar(
                      size: 40,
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
                      '@${account.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: OutlinedButton(
                      key: Key('unblock_${account.username}'),
                      onPressed: () {
                        blockVm.unblockAccount(account.username);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Blokir @${account.username} dibuka.',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Buka Blokir'),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
