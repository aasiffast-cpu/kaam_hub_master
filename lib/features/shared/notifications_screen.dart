import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/notification_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firebase_notification_service.dart';
import '../../services/mock_support_services.dart';

/// In-app notifications center for KaamHub (supporting real-time Firebase Messaging & Firestore).
class NotificationsScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const NotificationsScreen({super.key, this.authNotifier});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final FirebaseNotificationService _firebaseNotifService =
      FirebaseNotificationService();
  final MockNotificationService _mockService = MockNotificationService();

  List<NotificationModel> _mockNotifications = [];
  bool _isLoadingMock = true;

  String get _userId =>
      widget.authNotifier?.currentUser?.uid ?? 'customer_demo_001';

  bool get _isFirebaseActive => Firebase.apps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isFirebaseActive) {
      _firebaseNotifService.triggerInAppEvent('notifications_opened');
    } else {
      _loadMockNotifications();
    }
  }

  Future<void> _loadMockNotifications() async {
    setState(() => _isLoadingMock = true);
    final notifs = await _mockService.getNotificationsForUser(_userId);
    if (mounted) {
      setState(() {
        _mockNotifications = notifs;
        _isLoadingMock = false;
      });
    }
  }

  Future<void> _sendTestNotification() async {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    if (_isFirebaseActive) {
      await _firebaseNotifService.sendNotification(
        recipientUserId: _userId,
        title: '🔔 Live Firebase Notification ($timeStr)',
        body:
            'Firebase Cloud Messaging & Firestore Notification successfully delivered to your device!',
        type: NotificationType.bookingAccepted,
      );
    } else {
      await _mockService.addNotification(
        NotificationModel(
          id: 'test_${now.millisecondsSinceEpoch}',
          userId: _userId,
          type: NotificationType.bookingAccepted,
          title: '🔔 Demo Notification ($timeStr)',
          body: 'Test notification triggered successfully!',
          createdAt: now,
        ),
      );
      _loadMockNotifications();
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚡ Test notification sent to Firebase!'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_isFirebaseActive) {
      await _firebaseNotifService.markAllRead(_userId);
    } else {
      await _mockService.markAllRead(_userId);
      _loadMockNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isFirebaseActive) {
      return StreamBuilder<List<NotificationModel>>(
        stream: _firebaseNotifService.notificationsStream(_userId),
        builder: (context, snapshot) {
          final notifs = snapshot.data ?? [];
          final unreadCount = notifs.where((n) => !n.isRead).length;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Notifications'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_alert_rounded),
                  tooltip: 'Send Test Notification',
                  onPressed: _sendTestNotification,
                ),
                if (unreadCount > 0)
                  TextButton(
                    onPressed: _markAllRead,
                    child: const Text('Mark all read'),
                  ),
              ],
            ),
            body: snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : notifs.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: AppConstants.paddingScreen,
                        itemCount: notifs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final notif = notifs[index];
                          return _NotificationCard(
                            notification: notif,
                            onTap: () async {
                              await _firebaseNotifService.markRead(notif.id);
                            },
                          );
                        },
                      ),
          );
        },
      );
    }

    final unreadCount = _mockNotifications.where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_alert_rounded),
            tooltip: 'Send Test Notification',
            onPressed: _sendTestNotification,
          ),
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: _isLoadingMock
          ? const Center(child: CircularProgressIndicator())
          : _mockNotifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadMockNotifications,
                  child: ListView.separated(
                    padding: AppConstants.paddingScreen,
                    itemCount: _mockNotifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final notif = _mockNotifications[index];
                      return _NotificationCard(
                        notification: notif,
                        onTap: () async {
                          await _mockService.markRead(notif.id);
                          _loadMockNotifications();
                        },
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 56,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 16),
          const Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.notifications_active_rounded),
            label: const Text('Send Test Firebase Notification'),
            onPressed: _sendTestNotification,
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  IconData get _icon {
    switch (notification.type) {
      case NotificationType.newMessage:
        return Icons.chat_bubble_rounded;
      case NotificationType.bookingAccepted:
      case NotificationType.newRequest:
        return Icons.work_rounded;
      case NotificationType.jobCompleted:
        return Icons.task_alt_rounded;
      case NotificationType.applicationApproved:
        return Icons.verified_rounded;
      case NotificationType.applicationRejected:
        return Icons.cancel_rounded;
      case NotificationType.quoteReceived:
        return Icons.request_quote_rounded;
      case NotificationType.securityAlert:
        return Icons.security_rounded;
      case NotificationType.reportStatusUpdate:
        return Icons.report_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get _iconColor {
    switch (notification.type) {
      case NotificationType.applicationApproved:
      case NotificationType.jobCompleted:
        return AppColors.success;
      case NotificationType.applicationRejected:
        return AppColors.error;
      case NotificationType.securityAlert:
        return AppColors.warning;
      case NotificationType.newMessage:
        return AppColors.info;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: notification.isRead
            ? AppColors.surface
            : AppColors.primary.withAlpha(8),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: notification.isRead
              ? AppColors.cardBorder
              : AppColors.primary.withAlpha(40),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _iconColor.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: _iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatTime(notification.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
