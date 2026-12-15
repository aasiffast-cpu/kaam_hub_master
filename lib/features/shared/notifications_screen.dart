import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/notification_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_notification_service.dart';

/// In-app notifications center for KaamHub (supporting real-time Cloud Firestore Notifications).
class NotificationsScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const NotificationsScreen({super.key, this.authNotifier});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final FirestoreNotificationService _notifService =
      FirestoreNotificationService();

  String get _userId => widget.authNotifier?.currentUser?.uid ?? '';

  Future<void> _sendTestNotification() async {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    await _notifService.addNotification(
      userId: _userId,
      title: 'KaamHub Real-Time Alert ($timeStr)',
      body:
          'Your service request updates and corridor worker messages will appear here in real-time.',
      type: NotificationType.general,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.success,
        content: Text('Test notification created in Firestore!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all_rounded),
            tooltip: 'Mark all as read',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await _notifService.markAllRead(_userId);
              if (!mounted) return;
              messenger.showSnackBar(
                const SnackBar(content: Text('All notifications marked read')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_alert_rounded),
            tooltip: 'Send Test Notification',
            onPressed: _sendTestNotification,
          ),
        ],
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _notifService.notificationsStream(_userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: AppConstants.paddingScreen,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_none_rounded,
                      size: 64,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: AppConstants.spaceM),
                    const Text(
                      'No Notifications Yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppConstants.spaceS),
                    const Text(
                      'Important booking status changes, quotes, and worker messages will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppConstants.spaceL),
                    OutlinedButton.icon(
                      onPressed: _sendTestNotification,
                      icon: const Icon(Icons.add_alert_rounded, size: 18),
                      label: const Text('Send Test Notification'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: AppConstants.paddingScreen,
            itemCount: notifications.length,
            separatorBuilder: (_, r) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return Container(
                decoration: BoxDecoration(
                  color: notif.isRead
                      ? AppColors.surface
                      : AppColors.primary.withAlpha(12),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  border: Border.all(
                    color: notif.isRead
                        ? AppColors.cardBorder
                        : AppColors.primary.withAlpha(40),
                  ),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _typeColor(notif.type).withAlpha(25),
                    child: Icon(_typeIcon(notif.type),
                        color: _typeColor(notif.type), size: 20),
                  ),
                  title: Text(
                    notif.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          notif.isRead ? FontWeight.w600 : FontWeight.w800,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(notif.body,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(notif.createdAt),
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  onTap: () async {
                    await _notifService.markRead(notif.id);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _typeColor(NotificationType type) {
    switch (type) {
      case NotificationType.bookingAccepted:
      case NotificationType.jobCompleted:
        return AppColors.success;
      case NotificationType.quoteReceived:
        return AppColors.secondary;
      case NotificationType.securityAlert:
      case NotificationType.jobCancelled:
        return AppColors.error;
      default:
        return AppColors.primary;
    }
  }

  IconData _typeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.bookingAccepted:
      case NotificationType.jobCompleted:
        return Icons.work_history_rounded;
      case NotificationType.quoteReceived:
        return Icons.payments_rounded;
      case NotificationType.securityAlert:
        return Icons.security_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
