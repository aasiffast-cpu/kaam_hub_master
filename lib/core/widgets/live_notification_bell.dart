import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../models/notification_model.dart';
import '../../services/firestore_notification_service.dart';
import 'kaamhub_ui.dart';

/// Notification bell icon button backed by live Firestore unread state.
/// Gracefully displays without dot when Firebase is unavailable or signed out.
class LiveNotificationBell extends StatelessWidget {
  final String? userId;

  const LiveNotificationBell({super.key, this.userId});

  @override
  Widget build(BuildContext context) {
    final uid = userId?.trim() ?? '';
    final canStream = Firebase.apps.isNotEmpty && uid.isNotEmpty;

    if (!canStream) {
      return KhIconBoxButton(
        icon: Icons.notifications_none_rounded,
        showDot: false,
        onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
      );
    }

    return StreamBuilder<List<NotificationModel>>(
      stream: FirestoreNotificationService().notificationsStream(uid),
      builder: (context, snapshot) {
        final hasUnread = (snapshot.data ?? const []).any((n) => !n.isRead);
        return KhIconBoxButton(
          icon: hasUnread
              ? Icons.notifications_active_outlined
              : Icons.notifications_none_rounded,
          showDot: hasUnread,
          onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
        );
      },
    );
  }
}
