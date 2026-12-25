import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../core/widgets/media_zoom_dialog.dart';
import '../../models/service_request_model.dart';
import '../../services/auth_notifier.dart';
import 'worker_active_job_screen.dart';

/// Screen 27: Incoming New Job Request screen with response bar, mini-map,
/// media preview slots, earning strip, and Decline / Accept actions.
class WorkerJobRequestScreen extends StatelessWidget {
  final ServiceRequestModel? request;
  final AuthNotifier? authNotifier;
  final VoidCallback? onDecline;
  final VoidCallback? onAccept;
  final bool embedded;

  const WorkerJobRequestScreen({
    super.key,
    this.request,
    this.authNotifier,
    this.onDecline,
    this.onAccept,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final customerName = request?.customerName ?? 'Ahmed Khan';
    final area = request?.serviceAddress ?? 'Farid Town, Sahiwal';
    final category = request?.serviceCategory ?? 'Wiring repair';
    final description = request?.description ??
        'Bedroom sockets keep tripping the breaker since last night.';
    final timeSlot = request?.preferredTimeSlot ?? 'Today, 4:00 PM';
    final amount = request?.quotedAmount?.toInt() ??
        request?.budgetMin?.toInt() ??
        500;

    final content = Column(
      children: [
        KhHeader(
          title: 'New job request',
          subtitle: 'Respond within 02:30',
          showBack: !embedded,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Amber countdown bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: const LinearProgressIndicator(
                    value: 0.62,
                    minHeight: 8,
                    backgroundColor: AppColors.amberBg,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                ),
                const SizedBox(height: 12),

                // Stylized Mini-Map showing customer location + route
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      const KhStylizedMapBackdrop(showRoute: true),
                      Positioned(
                        right: 42,
                        top: 24,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.emergency,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(45),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                '${customerName.split(' ').first} · 1.8 km',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(0, -4),
                              child: Transform.rotate(
                                angle: 0.785,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  color: AppColors.emergency,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Positioned(
                        left: 62,
                        bottom: 14,
                        child: KhBlueLocationDot(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Job details card
                KhCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          KhAvatar(
                            name: customerName,
                            size: 44,
                            backgroundColor: AppColors.amberBg,
                            textColor: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customerName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'New customer · $area',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.handyman_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textBody,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (request != null && request!.photoUrls.isNotEmpty)
                        BookingPhotosStrip(
                          photoUrls: request!.photoUrls,
                          title: 'Customer attachments',
                        )
                      else
                        Row(
                          children: [
                            _MediaSlot(
                              icon: Icons.photo_outlined,
                              label: 'Photo',
                            ),
                            const SizedBox(width: 10),
                            _MediaSlot(
                              icon: Icons.videocam_outlined,
                              label: 'Video 0:12',
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 17,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            timeSlot,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Exact address after you accept',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Earning strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(AppConstants.radius14),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your earning',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        'Rs $amount + parts',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      flex: 10,
                      child: KhActionButton.outlined(
                        label: 'Decline',
                        onPressed: onDecline ??
                            () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Job declined.'),
                                ),
                              );
                              if (!embedded) Navigator.maybePop(context);
                            },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 16,
                      child: KhActionButton.primary(
                        label: 'Accept job',
                        onPressed: onAccept ??
                            () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => WorkerActiveJobScreen(
                                    request: request,
                                    authNotifier: authNotifier,
                                  ),
                                ),
                              );
                            },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: content),
    );
  }
}

class _MediaSlot extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MediaSlot({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: AppColors.textSecondary),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
