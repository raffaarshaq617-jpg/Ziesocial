import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/network.dart';

class FollowViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  FollowViewModel(this._apiClient);

  final Set<int> _loadingUserIds = {};
  String? _errorMessage;

  bool isUserLoading(int userId) => _loadingUserIds.contains(userId);
  String? get errorMessage => _errorMessage;

  /// Toggle follow dengan pembaruan instan (optimistic update) dan proteksi ketukan ganda
  Future<bool?> toggleFollow({
    required int followerId,
    required int targetUserId,
    required bool currentStatus,
    required void Function(bool newStatus) onOptimisticUpdate,
    required void Function(String error) onError,
  }) async {
    // Cegah ketukan ganda: abaikan jika request untuk user yang sama masih berjalan
    if (_loadingUserIds.contains(targetUserId)) return null;

    if (followerId == targetUserId) {
      onError('Tidak dapat mengikuti akun sendiri.');
      return null;
    }

    _loadingUserIds.add(targetUserId);
    _errorMessage = null;
    notifyListeners();

    // Optimistic update: langsung ubah status seketika
    final bool optimisticNewStatus = !currentStatus;
    onOptimisticUpdate(optimisticNewStatus);

    try {
      final response = await _apiClient.post(
        ApiConstants.toggleFollow,
        body: {
          'follower_id': followerId,
          'following_id': targetUserId,
        },
      );

      final bool serverStatus = response['is_following'] == true;
      if (serverStatus != optimisticNewStatus) {
        onOptimisticUpdate(serverStatus);
      }

      return serverStatus;
    } catch (e) {
      // Rollback ke status semula jika request gagal
      onOptimisticUpdate(currentStatus);
      final msg = ApiClient.formatError(e);
      _errorMessage = msg;
      onError(msg);
      return null;
    } finally {
      _loadingUserIds.remove(targetUserId);
      notifyListeners();
    }
  }
}
