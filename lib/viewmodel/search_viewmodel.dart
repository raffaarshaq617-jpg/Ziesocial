import 'dart:async';

import 'package:flutter/foundation.dart';

import '../model/post_model.dart';
import '../model/search_model.dart';

class SearchViewModel extends ChangeNotifier {
  static const Duration debounceDuration = Duration(milliseconds: 300);

  final List<SearchAccount> _allAccounts = _createMockAccounts();
  late final List<SearchPostItem> _allPosts = _buildMockPosts(_allAccounts);

  final List<String> _history = [
    'Bandung',
    'raka',
    'desain UI',
  ];

  Timer? _debounceTimer;
  String _rawQuery = '';
  String _activeQuery = '';
  bool _isDebouncing = false;

  List<SearchAccount> _accountResults = [];
  List<SearchPostItem> _postResults = [];

  String get rawQuery => _rawQuery;
  String get activeQuery => _activeQuery;
  bool get hasQuery => _rawQuery.trim().isNotEmpty;
  bool get isDebouncing => _isDebouncing;
  List<String> get history => List.unmodifiable(_history);
  List<SearchAccount> get accountResults => List.unmodifiable(_accountResults);
  List<SearchPostItem> get postResults => List.unmodifiable(_postResults);

  /// Pencarian real-time saat mengetik dengan debounce 300 ms
  void onQueryChanged(String value) {
    _rawQuery = value;
    _debounceTimer?.cancel();

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _activeQuery = '';
      _isDebouncing = false;
      _accountResults = [];
      _postResults = [];
      notifyListeners();
      return;
    }

    _isDebouncing = true;
    notifyListeners();

