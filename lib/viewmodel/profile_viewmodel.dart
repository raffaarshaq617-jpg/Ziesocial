import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/network.dart';
import '../model/post_model.dart';
import '../model/user_model.dart';
import 'home_viewmodel.dart';
import 'login_viewmodel.dart';

class ProfileViewModel extends ChangeNotifier {
  final ApiClient? apiClient;

  ProfileViewModel({this.apiClient});

  static const int maxNameLength = 50;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int maxAvatarBytes = 2 * 1024 * 1024; // 2 MB
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  static final RegExp _usernamePattern = RegExp(r'^[a-z0-9._]+$');

  /// Daftar username user lain (mock lokal) untuk validasi keunikan username
  static const Set<String> _mockOtherUsernames = {
    'admin',
    'ziesocial',
    'budi_santoso',
    'siti.rahma',
    'andi_01',
    'citra.dev',
  };

  /// Profil fallback lokal ketika user membuka halaman Profile tanpa login
  static final UserModel _defaultGuestProfile = UserModel(
    id: 0,
    username: 'pengguna_zie',
    email: '',
    name: 'Pengguna ZieSocial',
    avatar: '',
    bio: '',
    followersCount: 128,
    followingCount: 74,
  );

  /// Postingan mock lokal ketika user belum login / belum memiliki postingan di server
  static final List<PostModel> _mockGuestPosts = List.generate(
    6,
    (index) => PostModel(
      id: -(index + 1),
      caption: 'Momen #${index + 1}',
      image: '',
      createDate: '',
      updatedDate: '',
      likeCount: 0,
      commentCount: 0,
    ),
  );

  final Map<int, UserModel> _savedProfiles = {};
  final Map<int, Uint8List> _savedAvatarBytes = {};
  final Map<int, bool> _savedPrivateFlags = {};
  final List<PostModel> _createdPosts = [];
  bool _isSaving = false;
  String? _errorMessage;

  static String _privateStorageKey(int userId) => 'user_private_$userId';

  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  List<PostModel> get createdPosts => List.unmodifiable(_createdPosts);

  void addCreatedPost(PostModel post) {
    _createdPosts.removeWhere((p) => p.id == post.id);
    _createdPosts.insert(0, post);
    notifyListeners();
  }

