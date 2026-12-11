import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/network.dart';
import '../model/comment_model.dart';
import '../model/post_model.dart';

class CommentViewModel extends ChangeNotifier {
  static const int maxCommentLength = 300;

  final ApiClient _apiClient;
  final int? postId;

  CommentViewModel(this._apiClient, {this.postId, List<CommentModel>? initialComments})
      : _comments = initialComments != null ? List.of(initialComments) : [];

  List<CommentModel> _comments;
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;
  int _nextLocalCommentId = -1;

  List<CommentModel> get comments => _comments;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;
  String? get error => _errorMessage; // Alias sesuai spesifikasi kebutuhan

  /// Ambil semua komentar untuk target post
  Future<void> fetchComments([int? targetPostId]) async {
    final id = targetPostId ?? postId;
    if (id == null || id <= 0) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(ApiConstants.commentsRead(id));
      final dynamic data = response['data'];
      if (data is List) {
        _comments = data
            .whereType<Map>()
            .map((item) => CommentModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        _comments = [];
      }
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Tambah komentar baru (wajib isi, maks 300 karakter)
  Future<int?> addComment({
    int? postId,
    required int userId,
    required String content,
    String authorName = 'Pengguna',
    String authorUsername = 'pengguna',
  }) async {
    final id = postId ?? this.postId;
    final trimmed = content.trim();
    if (id == null || trimmed.isEmpty) {
      _errorMessage = 'Komentar tidak boleh kosong.';
      notifyListeners();
      return null;
    }
    if (trimmed.length > maxCommentLength) {
      _errorMessage = 'Komentar maksimal $maxCommentLength karakter.';
      notifyListeners();
      return null;
    }

    if (id <= 0 || userId <= 0) {
      final localComment = CommentModel(
        id: _nextLocalCommentId--,
        postId: id,
        content: trimmed,
        createdAt: DateTime.now().toIso8601String(),
        author: PostAuthor(
          id: userId,
          username: authorUsername,
          name: authorName,
        ),
      );
      _comments.add(localComment);
      _errorMessage = null;
      notifyListeners();
      return _comments.length;
    }

    _isSending = true;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.createComment,
        body: {
          'post_id': id,
          'user_id': userId,
          'content': trimmed,
          'text': trimmed,
        },
      );

      if (response['success'] == true) {
        final commentData = response['comment'];
        if (commentData is Map) {
          final newComment = CommentModel.fromJson(
            Map<String, dynamic>.from(commentData),
          );
          _comments.add(newComment);
          notifyListeners();
        }
        return response['comment_count'] is int
            ? response['comment_count'] as int
            : int.tryParse(response['comment_count']?.toString() ?? '') ??
                _comments.length;
      }
      return null;
    } catch (e) {
      debugPrint('CommentViewModel.addComment ERROR: $e');
      _errorMessage = ApiClient.formatError(e);
      return null;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  /// Hapus komentar (oleh pemilik komentar atau pemilik postingan)
  Future<int?> deleteComment({
    required int commentId,
    required int userId,
  }) async {
    final targetIndex = _comments.indexWhere((c) => c.id == commentId);
    if (targetIndex == -1) return null;

    if ((postId ?? 0) <= 0 || commentId <= 0 || userId <= 0) {
      _comments.removeAt(targetIndex);
      notifyListeners();
      return _comments.length;
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.deleteComment,
        body: {
          'comment_id': commentId,
          'user_id': userId,
        },
      );

      if (response['success'] == true) {
        _comments.removeWhere((c) => c.id == commentId);
        notifyListeners();
        return response['comment_count'] is int
            ? response['comment_count'] as int
            : int.tryParse(response['comment_count']?.toString() ?? '') ??
                _comments.length;
      }
      return null;
    } catch (e) {
      debugPrint('CommentViewModel.deleteComment ERROR: $e');
      return null;
    }
  }
}
