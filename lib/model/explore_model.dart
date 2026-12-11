enum ExploreCategory {
  untukKamu('Untuk Kamu'),
  kuliner('Kuliner'),
  travel('Travel'),
  teknologi('Teknologi'),
  seni('Seni');

  final String label;
  const ExploreCategory(this.label);
}

class ExplorePostModel {
  final String id;
  final String imageAsset;
  final String username;
  final String authorName;
  final int avatarColorValue;
  final int followersCount;
  final int followingCount;
  final String caption;
  final int likeCount;
  final bool isLiked;
  final ExploreCategory category;
  final bool isPrivate;

  /// Rasio lebar:tinggi untuk membentuk kotak masonry/mosaik yang bervariasi.
  final double aspectRatio;

  const ExplorePostModel({
    required this.id,
    required this.imageAsset,
    required this.username,
    required this.authorName,
    required this.avatarColorValue,
    required this.followersCount,
    required this.followingCount,
    required this.caption,
    required this.likeCount,
    this.isLiked = false,
    required this.category,
    this.isPrivate = false,
    this.aspectRatio = 1.0,
  });

  ExplorePostModel copyWith({
    int? likeCount,
    bool? isLiked,
  }) {
    return ExplorePostModel(
      id: id,
      imageAsset: imageAsset,
      username: username,
      authorName: authorName,
      avatarColorValue: avatarColorValue,
      followersCount: followersCount,
      followingCount: followingCount,
      caption: caption,
      likeCount: likeCount ?? this.likeCount,
      isLiked: isLiked ?? this.isLiked,
      category: category,
      isPrivate: isPrivate,
      aspectRatio: aspectRatio,
    );
  }
}
