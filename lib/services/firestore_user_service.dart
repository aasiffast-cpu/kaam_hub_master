import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

/// Real Cloud Firestore User Management Service.
class FirestoreUserService {
  static final FirestoreUserService _instance =
      FirestoreUserService._internal();
  factory FirestoreUserService() => _instance;
  FirestoreUserService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'users';

  /// Real-time stream of all registered users in Firestore.
  Stream<List<UserModel>> get usersStream => _db
      .collection(_col)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => UserModel.fromMap(d.data(), uid: d.id))
          .toList());

  /// Fetch all registered users once.
  Future<List<UserModel>> getAllUsers() async {
    try {
      final snap = await _db
          .collection(_col)
          .orderBy('createdAt', descending: true)
          .get();
      return snap.docs
          .map((d) => UserModel.fromMap(d.data(), uid: d.id))
          .toList();
    } catch (e) {
      debugPrint('[FirestoreUserService] Error loading users: $e');
      return [];
    }
  }

  /// Activate or deactivate a user account in Firestore.
  Future<void> setUserActiveStatus(String uid, bool isActive) async {
    await _db.collection(_col).doc(uid).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Update user profile details in Firestore.
  Future<void> updateUserProfile(UserModel user) async {
    await _db.collection(_col).doc(user.uid).set(
          user.toMap(),
          SetOptions(merge: true),
        );
  }
}
