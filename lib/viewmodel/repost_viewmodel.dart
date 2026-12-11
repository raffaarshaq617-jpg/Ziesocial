import 'package:flutter/foundation.dart';
import '../model/post_model.dart';
import 'home_viewmodel.dart';

/// State management lokal untuk fitur Repost & Kutip dengan komentar.
class RepostViewModel extends ChangeNotifier {
  static const int maxQuoteLength = 150;

  /// Daftar postingan yang di-repost oleh pengguna saat ini (terbaru di depan).
  final List<PostModel> _repostedPosts = [];

  /// Pemetaan ID postingan asli -> ID postingan kutipan yang dibuat di feed (jika ada).
  final Map<int, int> _quotePostIds = {};

  int _nextQuoteId = -1000;

  List<PostModel> get repostedPosts => List.unmodifiable(_repostedPosts);

  bool isReposted(int postId) {
    return _repostedPosts.any(
      (p) => p.id == postId || (p.quotedPost != null && p.quotedPost!.id == postId),
    );
  }

  /// Validasi input komentar kutip repost (wajib diisi, maksimal 150 karakter).
  String? validateQuoteComment(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Komentar tidak boleh kosong';
    }
    if (trimmed.length > maxQuoteLength) {
      return 'Komentar maksimal $maxQuoteLength karakter';
    }
    return null;
  }

  /// Melakukan repost langsung pada suatu postingan.
  void repost(PostModel post, HomeViewModel homeVm) {
    final target = post.quotedPost ?? post;
    if (isReposted(target.id)) return;

    final updatedCount = target.repostCount + 1;
    final repostedItem = target.copyWith(
      isReposted: true,
      repostCount: updatedCount,
      repostedByLabel: 'Kamu me-repost',
    );

    _repostedPosts.insert(0, repostedItem);
    homeVm.updateRepostState(
      target.id,
      isReposted: true,
      repostCount: updatedCount,
    );
    notifyListeners();
  }

  /// Melakukan quote repost (kutip dengan komentar maksimal 150 karakter).
  bool quoteRepost({
    required PostModel post,
    required String comment,
    required int authorId,
    required String authorName,
    required String username,
    String? authorAvatar,
    required HomeViewModel homeVm,
  }) {
    if (validateQuoteComment(comment) != null) {
      return false;
    }

    final target = post.quotedPost ?? post;
    if (isReposted(target.id)) return false;

    final trimmed = comment.trim();
    final updatedCount = target.repostCount + 1;
    final quoteId = _nextQuoteId--;
    final nowIso = DateTime.now().toIso8601String();

    final updatedOriginal = target.copyWith(
      isReposted: true,
      repostCount: updatedCount,
    );

    final quotePost = PostModel(
      id: quoteId,
      caption: trimmed,
      image: '',
      createDate: nowIso,
      updatedDate: nowIso,
      author: PostAuthor(
        id: authorId,
        name: authorName.isNotEmpty ? authorName : 'Kamu',
        username: username.isNotEmpty ? username : 'kamu',
        avatar: authorAvatar,
      ),
      likeCount: 0,
      commentCount: 0,
      isLiked: false,
      repostCount: updatedCount,
      isReposted: true,
      repostedByLabel: 'Kamu me-repost',
      quoteComment: trimmed,
      quotedPost: updatedOriginal,
    );

    _quotePostIds[target.id] = quoteId;
    _repostedPosts.insert(0, quotePost);

    homeVm.updateRepostState(
      target.id,
      isReposted: true,
      repostCount: updatedCount,
    );
    homeVm.prependPost(quotePost);
    notifyListeners();
    return true;
  }

  /// Membatalkan repost (baik repost langsung maupun kutip dengan komentar).
  void cancelRepost(PostModel post, HomeViewModel homeVm) {
    final target = post.quotedPost ?? post;
    final targetId = target.id;
    if (!isReposted(targetId)) return;

    _repostedPosts.removeWhere(
      (p) => p.id == targetId || (p.quotedPost != null && p.quotedPost!.id == targetId),
    );
    final quoteId = _quotePostIds.remove(targetId);
    if (quoteId != null) {
      homeVm.removePostLocally(quoteId);
    } else {
      homeVm.removeQuotedPostByOriginalId(targetId);
    }

    final existingIdx = homeVm.posts.indexWhere((p) => p.id == targetId);
    final currentCount = existingIdx != -1
        ? homeVm.posts[existingIdx].repostCount
        : target.repostCount;
    final nextCount = currentCount > 0 ? currentCount - 1 : 0;

    homeVm.updateRepostState(
      targetId,
      isReposted: false,
      repostCount: nextCount,
    );
    notifyListeners();
  }
}
