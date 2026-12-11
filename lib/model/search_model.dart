import 'post_model.dart';

class SearchAccount {
  final int id;
  final String name;
  final String username;
  final String avatarInitials;
  final int avatarColorValue;
  final int followersCount;
  final int followingCount;
  final List<PostModel> posts;
  final bool isPrivate;
  final bool isFollowing;
  final bool isFollowRequested;

  const SearchAccount({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarInitials,
    required this.avatarColorValue,
    required this.followersCount,
    required this.followingCount,
    required this.posts,
    this.isPrivate = false,
    this.isFollowing = false,
    this.isFollowRequested = false,
  });

  SearchAccount copyWith({
    int? followersCount,
    bool? isPrivate,
    bool? isFollowing,
    bool? isFollowRequested,
  }) {
    return SearchAccount(
      id: id,
      name: name,
      username: username,
      avatarInitials: avatarInitials,
      avatarColorValue: avatarColorValue,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount,
      posts: posts,
      isPrivate: isPrivate ?? this.isPrivate,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowRequested: isFollowRequested ?? this.isFollowRequested,
    );
  }
}

class SearchPostItem {
  final int id;
  final int accountId;
  final String authorName;
  final String authorUsername;
  final String avatarInitials;
  final int avatarColorValue;
  final String caption;
  final String timeLabel;
  final int cardColorValue;

  const SearchPostItem({
    required this.id,
    required this.accountId,
    required this.authorName,
    required this.authorUsername,
    required this.avatarInitials,
    required this.avatarColorValue,
    required this.caption,
    required this.timeLabel,
    required this.cardColorValue,
  });
}
