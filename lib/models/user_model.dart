import 'user_role.dart';

/// Represents a persistent user profile in the KaamHub marketplace.
/// Maps directly to the `users/{userId}` Firestore collection schema.
class UserModel {
  final String uid;
  final String name;
  final String? email;
  final String phoneNumber;
  final UserRole role;
  final String? photoUrl;
  final DateTime createdAt;
  final bool isActive;
  final bool emailVerified;

  const UserModel({
    required this.uid,
    required this.name,
    this.email,
    this.phoneNumber = '',
    required this.role,
    this.photoUrl,
    required this.createdAt,
    this.isActive = true,
    this.emailVerified = false,
  });

  /// Factory constructor to safely parse Firestore document snapshots or maps.
  factory UserModel.fromMap(Map<String, dynamic> map, {required String uid}) {
    DateTime parsedCreatedAt;
    final rawDate = map['createdAt'];
    if (rawDate is DateTime) {
      parsedCreatedAt = rawDate;
    } else if (rawDate is String) {
      parsedCreatedAt = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return UserModel(
      uid: uid,
      name: (map['name'] as String?)?.trim() ?? 'User',
      email: (map['email'] as String?)?.trim(),
      phoneNumber: (map['phoneNumber'] as String?)?.trim() ?? '',
      role: UserRole.fromString(map['role'] as String?),
      photoUrl: map['photoUrl'] as String?,
      createdAt: parsedCreatedAt,
      isActive: map['isActive'] as bool? ?? true,
      emailVerified: map['emailVerified'] as bool? ?? false,
    );
  }

  /// Serializes the model into a standard JSON/Firestore compatible map.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'role': role.toJson(),
      'photoUrl': photoUrl,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
      'emailVerified': emailVerified,
    };
  }

  /// Creates a copy of the model with updated fields.
  /// Prevents accidental or arbitrary promotion to admin without explicit intent.
  UserModel copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    UserRole? role,
    String? photoUrl,
    DateTime? createdAt,
    bool? isActive,
    bool? emailVerified,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }

  bool get isCustomer => role == UserRole.customer;
  bool get isWorker => role == UserRole.worker;
  bool get isAdmin => role == UserRole.admin;

  @override
  String toString() =>
      'UserModel(uid: $uid, name: $name, email: $email, phone: $phoneNumber, role: ${role.name}, verified: $emailVerified, active: $isActive)';
}
