class UserModel {
  final int id;
  final String username;
  final String email;
  final String name;
  final String avatar;
  final String bio;
  final bool isFollowing;
  final int followersCount;
  final int followingCount;
  final bool isPrivate;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.name,
    required this.avatar,
    required this.bio,
    this.isFollowing = false,
    this.followersCount = 0,
    this.followingCount = 0,
    this.isPrivate = false,
  });

  UserModel copyWith({
    int? id,
    String? username,
    String? email,
    String? name,
    String? avatar,
    String? bio,
    bool? isFollowing,
    int? followersCount,
    int? followingCount,
    bool? isPrivate,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      bio: bio ?? this.bio,
      isFollowing: isFollowing ?? this.isFollowing,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      bio: json['bio']?.toString() ?? '',
      isFollowing: json['is_following'] == true ||
          json['is_following'] == 1 ||
          json['is_following'] == '1',
      followersCount: (json['followers_count'] is int)
          ? json['followers_count'] as int
          : int.tryParse(json['followers_count']?.toString() ?? '') ?? 0,
      followingCount: (json['following_count'] is int)
          ? json['following_count'] as int
          : int.tryParse(json['following_count']?.toString() ?? '') ?? 0,
      isPrivate: json['is_private'] == true ||
          json['is_private'] == 1 ||
          json['is_private'] == '1',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'name': name,
      'avatar': avatar,
      'bio': bio,
      'is_following': isFollowing,
      'followers_count': followersCount,
      'following_count': followingCount,
      'is_private': isPrivate,
    };
  }
}
