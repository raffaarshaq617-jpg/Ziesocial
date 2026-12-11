import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/network.dart';

class RegisterViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  RegisterViewModel(this._apiClient);

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;

    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.register,
        body: {
          'name': name,
          'username': username,
          'email': email,
          'password': password,
        },
      );

      _successMessage = response['message']?.toString() ?? 'Registrasi berhasil.';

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