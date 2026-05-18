import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api.dart';

class AuthContext extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _isAuthenticated = false;
  bool _isLoading = true;

  AuthContext() {
    _loadStoredAuth();
  }

  Map<String, dynamic>? get user => _user;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  Future<void> _loadStoredAuth() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      if (token != null && token.isNotEmpty) {
        // Optionally verify token or fetch user profile
        final res = await Api.get('/api/auth/profile'); // Adjust endpoint as needed
        if (res != null && res['success'] == true) {
          _user = res['data'];
          _isAuthenticated = true;
        } else {
          // Token might be expired
          await logout();
        }
      }
    } catch (e) {
      debugPrint("Load auth error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login(String token, Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("token", token);
    _user = userData;
    _isAuthenticated = true;
    notifyListeners();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("token");
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  void updateUser(Map<String, dynamic> userData) {
    _user = userData;
    notifyListeners();
  }

  Future<void> syncUser([Map<String, dynamic>? userData]) async {
    if (userData != null) {
      _user = userData;
      notifyListeners();
    } else {
      await _loadStoredAuth();
    }
  }
}
