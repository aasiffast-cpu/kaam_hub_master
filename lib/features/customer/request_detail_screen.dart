import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../core/widgets/media_zoom_dialog.dart';
import '../../models/service_request_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/mock_request_service.dart';
import 'chat_screen.dart';

/// Screen 14: Booking tracking screen matching KaamHub app screens.html.
class RequestDetailScreen extends StatefulWidget {
  final String requestId;
  final AuthNotifier? authNotifier;
  final bool isWorkerView;

  const RequestDetailScreen({
    super.key,
    required this.requestId,
    this.authNotifier,
    this.isWorkerView = false,
  });

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  final MockRequestService _mockService = MockRequestService();

  ServiceRequestModel? _request;
  bool _isLoading = true;
  bool _isActing = false;

  @override
  void initState() {
    super.initState();
    _loadRequest();
  }

  Future<void> _loadRequest() async {
    setState(() => _isLoading = true);
    ServiceRequestModel? req;
    try {
      if (Firebase.apps.isNotEmpty) {
        req = await FirestoreRequestService().getRequest(widget.requestId);
      }
      req ??= await _mockService.getRequest(widget.requestId);
    } catch (_) {
      req = await _mockService.getRequest(widget.requestId);
    }
    if (mounted) {
      setState(() {
        _request = req;
        _isLoading = false;
      });
    }
  }

