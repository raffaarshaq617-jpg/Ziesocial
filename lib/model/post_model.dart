import 'dart:typed_data';

import '../core/constants.dart';

class PostAuthor {
  final int id;
  final String username;
  final String name;
  final String? avatar;
  final bool isFollowing;
  final int followersCount;
  final int followingCount;

  PostAuthor({
    required this.id,
    required this.username,
    required this.name,
    this.avatar,
    this.isFollowing = false,
    this.followersCount = 0,
    this.followingCount = 0,
  });

  PostAuthor copyWith({
    int? id,
    String? username,
    String? name,
    String? avatar,
    bool? isFollowing,
    int? followersCount,
    int? followingCount,
  }) {
    return PostAuthor(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      isFollowing: isFollowing ?? this.isFollowing,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
    );
  }

  factory PostAuthor.fromJson(Map<String, dynamic> json) {
    return PostAuthor(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      username: json['username']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: (json['avatar'] != null && json['avatar'].toString().trim().isNotEmpty)
          ? json['avatar'].toString().trim()
          : null,
      isFollowing: json['is_following'] == true ||
          json['is_following'] == 1 ||
          json['is_following'] == '1',
      followersCount: (json['followers_count'] is int)
          ? json['followers_count'] as int
          : int.tryParse(json['followers_count']?.toString() ?? '') ?? 0,
      followingCount: (json['following_count'] is int)
          ? json['following_count'] as int
          : int.tryParse(json['following_count']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'name': name,
      'avatar': avatar,
    };
  }

  /// URL lengkap untuk avatar pengguna
  String? get avatarUrl {
    if (avatar == null || avatar!.isEmpty) return null;
    if (avatar!.startsWith('http://') || avatar!.startsWith('https://')) {
      return avatar;
    }
    final base = ApiConstants.baseStorageUrl;
    final normalized = avatar!.replaceAll('\\', '/');
    final cleanPath = normalized.startsWith('/') ? normalized.substring(1) : normalized;
    return '$base/$cleanPath';
  }
}

class PostModel {
  final int id;
  final String caption;
  final String image;
  final String createDate;
  final String updatedDate;
  final PostAuthor? author;
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final int repostCount;
  final bool isReposted;
  final String? repostedByLabel;
  final String? quoteComment;
  final PostModel? quotedPost;
  final Uint8List? localImageBytes;
  final bool isSaved;
  final bool isArchived;
  final bool isEdited;

  /// Alias untuk commentsCount sesuai kebutuhan spesifikasi
  int get commentsCount => commentCount;

  PostModel({
    required this.id,
    required this.caption,
    required this.image,
    required this.createDate,
    required this.updatedDate,
    this.author,
    required this.likeCount,
    required this.commentCount,
    this.isLiked = false,
    this.repostCount = 0,
    this.isReposted = false,
    this.repostedByLabel,
    this.quoteComment,
    this.quotedPost,
    this.localImageBytes,
    this.isSaved = false,
    this.isArchived = false,
    this.isEdited = false,
  });

  PostModel copyWith({
    int? id,
    String? caption,
    String? image,
    String? createDate,
    String? updatedDate,
    PostAuthor? author,
    int? likeCount,
    int? commentCount,
    bool? isLiked,
    int? repostCount,
    bool? isReposted,
    String? repostedByLabel,
    String? quoteComment,
    PostModel? quotedPost,
    Uint8List? localImageBytes,
    bool? isSaved,
    bool? isArchived,
    bool? isEdited,
  }) {
    return PostModel(
      id: id ?? this.id,
      caption: caption ?? this.caption,
      image: image ?? this.image,
      createDate: createDate ?? this.createDate,
      updatedDate: updatedDate ?? this.updatedDate,
      author: author ?? this.author,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      isLiked: isLiked ?? this.isLiked,
      repostCount: repostCount ?? this.repostCount,
      isReposted: isReposted ?? this.isReposted,
      repostedByLabel: repostedByLabel ?? this.repostedByLabel,
      quoteComment: quoteComment ?? this.quoteComment,
      quotedPost: quotedPost ?? this.quotedPost,
      localImageBytes: localImageBytes ?? this.localImageBytes,
      isSaved: isSaved ?? this.isSaved,
      isArchived: isArchived ?? this.isArchived,
      isEdited: isEdited ?? this.isEdited,
    );
  }

  factory PostModel.fromJson(Map<String, dynamic> json) {
    final created = json['create_date']?.toString() ?? '';
    final updated = json['updated_date']?.toString() ?? '';
    final editedFlag = json['is_edited'] == true ||
        json['is_edited'] == 1 ||
        json['is_edited'] == '1' ||
        (updated.isNotEmpty && created.isNotEmpty && updated != created);
    return PostModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      caption: json['caption']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      createDate: created,
      updatedDate: updated,
      author: (json['author'] is Map)
          ? PostAuthor.fromJson(Map<String, dynamic>.from(json['author'] as Map))
          : null,
      likeCount: (json['like_count'] is int)
          ? json['like_count'] as int
          : int.tryParse(json['like_count']?.toString() ?? '') ?? 0,
      commentCount: (json['comment_count'] is int)
          ? json['comment_count'] as int
          : int.tryParse(json['comment_count']?.toString() ?? '') ?? 0,
      isLiked: json['is_liked'] == true ||
          json['is_liked'] == 1 ||
          json['is_liked'] == '1',
      repostCount: (json['repost_count'] is int)
          ? json['repost_count'] as int
          : int.tryParse(json['repost_count']?.toString() ?? '') ?? 0,
      isReposted: json['is_reposted'] == true ||
          json['is_reposted'] == 1 ||
          json['is_reposted'] == '1',
      repostedByLabel: json['reposted_by_label']?.toString(),
      quoteComment: json['quote_comment']?.toString(),
      quotedPost: (json['quoted_post'] is Map)
          ? PostModel.fromJson(
              Map<String, dynamic>.from(json['quoted_post'] as Map),
            )
          : null,
      isSaved: json['is_saved'] == true ||
          json['is_saved'] == 1 ||
          json['is_saved'] == '1',
      isArchived: json['is_archived'] == true ||
          json['is_archived'] == 1 ||
          json['is_archived'] == '1',
      isEdited: editedFlag,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'caption': caption,
      'image': image,
      'create_date': createDate,
      'updated_date': updatedDate,
      'author': author?.toJson(),
      'like_count': likeCount,
      'comment_count': commentCount,
      'is_liked': isLiked,
      'repost_count': repostCount,
      'is_reposted': isReposted,
      'is_saved': isSaved,
      'is_archived': isArchived,
      'is_edited': isEdited,
      if (repostedByLabel != null) 'reposted_by_label': repostedByLabel,
      if (quoteComment != null) 'quote_comment': quoteComment,
      if (quotedPost != null) 'quoted_post': quotedPost!.toJson(),
    };
  }

  /// URL lengkap untuk gambar postingan
  String get imageUrl {
    if (image.trim().isEmpty) return '';
    final trimmed = image.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = ApiConstants.baseStorageUrl;
    final normalized = trimmed.replaceAll('\\', '/');
    final cleanPath = normalized.startsWith('/') ? normalized.substring(1) : normalized;
    return '$base/$cleanPath';
  }

  /// Format tanggal ramah pengguna
  String get formattedDate {
    if (createDate.isEmpty) return '';
    final dt = DateTime.tryParse(createDate);
    if (dt == null) return createDate;
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }
}
