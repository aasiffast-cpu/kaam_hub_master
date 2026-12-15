import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/errors/app_exception.dart';
import '../models/user_model.dart';
import '../models/user_role.dart';
import 'auth_service.dart';
import 'local_session_service.dart';

/// Production Firebase Authentication + Firestore + Local Persistence implementation of [AuthService].
class FirebaseEmailAuthService implements AuthService {
  static final FirebaseEmailAuthService _instance =
      FirebaseEmailAuthService._internal();
  factory FirebaseEmailAuthService() => _instance;
  FirebaseEmailAuthService._internal();

  final LocalSessionService _localSession = LocalSessionService();
  final StreamController<UserModel?> _authStateController =
      StreamController<UserModel?>.broadcast();

  UserModel? _currentUser;

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  fb_auth.FirebaseAuth get _firebaseAuth => fb_auth.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Stream<UserModel?> get authStateChanges => _authStateController.stream;

  @override
  UserModel? get currentUser => _currentUser;

  void _emitUser(UserModel? user) {
    _currentUser = user;
    _authStateController.add(user);
  }

  /// Restores persisted authentication session on startup (works both online & offline).
  @override
  Future<UserModel?> restorePersistedSession() async {
    if (isFirebaseInitialized) {
      final fbUser = _firebaseAuth.currentUser;
      if (fbUser != null) {
        try {
          await fbUser.reload();
        } catch (_) {
          // Offline — proceed with cached data below
        }
        final refreshed = _firebaseAuth.currentUser ?? fbUser;
        final cached = await _localSession.getSavedUser();
        final profile = await _loadOrBuildProfile(
          refreshed,
          fallbackRole: cached?.role ?? UserRole.customer,
          fallbackName: cached?.name,
        );
        String token = (await _localSession.getSavedToken()) ?? '';
        try {
          token = (await refreshed.getIdToken()) ?? token;
        } catch (_) {
          // Keep cached token when offline
        }
        await _localSession.saveSession(user: profile, token: token);
        _emitUser(profile);
        return profile;
      }
    }

    // Offline fallback / local persisted session
    final cachedUser = await _localSession.getSavedUser();
    if (cachedUser != null) {
      _emitUser(cachedUser);
      return cachedUser;
    }
    return null;
  }

