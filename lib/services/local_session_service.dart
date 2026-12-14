import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

/// Persists authentication token, session state, and user profile locally
/// via [SharedPreferences] for session persistence and offline access.
class LocalSessionService {
  static final LocalSessionService _instance = LocalSessionService._internal();
  factory LocalSessionService() => _instance;
  LocalSessionService._internal();

  static const String _keyIsLoggedIn = 'kaamhub_is_logged_in';
  static const String _keyAuthToken = 'kaamhub_auth_token';
  static const String _keyUserProfile = 'kaamhub_user_profile';
  static const String _keyLocalAccounts = 'kaamhub_local_accounts';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Saves authenticated session token and full user profile locally.
  Future<void> saveSession({
    required UserModel user,
    required String token,
  }) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyAuthToken, token);
    await prefs.setString(_keyUserProfile, jsonEncode(user.toMap()));
  }

  /// Updates only the locally cached user profile (e.g. after name/photo/verification update).
  Future<void> updateCachedUser(UserModel user) async {
    final prefs = await _prefs;
    await prefs.setString(_keyUserProfile, jsonEncode(user.toMap()));
  }

  /// Returns true if an active authenticated session is persisted locally.
  Future<bool> isLoggedIn() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  /// Returns the persisted authentication token, or null if not logged in.
  Future<String?> getSavedToken() async {
    final prefs = await _prefs;
    return prefs.getString(_keyAuthToken);
  }

  /// Returns the cached [UserModel] for offline access & session restoration.
  Future<UserModel?> getSavedUser() async {
    final prefs = await _prefs;
    final loggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    final rawJson = prefs.getString(_keyUserProfile);
    if (!loggedIn || rawJson == null || rawJson.isEmpty) return null;

    try {
      final map = jsonDecode(rawJson) as Map<String, dynamic>;
      final uid = (map['uid'] as String?) ?? '';
      if (uid.isEmpty) return null;
      return UserModel.fromMap(map, uid: uid);
    } catch (_) {
      return null;
    }
  }

  /// Clears all persisted authentication token & user session data on logout.
  Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyAuthToken);
    await prefs.remove(_keyUserProfile);
  }

  // ── Local Offline Account Store (used only when Firebase is not yet linked) ──

  Future<Map<String, Map<String, dynamic>>> _loadLocalAccounts() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_keyLocalAccounts);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveLocalAccounts(
    Map<String, Map<String, dynamic>> accounts,
  ) async {
    final prefs = await _prefs;
    await prefs.setString(_keyLocalAccounts, jsonEncode(accounts));
  }

  Future<bool> hasLocalAccount(String email) async {
    final accounts = await _loadLocalAccounts();
    return accounts.containsKey(email.trim().toLowerCase());
  }

  Future<void> saveLocalAccount({
    required UserModel user,
    required String password,
  }) async {
    final email = (user.email ?? '').trim().toLowerCase();
    if (email.isEmpty) return;
    final accounts = await _loadLocalAccounts();
    accounts[email] = {
      'password': password,
      'user': user.toMap(),
    };
    await _saveLocalAccounts(accounts);
  }

  Future<UserModel?> authenticateLocalAccount({
    required String email,
    required String password,
  }) async {
    final accounts = await _loadLocalAccounts();
    final record = accounts[email.trim().toLowerCase()];
    if (record == null) return null;
    if (record['password'] != password) return null;
    final userMap = Map<String, dynamic>.from(record['user'] as Map);
    return UserModel.fromMap(userMap, uid: (userMap['uid'] as String?) ?? '');
  }

  Future<bool> markLocalEmailVerified(String email) async {
    final key = email.trim().toLowerCase();
    final accounts = await _loadLocalAccounts();
    final record = accounts[key];
    if (record == null) return false;
    final userMap = Map<String, dynamic>.from(record['user'] as Map);
    userMap['emailVerified'] = true;
    record['user'] = userMap;
    accounts[key] = record;
    await _saveLocalAccounts(accounts);
    final updated = UserModel.fromMap(
      userMap,
      uid: (userMap['uid'] as String?) ?? '',
    );
    await updateCachedUser(updated);
    return true;
  }
}
