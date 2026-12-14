import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';

import '../models/user_model.dart';
import '../models/user_role.dart';
import '../services/auth_notifier.dart';
import '../services/auth_service.dart';
import '../services/firebase_email_auth_service.dart';

/// GetX MVC Controller managing Firebase Authentication, Email Verification,
/// Password Reset, Local Session Persistence, and Logout state.
class AuthController extends GetxController {
  final AuthService _authService;
  final AuthNotifier? authNotifier;

  AuthController({
    AuthService? authService,
    this.authNotifier,
  }) : _authService = authService ?? FirebaseEmailAuthService();

  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString successMessage = RxnString();

  bool get isAuthenticated => currentUser.value != null;
  bool get isEmailVerified => currentUser.value?.emailVerified ?? false;
  bool get isFirebaseConnected => Firebase.apps.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _authService.currentUser ?? authNotifier?.currentUser;
    _authService.authStateChanges.listen((user) {
      currentUser.value = user;
    });
  }

  void clearMessages() {
    errorMessage.value = null;
    successMessage.value = null;
  }

  /// Restores persisted user session & token from local storage / Firebase Auth.
  Future<UserModel?> restoreSession() async {
    final user = authNotifier != null
        ? await authNotifier!.restorePersistedSession()
        : await _authService.restorePersistedSession();
    currentUser.value = user;
    return user;
  }

  /// Registers a new account, sends verification email, and persists session locally.
  Future<UserModel?> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
    UserRole initialRole = UserRole.customer,
  }) async {
    clearMessages();

    if (fullName.trim().isEmpty) {
      errorMessage.value = 'Please enter your full name.';
      return null;
    }
    if (!GetUtils.isEmail(email.trim())) {
      errorMessage.value = 'Please enter a valid email address.';
      return null;
    }
    if (password.length < 6) {
      errorMessage.value = 'Password must be at least 6 characters long.';
      return null;
    }
    if (password != confirmPassword) {
      errorMessage.value = 'Password and Confirm Password do not match.';
      return null;
    }

    isLoading.value = true;
    try {
      final user = authNotifier != null
          ? await authNotifier!.registerWithEmail(
              fullName: fullName,
              email: email,
              password: password,
              initialRole: initialRole,
            )
          : await _authService.registerWithEmail(
              fullName: fullName,
              email: email,
              password: password,
              initialRole: initialRole,
            );
      currentUser.value = user;
      successMessage.value = isFirebaseConnected
          ? 'Account created! Verification email sent to ${user.email}.'
          : 'Account created & saved locally. Verification email ready once Firebase is linked.';
      return user;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      isLoading.value = false;
    }
  }

  /// Authenticates user with Email & Password and persists token + profile locally.
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    clearMessages();

    if (!GetUtils.isEmail(email.trim())) {
      errorMessage.value = 'Please enter a valid email address.';
      return null;
    }
    if (password.isEmpty) {
      errorMessage.value = 'Please enter your password.';
      return null;
    }

    isLoading.value = true;
    try {
      final user = authNotifier != null
          ? await authNotifier!.loginWithEmail(
              email: email,
              password: password,
            )
          : await _authService.loginWithEmail(
              email: email,
              password: password,
            );
      currentUser.value = user;
      successMessage.value = 'Login successful! Session saved locally.';
      return user;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      isLoading.value = false;
    }
  }

  /// Sends a password reset email through Firebase Auth.
  Future<bool> forgotPassword(String email) async {
    clearMessages();

    if (!GetUtils.isEmail(email.trim())) {
      errorMessage.value = 'Please enter a valid registered email address.';
      return false;
    }

    isLoading.value = true;
    try {
      if (authNotifier != null) {
        await authNotifier!.sendPasswordResetEmail(email);
      } else {
        await _authService.sendPasswordResetEmail(email);
      }
      successMessage.value = isFirebaseConnected
          ? 'Password reset link sent to ${email.trim()}. Check your inbox.'
          : 'Reset check passed locally (connect Firebase in Android Studio to send live emails).';
      return true;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Resends verification email to the signed-in user.
  Future<bool> resendVerificationEmail() async {
    clearMessages();
    isLoading.value = true;
    try {
      if (authNotifier != null) {
        await authNotifier!.sendEmailVerification();
      } else {
        await _authService.sendEmailVerification();
      }
      successMessage.value = 'Verification email sent! Please check your inbox.';
      return true;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Reloads user verification status from Firebase / local storage.
  Future<bool> checkEmailVerification() async {
    clearMessages();
    isLoading.value = true;
    try {
      final verified = authNotifier != null
          ? await authNotifier!.reloadEmailVerificationStatus()
          : await _authService.reloadEmailVerificationStatus();
      currentUser.value = authNotifier?.currentUser ?? _authService.currentUser;
      if (verified) {
        successMessage.value = 'Email verified successfully!';
      } else {
        errorMessage.value =
            'Email is not verified yet. Please click the link in your inbox and refresh.';
      }
      return verified;
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Securely signs out from Firebase Auth and clears local session storage.
  Future<void> logout() async {
    clearMessages();
    isLoading.value = true;
    try {
      if (authNotifier != null) {
        await authNotifier!.signOut();
      } else {
        await _authService.signOut();
      }
      currentUser.value = null;
      successMessage.value = 'Logged out securely.';
    } finally {
      isLoading.value = false;
    }
  }
}