  Future<void> _performAction(
      Future<ServiceRequestModel> Function() action) async {
    setState(() => _isActing = true);
    try {
      final updated = await action();
      if (mounted) setState(() => _request = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(e.toString()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  List<String> _startCodeDigits(String id) {
    final hash = id.codeUnits.fold<int>(4821, (a, b) => (a * 31 + b) % 9000 + 1000);
    return hash.toString().padLeft(4, '4').substring(0, 4).split('');
  }

  String _heroTitle(ServiceRequestStatus status) {
    switch (status) {
      case ServiceRequestStatus.requested:
        return 'Finding a verified worker';
      case ServiceRequestStatus.quoted:
        return 'Quote received';
      case ServiceRequestStatus.accepted:
        return 'Worker is on the way';
      case ServiceRequestStatus.inProgress:
        return 'Work in progress';
      case ServiceRequestStatus.completed:
        return 'Job completed';
      case ServiceRequestStatus.cancelled:
        return 'Booking cancelled';
      case ServiceRequestStatus.disputed:
        return 'Guarantee claim open';
      case ServiceRequestStatus.draft:
        return 'Draft booking';
    }
  }

  String _heroSubtitle(ServiceRequestStatus status) {
    switch (status) {
      case ServiceRequestStatus.accepted:
        return 'Arrives in about 15 minutes';
      case ServiceRequestStatus.inProgress:
        return 'Start code verified · work underway';
      case ServiceRequestStatus.completed:
        return '7-day guarantee active';
      case ServiceRequestStatus.cancelled:
        return 'You can rebook any time';
      default:
        return 'Confirmed · we keep you updated live';
    }
  }

  int _activeStepIndex(ServiceRequestStatus status) {
    switch (status) {
      case ServiceRequestStatus.requested:
      case ServiceRequestStatus.quoted:
        return 1;
      case ServiceRequestStatus.accepted:
        return 2;
      case ServiceRequestStatus.inProgress:
        return 3;
      case ServiceRequestStatus.completed:
        return 5;
      default:
        return 0;
    }
  }

  void _cancelBooking() {
    final user = widget.authNotifier?.currentUser;
    _performAction(() {
      if (Firebase.apps.isNotEmpty) {
        return FirestoreRequestService().cancelRequest(
          requestId: widget.requestId,
          actorId: user?.uid ?? 'cust',
          reason: 'Cancelled by customer',
        );
      }
      return _mockService.cancelRequest(
        requestId: widget.requestId,
        actorId: user?.uid ?? 'cust',
        reason: 'Cancelled by customer',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final req = _request;
    if (req == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              const KhHeader(title: 'Booking tracking'),
              const Expanded(
                child: Center(
                  child: Text(
                    'Booking not found.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final workerName = req.workerName ?? 'Muhammad Imran';
    final codeDigits = _startCodeDigits(req.id);
    final step = _activeStepIndex(req.status);
    final shortId = req.id.length > 8
        ? 'KH-${req.id.substring(req.id.length - 4).toUpperCase()}'
        : req.id.toUpperCase();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: 'Booking $shortId',
              subtitle:
                  '${req.serviceCategory} · ${req.preferredTimeSlot ?? 'Today, 4:00 PM'}',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Green Status Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: req.status == ServiceRequestStatus.cancelled
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            color: Colors.white,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _heroTitle(req.status),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  _heroSubtitle(req.status),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.mintLightText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (req.photoUrls.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      KhCard(
                        padding: const EdgeInsets.all(14),
                        child: BookingPhotosStrip(
                          photoUrls: req.photoUrls,
                          title: 'Problem photos',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // Live Map Card
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 170,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Stack(
                          children: [
                            const KhStylizedMapBackdrop(showRoute: true),
                            const Positioned(
                              left: 56,
                              bottom: 32,
                              child: KhBlueLocationDot(),
                            ),
                            Positioned(
                              right: 40,
                              top: 18,
                              child: KhMapPin(
                                label: '${workerName.split(' ').first} · 15 min',
                                color: AppColors.emergency,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Worker Contact Card
                    KhCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          KhAvatar(
                            name: workerName,
                            size: 48,
                            backgroundColor: AppColors.primaryTint,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      workerName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const KhVerifiedBadge(),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        size: 14, color: AppColors.accent),
                                    const SizedBox(width: 4),
                                    Text(
                                      '4.9 · ${req.serviceCategory}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: AppColors.primary,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radius14),
                            child: InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Calling $workerName...'),
                                  ),
                                );
                              },
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radius14),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(Icons.phone_outlined,
                                    color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: AppColors.primaryTint,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radius14),
                            child: InkWell(
                              onTap: () {
                                ChatScreen.openConversation(
                                  context,
                                  authNotifier: widget.authNotifier,
                                  customerId: req.customerId,
                                  workerId: (req.workerId != null &&
                                          req.workerId!.isNotEmpty)
                                      ? req.workerId!
                                      : 'worker_${req.id}',
                                  requestId: req.id,
                                  customerName: req.customerName,
                                  workerName: workerName,
                                  otherPartyName: workerName,
                                );
                              },
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radius14),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(Icons.chat_bubble_outline_rounded,
                                    color: AppColors.primary, size: 20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 4-digit Start Code Card
                    KhCard(
                      color: AppColors.amberBg,
                      borderColor: AppColors.amberBorder,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Share this code when the worker arrives',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: List.generate(4, (i) {
                              return Expanded(
                                child: Container(
                                  height: 52,
                                  margin: EdgeInsets.only(right: i < 3 ? 8 : 0),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      codeDigits[i],
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 5-Step Vertical Timeline
                    KhCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _TimelineStep(
                            title: 'Booking placed',
                            subtitle: req.description,
                            done: step >= 1,
                            active: step == 0,
                          ),
                          _TimelineStep(
                            title: 'Worker accepted',
                            subtitle: '$workerName confirmed the job',
                            done: step >= 2,
                            active: step == 1,
                          ),
                          _TimelineStep(
                            title: 'On the way',
                            subtitle: 'Arrives in about 15 min',
                            done: step >= 3,
                            active: step == 2,
                          ),
                          _TimelineStep(
                            title: 'Work started',
                            subtitle: 'Worker verifies the start code',
                            done: step >= 4,
                            active: step == 3,
                          ),
                          _TimelineStep(
                            title: 'Completed',
                            subtitle: 'Pay cash and rate the job',
                            done: step >= 5,
                            active: step == 4,
                            isLast: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (req.status == ServiceRequestStatus.completed) ...[
                      KhActionButton.primary(
                        label: 'Rate worker',
                        icon: Icons.star_outline_rounded,
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.reviewScreen,
                            arguments: {
                              'requestId': req.id,
                              'workerId': req.workerId ?? '',
                              'workerName': workerName,
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      KhActionButton.mint(
                        label: 'Claim 7-day guarantee',
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.guaranteeClaim,
                            arguments: {
                              'requestId': req.id,
                              'workerName': workerName,
                              'serviceTitle': req.serviceCategory,
                            },
                          );
                        },
                      ),
                    ] else if (!req.status.isTerminal) ...[
                      KhActionButton.outlined(
                        label: _isActing ? 'Updating...' : 'Cancel booking',
                        onPressed: _isActing ? null : _cancelBooking,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool done;
  final bool active;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.done,
    required this.active,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color circleColor = done
        ? AppColors.primary
        : (active ? AppColors.accent : AppColors.surface);
    final Color borderColor = done
        ? AppColors.primary
        : (active ? AppColors.accent : AppColors.cardBorder);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: circleColor,
                  border: Border.all(color: borderColor, width: 2),
                ),
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 14, color: Colors.white)
                    : active
                        ? Center(
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppColors.cardBorder,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          (done || active) ? FontWeight.w700 : FontWeight.w500,
                      color: (done || active)
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
