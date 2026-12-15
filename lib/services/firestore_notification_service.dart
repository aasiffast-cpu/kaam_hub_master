import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';

/// Production Real-Time Cloud Firestore Notification Service.
class FirestoreNotificationService {
  static final FirestoreNotificationService _instance =
      FirestoreNotificationService._internal();
  factory FirestoreNotificationService() => _instance;
  FirestoreNotificationService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _col = 'notifications';

  /// Real-time stream of notifications for a specific user.
  Stream<List<NotificationModel>> notificationsStream(String userId) {
    if (userId.isEmpty) return Stream.value([]);
    return _db
        .collection(_col)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((s) {
      final list =
          s.docs.map((d) => NotificationModel.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Create and send a new notification.
  Future<void> addNotification({
    required String userId,
    required String title,
    required String body,
    NotificationType type = NotificationType.general,
    String? requestId,
  }) async {
    final id = 'notif_${DateTime.now().millisecondsSinceEpoch}';
    final notif = NotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      relatedId: requestId,
      createdAt: DateTime.now(),
    );
    try {
      await _db.collection(_col).doc(id).set(notif.toMap());
    } catch (e) {
      debugPrint('[FirestoreNotificationService] addNotification error: $e');
    }
  }

  /// Mark single notification as read.
  Future<void> markRead(String notifId) async {
    try {
      await _db.collection(_col).doc(notifId).update({'isRead': true});
    } catch (_) {}
  }

  /// Mark all notifications as read for a user.
  Future<void> markAllRead(String userId) async {
    try {
      final snap = await _db
          .collection(_col)
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (_) {}
  }
}
