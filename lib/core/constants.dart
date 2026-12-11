class ApiConstants {
  // Ganti baseUrl sesuai kebutuhan (misal: 'http://localhost/ziesocial/api' atau URL ngrok)
  static String get baseUrl {
    return 'http://localhost/ziesocial/api';
  }

  // Base URL untuk file/gambar (tanpa akhiran /api)
  static String get baseStorageUrl {
    if (baseUrl.endsWith('/api')) {
      return baseUrl.substring(0, baseUrl.length - 4);
    }
    return baseUrl;
  }

  static String get login => '$baseUrl/auth/login.php';
  static String get register => '$baseUrl/auth/register.php';
  static String get updateProfile => '$baseUrl/users/update_profile.php';
  static String get createPost => '$baseUrl/posts/create.php';
  static String get updatePost => '$baseUrl/posts/update.php';
  static String get deletePost => '$baseUrl/posts/delete.php';
  static String get readPosts => '$baseUrl/posts/read.php';
  static String get toggleLike => '$baseUrl/likes/toggle.php';
  static String likesList(int postId) => '$baseUrl/likes/list.php?post_id=$postId';

  // Follows
  static String get toggleFollow => '$baseUrl/follows/toggle.php';
  static String followsList(int userId, [String type = 'followers']) =>
      '$baseUrl/follows/list.php?user_id=$userId&type=$type';

  // Comments
  static String get createComment => '$baseUrl/comments/create.php';
  static String commentsRead(int postId) => '$baseUrl/comments/read.php?post_id=$postId';
  static String get deleteComment => '$baseUrl/comments/delete.php';

  static String readPostsUrl([int? userId]) {
    if (userId != null && userId > 0) {
      return '$baseUrl/posts/read.php?user_id=$userId';
    }
    return readPosts;
  }
}