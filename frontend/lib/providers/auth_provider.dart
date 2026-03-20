import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  String? _userId;
  String? _userName;
  String? _role;
  String? _eventId;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _error;

  // ── Getters ──
  String? get userId => _userId;
  String? get userName => _userName;
  String? get role => _role;
  String? get eventId => _eventId;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  String? get error => _error;

  bool get isAuthenticated => _userId != null;
  bool get isGuest => _role == 'guest';
  bool get isHost => _role == 'host';
  bool get isAdmin => _role == 'admin';

  // ── Initialize from saved session ──
  Future<void> init() async {
    _isInitializing = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString('user_id');
    if (savedId != null) {
      _userId = savedId;
      _userName = prefs.getString('user_name');
      _role = prefs.getString('user_role');
      _eventId = prefs.getString('event_id');
    }
    _isInitializing = false;
    notifyListeners();
  }

  // ── Login by phone ──
  Future<bool> login({required String phone}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await _api.loginUser(phone: phone);
      await _saveSession(user);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Register new user ──
  Future<bool> register({
    required String name,
    required String phone,
    required String role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await _api.createUser(
        name: name,
        phone: phone,
        role: role,
      );
      await _saveSession(user);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Set event after selection or creation ──
  Future<void> setEventId(String eventId) async {
    _eventId = eventId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('event_id', eventId);
    notifyListeners();
  }

  // ── Set user directly (e.g. from onboarding) ──
  Future<void> setUser({
    required String userId,
    required String userName,
    required String role,
    String? eventId,
  }) async {
    final user = User(id: userId, name: userName, phone: '', role: role);
    await _saveSession(user);
    if (eventId != null) {
      _eventId = eventId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('event_id', eventId);
    }
    notifyListeners();
  }

  // ── Save session to SharedPreferences ──
  Future<void> _saveSession(User user) async {
    _userId = user.id;
    _userName = user.name;
    _role = user.role;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', user.id);
    await prefs.setString('user_name', user.name);
    await prefs.setString('user_role', user.role);
  }

  // ── Logout ──
  Future<void> logout() async {
    _userId = null;
    _userName = null;
    _role = null;
    _eventId = null;
    _error = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_role');
    await prefs.remove('event_id');
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
