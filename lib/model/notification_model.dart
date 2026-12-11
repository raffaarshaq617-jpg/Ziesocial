enum NotificationType {
  like,
  comment,
  follow,
  mention,
}

enum NotificationGroup {
  today,
  thisWeek,
}

class AppNotification {
  final String id;
  final NotificationType type;
  final NotificationGroup group;
  final String actorName;
  final String message;
  final String timeLabel;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.type,
    required this.group,
    required this.actorName,
    required this.message,
    required this.timeLabel,
    this.isRead = false,
  });

  AppNotification copyWith({
    String? id,
    NotificationType? type,
    NotificationGroup? group,
    String? actorName,
    String? message,
    String? timeLabel,
    bool? isRead,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      group: group ?? this.group,
      actorName: actorName ?? this.actorName,
      message: message ?? this.message,
      timeLabel: timeLabel ?? this.timeLabel,
      isRead: isRead ?? this.isRead,
    );
  }
}
