import 'package:flutter/foundation.dart';

import '../model/post_model.dart';

/// State management lokal untuk fitur Simpan (Bookmark).
class BookmarkViewModel extends ChangeNotifier {
  final List<PostModel> _savedPosts = [];

  List<PostModel> get savedPosts => List.unmodifiable(_savedPosts);

  bool isSaved(int postId) {
    return _savedPosts.any((post) => post.id == postId);
  }

  /// Toggle simpan postingan: jika sudah tersimpan maka dibatalkan, jika belum maka disimpan.
  /// Mengembalikan true jika postingan kini tersimpan, false jika batal disimpan.
  bool toggleSave(PostModel post) {
    final index = _savedPosts.indexWhere((item) => item.id == post.id);
    if (index != -1) {
      _savedPosts.removeAt(index);
      notifyListeners();
      return false;
    }

    _savedPosts.insert(0, post.copyWith(isSaved: true));
    notifyListeners();
    return true;
  }

  void removeSaved(int postId) {
    final before = _savedPosts.length;
    _savedPosts.removeWhere((item) => item.id == postId);
    if (_savedPosts.length != before) {
      notifyListeners();
    }
  }
}
