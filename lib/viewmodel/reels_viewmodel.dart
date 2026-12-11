import 'package:flutter/foundation.dart';

import '../model/reel_model.dart';

class ReelsViewModel extends ChangeNotifier {
  final List<ReelModel> _reels = List<ReelModel>.from(
    _createInitialMockReels(),
  );

  List<ReelModel> get reels => List.unmodifiable(_reels);

  ReelModel? findById(String reelId) {
    for (final reel in _reels) {
      if (reel.id == reelId) return reel;
    }
    return null;
  }

  /// Toggle like/unlike pada satu reel dan perbarui jumlah like
  void toggleLike(String reelId) {
    final index = _reels.indexWhere((r) => r.id == reelId);
    if (index == -1) return;

    final old = _reels[index];
    final nextLiked = !old.isLiked;
    final nextCount = nextLiked
        ? old.likeCount + 1
        : (old.likeCount > 0 ? old.likeCount - 1 : 0);

    _reels[index] = old.copyWith(
      isLiked: nextLiked,
      likeCount: nextCount,
    );
    notifyListeners();
  }

  /// Menambahkan reel baru buatan sendiri ke urutan teratas feed Reels
  void addReel({
    required String authorName,
    required String username,
    ReelMediaType mediaType = ReelMediaType.image,
    String? imageAsset,
    Uint8List? imageBytes,
    String? mediaPath,
    String caption = '',
    String audioName = '',
  }) {
    final cleanName =
        authorName.trim().isNotEmpty ? authorName.trim() : 'Pengguna';
    final cleanUsername =
        username.trim().isNotEmpty ? username.trim() : 'pengguna_zie';
    final initials = _initialsFrom(cleanName);
    final cleanCaption = caption.trim().isNotEmpty
        ? caption.trim()
        : 'Reel baru dari @$cleanUsername';
    final cleanAudio = audioName.trim().isNotEmpty
        ? audioName.trim()
        : 'Suara Asli - $cleanName';

    final newReel = ReelModel(
      id: 'reel_own_${DateTime.now().microsecondsSinceEpoch}',
      username: cleanUsername,
      authorName: cleanName,
      avatarInitials: initials,
      avatarColorValue: 0xFF6750A4,
      caption: cleanCaption,
      audioName: cleanAudio,
      mediaType: mediaType,
      imageAsset: imageAsset,
      imageBytes: imageBytes,
      mediaPath: mediaPath,
      likeCount: 0,
      comments: const [],
      isLiked: false,
    );

    _reels.insert(0, newReel);
    notifyListeners();
  }

