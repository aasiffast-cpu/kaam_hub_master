import '../models/user_model.dart';
import '../models/user_role.dart';

/// Abstract contract for Authentication operations in KaamHub.
/// Supports Firebase Email/Password Auth, Phone OTP, session persistence, and testing mocks.
abstract class AuthService {
  /// Stream providing real-time updates when auth state or active user changes.
  Stream<UserModel?> get authStateChanges;

  /// Returns the currently authenticated user profile, or null if logged out.
  UserModel? get currentUser;

  /// Restores any persisted local session/token on app startup.
  Future<UserModel?> restorePersistedSession();

  /// Registers a new user with Email & Password, creates their Firebase Auth account,
  /// sends an email verification link, and persists their profile locally.
  Future<UserModel> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    UserRole initialRole = UserRole.customer,
  });

  /// Signs in an existing user with Email & Password and persists token/session locally.
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  });

  /// Sends a password reset email to [email].
  Future<void> sendPasswordResetEmail(String email);

  /// Sends (or resends) an email verification link to the current user.
  Future<void> sendEmailVerification();

  /// Reloads the current user from Firebase/local store and returns whether email is verified.
  Future<bool> reloadEmailVerificationStatus();

  /// Requests a 6-digit OTP code to be sent to [phoneNumber].
  Future<void> sendOtp({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
  });

  /// Verifies the entered SMS code and signs the user in.
  /// If the user is new, [defaultName] and [initialRole] are used to register them.
  /// Security Guard: [initialRole] cannot be [UserRole.admin].
  Future<UserModel> verifyOtpAndSignIn({
    required String verificationId,
    required String smsCode,
    String? defaultName,
    UserRole initialRole = UserRole.customer,
  });

  /// Updates user profile credentials (display name and profile photo).
  Future<UserModel> updateUserProfile({String? name, String? photoUrl});

  /// Signs the currently authenticated user out and clears local session storage.
  Future<void> signOut();

  /// Loads the full Firestore/cached profile for a given user ID.
  Future<UserModel?> getUserProfile(String uid);
}
