import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../model/notification_model.dart';
import '../viewmodel/notification_viewmodel.dart';
import '../widget/notification_item_tile.dart';

class NotificationView extends StatelessWidget {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationViewModel>();
    final todayList = vm.todayNotifications;
    final thisWeekList = vm.thisWeekNotifications;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (!vm.isEmpty)
            TextButton(
              onPressed: vm.unreadCount > 0 ? vm.markAllAsRead : null,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Tandai semua dibaca',
                style: TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: vm.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_none_outlined,
                        size: 64,
                        color: colorScheme.outline,
                      ),
                      const Gap(14),
                      Text(
                        'Belum ada notifikasi',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const Gap(6),
                      Text(
                        'Aktivitas seperti like, komentar, pengikut baru, dan mention akan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (todayList.isNotEmpty) ...[
                    const _SectionHeader(title: 'Hari ini'),
                    ..._buildItems(context, todayList, vm),
                  ],
                  if (todayList.isNotEmpty && thisWeekList.isNotEmpty)
                    const Divider(height: 16),
                  if (thisWeekList.isNotEmpty) ...[
                    const _SectionHeader(title: 'Minggu ini'),
                    ..._buildItems(context, thisWeekList, vm),
                  ],
                ],
              ),
      ),
    );
  }

  List<Widget> _buildItems(
    BuildContext context,
    List<AppNotification> items,
    NotificationViewModel vm,
  ) {
    return items
        .map(
          (item) => NotificationItemTile(
            notification: item,
            onTap: () => vm.markAsRead(item.id),
          ),
        )
        .toList();
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
