import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_in_app_messaging/firebase_in_app_messaging.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';

/// Top-level background message handler for Firebase Messaging.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM] Handling background message: ${message.messageId}');
}

/// Firebase Cloud Messaging (FCM) + In-App Messaging + Firestore Push Notifications Service.
class FirebaseNotificationService {
  static final FirebaseNotificationService _instance =
      FirebaseNotificationService._internal();
  factory FirebaseNotificationService() => _instance;
  FirebaseNotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseInAppMessaging _inAppMessaging =
      FirebaseInAppMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  /// Initializes FCM Push Notifications and Firebase In-App Messaging.
  Future<void> initialize({String? userId}) async {
    if (Firebase.apps.isEmpty) return;

    try {
      // Firebase In-App Messaging is not supported by the web plugin.
      if (!kIsWeb) {
        await _inAppMessaging.setAutomaticDataCollectionEnabled(true);
        debugPrint('[FirebaseInAppMessaging] Automatic collection enabled.');
      }

      // 2. Request Push Notification Permission
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
        '[FCM] Notification authorization status: ${settings.authorizationStatus}',
      );

      // 3. Background handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // 4. Foreground Messages Listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint(
          '[FCM] Foreground Message: ${message.notification?.title} - ${message.notification?.body}',
        );
      });

      // 5. Notification Opened App Listener
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('[FCM] Notification clicked: ${message.data}');
      });

      // 6. Get and Save FCM Token
      try {
        _fcmToken = await _fcm.getToken();
        debugPrint('[FCM] Device Token: $_fcmToken');
        if (userId != null && userId.isNotEmpty && _fcmToken != null) {
          await saveFcmToken(userId, _fcmToken!);
        }
      } catch (e) {
        debugPrint('[FCM] Token fetch error: $e');
      }

      // Token Refresh Listener
      _fcm.onTokenRefresh.listen((newToken) async {
        _fcmToken = newToken;
        if (userId != null && userId.isNotEmpty) {
          await saveFcmToken(userId, newToken);
        }
      });
    } catch (e) {
      debugPrint('[FCM] Initialization error: $e');
    }
  }

  /// Triggers a custom event for In-App Messaging campaign targeting.
  Future<void> triggerInAppEvent(String eventName) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _inAppMessaging.triggerEvent(eventName);
      debugPrint('[FirebaseInAppMessaging] Triggered event: $eventName');
    } catch (e) {
      debugPrint('[FirebaseInAppMessaging] Event trigger failed: $e');
    }
  }

  /// Saves or updates the FCM token for a user in Firestore `users/{uid}`.
  Future<void> saveFcmToken(String userId, String token) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _db.collection('users').doc(userId).set({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FCM] Failed to save token: $e');
    }
  }

  /// Real-time stream of notifications for a specific user from Firestore.
  Stream<List<NotificationModel>> notificationsStream(String userId) {
    if (Firebase.apps.isEmpty) {
      return Stream.value([]);
    }
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => NotificationModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  /// Creates and sends a new notification stored in Firestore for real-time delivery.
  Future<void> sendNotification({
    required String recipientUserId,
    required String title,
    required String body,
    NotificationType type = NotificationType.general,
    String? relatedId,
  }) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final docRef = _db.collection('notifications').doc();
      final notification = NotificationModel(
        id: docRef.id,
        userId: recipientUserId,
        type: type,
        title: title,
        body: body,
        isRead: false,
        relatedId: relatedId,
        createdAt: DateTime.now(),
      );
      await docRef.set(notification.toMap());
    } catch (e) {
      debugPrint('[FCM] Failed to send notification: $e');
    }
  }

  /// Marks a specific notification as read.
  Future<void> markRead(String notificationId) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      debugPrint('[FCM] Mark read failed: $e');
    }
  }

  /// Marks all notifications for a user as read.
  Future<void> markAllRead(String userId) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final unread = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[FCM] Mark all read failed: $e');
    }
  }
}
