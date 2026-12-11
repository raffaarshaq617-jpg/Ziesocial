import 'package:flutter/foundation.dart';

import '../model/story_model.dart';

class StoryViewModel extends ChangeNotifier {
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxVideoBytes = 25 * 1024 * 1024; // 25 MB
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
  static const List<String> allowedVideoExtensions = [
    'mp4',
    'mov',
    'webm',
    'mkv',
    '3gp',
    'avi',
  ];

  static const List<({String asset, String label})> storyTemplates = [
    (asset: 'assets/images/stories/story_1.png', label: 'Senja Ungu'),
    (asset: 'assets/images/stories/story_2.png', label: 'Pagi Cerah'),
    (asset: 'assets/images/stories/story_3.png', label: 'Mawar Hangat'),
    (asset: 'assets/images/stories/story_4.png', label: 'Langit Biru'),
    (asset: 'assets/images/stories/story_5.png', label: 'Sore Emas'),
    (asset: 'assets/images/stories/story_6.png', label: 'Hijau Segar'),
  ];

  final List<UserStoryGroup> _groups = List<UserStoryGroup>.from(
    _createInitialMockStories(),
  );

  List<UserStoryGroup> get storyGroups => List.unmodifiable(_groups);

  List<UserStoryGroup> get playableGroups =>
      _groups.where((group) => group.hasStories).toList();

  UserStoryGroup? findGroup(String userId) {
    for (final group in _groups) {
      if (group.userId == userId) return group;
    }
    return null;
  }

