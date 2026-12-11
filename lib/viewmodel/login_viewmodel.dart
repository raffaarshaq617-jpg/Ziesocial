import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/network.dart';
import '../model/user_model.dart';

class LoginViewModel extends ChangeNotifier {
  static const String sessionStorageKey = 'auth_user_session';

  final ApiClient _apiClient;

  LoginViewModel(this._apiClient);

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _user;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get user => _user;

  /// Memuat sesi login tersimpan dari SharedPreferences saat Splash.
  Future<bool> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(sessionStorageKey);
      if (raw == null || raw.trim().isEmpty) {
        return false;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _user = UserModel.fromJson(Map<String, dynamic>.from(decoded));
        notifyListeners();
        return true;
      }
    } catch (_) {
      // Abaikan jika data sesi rusak atau storage belum siap.
    }
    return false;
  }

  Future<void> _persistSession(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(sessionStorageKey, jsonEncode(user.toJson()));
    } catch (_) {
      // Abaikan kegagalan I/O lokal.
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.login,
        body: {'email': email, 'password': password},
      );

      final userMap = response['user'];
      if (userMap is Map) {
        _user = UserModel.fromJson(Map<String, dynamic>.from(userMap));
        await _persistSession(_user!);
      }

      return true;
    } catch (e) {
      _errorMessage = ApiClient.formatError(e);

      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateUser(UserModel updatedUser) {
    _user = updatedUser;
    _persistSession(updatedUser);
    notifyListeners();
  }

  Future<void> logout() async {
    _user = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(sessionStorageKey);
    } catch (_) {
      // Abaikan kegagalan I/O lokal.
    }
  }
}
