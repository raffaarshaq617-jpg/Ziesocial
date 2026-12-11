import 'dart:typed_data';

enum ReelMediaType {
  image,
  video,
}

class ReelComment {
  final String id;
  final String authorName;
  final String username;
  final String avatarInitials;
  final int avatarColorValue;
  final String content;
  final String timeLabel;

  const ReelComment({
    required this.id,
    required this.authorName,
    required this.username,
    required this.avatarInitials,
    required this.avatarColorValue,
    required this.content,
    required this.timeLabel,
  });
}

class ReelModel {
  final String id;
  final String username;
  final String authorName;
  final String avatarInitials;
  final int avatarColorValue;
  final String caption;
  final String audioName;
  final ReelMediaType mediaType;
  final String? imageAsset;
  final Uint8List? imageBytes;
  final String? mediaPath;
  final int likeCount;
  final List<ReelComment> comments;
  final bool isLiked;

  const ReelModel({
    required this.id,
    required this.username,
    required this.authorName,
    required this.avatarInitials,
    required this.avatarColorValue,
    required this.caption,
    required this.audioName,
    this.mediaType = ReelMediaType.image,
    this.imageAsset,
    this.imageBytes,
    this.mediaPath,
    required this.likeCount,
    this.comments = const [],
    this.isLiked = false,
  });

  int get commentCount => comments.length;

  ReelModel copyWith({
    String? id,
    String? username,
    String? authorName,
    String? avatarInitials,
    int? avatarColorValue,
    String? caption,
    String? audioName,
    ReelMediaType? mediaType,
    String? imageAsset,
    Uint8List? imageBytes,
    String? mediaPath,
    int? likeCount,
    List<ReelComment>? comments,
    bool? isLiked,
  }) {
    return ReelModel(
      id: id ?? this.id,
      username: username ?? this.username,
      authorName: authorName ?? this.authorName,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      caption: caption ?? this.caption,
      audioName: audioName ?? this.audioName,
      mediaType: mediaType ?? this.mediaType,
      imageAsset: imageAsset ?? this.imageAsset,
      imageBytes: imageBytes ?? this.imageBytes,
      mediaPath: mediaPath ?? this.mediaPath,
      likeCount: likeCount ?? this.likeCount,
      comments: comments ?? this.comments,
      isLiked: isLiked ?? this.isLiked,
    );
  }
}
