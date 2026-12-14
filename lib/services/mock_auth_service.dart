import 'dart:async';

import '../core/errors/app_exception.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';
import 'auth_service.dart';

/// In-memory implementation of [AuthService] for development, testing,
/// and live browser execution prior to linking production Firebase credentials.
class MockAuthService implements AuthService {
  // Singleton pattern for persistent session across screens
  static final MockAuthService _instance = MockAuthService._internal();
  factory MockAuthService() => _instance;

  final StreamController<UserModel?> _authStateController =
      StreamController<UserModel?>.broadcast();

  UserModel? _currentUser;

  final Map<String, UserModel> _usersDb = {};
  final Map<String, String> _emailPasswords = {};
  bool verificationEmailSent = false;
  bool passwordResetEmailSent = false;

  MockAuthService._internal();

  @override
  Stream<UserModel?> get authStateChanges => _authStateController.stream;

  @override
  UserModel? get currentUser => _currentUser;

  @override
  Future<UserModel?> restorePersistedSession() async => _currentUser;

  @override
  Future<UserModel> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    UserRole initialRole = UserRole.customer,
  }) async {
    final key = email.trim().toLowerCase();
    if (fullName.trim().isEmpty) {
      throw const AuthException('Please enter your full name.');
    }
    if (!key.contains('@')) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters long.');
    }
    if (initialRole == UserRole.admin) {
      throw const PermissionDeniedException(
        'Admin accounts cannot be self-registered.',
      );
    }
    if (_emailPasswords.containsKey(key)) {
      throw const AuthException('This email is already registered.');
    }

    final user = UserModel(
      uid: 'mock_${DateTime.now().millisecondsSinceEpoch}',
      name: fullName.trim(),
      email: key,
      role: initialRole,
      createdAt: DateTime.now(),
      emailVerified: false,
    );
    _emailPasswords[key] = password;
    _usersDb[key] = user;
    verificationEmailSent = true;
    _currentUser = user;
    _authStateController.add(user);
    return user;
  }

  @override
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    final savedPass = _emailPasswords[key];
    if (savedPass == null || savedPass != password) {
      throw const AuthException('Incorrect email or password.');
    }
    final user = _usersDb[key]!;
    _currentUser = user;
    _authStateController.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final key = email.trim().toLowerCase();
    if (!key.contains('@')) {
      throw const AuthException('Please enter a valid email address.');
    }
    passwordResetEmailSent = true;
  }

  @override
  Future<void> sendEmailVerification() async {
    verificationEmailSent = true;
  }

  @override
  Future<bool> reloadEmailVerificationStatus() async {
    if (_currentUser == null) return false;
    final updated = _currentUser!.copyWith(emailVerified: true);
    _currentUser = updated;
    if (updated.email != null) {
      _usersDb[updated.email!] = updated;
    }
    _authStateController.add(updated);
    return true;
  }

  @override
  Future<void> sendOtp({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
  }) async {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.length < 10) {
      onError('Please enter a valid Pakistani mobile number.');
      return;
    }

    final verificationId =
        'mock_verif_${DateTime.now().millisecondsSinceEpoch}';
    onCodeSent(verificationId);
  }

  @override
  Future<UserModel> verifyOtpAndSignIn({
    required String verificationId,
    required String smsCode,
    String? defaultName,
    UserRole initialRole = UserRole.customer,
  }) async {
    if (smsCode != '123456' && smsCode != '000000') {
      throw const AuthException('Invalid OTP code. Use 123456 for testing.');
    }

    if (initialRole == UserRole.admin) {
      throw const PermissionDeniedException(
        'Admin accounts cannot be self-registered. Contact platform safety.',
      );
    }

    final user = UserModel(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: defaultName?.trim().isNotEmpty == true
          ? defaultName!.trim()
          : 'Verified User',
      phoneNumber: '+92 300 5554433',
      role: initialRole,
      createdAt: DateTime.now(),
    );

    _currentUser = user;
    _authStateController.add(_currentUser);
    return user;
  }

  /// Quick sign-in helper for development, role previews, and automated tests.
  Future<void> signInWithDemoAccount(UserRole role) async {
    final user = UserModel(
      uid: 'demo_${role.name}_1',
      name: role == UserRole.worker
          ? 'Rashid Ali'
          : (role == UserRole.admin ? 'Admin (Asif)' : 'Ahmed Raza'),
      email: role == UserRole.admin
          ? 'asifhavelilakha@gmail.com'
          : '${role.name}@kaamhub.pk',
      phoneNumber: '+92 300 1234567',
      role: role,
      createdAt: DateTime.now(),
      emailVerified: true,
    );
    _currentUser = user;
    _usersDb[user.uid] = user;
    _authStateController.add(user);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authStateController.add(null);
  }

  @override
  Future<UserModel> updateUserProfile({String? name, String? photoUrl}) async {
    final current = _currentUser;
    if (current == null) throw const AuthException('No user is signed in.');
    final updated = current.copyWith(
      name: name?.trim().isNotEmpty == true ? name!.trim() : current.name,
      photoUrl: photoUrl ?? current.photoUrl,
    );
    _currentUser = updated;
    _usersDb[updated.uid] = updated;
    _authStateController.add(updated);
    return updated;
  }

  @override
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      return _usersDb.values.firstWhere((u) => u.uid == uid);
    } catch (_) {
      return _currentUser;
    }
  }
}
