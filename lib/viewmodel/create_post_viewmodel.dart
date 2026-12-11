import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/constants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/user_model.dart';

class CreatePostViewModel extends ChangeNotifier {
  static const int maxImageBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  final ApiClient _apiClient;
  int _nextLocalId = -5000;

  CreatePostViewModel(this._apiClient);

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  PostModel? _lastCreatedPost;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  PostModel? get lastCreatedPost => _lastCreatedPost;

  static String? _detectExtensionFromBytes(Uint8List bytes) {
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

  static String? validateImageFile({
    required String fileName,
    String? mimeType,
    required Uint8List bytes,
  }) {
    if (bytes.isEmpty) {
      return 'File gambar kosong atau tidak dapat dibaca.';
    }
    if (bytes.length > maxImageBytes) {
      return 'Ukuran gambar maksimal 5 MB.';
    }

    String ext = '';
    if (fileName.contains('.')) {
      ext = fileName.split('.').last.toLowerCase();
    }
    if (ext.isEmpty && mimeType != null && mimeType.contains('/')) {
      ext = mimeType.split('/').last.toLowerCase();
    }
    if (!allowedExtensions.contains(ext)) {
      ext = _detectExtensionFromBytes(bytes) ?? ext;
    }

    if (!allowedExtensions.contains(ext)) {
      return 'Format gambar harus JPG, PNG, atau WEBP.';
    }

    return null;
  }

  Future<bool> createPost({
    required UserModel authorProfile,
    required Uint8List imageBytes,
    String imagePath = '',
    String? filename,
    String caption = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _lastCreatedPost = null;
    notifyListeners();

    final trimmedCaption = caption.trim();
    final nowIso = DateTime.now().toIso8601String();
    int createdId = _nextLocalId--;
    String createdImage = '';

    try {
      if (authorProfile.id > 0) {
        try {
          final response = await _apiClient.upload(
            ApiConstants.createPost,
            filePath: null,
            fileBytes: imageBytes,
            filename: filename ?? 'post.jpg',
            fieldName: 'image',
            fields: {
              'user_id': authorProfile.id.toString(),
              'caption': trimmedCaption,
            },
          );

          final msg = response['message']?.toString();
          if (msg != null && msg.isNotEmpty) {
            _successMessage = msg;
          }

          final data = response['data'];
          if (data is Map) {
            final parsedId = int.tryParse(data['id']?.toString() ?? '');
            if (parsedId != null && parsedId > 0) {
              createdId = parsedId;
            }
            createdImage = data['image']?.toString() ?? '';
          }
        } catch (_) {
          // Mode lokal/offline: lanjutkan simpan postingan secara lokal agar tetap muncul di Profil.
        }
      }

      _lastCreatedPost = PostModel(
        id: createdId,
        caption: trimmedCaption,
        image: createdImage,
        createDate: nowIso,
        updatedDate: nowIso,
        author: PostAuthor(
          id: authorProfile.id,
          username: authorProfile.username,
          name: authorProfile.name,
          avatar: authorProfile.avatar,
        ),
        likeCount: 0,
        commentCount: 0,
        localImageBytes: imageBytes,
      );

      _successMessage ??= 'Postingan berhasil dibuat.';
      return true;
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