    _debounceTimer = Timer(debounceDuration, () {
      _activeQuery = trimmed;
      _isDebouncing = false;
      _filterResults(_activeQuery);
      notifyListeners();
    });
  }

  /// Jalankan pencarian langsung dan simpan ke riwayat (saat submit / pilih riwayat)
  void submitSearch(String value) {
    _debounceTimer?.cancel();
    _rawQuery = value;
    final trimmed = value.trim();
    _isDebouncing = false;

    if (trimmed.isEmpty) {
      _activeQuery = '';
      _accountResults = [];
      _postResults = [];
      notifyListeners();
      return;
    }

    _activeQuery = trimmed;
    _filterResults(trimmed);
    _insertHistory(trimmed);
    notifyListeners();
  }

  void addToHistory(String term) {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return;
    _insertHistory(trimmed);
    notifyListeners();
  }

  void removeHistoryItem(String term) {
    _history.remove(term);
    notifyListeners();
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
  }

  void clearQuery() {
    _debounceTimer?.cancel();
    _rawQuery = '';
    _activeQuery = '';
    _isDebouncing = false;
    _accountResults = [];
    _postResults = [];
    notifyListeners();
  }

  void _insertHistory(String term) {
    _history.removeWhere((item) => item.toLowerCase() == term.toLowerCase());
    _history.insert(0, term);
    if (_history.length > 10) {
      _history.removeRange(10, _history.length);
    }
  }

  void _filterResults(String query) {
    final lowerQuery = query.toLowerCase();

    _accountResults = _allAccounts.where((account) {
      return account.name.toLowerCase().contains(lowerQuery) ||
          account.username.toLowerCase().contains(lowerQuery);
    }).toList();

    _postResults = _allPosts.where((post) {
      return post.caption.toLowerCase().contains(lowerQuery) ||
          post.authorName.toLowerCase().contains(lowerQuery) ||
          post.authorUsername.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  static List<SearchAccount> _createMockAccounts() {
    List<PostModel> buildPosts(int accountId, List<String> captions) {
      return List.generate(
        captions.length,
        (index) => PostModel(
          id: accountId * 100 + index + 1,
          caption: captions[index],
          image: '',
          createDate: '',
          updatedDate: '',
          likeCount: 12 + index * 3,
          commentCount: 2 + index,
        ),
      );
    }

    return [
      SearchAccount(
        id: 101,
        name: 'Raka Pratama',
        username: 'raka.pratama',
        avatarInitials: 'RP',
        avatarColorValue: 0xFF6750A4,
        followersCount: 1240,
        followingCount: 315,
        posts: buildPosts(101, [
          'Pagi yang cerah di Dago atas Bandung',
          'Kopi tubruk sebelum mulai jalan santai',
          'Jalan Braga di akhir pekan selalu ramai',
          'Mencoba lensa 35mm untuk street photography',
          'Senja di balik bukit Lembang',
          'Catatan perjalanan bulan ini',
        ]),
      ),
      SearchAccount(
        id: 102,
        name: 'Siti Rahma',
        username: 'siti.rahma',
        avatarInitials: 'SR',
        avatarColorValue: 0xFF006A6A,
        followersCount: 890,
        followingCount: 210,
        isPrivate: true,
        posts: buildPosts(102, [
          'Eksplorasi desain UI aplikasi sosial media dengan Material 3',
          'Palet warna hangat untuk tampilan profil',
          'Sketsa wireframe halaman beranda',
        ]),
      ),
      SearchAccount(
        id: 103,
        name: 'Dimas Aditya',
        username: 'dimas.aditya',
        avatarInitials: 'DA',
        avatarColorValue: 0xFF984061,
        followersCount: 540,
        followingCount: 410,
        posts: buildPosts(103, [
          'Kumpul komunitas fotografi Bandung sore ini',
          'Berbagi tips komposisi foto untuk pemula',
          'Suasana kafe dekat alun-alun',
        ]),
      ),
      SearchAccount(
        id: 104,
        name: 'Nadia Putri',
        username: 'nadia.putri',
        avatarInitials: 'NP',
        avatarColorValue: 0xFF3F5F90,
        followersCount: 2150,
        followingCount: 185,
        posts: buildPosts(104, [
          'Resep matcha latte rumahan yang lembut',
          'Akhir pekan baca buku di taman kota',
          'Rekomendasi tempat kerja remote yang nyaman',
        ]),
      ),
      SearchAccount(
        id: 105,
        name: 'Bagas Saputra',
        username: 'bagas_dev',
        avatarInitials: 'BS',
        avatarColorValue: 0xFF5D5F2E,
        followersCount: 675,
        followingCount: 198,
        isPrivate: true,
        posts: buildPosts(105, [
          'Belajar animasi dan state management Flutter',
          'Setup meja kerja minimalis untuk coding',
        ]),
      ),
      SearchAccount(
        id: 106,
        name: 'Citra Lestari',
        username: 'citra.dev',
        avatarInitials: 'CL',
        avatarColorValue: 0xFF7D5260,
        followersCount: 1430,
        followingCount: 290,
        posts: buildPosts(106, [
          'Diskusi desain UI dan pengalaman pengguna',
          'Workshop pengembangan aplikasi mobile',
          'Catatan rilis fitur baru minggu ini',
        ]),
      ),
    ];
  }

  static List<SearchPostItem> _buildMockPosts(List<SearchAccount> accounts) {
    const timeLabels = [
      '15 menit lalu',
      '1 jam lalu',
      '3 jam lalu',
      'Kemarin',
      '2 hari lalu',
      '4 hari lalu',
    ];
    const cardColors = [
      0xFFEDE7F6,
      0xFFE0F2F1,
      0xFFFCE4EC,
      0xFFE3F2FD,
      0xFFF1F8E9,
      0xFFFFF3E0,
    ];

    final result = <SearchPostItem>[];
    var counter = 0;

    for (final account in accounts) {
      for (final post in account.posts) {
        result.add(
          SearchPostItem(
            id: post.id,
            accountId: account.id,
            authorName: account.name,
            authorUsername: account.username,
            avatarInitials: account.avatarInitials,
            avatarColorValue: account.avatarColorValue,
            caption: post.caption,
            timeLabel: timeLabels[counter % timeLabels.length],
            cardColorValue: cardColors[counter % cardColors.length],
          ),
        );
        counter++;
      }
    }

    return result;
  }

  /// Mencari akun contoh berdasarkan username (case-insensitive) untuk profil orang lain.
  SearchAccount? findAccountByUsername(String username) {
    final normalized = username.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final account in _allAccounts) {
      if (account.username.toLowerCase() == normalized) {
        return account;
      }
    }
    return null;
  }

  /// Mencari akun contoh berdasarkan ID.
  SearchAccount? findAccountById(int id) {
    for (final account in _allAccounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  /// Mengubah status follow / permintaan mengikuti untuk akun orang lain.
  void toggleFollowAccount(int accountId) {
    final index = _allAccounts.indexWhere((a) => a.id == accountId);
    if (index == -1) return;

    final current = _allAccounts[index];
    late final SearchAccount updated;
    if (current.isPrivate) {
      if (current.isFollowing) {
        updated = current.copyWith(
          isFollowing: false,
          followersCount:
              current.followersCount > 0 ? current.followersCount - 1 : 0,
        );
      } else {
        updated = current.copyWith(
          isFollowRequested: !current.isFollowRequested,
        );
      }
    } else {
      final nextFollow = !current.isFollowing;
      updated = current.copyWith(
        isFollowing: nextFollow,
        followersCount: nextFollow
            ? current.followersCount + 1
            : (current.followersCount > 0 ? current.followersCount - 1 : 0),
      );
    }

    _allAccounts[index] = updated;
    if (_activeQuery.isNotEmpty) {
      _filterResults(_activeQuery);
    }
    notifyListeners();
  }
}
