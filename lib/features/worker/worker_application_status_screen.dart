import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';

/// Screen 25: Verification pending / status screen for worker onboarding.
class WorkerApplicationStatusScreen extends StatelessWidget {
  final WorkerModel? worker;
  final AuthNotifier? authNotifier;

  const WorkerApplicationStatusScreen({
    super.key,
    this.worker,
    this.authNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final status = worker?.verificationStatus ?? WorkerVerificationStatus.pending;
    final phone = worker?.phoneNumber ??
        authNotifier?.currentUser?.phoneNumber ??
        '+92 300 1234567';

    final isApproved = status == WorkerVerificationStatus.approved;
    final isRejected = status == WorkerVerificationStatus.rejected;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(title: 'Verification'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                color: isRejected
                                    ? AppColors.emergencyBg
                                    : AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isApproved
                                    ? Icons.verified_rounded
                                    : isRejected
                                        ? Icons.error_outline_rounded
                                        : Icons.access_time_rounded,
                                size: 48,
                                color: isRejected
                                    ? AppColors.emergency
                                    : AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isApproved
                                  ? 'Verification approved!'
                                  : isRejected
                                      ? 'Verification needs update'
                                      : 'Verification in progress',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 310),
                              child: Text(
                                isApproved
                                    ? 'Your worker profile is live. Customers in your city can book you right away.'
                                    : isRejected
                                        ? (worker?.rejectionReason ??
                                            'Please update your documents so our team can verify your profile.')
                                        : 'Our admin team is checking your documents. This usually takes less than 24 hours. We will notify you here and by SMS.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // 4-step verification progress card
                            KhCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _StatusStepRow(
                                    state: _StepDotState.done,
                                    title: 'Account created',
                                    subtitle: phone,
                                  ),
                                  const SizedBox(height: 16),
                                  const _StatusStepRow(
                                    state: _StepDotState.done,
                                    title: 'Documents submitted',
                                    subtitle: 'Today, 11:20 AM',
                                  ),
                                  const SizedBox(height: 16),
                                  _StatusStepRow(
                                    state: isApproved
                                        ? _StepDotState.done
                                        : isRejected
                                            ? _StepDotState.rejected
                                            : _StepDotState.active,
                                    title: 'Admin review',
                                    subtitle: isApproved
                                        ? 'Completed'
                                        : isRejected
                                            ? 'Resubmission required'
                                            : 'In progress',
                                  ),
                                  const SizedBox(height: 16),
                                  _StatusStepRow(
                                    state: isApproved
                                        ? _StepDotState.done
                                        : _StepDotState.upcoming,
                                    title: 'Approved',
                                    subtitle: 'You start receiving jobs',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    KhActionButton.outlined(
                      label: 'Update documents',
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.workerDocumentUpload,
                          arguments: worker,
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    KhActionButton.mint(
                      label: 'Contact support',
                      icon: Icons.support_agent_rounded,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.aiChatbot);
                      },
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.workerDashboard,
                        );
                      },
                      child: const Text(
                        'Preview approved dashboard',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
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

enum _StepDotState { done, active, rejected, upcoming }

class _StatusStepRow extends StatelessWidget {
  final _StepDotState state;
  final String title;
  final String subtitle;

  const _StatusStepRow({
    required this.state,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    Widget circle;
    switch (state) {
      case _StepDotState.done:
        circle = Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        );
        break;
      case _StepDotState.active:
        circle = Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
        );
        break;
      case _StepDotState.rejected:
        circle = Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.emergency,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
        );
        break;
      case _StepDotState.upcoming:
        circle = Container(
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

    final isUpcoming = state == _StepDotState.upcoming;
    return Row(
      children: [
        circle,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isUpcoming ? FontWeight.w500 : FontWeight.w700,
                  color: isUpcoming ? AppColors.textSecondary : AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
