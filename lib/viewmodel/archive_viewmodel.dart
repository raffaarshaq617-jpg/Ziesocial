import 'package:flutter/foundation.dart';

import '../model/post_model.dart';
import 'home_viewmodel.dart';

class ArchivedPostEntry {
  final PostModel post;
  final int? homeFeedIndex;

  const ArchivedPostEntry({
    required this.post,
    this.homeFeedIndex,
  });
}

/// State management lokal untuk fitur Arsip Postingan.
class ArchiveViewModel extends ChangeNotifier {
  final List<ArchivedPostEntry> _entries = [];

  List<PostModel> get archivedPosts =>
      List.unmodifiable(_entries.map((entry) => entry.post));

  Set<int> get archivedIds => _entries.map((entry) => entry.post.id).toSet();

  bool isArchived(int postId) {
    return _entries.any((entry) => entry.post.id == postId);
  }

  /// Mengarsipkan postingan milik sendiri.
  /// Menyembunyikannya dari grid Profil dan feed lokal sambil menjaga posisi aslinya.
  void archivePost(PostModel post, {HomeViewModel? homeVm}) {
    if (isArchived(post.id)) return;

    int? feedIndex;
    if (homeVm != null) {
      final foundIdx = homeVm.posts.indexWhere((p) => p.id == post.id);
      if (foundIdx != -1) {
        feedIndex = foundIdx;
        homeVm.removePostLocally(post.id);
      }
    }

    _entries.insert(
      0,
      ArchivedPostEntry(
        post: post.copyWith(isArchived: true),
        homeFeedIndex: feedIndex,
      ),
    );
    notifyListeners();
  }

  /// Memulihkan postingan terarsip kembali ke posisi semula di grid dan feed lokal.
  void restorePost(int postId, {HomeViewModel? homeVm}) {
    final index = _entries.indexWhere((entry) => entry.post.id == postId);
    if (index == -1) return;

    final entry = _entries.removeAt(index);
    final restoredPost = entry.post.copyWith(isArchived: false);

    if (homeVm != null && entry.homeFeedIndex != null) {
      homeVm.insertPostAt(entry.homeFeedIndex!, restoredPost);
    }

    notifyListeners();
  }
}
