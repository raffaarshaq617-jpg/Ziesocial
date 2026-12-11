import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/network.dart';

class HapusPostinganViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  HapusPostinganViewModel(this._apiClient);

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get error => _errorMessage;

  /// Menghapus postingan berdasarkan ID
  Future<bool> deletePost({
    required int postId,
    required int userId,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.deletePost,
        body: {
          'post_id': postId,
          'user_id': userId,
        },
      );

      if (response['success'] == true) {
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
