import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_report_service.dart';
import '../../services/mock_support_services.dart';

/// Screen for filing complaints/reports against suspicious activity or users.
class ReportScreen extends StatefulWidget {
  final String reportedUserId;
  final String reportedUserName;
  final String? conversationId;
  final String? requestId;
  final AuthNotifier? authNotifier;

  const ReportScreen({
    super.key,
    required this.reportedUserId,
    required this.reportedUserName,
    this.conversationId,
    this.requestId,
    this.authNotifier,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final TextEditingController _detailsController = TextEditingController();

  String _selectedReason = 'Overcharging / Off-platform Payment Request';
  bool _isSubmitting = false;

  static const List<String> _reportReasons = [
    'Overcharging / Off-platform Payment Request',
    'Unprofessional / Rude Behavior',
    'Did Not Show Up / No Show',
    'Fake Document / Fraudulent Account',
    'Incomplete or Damaged Work',
    'Other Security Concern',
  ];

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    final user = widget.authNotifier?.currentUser;
    setState(() => _isSubmitting = true);

    try {
      if (Firebase.apps.isNotEmpty) {
        await FirestoreReportService().submitReport(
          reporterId: user?.uid ?? '',
          reporterName: user?.name ?? 'Anonymous User',
          reportedUserId: widget.reportedUserId,
          reportedUserName: widget.reportedUserName,
          reason: _selectedReason,
          details: _detailsController.text.trim().isEmpty
              ? null
              : _detailsController.text.trim(),
          conversationId: widget.conversationId,
          requestId: widget.requestId,
        );
      } else {
        await MockReportService().submitReport(
          reporterId: user?.uid ?? '',
          reporterName: user?.name ?? 'Anonymous User',
          reportedUserId: widget.reportedUserId,
          reportedUserName: widget.reportedUserName,
          reason: _selectedReason,
          details: _detailsController.text.trim().isEmpty
              ? null
              : _detailsController.text.trim(),
          conversationId: widget.conversationId,
          requestId: widget.requestId,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.primary,
          content: Text('Report submitted successfully. KaamHub Admin will review it.'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.emergency,
            content: Text('Failed to submit report: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(title: 'Report ${widget.reportedUserName}'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KhCard(
                      color: AppColors.emergencyBg,
                      borderColor: AppColors.emergencyBorder,
                      child: Row(
                        children: [
                          const Icon(Icons.shield_outlined, color: AppColors.emergency, size: 26),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Filing report against ${widget.reportedUserName}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.emergencyDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Reports are confidential and inspected by KaamHub Administrators.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Select primary reason',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._reportReasons.map((reason) {
                      final isSelected = _selectedReason == reason;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: KhCard(
                          onTap: () => setState(() => _selectedReason = reason),
                          color: isSelected ? AppColors.emergencyBg : AppColors.surface,
                          borderColor: isSelected ? AppColors.emergency : AppColors.cardBorder,
                          borderWidth: isSelected ? 1.5 : 1,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: isSelected ? AppColors.emergency : AppColors.textMuted,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  reason,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? AppColors.emergencyDark : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    KhInputBox(
                      controller: _detailsController,
                      label: 'Additional incident details (optional)',
                      hintText: 'Provide details, timestamps, or quotes related to this issue...',
                      maxLines: 4,
                    ),
                    const SizedBox(height: 20),
                    KhActionButton.emergency(
                      label: _isSubmitting ? 'Submitting...' : 'Submit official report',
                      icon: Icons.flag_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : _submitReport,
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
