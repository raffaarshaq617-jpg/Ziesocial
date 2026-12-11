import 'dart:math';

import 'package:flutter/foundation.dart';

import '../model/explore_model.dart';
import '../model/post_model.dart';
import '../model/search_model.dart';

class ExploreViewModel extends ChangeNotifier {
  final List<ExplorePostModel> _posts = List.of(_createMockPosts());
  ExploreCategory _selectedCategory = ExploreCategory.untukKamu;

  ExploreCategory get selectedCategory => _selectedCategory;

  List<ExplorePostModel> get allPosts => List.unmodifiable(_posts);

  List<ExplorePostModel> get filteredPosts {
    if (_selectedCategory == ExploreCategory.untukKamu) {
      return List.unmodifiable(_posts);
    }
    return List.unmodifiable(
      _posts.where((post) => post.category == _selectedCategory),
    );
  }

  void selectCategory(ExploreCategory category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  /// Mengacak urutan postingan saat pull-to-refresh.
  Future<void> shufflePosts([Random? random]) async {
    if (_posts.length <= 1) return;
    final rng = random ?? Random();
    final previousIds = _posts.map((p) => p.id).toList();
    _posts.shuffle(rng);

    // Pastikan urutan benar-benar berubah jika kebetulan sama setelah shuffle.
    if (listEquals(_posts.map((p) => p.id).toList(), previousIds)) {
      final first = _posts.removeAt(0);
      _posts.add(first);
    }
    notifyListeners();
  }

  ExplorePostModel? findById(String id) {
    for (final post in _posts) {
      if (post.id == id) return post;
    }
    return null;
  }

  void toggleLike(String id) {
    final index = _posts.indexWhere((post) => post.id == id);
    if (index == -1) return;

    final current = _posts[index];
    final nextLiked = !current.isLiked;
    final nextCount = nextLiked
        ? current.likeCount + 1
        : (current.likeCount > 0 ? current.likeCount - 1 : 0);

    _posts[index] = current.copyWith(
      isLiked: nextLiked,
      likeCount: nextCount,
    );
    notifyListeners();
  }

  /// Membangun profil akun orang lain dari data Explore berdasarkan username.
  SearchAccount buildUserAccount(ExplorePostModel post) {
    final userPosts = _posts
        .where((item) => item.username == post.username)
        .map(
          (item) => PostModel(
            id: item.id.hashCode,
            caption: item.caption,
            image: item.imageAsset,
            createDate: '2026-12-08 10:00:00',
            updatedDate: '2026-12-08 10:00:00',
            author: PostAuthor(
              id: post.username.hashCode,
              name: item.authorName,
              username: item.username,
            ),
            likeCount: item.likeCount,
            commentCount: 0,
            isLiked: item.isLiked,
          ),
        )
        .toList();

    final parts = post.authorName.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (post.authorName.isNotEmpty
            ? post.authorName.substring(0, 1).toUpperCase()
            : 'U');

    return SearchAccount(
      id: post.username.hashCode,
      name: post.authorName,
      username: post.username,
      avatarInitials: initials,
      avatarColorValue: post.avatarColorValue,
      followersCount: post.followersCount,
      followingCount: post.followingCount,
      isPrivate: post.isPrivate,
      posts: userPosts,
    );
  }

  static List<ExplorePostModel> _createMockPosts() {
    return const [
      ExplorePostModel(
        id: 'exp_1',
        imageAsset: 'assets/images/stories/story_1.png',
        username: 'raka.pratama',
        authorName: 'Raka Pratama',
        avatarColorValue: 0xFF6A1B9A,
        followersCount: 1240,
        followingCount: 318,
        caption: 'Ramen hangat dan kopi susu gula aren di sudut Braga malam ini.',
        likeCount: 248,
        category: ExploreCategory.kuliner,
        aspectRatio: 0.75,
      ),
      ExplorePostModel(
        id: 'exp_2',
        imageAsset: 'assets/images/stories/story_2.png',
        username: 'sinta.jelajah',
        authorName: 'Sinta Wijaya',
        avatarColorValue: 0xFF00838F,
        followersCount: 4890,
        followingCount: 412,
        caption: 'Kabut pagi menyelimuti kawah Bromo sebelum matahari terbit.',
        likeCount: 615,
        category: ExploreCategory.travel,
        aspectRatio: 1.0,
      ),
      ExplorePostModel(
        id: 'exp_3',
        imageAsset: 'assets/images/stories/story_3.png',
        username: 'bagus.dev',
        authorName: 'Bagus Santoso',
        avatarColorValue: 0xFF1565C0,
        followersCount: 980,
        followingCount: 205,
        caption: 'Merapikan meja kerja minimalis dengan setup keyboard mekanikal baru.',
        likeCount: 193,
        category: ExploreCategory.teknologi,
        aspectRatio: 1.25,
      ),
      ExplorePostModel(
        id: 'exp_4',
        imageAsset: 'assets/images/stories/story_4.png',
        username: 'nadia.kanvas',
        authorName: 'Nadia Putri',
        avatarColorValue: 0xFFC2185B,
        followersCount: 3120,
        followingCount: 274,
        caption: 'Eksperimen cat air palet pastel untuk ilustrasi sampul zine.',
        likeCount: 421,
        category: ExploreCategory.seni,
        aspectRatio: 0.72,
      ),
      ExplorePostModel(
        id: 'exp_5',
        imageAsset: 'assets/images/stories/story_5.png',
        username: 'dapur.aroma',
        authorName: 'Tari Kusuma',
        avatarColorValue: 0xFFE65100,
        followersCount: 2150,
        followingCount: 190,
        caption: 'Sate maranggi dengan sambal kecap segar untuk makan siang keluarga.',
        likeCount: 334,
        category: ExploreCategory.kuliner,
        aspectRatio: 1.15,
      ),
      ExplorePostModel(
        id: 'exp_6',
        imageAsset: 'assets/images/stories/story_6.png',
        username: 'sinta.jelajah',
        authorName: 'Sinta Wijaya',
        avatarColorValue: 0xFF00838F,
        followersCount: 4890,
        followingCount: 412,
        caption: 'Perairan biru jernih di Labuan Bajo dari dek kapal kayu.',
        likeCount: 782,
        category: ExploreCategory.travel,
        aspectRatio: 0.78,
      ),
      ExplorePostModel(
        id: 'exp_7',
        imageAsset: 'assets/images/stories/story_2.png',
        username: 'bagus.dev',
        authorName: 'Bagus Santoso',
        avatarColorValue: 0xFF1565C0,
        followersCount: 980,
        followingCount: 205,
        caption: 'Uji coba animasi micro-interaction Flutter di berbagai ukuran layar.',
        likeCount: 279,
        category: ExploreCategory.teknologi,
        aspectRatio: 0.85,
      ),
      ExplorePostModel(
        id: 'exp_8',
        imageAsset: 'assets/images/stories/story_1.png',
        username: 'nadia.kanvas',
        authorName: 'Nadia Putri',
        avatarColorValue: 0xFFC2185B,
        followersCount: 3120,
        followingCount: 274,
        caption: 'Sketsa arsitektur kota tua menggunakan pena tinta hitam.',
        likeCount: 309,
        category: ExploreCategory.seni,
        aspectRatio: 1.0,
      ),
      ExplorePostModel(
        id: 'exp_9',
        imageAsset: 'assets/images/stories/story_3.png',
        username: 'raka.pratama',
        authorName: 'Raka Pratama',
        avatarColorValue: 0xFF6A1B9A,
        followersCount: 1240,
        followingCount: 318,
        caption: 'Croissant mentega renyah baru keluar dari oven pagi ini.',
        likeCount: 187,
        category: ExploreCategory.kuliner,
        aspectRatio: 0.8,
      ),
      ExplorePostModel(
        id: 'exp_10',
        imageAsset: 'assets/images/stories/story_4.png',
        username: 'dimas.jejak',
        authorName: 'Dimas Aditya',
        avatarColorValue: 0xFF2E7D32,
        followersCount: 1760,
        followingCount: 295,
        caption: 'Menyusuri jalan setapak hutan pinus Lembang di akhir pekan.',
        likeCount: 412,
        category: ExploreCategory.travel,
        aspectRatio: 1.2,
      ),
      ExplorePostModel(
        id: 'exp_11',
        imageAsset: 'assets/images/stories/story_6.png',
        username: 'fajar.kode',
        authorName: 'Fajar Nugroho',
        avatarColorValue: 0xFF283593,
        followersCount: 1510,
        followingCount: 164,
        isPrivate: true,
        caption: 'Membandingkan kecepatan build aplikasi mobile di laptop terbaru.',
        likeCount: 264,
        category: ExploreCategory.teknologi,
        aspectRatio: 0.74,
      ),
      ExplorePostModel(
        id: 'exp_12',
        imageAsset: 'assets/images/stories/story_5.png',
        username: 'galeri.senja',
        authorName: 'Larasati Dewi',
        avatarColorValue: 0xFFAD1457,
        followersCount: 2640,
        followingCount: 340,
        caption: 'Pameran keramik kontemporer karya perajin muda Yogyakarta.',
        likeCount: 518,
        category: ExploreCategory.seni,
        aspectRatio: 1.0,
      ),
    ];
  }
}