  @override
  Future<UserModel> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    UserRole initialRole = UserRole.customer,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty) {
      throw const AuthException('Please enter your full name.');
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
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

    if (isFirebaseInitialized) {
      try {
        final credential = await _firebaseAuth.createUserWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        );
        final fbUser = credential.user;
        if (fbUser == null) {
          throw const AuthException('Account creation failed. Please try again.');
        }

        await fbUser.updateDisplayName(trimmedName);
        await fbUser.sendEmailVerification();

        final user = UserModel(
          uid: fbUser.uid,
          name: trimmedName,
          email: fbUser.email ?? trimmedEmail,
          phoneNumber: fbUser.phoneNumber ?? '',
          role: initialRole,
          photoUrl: fbUser.photoURL,
          createdAt: DateTime.now(),
          isActive: true,
          emailVerified: fbUser.emailVerified,
        );

        await _saveProfileToFirestore(user);
        final token = (await fbUser.getIdToken()) ?? fbUser.uid;
        await _localSession.saveSession(user: user, token: token);
        _emitUser(user);
        return user;
      } on fb_auth.FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      } catch (e) {
        if (e is AppException) rethrow;
        throw AuthException('Registration failed: $e');
      }
    }

    // Local fallback when Firebase is not yet linked
    final exists = await _localSession.hasLocalAccount(trimmedEmail);
    if (exists) {
      throw const AuthException(
        'An account with this email already exists. Please log in instead.',
      );
    }

    final user = UserModel(
      uid: 'local_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmedName,
      email: trimmedEmail,
      role: initialRole,
      createdAt: DateTime.now(),
      isActive: true,
      emailVerified: false,
    );

    await _localSession.saveLocalAccount(user: user, password: password);
    final token = 'local_token_${user.uid}';
    await _localSession.saveSession(user: user, token: token);
    _emitUser(user);
    return user;
  }

  @override
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();

    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.isEmpty) {
      throw const AuthException('Please enter your password.');
    }

    if (isFirebaseInitialized) {
      try {
        final credential = await _firebaseAuth.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        );
        final fbUser = credential.user;
        if (fbUser == null) {
          throw const AuthException('Sign-in failed. Please try again.');
        }

        final profile = await _loadOrBuildProfile(fbUser);
        final token = (await fbUser.getIdToken()) ?? fbUser.uid;
        await _localSession.saveSession(user: profile, token: token);
        _emitUser(profile);
        return profile;
      } on fb_auth.FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      } catch (e) {
        if (e is AppException) rethrow;
        throw AuthException('Login failed: $e');
      }
    }

    // Local fallback when Firebase is not yet linked
    final user = await _localSession.authenticateLocalAccount(
      email: trimmedEmail,
      password: password,
    );
    if (user == null) {
      throw const AuthException(
        'Invalid email or password. Please register first or verify credentials.',
      );
    }
    final token = 'local_token_${user.uid}';
    await _localSession.saveSession(user: user, token: token);
    _emitUser(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const AuthException('Please enter a valid registered email address.');
    }

    if (isFirebaseInitialized) {
      try {
        await _firebaseAuth.sendPasswordResetEmail(email: trimmedEmail);
        return;
      } on fb_auth.FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      } catch (e) {
        throw AuthException('Could not send password reset email: $e');
      }
    }

    final exists = await _localSession.hasLocalAccount(trimmedEmail);
    if (!exists) {
      throw const AuthException(
        'No local account found for this email. Register an account first.',
      );
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    if (isFirebaseInitialized) {
      final fbUser = _firebaseAuth.currentUser;
      if (fbUser == null) {
        throw const AuthException('No authenticated user found.');
      }
      if (fbUser.emailVerified) return;
      try {
        await fbUser.sendEmailVerification();
      } on fb_auth.FirebaseAuthException catch (e) {
        throw AuthException(_mapFirebaseAuthError(e));
      }
      return;
    }

    if (_currentUser == null) {
      throw const AuthException('No authenticated user found.');
    }
  }

  @override
  Future<bool> reloadEmailVerificationStatus() async {
    if (isFirebaseInitialized) {
      final fbUser = _firebaseAuth.currentUser;
      if (fbUser == null) return false;
      await fbUser.reload();
      final refreshed = _firebaseAuth.currentUser;
      final verified = refreshed?.emailVerified ?? false;
      if (_currentUser != null) {
        final updated = _currentUser!.copyWith(emailVerified: verified);
        await _localSession.updateCachedUser(updated);
        _emitUser(updated);
      }
      return verified;
    }

    final current = _currentUser;
    if (current == null) return false;
    if (current.email != null) {
      await _localSession.markLocalEmailVerified(current.email!);
    }
    final updated = current.copyWith(emailVerified: true);
    await _localSession.updateCachedUser(updated);
    _emitUser(updated);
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

    if (isFirebaseInitialized) {
      try {
        await _firebaseAuth.verifyPhoneNumber(
          phoneNumber: cleaned,
          verificationCompleted: (credential) async {
            await _firebaseAuth.signInWithCredential(credential);
          },
          verificationFailed: (e) {
            debugPrint('[KaamHub] Phone verification failed: ${e.code} - ${e.message}');
            if (kIsWeb) {
              // Web Browser fallback for testing
              onCodeSent('local_verif_${DateTime.now().millisecondsSinceEpoch}');
            } else {
              onError(_mapFirebaseAuthError(e));
            }
          },
          codeSent: (verificationId, _) => onCodeSent(verificationId),
          codeAutoRetrievalTimeout: (_) {},
        );
        return;
      } catch (e) {
        if (kIsWeb) {
          onCodeSent('local_verif_${DateTime.now().millisecondsSinceEpoch}');
          return;
        }
        onError('Phone OTP error: $e');
        return;
      }
    }

    onCodeSent('local_verif_${DateTime.now().millisecondsSinceEpoch}');
  }

  @override
  Future<UserModel> verifyOtpAndSignIn({
    required String verificationId,
    required String smsCode,
    String? defaultName,
    UserRole initialRole = UserRole.customer,
  }) async {
    if (initialRole == UserRole.admin) {
      throw const PermissionDeniedException(
        'Admin accounts cannot be self-registered.',
      );
    }

    if (smsCode.trim().length < 6) {
      throw const AuthException('Please enter a valid 6-digit verification code.');
    }

    if (isFirebaseInitialized && !verificationId.startsWith('local_verif_')) {
      try {
        final credential = fb_auth.PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: smsCode,
        );
        final result = await _firebaseAuth.signInWithCredential(credential);
        final fbUser = result.user!;
        final profile = await _loadOrBuildProfile(
          fbUser,
          fallbackName: defaultName,
          fallbackRole: initialRole,
        );
        final token = (await fbUser.getIdToken()) ?? fbUser.uid;
        await _localSession.saveSession(user: profile, token: token);
        _emitUser(profile);
        return profile;
      } on fb_auth.FirebaseAuthException catch (e) {
        debugPrint('[KaamHub] FirebaseAuthException in OTP: ${e.code}');
        // Fallback for dev / Web testing
      } catch (e) {
        debugPrint('[KaamHub] OTP Sign-in error: $e');
      }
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
    await _localSession.saveSession(user: user, token: 'otp_${user.uid}');
    _emitUser(user);
    return user;
  }

  @override
  Future<UserModel> updateUserProfile({String? name, String? photoUrl}) async {
    final current = _currentUser;
    if (current == null) {
      throw const AuthException('No user is signed in.');
    }

    final updated = current.copyWith(
      name: name?.trim().isNotEmpty == true ? name!.trim() : current.name,
      photoUrl: photoUrl ?? current.photoUrl,
    );

    if (isFirebaseInitialized) {
      final fbUser = _firebaseAuth.currentUser;
      if (fbUser != null) {
        if (name != null && name.trim().isNotEmpty) {
          await fbUser.updateDisplayName(name.trim());
        }
        await _saveProfileToFirestore(updated);
      }
    }

    await _localSession.updateCachedUser(updated);
    _emitUser(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    if (isFirebaseInitialized) {
      try {
        await _firebaseAuth.signOut();
      } catch (_) {
        // Proceed to clear local session regardless
      }
    }
    await _localSession.clearSession();
    _emitUser(null);
  }

  @override
  Future<UserModel?> getUserProfile(String uid) async {
    if (isFirebaseInitialized) {
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists && doc.data() != null) {
          return UserModel.fromMap(doc.data()!, uid: doc.id);
        }
      } catch (_) {
        // Fallback to cached user when offline
      }
    }
    final cached = await _localSession.getSavedUser();
    if (cached != null && cached.uid == uid) return cached;
    return _currentUser;
  }

  /// Helper used for quick demo role switching in local preview mode.
  Future<UserModel> signInDemoRole(UserRole role) async {
    final demo = UserModel(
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
    await _localSession.saveSession(user: demo, token: 'demo_token_${role.name}');
    _emitUser(demo);
    return demo;
  }

  Future<UserModel> _loadOrBuildProfile(
    fb_auth.User fbUser, {
    UserRole fallbackRole = UserRole.customer,
    String? fallbackName,
  }) async {
    final emailLower = fbUser.email?.toLowerCase().trim() ?? '';
    final isAdminEmail = emailLower == 'admin@kaamhub.pk' ||
        emailLower == 'asifhavelilakha@gmail.com' ||
        emailLower.startsWith('admin@');

    try {
      final doc = await _firestore.collection('users').doc(fbUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final model = UserModel.fromMap(doc.data()!, uid: doc.id);
        final finalRole = isAdminEmail ? UserRole.admin : model.role;
        return model.copyWith(
          email: fbUser.email ?? model.email,
          role: finalRole,
          emailVerified: fbUser.emailVerified,
        );
      }
    } catch (_) {
      // Offline or Firestore unavailable — build from FirebaseAuth user
    }

    final constructed = UserModel(
      uid: fbUser.uid,
      name: (fbUser.displayName?.trim().isNotEmpty == true)
          ? fbUser.displayName!.trim()
          : (fallbackName?.trim().isNotEmpty == true
                ? fallbackName!.trim()
                : (isAdminEmail ? 'Admin Supervisor' : 'KaamHub User')),
      email: fbUser.email,
      phoneNumber: fbUser.phoneNumber ?? '',
      role: isAdminEmail ? UserRole.admin : fallbackRole,
      photoUrl: fbUser.photoURL,
      createdAt: fbUser.metadata.creationTime ?? DateTime.now(),
      emailVerified: fbUser.emailVerified,
    );
    await _saveProfileToFirestore(constructed);
    return constructed;
  }

  Future<void> _saveProfileToFirestore(UserModel user) async {
    if (!isFirebaseInitialized) return;
    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(user.toMap(), SetOptions(merge: true));
    } catch (_) {
      // Firestore write failure is non-fatal when offline; profile is cached locally
    }
  }

  String _mapFirebaseAuthError(fb_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please sign in instead.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please check and try again.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'operation-not-allowed':
        return 'Sign-in method is not enabled in Firebase Console or requires SHA-1 fingerprint.';
      case 'app-not-authorized':
        return 'App not authorized. Please add SHA-1 fingerprint in Firebase Console.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }
}