  /// Menambahkan komentar baru pada suatu reel (komentar kosong ditolak)
  bool addComment({
    required String reelId,
    required String content,
    required String authorName,
    required String username,
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return false;

    final index = _reels.indexWhere((r) => r.id == reelId);
    if (index == -1) return false;

    final cleanName =
        authorName.trim().isNotEmpty ? authorName.trim() : 'Pengguna';
    final cleanUsername =
        username.trim().isNotEmpty ? username.trim() : 'pengguna_zie';

    final newComment = ReelComment(
      id: 'rc_${DateTime.now().microsecondsSinceEpoch}',
      authorName: cleanName,
      username: cleanUsername,
      avatarInitials: _initialsFrom(cleanName),
      avatarColorValue: 0xFF6750A4,
      content: trimmed,
      timeLabel: 'Baru saja',
    );

    final old = _reels[index];
    _reels[index] = old.copyWith(
      comments: [...old.comments, newComment],
    );
    notifyListeners();
    return true;
  }

  static String _initialsFrom(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static List<ReelModel> _createInitialMockReels() {
    return const [
      ReelModel(
        id: 'reel_1',
        username: 'raka.pratama',
        authorName: 'Raka Pratama',
        avatarInitials: 'RP',
        avatarColorValue: 0xFF6750A4,
        caption:
            'Menikmati udara pagi di Dago atas Bandung sebelum mulai aktivitas!',
        audioName: 'Suara Asli - Raka Pratama',
        imageAsset: 'assets/images/stories/story_1.png',
        likeCount: 124,
        isLiked: false,
        comments: [
          ReelComment(
            id: 'rc_1_1',
            authorName: 'Siti Rahma',
            username: 'siti.rahma',
            avatarInitials: 'SR',
            avatarColorValue: 0xFF006A6A,
            content: 'Suasananya adem banget kelihatannya!',
            timeLabel: '12 menit lalu',
          ),
          ReelComment(
            id: 'rc_1_2',
            authorName: 'Dimas Aditya',
            username: 'dimas.aditya',
            avatarInitials: 'DA',
            avatarColorValue: 0xFF984061,
            content: 'Kapan nih kita jalan pagi bareng ke sana lagi?',
            timeLabel: '5 menit lalu',
          ),
        ],
      ),
      ReelModel(
        id: 'reel_2',
        username: 'siti.rahma',
        authorName: 'Siti Rahma',
        avatarInitials: 'SR',
        avatarColorValue: 0xFF006A6A,
        caption:
            'Proses singkat merapikan desain UI dengan gaya Material 3 yang bersih.',
        audioName: 'Lo-Fi Pagi Tenang - Studio Lokal',
        imageAsset: 'assets/images/stories/story_2.png',
        likeCount: 89,
        isLiked: true,
        comments: [
          ReelComment(
            id: 'rc_2_1',
            authorName: 'Citra Lestari',
            username: 'citra.dev',
            avatarInitials: 'CL',
            avatarColorValue: 0xFF7D5260,
            content: 'Rapi sekali pemilihan warnanya, suka!',
            timeLabel: '30 menit lalu',
          ),
        ],
      ),
      ReelModel(
        id: 'reel_3',
        username: 'dimas.aditya',
        authorName: 'Dimas Aditya',
        avatarInitials: 'DA',
        avatarColorValue: 0xFF984061,
        caption:
            'Trik komposisi sederhana supaya hasil foto jalanan terlihat lebih hidup.',
        audioName: 'Senja di Kota - Musik Akustik',
        imageAsset: 'assets/images/stories/story_3.png',
        likeCount: 256,
        isLiked: false,
        comments: [
          ReelComment(
            id: 'rc_3_1',
            authorName: 'Nadia Putri',
            username: 'nadia.putri',
            avatarInitials: 'NP',
            avatarColorValue: 0xFF3F5F90,
            content: 'Tips yang simpel tapi langsung kepake banget.',
            timeLabel: '1 jam lalu',
          ),
          ReelComment(
            id: 'rc_3_2',
            authorName: 'Bagas Saputra',
            username: 'bagas_dev',
            avatarInitials: 'BS',
            avatarColorValue: 0xFF5D5F2E,
            content: 'Ditunggu part selanjutnya bang!',
            timeLabel: '40 menit lalu',
          ),
        ],
      ),
      ReelModel(
        id: 'reel_4',
        username: 'nadia.putri',
        authorName: 'Nadia Putri',
        avatarInitials: 'NP',
        avatarColorValue: 0xFF3F5F90,
        caption: 'Resep matcha latte dingin cuma butuh 3 bahan di rumah!',
        audioName: 'Chill Afternoon - Nadia Mix',
        imageAsset: 'assets/images/stories/story_4.png',
        likeCount: 412,
        isLiked: false,
        comments: [
          ReelComment(
            id: 'rc_4_1',
            authorName: 'Raka Pratama',
            username: 'raka.pratama',
            avatarInitials: 'RP',
            avatarColorValue: 0xFF6750A4,
            content: 'Besok langsung coba bikin di rumah ah.',
            timeLabel: '2 jam lalu',
          ),
        ],
      ),
      ReelModel(
        id: 'reel_5',
        username: 'bagas_dev',
        authorName: 'Bagas Saputra',
        avatarInitials: 'BS',
        avatarColorValue: 0xFF5D5F2E,
        caption: 'Setup meja kerja minimalis untuk ngoding Flutter seharian.',
        audioName: 'Suara Asli - bagas_dev',
        imageAsset: 'assets/images/stories/story_5.png',
        likeCount: 175,
        isLiked: false,
        comments: [
          ReelComment(
            id: 'rc_5_1',
            authorName: 'Citra Lestari',
            username: 'citra.dev',
            avatarInitials: 'CL',
            avatarColorValue: 0xFF7D5260,
            content: 'Keyboard-nya pakai ukuran berapa persen itu?',
            timeLabel: '3 jam lalu',
          ),
        ],
      ),
    ];
  }
}
