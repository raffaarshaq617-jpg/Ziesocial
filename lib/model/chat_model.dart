class ChatMessage {
  final String id;
  final String text;
  final DateTime sentAt;
  final bool isMe;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sentAt,
    required this.isMe,
  });

  String get formattedTime {
    final hour = sentAt.hour.toString().padLeft(2, '0');
    final minute = sentAt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class ChatConversation {
  final String id;
  final String contactName;
  final String contactUsername;
  final String avatarInitials;
  final int avatarColorValue;
  final int unreadCount;
  final List<ChatMessage> messages;

  const ChatConversation({
    required this.id,
    required this.contactName,
    required this.contactUsername,
    required this.avatarInitials,
    required this.avatarColorValue,
    this.unreadCount = 0,
    required this.messages,
  });

  String get lastMessage =>
      messages.isNotEmpty ? messages.last.text : 'Belum ada pesan';

  String get lastTimeLabel =>
      messages.isNotEmpty ? messages.last.formattedTime : '';

  ChatConversation copyWith({
    String? id,
    String? contactName,
    String? contactUsername,
    String? avatarInitials,
    int? avatarColorValue,
    int? unreadCount,
    List<ChatMessage>? messages,
  }) {
    return ChatConversation(
      id: id ?? this.id,
      contactName: contactName ?? this.contactName,
      contactUsername: contactUsername ?? this.contactUsername,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
    );
  }
}
