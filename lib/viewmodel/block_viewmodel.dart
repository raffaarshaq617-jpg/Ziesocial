import 'package:flutter/foundation.dart';

import '../model/blocked_account_model.dart';
import '../model/user_model.dart';

/// State management lokal untuk fitur Blokir Akun.
class BlockViewModel extends ChangeNotifier {
  final List<BlockedAccount> _blockedAccounts = [];

  List<BlockedAccount> get blockedAccounts =>
      List.unmodifiable(_blockedAccounts);

  bool isBlocked({int? userId, String? username}) {
    final normalizedUsername = (username ?? '').trim().toLowerCase();
    return _blockedAccounts.any((item) {
      if (normalizedUsername.isNotEmpty &&
          item.username.trim().toLowerCase() == normalizedUsername) {
        return true;
      }
      if (userId != null && userId > 0 && item.id == userId) {
        return true;
      }
      return false;
    });
  }

  /// Memastikan akun sendiri tidak dapat diblokir.
  bool isSelfAccount({
    int? targetId,
    String? targetUsername,
    UserModel? currentUser,
  }) {
    if (currentUser == null) return false;
    if (targetId != null && currentUser.id > 0 && targetId == currentUser.id) {
      return true;
    }
    final normalizedTarget = (targetUsername ?? '').trim().toLowerCase();
    final normalizedSelf = currentUser.username.trim().toLowerCase();
    if (normalizedTarget.isNotEmpty &&
        normalizedSelf.isNotEmpty &&
        normalizedTarget == normalizedSelf) {
      return true;
    }
    return false;
  }

  /// Memblokir akun orang lain. Mengembalikan false jika mencoba memblokir diri sendiri.
  bool blockAccount({
    required int id,
    required String name,
    required String username,
    String? avatarInitials,
    int avatarColorValue = 0xFF006A6A,
    UserModel? currentUser,
  }) {
    if (isSelfAccount(
      targetId: id,
      targetUsername: username,
      currentUser: currentUser,
    )) {
      return false;
    }

    if (isBlocked(userId: id, username: username)) {
      return true;
    }

    final cleanName = name.trim().isNotEmpty ? name.trim() : username.trim();
    final parts = cleanName.split(RegExp(r'\s+'));
    final initials = (avatarInitials != null && avatarInitials.trim().isNotEmpty)
        ? avatarInitials.trim().toUpperCase()
        : (parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : (cleanName.isNotEmpty ? cleanName[0].toUpperCase() : 'U'));

    _blockedAccounts.insert(
      0,
      BlockedAccount(
        id: id,
        name: cleanName,
        username: username.trim(),
        avatarInitials: initials,
        avatarColorValue: avatarColorValue,
        blockedAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  void unblockAccount(String username) {
    final normalized = username.trim().toLowerCase();
    final before = _blockedAccounts.length;
    _blockedAccounts.removeWhere(
      (item) => item.username.trim().toLowerCase() == normalized,
    );
    if (_blockedAccounts.length != before) {
      notifyListeners();
    }
  }
}
