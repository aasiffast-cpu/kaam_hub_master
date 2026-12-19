import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/notification_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_notification_service.dart';
import '../../services/mock_support_services.dart';

/// Screen 22: Notifications screen matching KaamHub app screens.html.
class NotificationsScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const NotificationsScreen({super.key, this.authNotifier});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final MockNotificationService _mockNotifs = MockNotificationService();
  List<NotificationModel> _fallback = [];

  String get _userId => widget.authNotifier?.currentUser?.uid ?? 'cust_1';

  @override
  void initState() {
    super.initState();
    _loadFallback();
  }

  Future<void> _loadFallback() async {
    final list = await _mockNotifs.getNotificationsForUser(_userId);
    if (mounted) setState(() => _fallback = list);
  }

  Future<void> _markAllRead() async {
    if (Firebase.apps.isNotEmpty) {
      await FirestoreNotificationService().markAllRead(_userId);
    } else {
      await _mockNotifs.markAllRead(_userId);
      await _loadFallback();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked read')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: 'Notifications',
              trailing: GestureDetector(
                onTap: _markAllRead,
                child: const Text(
                  'Mark all read',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Firebase.apps.isNotEmpty
                  ? StreamBuilder<List<NotificationModel>>(
                      stream: FirestoreNotificationService()
                          .notificationsStream(_userId),
                      builder: (context, snap) {
                        final list = (snap.data != null && snap.data!.isNotEmpty)
                            ? snap.data!
                            : _fallback;
                        return _buildList(list);
                      },
                    )
                  : _buildList(_fallback),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<NotificationModel> list) {
    final now = DateTime.now();
    final today = list
        .where((n) =>
            n.createdAt.year == now.year &&
            n.createdAt.month == now.month &&
            n.createdAt.day == now.day)
        .toList();
    final earlier = list.where((n) => !today.contains(n)).toList();

    if (list.isEmpty) {
      return const Center(
        child: Text(
          'No notifications yet.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        if (today.isNotEmpty) ...[
          const Text(
            'Today',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          ...today.map((n) => _NotifCard(
                notification: n,
                onTap: () async {
                  if (Firebase.apps.isNotEmpty) {
                    await FirestoreNotificationService().markRead(n.id);
                  } else {
                    await _mockNotifs.markRead(n.id);
                    await _loadFallback();
                  }
                },
              )),
          const SizedBox(height: 6),
        ],
        if (earlier.isNotEmpty) ...[
          const Text(
            'Earlier',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          ...earlier.map((n) => _NotifCard(
                notification: n,
                onTap: () async {
                  if (Firebase.apps.isNotEmpty) {
                    await FirestoreNotificationService().markRead(n.id);
                  } else {
                    await _mockNotifs.markRead(n.id);
                    await _loadFallback();
                  }
                },
              )),
        ],
      ],
    );
  }
}

class _NotifCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const _NotifCard({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    Color boxBg = AppColors.primaryTint;
    Color iconColor = AppColors.primary;
    IconData icon = Icons.check_rounded;

    if (notification.type == NotificationType.appointmentReminder ||
        notification.type == NotificationType.newRequest) {
      boxBg = AppColors.amberBg;
      iconColor = AppColors.amberText;
      icon = Icons.near_me_outlined;
    } else if (notification.type == NotificationType.securityAlert) {
      boxBg = AppColors.verifiedBg;
      iconColor = AppColors.focusBlue;
      icon = Icons.verified_user_outlined;
    } else if (notification.type == NotificationType.newMessage) {
      boxBg = AppColors.primaryTint;
      iconColor = AppColors.primary;
      icon = Icons.chat_bubble_outline_rounded;
    }

    final timeStr =
        '${notification.createdAt.hour > 12 ? notification.createdAt.hour - 12 : (notification.createdAt.hour == 0 ? 12 : notification.createdAt.hour)}:${notification.createdAt.minute.toString().padLeft(2, '0')} ${notification.createdAt.hour >= 12 ? 'PM' : 'AM'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KhCard(
        radius: AppConstants.radius16,
        color: unread ? AppColors.surface : AppColors.background,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: boxBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  timeStr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (unread) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.emergency,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
