import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/network.dart';
import '../model/post_model.dart';

class HomeViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  HomeViewModel(this._apiClient);

  List<PostModel> _posts = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<PostModel> get posts => _posts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get isEmpty => _posts.isEmpty && !_isLoading && _errorMessage == null;

  /// Mengambil daftar postingan dari server
  Future<void> fetchPosts({int? currentUserId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final url = ApiConstants.readPostsUrl(currentUserId);
      debugPrint('HomeViewModel.fetchPosts: $url');
      final response = await _apiClient.get(url);

      final dynamic data = response['data'];
      if (data is List) {
        _posts = data
            .whereType<Map>()
            .map((item) => PostModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        _posts = [];
      }
    } catch (e) {
      debugPrint('HomeViewModel.fetchPosts ERROR: $e');
      _errorMessage = ApiClient.formatError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memperbarui daftar postingan (pull-to-refresh) tanpa mereset list
  Future<void> refreshPosts({int? currentUserId}) async {
    try {
      final url = ApiConstants.readPostsUrl(currentUserId);
      final response = await _apiClient.get(url);
      final dynamic data = response['data'];
      if (data is List) {
        _posts = data
            .whereType<Map>()
            .map((item) => PostModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        _errorMessage = null;
      }
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
    } finally {
      notifyListeners();
    }
  }

  /// Toggle like (like / unlike) dengan pembaruan instan (optimistic update)
  Future<bool> toggleLike({
    required int postId,
    required int userId,
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) {
      debugPrint('HomeViewModel.toggleLike: post $postId not found in list');
      return false;
    }

    final oldPost = _posts[index];
    final bool newIsLiked = !oldPost.isLiked;
    final int newLikeCount = newIsLiked
        ? oldPost.likeCount + 1
        : (oldPost.likeCount > 0 ? oldPost.likeCount - 1 : 0);

    debugPrint(
      'HomeViewModel.toggleLike: OPTIMISTIC update post $postId -> liked: $newIsLiked, count: $newLikeCount',
    );

    // Update UI langsung secara optimistik
    _posts[index] = oldPost.copyWith(
      isLiked: newIsLiked,
      likeCount: newLikeCount,
    );
    notifyListeners();

    if (postId <= 0 || userId <= 0) {
      return true;
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.toggleLike,
        body: {
          'user_id': userId,
          'post_id': postId,
        },
      );

      debugPrint('HomeViewModel.toggleLike server response: $response');

      final serverIsLiked = response['is_liked'];
      final serverLikeCount = response['like_count'];

      final actualLiked = (serverIsLiked is bool)
          ? serverIsLiked
          : (serverIsLiked == 1 || serverIsLiked == '1' || response['status'] == 'liked');

      final actualCount = (serverLikeCount is int)
          ? serverLikeCount
          : (int.tryParse(serverLikeCount?.toString() ?? '') ?? newLikeCount);

      // Sinkronkan data persis dari server
      _posts[index] = _posts[index].copyWith(
        isLiked: actualLiked,
        likeCount: actualCount,
      );
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('HomeViewModel.toggleLike ERROR, reverting: $e');
      // Revert ke state awal jika ada kegagalan koneksi/server
      _posts[index] = oldPost;
      notifyListeners();
      return false;
    }
  }

  /// Update jumlah komentar satu post (dipanggil setelah comment sheet ditutup)
  void updateCommentCount(int postId, int newCount) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      _posts[index] = _posts[index].copyWith(commentCount: newCount);
      notifyListeners();
    }
  }

  /// Memperbarui postingan (edit caption dan/atau gambar baru)
  Future<bool> updatePost({
    required int postId,
    required int userId,
    required String caption,
    String? imagePath,
    List<int>? imageBytes,
    String? filename,
  }) async {
    final trimmed = caption.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Caption tidak boleh kosong.';
      notifyListeners();
      return false;
    }
    if (trimmed.length > 300) {
      _errorMessage = 'Caption maksimal 300 karakter.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (postId <= 0 || userId <= 0) {
      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        _posts[index] = _posts[index].copyWith(
          caption: trimmed,
          isEdited: true,
          updatedDate: DateTime.now().toIso8601String(),
          localImageBytes: imageBytes != null
              ? Uint8List.fromList(imageBytes)
              : _posts[index].localImageBytes,
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    }

    try {
      Map<String, dynamic> response;
      if (imageBytes != null || imagePath != null) {
        response = await _apiClient.upload(
          ApiConstants.updatePost,
          filePath: imageBytes == null ? imagePath : null,
          fileBytes: imageBytes,
          filename: filename,
          fieldName: 'image',
          fields: {
            'post_id': postId.toString(),
            'user_id': userId.toString(),
            'caption': trimmed,
          },
        );
      } else {
        response = await _apiClient.post(
          ApiConstants.updatePost,
          body: {
            'post_id': postId,
            'user_id': userId,
            'caption': trimmed,
          },
        );
      }

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        final postData = response['post'];
        final updatedImage = postData is Map && postData['image'] != null
            ? postData['image'].toString()
            : _posts[index].image;

        _posts[index] = _posts[index].copyWith(
          caption: trimmed,
          image: updatedImage,
          isEdited: true,
          updatedDate: DateTime.now().toIso8601String(),
        );
      }

      return true;
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sinkronisasi status follow author di seluruh postingan secara lokal tanpa refresh penuh
  void updateAuthorFollowStatus(int authorId, bool isFollowing) {
    bool changed = false;
    for (int i = 0; i < _posts.length; i++) {
      if (_posts[i].author?.id == authorId) {
        final oldAuthor = _posts[i].author;
        if (oldAuthor != null && oldAuthor.isFollowing != isFollowing) {
          _posts[i] = _posts[i].copyWith(
            author: oldAuthor.copyWith(isFollowing: isFollowing),
          );
          changed = true;
        }
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Sinkronisasi profil author pada postingan lokal setelah user mengedit profil
  void updateAuthorProfile({
    required int userId,
    required String name,
    required String username,
    String? avatar,
  }) {
    bool changed = false;
    for (int i = 0; i < _posts.length; i++) {
      final oldAuthor = _posts[i].author;
      if (oldAuthor != null && oldAuthor.id == userId) {
        _posts[i] = _posts[i].copyWith(
          author: oldAuthor.copyWith(
            name: name,
            username: username,
            avatar: avatar ?? oldAuthor.avatar,
          ),
        );
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Menghapus postingan secara lokal dari list
  void removePostLocally(int postId) {
    _posts.removeWhere((p) => p.id == postId);
    notifyListeners();
  }

  /// Memperbarui status repost & jumlah repost suatu postingan di feed lokal
  void updateRepostState(
    int postId, {
    required bool isReposted,
    required int repostCount,
  }) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      _posts[index] = _posts[index].copyWith(
        isReposted: isReposted,
        repostCount: repostCount,
      );
      notifyListeners();
    }
  }

  /// Menambahkan postingan (misal hasil kutip repost) ke bagian atas feed lokal
  void prependPost(PostModel post) {
    _posts.removeWhere((p) => p.id == post.id);
    _posts.insert(0, post);
    notifyListeners();
  }

  /// Menyisipkan postingan kembali ke posisi indeks aslinya (misal saat pulihkan arsip)
  void insertPostAt(int index, PostModel post) {
    _posts.removeWhere((p) => p.id == post.id);
    final safeIndex = index.clamp(0, _posts.length);
    _posts.insert(safeIndex, post);
    notifyListeners();
  }

  /// Menghapus kutipan repost dari feed lokal berdasarkan ID postingan aslinya
  void removeQuotedPostByOriginalId(int originalPostId) {
    final before = _posts.length;
    _posts.removeWhere(
      (p) => p.quotedPost != null && p.quotedPost!.id == originalPostId,
    );
    if (_posts.length != before) {
      notifyListeners();
    }
  }

  /// Menghapus postingan dari server dan update list lokal tanpa refresh penuh
  Future<bool> deletePost({
    required int postId,
    required int userId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (postId <= 0 || userId <= 0) {
      removePostLocally(postId);
      _isLoading = false;
      notifyListeners();
      return true;
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.deletePost,
        body: {
          'post_id': postId,
          'user_id': userId,
        },
      );

      if (response['success'] == true) {
        removePostLocally(postId);
        return true;
      }

      _errorMessage = response['message']?.toString() ?? 'Gagal menghapus postingan.';
      return false;
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
