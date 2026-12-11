import 'dart:typed_data';

enum StoryMediaType {
  image,
  video,
}

class StoryItem {
  final String id;
  final StoryMediaType mediaType;
  final String? imageAsset;
  final Uint8List? imageBytes;
  final String? mediaPath;
  final String caption;
  final String timeLabel;
  final bool isViewed;

  const StoryItem({
    required this.id,
    this.mediaType = StoryMediaType.image,
    this.imageAsset,
    this.imageBytes,
    this.mediaPath,
    required this.caption,
    required this.timeLabel,
    this.isViewed = false,
  });

  StoryItem copyWith({
    String? id,
    StoryMediaType? mediaType,
    String? imageAsset,
    Uint8List? imageBytes,
    String? mediaPath,
    String? caption,
    String? timeLabel,
    bool? isViewed,
  }) {
    return StoryItem(
      id: id ?? this.id,
      mediaType: mediaType ?? this.mediaType,
      imageAsset: imageAsset ?? this.imageAsset,
      imageBytes: imageBytes ?? this.imageBytes,
      mediaPath: mediaPath ?? this.mediaPath,
      caption: caption ?? this.caption,
      timeLabel: timeLabel ?? this.timeLabel,
      isViewed: isViewed ?? this.isViewed,
    );
  }
}

class UserStoryGroup {
  final String userId;
  final String name;
  final String username;
  final String avatarInitials;
  final int avatarColorValue;
  final bool isOwn;
  final List<StoryItem> stories;

  const UserStoryGroup({
    required this.userId,
    required this.name,
    required this.username,
    required this.avatarInitials,
    required this.avatarColorValue,
    this.isOwn = false,
    required this.stories,
  });

  bool get hasStories => stories.isNotEmpty;

  bool get hasUnviewed => stories.any((s) => !s.isViewed);

  int get firstUnviewedIndex {
    final idx = stories.indexWhere((s) => !s.isViewed);
    return idx == -1 ? 0 : idx;
  }

  UserStoryGroup copyWith({
    String? userId,
    String? name,
    String? username,
    String? avatarInitials,
    int? avatarColorValue,
    bool? isOwn,
    List<StoryItem>? stories,
  }) {
    return UserStoryGroup(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      username: username ?? this.username,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      isOwn: isOwn ?? this.isOwn,
      stories: stories ?? this.stories,
    );
  }
}