  void updateCreatedPost(PostModel updated) {
    final index = _createdPosts.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      _createdPosts[index] = updated;
      notifyListeners();
    }
  }

  void removeCreatedPost(int postId) {
    final before = _createdPosts.length;
    _createdPosts.removeWhere((p) => p.id == postId);
    if (_createdPosts.length != before) {
      notifyListeners();
    }
  }

  /// Menyesuaikan jumlah mengikuti milik user saat ini ketika follow/unfollow akun lain.
  void adjustFollowingCount(
    UserModel? loggedInUser,
    int delta, {
    LoginViewModel? loginViewModel,
  }) {
    if (delta == 0) return;
    final key = loggedInUser?.id ?? 0;
    final current = currentProfile(loggedInUser);
    final nextCount = (current.followingCount + delta).clamp(0, 1 << 30);
    final updated = current.copyWith(followingCount: nextCount);
    _savedProfiles[key] = updated;
    if (loggedInUser != null && loginViewModel != null) {
      loginViewModel.updateUser(updated);
    }
    notifyListeners();
  }

  /// Memuat status akun privat tersimpan dari SharedPreferences untuk user terkait.
  Future<void> loadPrivateStatus([int userId = 0]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getBool(_privateStorageKey(userId));
      if (stored != null) {
        _savedPrivateFlags[userId] = stored;
        final existing = _savedProfiles[userId];
        if (existing != null && existing.isPrivate != stored) {
          _savedProfiles[userId] = existing.copyWith(isPrivate: stored);
        }
        notifyListeners();
      }
    } catch (_) {
      // Abaikan kegagalan I/O lokal.
    }
  }

  /// Mengubah status Akun Privat dan menyimpannya ke data user + SharedPreferences.
  Future<void> setPrivateAccount(
    UserModel? loggedInUser,
    bool isPrivate, {
    LoginViewModel? loginViewModel,
  }) async {
    final key = loggedInUser?.id ?? 0;
    final current = currentProfile(loggedInUser);
    final updated = current.copyWith(isPrivate: isPrivate);

    _savedPrivateFlags[key] = isPrivate;
    _savedProfiles[key] = updated;

    if (loggedInUser != null && loginViewModel != null) {
      loginViewModel.updateUser(updated);
    }
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_privateStorageKey(key), isPrivate);
    } catch (_) {
      // Abaikan kegagalan I/O lokal.
    }
  }

  /// Mengambil profil aktif (mengikuti user login jika ada, atau fallback lokal)
  UserModel currentProfile(UserModel? loggedInUser) {
    final key = loggedInUser?.id ?? 0;
    final cached = _savedProfiles[key];
    final privateOverride = _savedPrivateFlags[key];

    if (loggedInUser != null) {
      final base = cached ?? loggedInUser;
      if (privateOverride != null && base.isPrivate != privateOverride) {
        return base.copyWith(isPrivate: privateOverride);
      }
      return base;
    }

    final guest = cached ?? _defaultGuestProfile;
    if (privateOverride != null && guest.isPrivate != privateOverride) {
      return guest.copyWith(isPrivate: privateOverride);
    }
    return guest;
  }

  Uint8List? avatarBytesFor(UserModel? loggedInUser) {
    final key = loggedInUser?.id ?? 0;
    return _savedAvatarBytes[key];
  }

  /// URL avatar dari server jika belum diganti dengan foto lokal di memori
  String? avatarNetworkUrl(UserModel profile, {UserModel? loggedInUser}) {
    if (avatarBytesFor(loggedInUser) != null) return null;
    final raw = profile.avatar.trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final normalized = raw.replaceAll('\\', '/');
    final cleanPath =
        normalized.startsWith('/') ? normalized.substring(1) : normalized;
    return '${ApiConstants.baseStorageUrl}/$cleanPath';
  }

  /// Daftar postingan milik user saat ini
  List<PostModel> userPosts(UserModel? loggedInUser, List<PostModel> allPosts) {
    final profile = currentProfile(loggedInUser);
    if (loggedInUser != null && profile.id > 0) {
      final serverPosts = allPosts.where(
        (post) =>
            post.author?.id == profile.id &&
            !_createdPosts.any((created) => created.id == post.id),
      );
      return [..._createdPosts, ...serverPosts];
    }
    return [..._createdPosts, ..._mockGuestPosts];
  }

  /// Kumpulan username user lain (dari feed yang ada + mock lokal)
  Set<String> otherUsernames(UserModel currentUser, List<PostModel> allPosts) {
    final usernames = <String>{..._mockOtherUsernames};
    for (final post in allPosts) {
      final author = post.author;
      if (author != null && author.id != currentUser.id) {
        final uname = author.username.trim().toLowerCase();
        if (uname.isNotEmpty) {
          usernames.add(uname);
        }
      }
    }
    usernames.remove(currentUser.username.trim().toLowerCase());
    return usernames;
  }

  /// Validasi Nama: wajib diisi, maksimal 50 karakter
  static String? validateName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi.';
    }
    if (trimmed.length > maxNameLength) {
      return 'Nama maksimal $maxNameLength karakter.';
    }
    return null;
  }

  /// Validasi Username: huruf kecil, angka, titik, underscore, 3-20 karakter, dan unik.
  /// Jika username tidak diubah dari [initialUsername], tetap valid.
  static String? validateUsername(
    String? value, {
    String? initialUsername,
    required Set<String> otherUsernames,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Username wajib diisi.';
    }
    if (initialUsername != null && trimmed == initialUsername.trim()) {
      return null;
    }
    if (trimmed.length < minUsernameLength ||
        trimmed.length > maxUsernameLength) {
      return 'Username harus $minUsernameLength-$maxUsernameLength karakter.';
    }
    if (!_usernamePattern.hasMatch(trimmed)) {
      return 'Gunakan huruf kecil, angka, titik (.), atau underscore (_).';
    }
    if (otherUsernames.contains(trimmed.toLowerCase())) {
      return 'Username sudah digunakan pengguna lain.';
    }
    return null;
  }

  /// Deteksi format gambar dari magic bytes jika nama file/MIME kosong
  static String? _detectImageExtensionFromBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'jpg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }
    return null;
  }

  /// Validasi file gambar: hanya jpg/png/webp dan maksimal 2 MB
  static String? validateAvatarFile({
    required String fileName,
    String? mimeType,
    required int sizeInBytes,
    Uint8List? bytes,
  }) {
    final parts = fileName.split('.');
    final extension = parts.length > 1 ? parts.last.toLowerCase() : '';
    final normalizedMime = (mimeType ?? '').toLowerCase();
    const allowedMimes = [
      'image/jpeg',
      'image/jpg',
      'image/png',
      'image/webp',
    ];

    final isValidExtension = allowedImageExtensions.contains(extension);
    final isValidMime =
        extension.isEmpty && allowedMimes.contains(normalizedMime);
    final detectedFromBytes =
        (extension.isEmpty && normalizedMime.isEmpty && bytes != null)
            ? _detectImageExtensionFromBytes(bytes)
            : null;

    if (!isValidExtension && !isValidMime && detectedFromBytes == null) {
      return 'Format foto harus JPG, PNG, atau WEBP.';
    }
    if (sizeInBytes > maxAvatarBytes) {
      return 'Ukuran foto maksimal 2 MB.';
    }
    return null;
  }

  /// Menentukan nama file valid untuk upload ke server
  static String resolveUploadFilename({
    required String fileName,
    String? mimeType,
    Uint8List? bytes,
  }) {
    final trimmed = fileName.trim();
    final parts = trimmed.split('.');
    final ext = parts.length > 1 ? parts.last.toLowerCase() : '';
    if (allowedImageExtensions.contains(ext) && trimmed.isNotEmpty) {
      return trimmed;
    }
    final normalizedMime = (mimeType ?? '').toLowerCase();
    if (normalizedMime == 'image/png') return 'avatar.png';
    if (normalizedMime == 'image/webp') return 'avatar.webp';
    if (bytes != null) {
      final detected = _detectImageExtensionFromBytes(bytes);
      if (detected != null) return 'avatar.$detected';
    }
    return 'avatar.jpg';
  }

  /// Simpan perubahan profil (upload ke server jika login & ApiClient tersedia)
  Future<bool> saveProfile({
    required String name,
    required String username,
    Uint8List? newAvatarBytes,
    String? avatarFilename,
    LoginViewModel? loginViewModel,
    HomeViewModel? homeViewModel,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loggedInUser = loginViewModel?.user;
      final current = currentProfile(loggedInUser);
      final trimmedName = name.trim();
      final trimmedUsername = username.trim();

      var updated = current.copyWith(
        name: trimmedName,
        username: trimmedUsername,
      );

      // Jika user login ke server dan ApiClient tersedia, simpan permanen ke server
      if (loggedInUser != null && loggedInUser.id > 0 && apiClient != null) {
        final Map<String, dynamic> response;
        if (newAvatarBytes != null) {
          response = await apiClient!.upload(
            ApiConstants.updateProfile,
            fileBytes: newAvatarBytes,
            filename: avatarFilename ?? 'avatar.jpg',
            fieldName: 'avatar',
            fields: {
              'user_id': loggedInUser.id.toString(),
              'name': trimmedName,
              'username': trimmedUsername,
            },
          );
        } else {
          response = await apiClient!.post(
            ApiConstants.updateProfile,
            body: {
              'user_id': loggedInUser.id,
              'name': trimmedName,
              'username': trimmedUsername,
            },
          );
        }

        final userMap = response['user'];
        if (userMap is Map) {
          final serverUser = UserModel.fromJson(
            Map<String, dynamic>.from(userMap),
          );
          updated = current.copyWith(
            name: serverUser.name,
            username: serverUser.username,
            avatar: serverUser.avatar,
          );
        }
      }

      final key = loggedInUser?.id ?? 0;
      _savedProfiles[key] = updated;
      if (newAvatarBytes != null) {
        _savedAvatarBytes[key] = newAvatarBytes;
      }

      if (loggedInUser != null && loginViewModel != null) {
        loginViewModel.updateUser(updated);
      }
      if (homeViewModel != null && updated.id > 0) {
        homeViewModel.updateAuthorProfile(
          userId: updated.id,
          name: updated.name,
          username: updated.username,
          avatar: updated.avatar,
        );
      }

      return true;
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
