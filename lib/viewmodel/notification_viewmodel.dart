import 'package:flutter/foundation.dart';

import '../model/notification_model.dart';

class NotificationViewModel extends ChangeNotifier {
  final List<AppNotification> _notifications;

  NotificationViewModel({List<AppNotification>? initialNotifications})
      : _notifications = List<AppNotification>.from(
          initialNotifications ?? _createInitialMockNotifications(),
        );

  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  List<AppNotification> get todayNotifications => _notifications
      .where((item) => item.group == NotificationGroup.today)
      .toList();

  List<AppNotification> get thisWeekNotifications => _notifications
      .where((item) => item.group == NotificationGroup.thisWeek)
      .toList();

  int get unreadCount =>
      _notifications.where((item) => !item.isRead).length;

  bool get isEmpty => _notifications.isEmpty;

  /// Menandai satu notifikasi sebagai sudah dibaca
  void markAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;
    if (_notifications[index].isRead) return;

    _notifications[index] = _notifications[index].copyWith(isRead: true);
    notifyListeners();
  }

  /// Menandai seluruh notifikasi sebagai sudah dibaca
  void markAllAsRead() {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  static List<AppNotification> _createInitialMockNotifications() {
    return const [
      AppNotification(
        id: 'notif_1',
        type: NotificationType.like,
        group: NotificationGroup.today,
        actorName: 'Raka Pratama',
        message: 'menyukai postingan Anda.',
        timeLabel: '5 menit lalu',
        isRead: false,
      ),
      AppNotification(
        id: 'notif_2',
        type: NotificationType.comment,
        group: NotificationGroup.today,
        actorName: 'Siti Rahma',
        message: 'mengomentari postingan Anda: "Keren sekali hasil fotonya!"',
        timeLabel: '20 menit lalu',
        isRead: false,
      ),
      AppNotification(
        id: 'notif_3',
        type: NotificationType.follow,
        group: NotificationGroup.today,
        actorName: 'Dimas Aditya',
        message: 'mulai mengikuti Anda.',
        timeLabel: '1 jam lalu',
        isRead: false,
      ),
      AppNotification(
        id: 'notif_4',
        type: NotificationType.mention,
        group: NotificationGroup.today,
        actorName: 'Nadia Putri',
        message: 'menyebut Anda dalam komentar: "@pengguna_zie ikut yuk!"',
        timeLabel: '3 jam lalu',
        isRead: true,
      ),
      AppNotification(
        id: 'notif_5',
        type: NotificationType.like,
        group: NotificationGroup.thisWeek,
        actorName: 'Bagas Saputra',
        message: 'menyukai postingan Anda.',
        timeLabel: '2 hari lalu',
        isRead: false,
      ),
      AppNotification(
        id: 'notif_6',
        type: NotificationType.comment,
        group: NotificationGroup.thisWeek,
        actorName: 'Citra Lestari',
        message: 'mengomentari postingan Anda: "Diambil di daerah mana ini?"',
        timeLabel: '3 hari lalu',
        isRead: true,
      ),
      AppNotification(
        id: 'notif_7',
        type: NotificationType.follow,
        group: NotificationGroup.thisWeek,
        actorName: 'Fajar Nugroho',
        message: 'mulai mengikuti Anda.',
        timeLabel: '5 hari lalu',
        isRead: true,
      ),
      AppNotification(
        id: 'notif_8',
        type: NotificationType.mention,
        group: NotificationGroup.thisWeek,
        actorName: 'Raka Pratama',
        message: 'menyebut Anda dalam sebuah postingan.',
        timeLabel: '6 hari lalu',
        isRead: true,
      ),
    ];
  }
}
