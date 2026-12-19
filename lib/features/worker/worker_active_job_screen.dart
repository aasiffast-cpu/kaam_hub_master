import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/service_request_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/mock_request_service.dart';
import '../customer/chat_screen.dart';

/// Screen 28: Active Job in Progress screen with 4-step status card,
/// customer call/chat/navigate actions, 4-digit start code verification,
/// itemized extra charges, after-work photos, and Complete Job CTA.
class WorkerActiveJobScreen extends StatefulWidget {
  final ServiceRequestModel? request;
  final AuthNotifier? authNotifier;
  final VoidCallback? onCompleted;
  final bool embedded;

  const WorkerActiveJobScreen({
    super.key,
    this.request,
    this.authNotifier,
    this.onCompleted,
    this.embedded = false,
  });

  @override
  State<WorkerActiveJobScreen> createState() => _WorkerActiveJobScreenState();
}

class _WorkerActiveJobScreenState extends State<WorkerActiveJobScreen> {
  final List<_ChargeItem> _charges = [
    const _ChargeItem(name: 'MCB 20A', amount: 350),
    const _ChargeItem(name: 'Visit charge', amount: 500),
  ];

  int _afterPhotoCount = 1;
  bool _isCompleting = false;

  int get _totalAmount =>
      _charges.fold<int>(0, (sum, item) => sum + item.amount);

  Future<void> _addExtraCharge() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add extra item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Item / part name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (Rs)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (added == true && mounted) {
      final name = titleCtrl.text.trim();
      final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
      if (name.isNotEmpty && amount > 0) {
        setState(() => _charges.add(_ChargeItem(name: name, amount: amount)));
      }
    }
    titleCtrl.dispose();
    amountCtrl.dispose();
  }

  Future<void> _completeJob() async {
    setState(() => _isCompleting = true);
    try {
      if (widget.request != null) {
        final actorId = widget.authNotifier?.currentUser?.uid ?? 'w_demo';
        if (Firebase.apps.isNotEmpty) {
          await FirestoreRequestService().completeJob(
            requestId: widget.request!.id,
            actorId: actorId,
          );
        } else {
          await MockRequestService().completeJob(
            requestId: widget.request!.id,
            actorId: actorId,
          );
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text('Job completed! Collected Rs $_totalAmount cash.'),
        ),
      );
      if (widget.onCompleted != null) {
        widget.onCompleted!();
      } else if (!widget.embedded) {
        Navigator.maybePop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.emergency,
            content: Text('Could not complete job: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCompleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerName = widget.request?.customerName ?? 'Ahmed Khan';
    final address =
        widget.request?.serviceAddress ?? 'House 14, Street 3, Farid Town';
    final jobCode = widget.request != null
        ? 'KH-${widget.request!.id.substring(widget.request!.id.length > 4 ? widget.request!.id.length - 4 : 0).toUpperCase()}'
        : 'KH-2043';

    final body = Column(
      children: [
        KhHeader(
          title: 'Job in progress',
          subtitle: '$jobCode · $customerName',
          showBack: !widget.embedded,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 4-step status card
                KhCard(
                  padding: const EdgeInsets.all(16),
                  child: const Column(
                    children: [
                      _JobProgressRow(
                        state: _JobStepState.done,
                        label: 'Accepted',
                      ),
                      SizedBox(height: 12),
                      _JobProgressRow(
                        state: _JobStepState.done,
                        label: 'Arrived at location',
                      ),
                      SizedBox(height: 12),
                      _JobProgressRow(
                        state: _JobStepState.active,
                        label: 'Work in progress',
                      ),
                      SizedBox(height: 12),
                      _JobProgressRow(
                        state: _JobStepState.upcoming,
                        label: 'Completed',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Customer contact card
                KhCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          KhAvatar(
                            name: customerName,
                            size: 44,
                            backgroundColor: AppColors.amberBg,
                            textColor: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 10),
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
                                  address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _SquareIconAction(
                            icon: Icons.call_outlined,
                            backgroundColor: AppColors.primary,
                            iconColor: Colors.white,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Calling $customerName...')),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          _SquareIconAction(
                            icon: Icons.chat_bubble_outline_rounded,
                            backgroundColor: AppColors.primaryTint,
                            iconColor: AppColors.primary,
                            onTap: () {
                              final req = widget.request;
                              final workerUser =
                                  widget.authNotifier?.currentUser;
                              ChatScreen.openConversation(
                                context,
                                authNotifier: widget.authNotifier,
                                customerId: req?.customerId ?? 'cust_1',
                                workerId: req?.workerId ??
                                    workerUser?.uid ??
                                    'w_demo',
                                requestId: req?.id ?? 'demo',
                                customerName: customerName,
                                workerName: req?.workerName ??
                                    workerUser?.name ??
                                    'Worker',
                                otherPartyName: customerName,
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      KhActionButton.mint(
                        label: 'Navigate',
                        icon: Icons.near_me_outlined,
                        height: 44,
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.mapLocation);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Start code verified strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radius14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Start code verified',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      for (final digit in const ['4', '8', '2', '1']) ...[
                        Expanded(
                          child: Container(
                            height: 44,
                            margin: const EdgeInsets.only(left: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                digit,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Extra charges itemized card
                KhCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Extra charges',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _addExtraCharge,
                            child: const Text(
                              '+ Add item',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ..._charges.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                'Rs ${item.amount}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total to collect (cash)',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            'Rs $_totalAmount',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // After-work photos
                const Text(
                  'After-work photos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (int i = 0; i < _afterPhotoCount; i++)
                      Container(
                        width: 76,
                        height: 76,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_outlined,
                              size: 22,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Photo',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    InkWell(
                      onTap: () => setState(() => _afterPhotoCount++),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primary, width: 1.8),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              size: 22,
                              color: AppColors.primary,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Add',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                KhActionButton.primary(
                  label: 'Complete job',
                  icon: Icons.check_rounded,
                  isLoading: _isCompleting,
                  onPressed: _isCompleting ? null : _completeJob,
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: body),
    );
  }
}

class _ChargeItem {
  final String name;
  final int amount;
  const _ChargeItem({required this.name, required this.amount});
}

enum _JobStepState { done, active, upcoming }

class _JobProgressRow extends StatelessWidget {
  final _JobStepState state;
  final String label;

  const _JobProgressRow({required this.state, required this.label});

  @override
  Widget build(BuildContext context) {
    Widget dot;
    switch (state) {
      case _JobStepState.done:
        dot = Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        );
        break;
      case _JobStepState.active:
        dot = Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.textPrimary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
        break;
      case _JobStepState.upcoming:
        dot = Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.cardBorder, width: 2),
          ),
        );
        break;
    }

    final isUpcoming = state == _JobStepState.upcoming;
    return Row(
      children: [
        dot,
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isUpcoming ? FontWeight.w500 : FontWeight.w700,
            color: isUpcoming ? AppColors.textSecondary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _SquareIconAction extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _SquareIconAction({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(AppConstants.radius14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius14),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}
