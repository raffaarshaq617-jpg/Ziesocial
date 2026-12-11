import 'package:flutter/foundation.dart';

import '../model/chat_model.dart';

class ChatViewModel extends ChangeNotifier {
  final List<ChatConversation> _conversations = _createInitialMockConversations();

  List<ChatConversation> get conversations => List.unmodifiable(_conversations);

  int get totalUnreadCount => _conversations.fold<int>(
        0,
        (sum, chat) => sum + chat.unreadCount,
      );

  ChatConversation? findById(String conversationId) {
    for (final chat in _conversations) {
      if (chat.id == conversationId) {
        return chat;
      }
    }
    return null;
  }

  /// Menandai percakapan sudah dibaca saat dibuka
  void markAsRead(String conversationId) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) return;
    if (_conversations[index].unreadCount == 0) return;

    _conversations[index] = _conversations[index].copyWith(unreadCount: 0);
    notifyListeners();
  }

  /// Mengirim pesan teks baru; pesan kosong atau hanya spasi ditolak
  bool sendMessage(String conversationId, String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return false;
    }

    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) {
      return false;
    }

    final existing = _conversations[index];
    final newMessage = ChatMessage(
      id: 'msg_${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      sentAt: DateTime.now(),
      isMe: true,
    );

    final updated = existing.copyWith(
      unreadCount: 0,
      messages: [...existing.messages, newMessage],
    );

    _conversations.removeAt(index);
    _conversations.insert(0, updated);
    notifyListeners();
    return true;
  }

  static List<ChatConversation> _createInitialMockConversations() {
    DateTime todayAt(int hour, int minute) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    }

    return [
      ChatConversation(
        id: 'chat_1',
        contactName: 'Raka Pratama',
        contactUsername: 'raka.pratama',
        avatarInitials: 'RP',
        avatarColorValue: 0xFF6750A4,
        unreadCount: 2,
        messages: [
          ChatMessage(
            id: 'm1_1',
            text: 'Halo! Foto postingan kemarin di Bandung bagus banget.',
            sentAt: todayAt(8, 30),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_2',
            text: 'Makasih Raka! Kebetulan pas pagi cuacanya cerah sekali.',
            sentAt: todayAt(8, 34),
            isMe: true,
          ),
          ChatMessage(
            id: 'm1_3',
            text: 'Itu di daerah Dago atas ya?',
            sentAt: todayAt(8, 36),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_4',
            text: 'Iya betul, dekat taman hutan raya.',
            sentAt: todayAt(8, 40),
            isMe: true,
          ),
          ChatMessage(
            id: 'm1_5',
            text: 'Akhir pekan ini ada rencana motret lagi?',
            sentAt: todayAt(8, 45),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_6',
            text: 'Rencananya hari Sabtu pagi mau ke Braga.',
            sentAt: todayAt(8, 49),
            isMe: true,
          ),
          ChatMessage(
            id: 'm1_7',
            text: 'Boleh ikut sekalian ngopi?',
            sentAt: todayAt(9, 10),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_8',
            text: 'Boleh banget! Nanti ketemuan jam 7 pagi ya.',
            sentAt: todayAt(9, 12),
            isMe: true,
          ),
          ChatMessage(
            id: 'm1_9',
            text: 'Siap, aku bawa kamera cadangan juga.',
            sentAt: todayAt(9, 18),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_10',
            text: 'Oke mantap, nanti aku kabari lagi titik kumpulnya.',
            sentAt: todayAt(9, 20),
            isMe: true,
          ),
          ChatMessage(
            id: 'm1_11',
            text: 'Jangan lupa bawa jaket, pagi masih agak dingin.',
            sentAt: todayAt(9, 41),
            isMe: false,
          ),
          ChatMessage(
            id: 'm1_12',
            text: 'Siap, sudah kusiapkan. Sampai ketemu hari Sabtu!',
            sentAt: todayAt(9, 44),
            isMe: false,
          ),
        ],
      ),
      ChatConversation(
        id: 'chat_2',
        contactName: 'Siti Rahma',
        contactUsername: 'siti.rahma',
        avatarInitials: 'SR',
        avatarColorValue: 0xFF006A6A,
        unreadCount: 1,
        messages: [
          ChatMessage(
            id: 'm2_1',
            text: 'Materi desain UI sudah aku rapikan ya.',
            sentAt: todayAt(9, 15),
            isMe: false,
          ),
          ChatMessage(
            id: 'm2_2',
            text: 'Keren, nanti malam aku cek dan kasih catatan.',
            sentAt: todayAt(9, 20),
            isMe: true,
          ),
          ChatMessage(
            id: 'm2_3',
            text: 'Oke, kabari saja kalau ada bagian yang perlu direvisi.',
            sentAt: todayAt(9, 28),
            isMe: false,
          ),
        ],
      ),
      ChatConversation(
        id: 'chat_3',
        contactName: 'Dimas Aditya',
        contactUsername: 'dimas.aditya',
        avatarInitials: 'DA',
        avatarColorValue: 0xFF984061,
        unreadCount: 3,
        messages: [
          ChatMessage(
            id: 'm3_1',
            text: 'Bro, jadi kumpul bareng anak komunitas sore ini?',
            sentAt: todayAt(8, 50),
            isMe: false,
          ),
          ChatMessage(
            id: 'm3_2',
            text: 'Lokasinya di kafe dekat alun-alun.',
            sentAt: todayAt(8, 51),
            isMe: false,
          ),
          ChatMessage(
            id: 'm3_3',
            text: 'Kabari ya kalau sudah jalan!',
            sentAt: todayAt(8, 55),
            isMe: false,
          ),
        ],
      ),
      ChatConversation(
        id: 'chat_4',
        contactName: 'Nadia Putri',
        contactUsername: 'nadia.putri',
        avatarInitials: 'NP',
        avatarColorValue: 0xFF3F5F90,
        unreadCount: 0,
        messages: [
          ChatMessage(
            id: 'm4_1',
            text: 'Makasih banyak rekomendasinya kemarin!',
            sentAt: todayAt(7, 45),
            isMe: false,
          ),
          ChatMessage(
            id: 'm4_2',
            text: 'Sama-sama Nadia, semoga bermanfaat ya.',
            sentAt: todayAt(7, 52),
            isMe: true,
          ),
        ],
      ),
      ChatConversation(
        id: 'chat_5',
        contactName: 'Bagas Saputra',
        contactUsername: 'bagas_dev',
        avatarInitials: 'BS',
        avatarColorValue: 0xFF5D5F2E,
        unreadCount: 0,
        messages: [
          ChatMessage(
            id: 'm5_1',
            text: 'Tampilan aplikasi barunya sudah makin halus nih.',
            sentAt: todayAt(7, 10),
            isMe: false,
          ),
          ChatMessage(
            id: 'm5_2',
            text: 'Alhamdulillah, masih terus disempurnakan pelan-pelan.',
            sentAt: todayAt(7, 18),
            isMe: true,
          ),
        ],
      ),
      ChatConversation(
        id: 'chat_6',
        contactName: 'Citra Lestari',
        contactUsername: 'citra.dev',
        avatarInitials: 'CL',
        avatarColorValue: 0xFF7D5260,
        unreadCount: 0,
        messages: [
          ChatMessage(
            id: 'm6_1',
            text: 'Selamat pagi, nanti jam 14.00 kita diskusi sebentar ya.',
            sentAt: todayAt(6, 55),
            isMe: false,
          ),
          ChatMessage(
            id: 'm6_2',
            text: 'Siap Citra, aku kosong di jam segitu.',
            sentAt: todayAt(7, 02),
            isMe: true,
          ),
        ],
      ),
    ];
  }
}