  static String? _detectImageExtFromBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'jpg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }
    return null;
  }

  /// Validasi file foto story (JPG/PNG/WEBP, maks. 5 MB)
  static String? validateStoryImage({
    required String fileName,
    String? mimeType,
    required int sizeInBytes,
    Uint8List? bytes,
  }) {
    final parts = fileName.split('.');
    final ext = parts.length > 1 ? parts.last.toLowerCase() : '';
    final mime = (mimeType ?? '').toLowerCase();
    const allowedMimes = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];

    final validExt = allowedImageExtensions.contains(ext);
    final validMime = ext.isEmpty && allowedMimes.contains(mime);
    final validBytes = ext.isEmpty &&
        mime.isEmpty &&
        bytes != null &&
        _detectImageExtFromBytes(bytes) != null;

    if (!validExt && !validMime && !validBytes) {
      return 'Format foto story harus JPG, PNG, atau WEBP.';
    }
    if (sizeInBytes > maxImageBytes) {
      return 'Ukuran foto story maksimal 5 MB.';
    }
    return null;
  }

  /// Validasi file video story (MP4/MOV/WEBM/MKV/3GP, maks. 25 MB)
  static String? validateStoryVideo({
    required String fileName,
    String? mimeType,
    required int sizeInBytes,
  }) {
    final parts = fileName.split('.');
    final ext = parts.length > 1 ? parts.last.toLowerCase() : '';
    final mime = (mimeType ?? '').toLowerCase();

    final validExt = allowedVideoExtensions.contains(ext);
    final validMime = mime.startsWith('video/');
    final isPickerFallback = ext.isEmpty && mime.isEmpty;

    if (!validExt && !validMime && !isPickerFallback) {
      return 'Format video story harus MP4, MOV, atau WEBM.';
    }
    if (sizeInBytes > maxVideoBytes) {
      return 'Ukuran video story maksimal 25 MB.';
    }
    return null;
  }

  /// Menandai satu item story sudah dilihat (tersimpan selama app berjalan)
  void markStoryViewed(String userId, String storyId) {
    final groupIndex = _groups.indexWhere((g) => g.userId == userId);
    if (groupIndex == -1) return;

    final group = _groups[groupIndex];
    final storyIndex = group.stories.indexWhere((s) => s.id == storyId);
    if (storyIndex == -1) return;
    if (group.stories[storyIndex].isViewed) return;

    final updatedStories = List<StoryItem>.from(group.stories);
    updatedStories[storyIndex] = updatedStories[storyIndex].copyWith(
      isViewed: true,
    );

    _groups[groupIndex] = group.copyWith(stories: updatedStories);
    notifyListeners();
  }

  /// Menambah story baru (template lokal, foto galeri, atau video galeri) pada "Story Kamu"
  void addOwnStory({
    StoryMediaType mediaType = StoryMediaType.image,
    String? imageAsset,
    Uint8List? imageBytes,
    String? mediaPath,
    String caption = '',
  }) {
    final ownIndex = _groups.indexWhere((g) => g.isOwn);
    if (ownIndex == -1) return;

    final ownGroup = _groups[ownIndex];
    final newItem = StoryItem(
      id: 'own_${DateTime.now().microsecondsSinceEpoch}',
      mediaType: mediaType,
      imageAsset: imageAsset,
      imageBytes: imageBytes,
      mediaPath: mediaPath,
      caption: caption.trim(),
      timeLabel: 'Baru saja',
      isViewed: false,
    );

    _groups[ownIndex] = ownGroup.copyWith(
      stories: [...ownGroup.stories, newItem],
    );
    notifyListeners();
  }

  static List<UserStoryGroup> _createInitialMockStories() {
    return const [
      UserStoryGroup(
        userId: 'own_user',
        name: 'Story Kamu',
        username: 'kamu',
        avatarInitials: 'K',
        avatarColorValue: 0xFF6750A4,
        isOwn: true,
        stories: [],
      ),
      UserStoryGroup(
        userId: 'story_raka',
        name: 'Raka',
        username: 'raka.pratama',
        avatarInitials: 'RP',
        avatarColorValue: 0xFF6750A4,
        stories: [
          StoryItem(
            id: 'raka_1',
            imageAsset: 'assets/images/stories/story_1.png',
            caption: 'Jalan pagi di Dago atas sebelum kerja',
            timeLabel: '15 menit lalu',
            isViewed: false,
          ),
          StoryItem(
            id: 'raka_2',
            imageAsset: 'assets/images/stories/story_4.png',
            caption: 'Langitnya cerah banget hari ini!',
            timeLabel: '10 menit lalu',
            isViewed: false,
          ),
        ],
      ),
      UserStoryGroup(
        userId: 'story_siti',
        name: 'Siti',
        username: 'siti.rahma',
        avatarInitials: 'SR',
        avatarColorValue: 0xFF006A6A,
        stories: [
          StoryItem(
            id: 'siti_1',
            imageAsset: 'assets/images/stories/story_2.png',
            caption: 'Lagi nyusun palet warna baru untuk UI',
            timeLabel: '45 menit lalu',
            isViewed: false,
          ),
          StoryItem(
            id: 'siti_2',
            imageAsset: 'assets/images/stories/story_6.png',
            caption: 'Istirahat sebentar sambil minum teh',
            timeLabel: '30 menit lalu',
            isViewed: false,
          ),
        ],
      ),
      UserStoryGroup(
        userId: 'story_dimas',
        name: 'Dimas',
        username: 'dimas.aditya',
        avatarInitials: 'DA',
        avatarColorValue: 0xFF984061,
        stories: [
          StoryItem(
            id: 'dimas_1',
            imageAsset: 'assets/images/stories/story_3.png',
            caption: 'Persiapan kumpul komunitas sore nanti',
            timeLabel: '2 jam lalu',
            isViewed: false,
          ),
        ],
      ),
      UserStoryGroup(
        userId: 'story_nadia',
        name: 'Nadia',
        username: 'nadia.putri',
        avatarInitials: 'NP',
        avatarColorValue: 0xFF3F5F90,
        stories: [
          StoryItem(
            id: 'nadia_1',
            imageAsset: 'assets/images/stories/story_5.png',
            caption: 'Matcha sore hari biar tetap fokus',
            timeLabel: '3 jam lalu',
            isViewed: true,
          ),
        ],
      ),
      UserStoryGroup(
        userId: 'story_bagas',
        name: 'Bagas',
        username: 'bagas_dev',
        avatarInitials: 'BS',
        avatarColorValue: 0xFF5D5F2E,
        stories: [
          StoryItem(
            id: 'bagas_1',
            imageAsset: 'assets/images/stories/story_6.png',
            caption: 'Ngoding santai di taman kota',
            timeLabel: '5 jam lalu',
            isViewed: true,
          ),
        ],
      ),
    ];
  }
}
