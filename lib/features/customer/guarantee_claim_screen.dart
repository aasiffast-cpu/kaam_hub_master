import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';
import '../../services/cloud_media_storage_service.dart';
import '../../services/firestore_report_service.dart';
import '../../services/firestore_request_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/mock_request_service.dart';
import '../../services/mock_support_services.dart';

/// Screen 18: 7-day guarantee claim screen matching KaamHub app screens.html.
class GuaranteeClaimScreen extends StatefulWidget {
  final String? requestId;
  final String? workerName;
  final String? serviceTitle;
  final AuthNotifier? authNotifier;

  const GuaranteeClaimScreen({
    super.key,
    this.requestId,
    this.workerName,
    this.serviceTitle,
    this.authNotifier,
  });

  @override
  State<GuaranteeClaimScreen> createState() => _GuaranteeClaimScreenState();
}

class _GuaranteeClaimScreenState extends State<GuaranteeClaimScreen> {
  final TextEditingController _issueController = TextEditingController();
  String _selectedReason = 'Same problem again';
  bool _sameWorker = true;
  String? _proofUrl;
  bool _isSubmitting = false;

  static const List<String> _reasons = [
    'Same problem again',
    'New damage',
    'Poor quality',
  ];

  @override
  void dispose() {
    _issueController.dispose();
    super.dispose();
  }

  Future<void> _submitClaim() async {
    setState(() => _isSubmitting = true);
    final user = widget.authNotifier?.currentUser;
    final reasonText =
        '[$_selectedReason | ${_sameWorker ? "Same worker" : "Another worker"}] ${_issueController.text.trim().isEmpty ? "Issue recurred within 7-day guarantee window." : _issueController.text.trim()}';

    try {
      final actorId = user?.uid ?? 'cust_guest';
      String finalReason = reasonText;
      if (_proofUrl != null && _proofUrl!.isNotEmpty) {
        final uploadedProof = await CloudMediaStorageService().uploadClaimProof(
          requestId: widget.requestId ?? 'claim_${DateTime.now().millisecondsSinceEpoch}',
          actorId: actorId,
          mediaDataUrl: _proofUrl!,
        );
        finalReason = '$reasonText | Proof: $uploadedProof';
      }

      if (widget.requestId != null && widget.requestId!.isNotEmpty) {
        if (Firebase.apps.isNotEmpty) {
          await FirestoreRequestService().disputeRequest(
            requestId: widget.requestId!,
            actorId: actorId,
            reason: finalReason,
          );
        } else {
          await MockRequestService().disputeRequest(
            requestId: widget.requestId!,
            actorId: actorId,
            reason: finalReason,
          );
        }
      }
      if (Firebase.apps.isNotEmpty) {
        await FirestoreReportService().submitReport(
          reporterId: actorId,
          reporterName: user?.name ?? 'Customer',
          reportedUserId: widget.workerName ?? 'worker',
          reportedUserName: widget.workerName ?? 'Service Worker',
          reason: _selectedReason,
          details: finalReason,
          requestId: widget.requestId,
        );
      } else {
        await MockReportService().submitReport(
          reporterId: actorId,
          reporterName: user?.name ?? 'Customer',
          reportedUserId: widget.workerName ?? 'worker',
          reportedUserName: widget.workerName ?? 'Service Worker',
          reason: _selectedReason,
          details: finalReason,
          requestId: widget.requestId,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(
              '7-day guarantee claim submitted. Support will review within 24 hours.'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Could not submit claim: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workerName = widget.workerName ?? 'Ali Raza';
    final serviceTitle = widget.serviceTitle ?? 'Tap leak repair';
    final reqDisplay = widget.requestId ?? 'KH-2031';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(
              title: '7-day guarantee',
              subtitle: 'Free repair if the same issue returns',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KhCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              KhAvatar(
                                name: workerName,
                                size: 48,
                                backgroundColor: AppColors.verifiedBg,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$serviceTitle · $reqDisplay',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '$workerName · Completed recently',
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
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: const LinearProgressIndicator(
                              value: 0.29,
                              minHeight: 8,
                              backgroundColor: AppColors.primaryTint,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primary),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '7-day coverage active',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              KhStatusPill(
                                label: '5 days left',
                                backgroundColor: AppColors.primaryTint,
                                textColor: AppColors.primaryDark,
                                icon: Icons.verified_user_outlined,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'What went wrong?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _reasons
                          .map((r) => KhFilterPill(
                                label: r,
                                selected: _selectedReason == r,
                                onTap: () =>
                                    setState(() => _selectedReason = r),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _issueController,
                      label: 'Describe the issue',
                      hintText:
                          'The tap under the sink started dripping again...',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Add proof',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _ProofSlot(
                          icon: Icons.image_outlined,
                          label: _proofUrl != null ? 'Added' : 'Photo',
                          filled: _proofUrl != null,
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Upload Proof Photo',
                            onImageSelected: (u) =>
                                setState(() => _proofUrl = u),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _ProofSlot(
                          icon: Icons.videocam_outlined,
                          label: 'Video',
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Upload Proof Video',
                            onImageSelected: (u) =>
                                setState(() => _proofUrl = u),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Add Proof',
                            onImageSelected: (u) =>
                                setState(() => _proofUrl = u),
                          ),
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_rounded,
                                    color: AppColors.primary, size: 22),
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
                    const SizedBox(height: 14),
                    const Text(
                      'Who should fix it?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _WorkerChoiceCard(
                            title: 'Same worker',
                            subtitle: workerName,
                            selected: _sameWorker,
                            onTap: () => setState(() => _sameWorker = true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WorkerChoiceCard(
                            title: 'Another worker',
                            subtitle: 'We assign one',
                            selected: !_sameWorker,
                            onTap: () => setState(() => _sameWorker = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      padding: const EdgeInsets.all(12),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Our team reviews claims within 24 hours. The repair visit is free.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    KhActionButton.primary(
                      label: 'Submit claim',
                      icon: Icons.verified_user_outlined,
                      isLoading: _isSubmitting,
                      onPressed: _submitClaim,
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

class _ProofSlot extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _ProofSlot({
    required this.icon,
    required this.label,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: filled ? AppColors.primaryTint : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: filled ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: filled ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkerChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _WorkerChoiceCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return KhCard(
      color: selected ? AppColors.primaryTint : AppColors.surface,
      borderColor: selected ? AppColors.primary : AppColors.cardBorder,
      borderWidth: 1.5,
      radius: 14,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.cardBorder,
                width: 2,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
