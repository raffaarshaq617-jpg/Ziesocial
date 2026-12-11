import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../model/notification_model.dart';

class NotificationItemTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const NotificationItemTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  ({IconData icon, Color color}) _styleForType(
    NotificationType type,
    ColorScheme colorScheme,
  ) {
    switch (type) {
      case NotificationType.like:
        return (icon: Icons.favorite, color: Colors.red);
      case NotificationType.comment:
        return (icon: Icons.chat_bubble, color: Colors.blue);
      case NotificationType.follow:
        return (icon: Icons.person_add, color: Colors.teal);
      case NotificationType.mention:
        return (icon: Icons.alternate_email, color: colorScheme.primary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final style = _styleForType(notification.type, colorScheme);
    final isUnread = !notification.isRead;

    return Material(
      color: isUnread
          ? colorScheme.primaryContainer.withValues(alpha: 0.22)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  style.icon,
                  size: 20,
                  color: style.color,
                ),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              height: 1.35,
                            ),
                        children: [
                          TextSpan(
                            text: '${notification.actorName} ',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: notification.message),
                        ],
                      ),
                    ),
                    const Gap(4),
                    Text(
                      notification.timeLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              if (isUnread) ...[
                const Gap(10),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    label: 'Belum dibaca',
                    child: Container(
                      key: Key('unread_dot_${notification.id}'),
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
