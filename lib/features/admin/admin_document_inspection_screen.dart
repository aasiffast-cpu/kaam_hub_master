import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../core/widgets/media_zoom_dialog.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/mock_worker_service.dart';
import 'admin_shell.dart';

/// Screen 33: Document Inspection screen with zoom/rotate viewer, 4 thumbnail slots,
/// interactive verification checklist, note field, and Approve / Request resubmission / Reject actions.
class AdminDocumentInspectionScreen extends StatefulWidget {
  final WorkerModel? worker;
  final AuthNotifier? authNotifier;

  const AdminDocumentInspectionScreen({
    super.key,
    this.worker,
    this.authNotifier,
  });

  @override
  State<AdminDocumentInspectionScreen> createState() =>
      _AdminDocumentInspectionScreenState();
}

class _AdminDocumentInspectionScreenState
    extends State<AdminDocumentInspectionScreen> {
  final TextEditingController _noteController = TextEditingController();
  int _selectedDocIndex = 0;
  double _zoom = 1.0;
  int _quarterTurns = 0;
  bool _isSaving = false;

  final List<bool> _checks = [true, true, true, false];
  static const _checkLabels = [
    'Name matches CNIC',
    'CNIC number is readable and valid',
    'Selfie matches CNIC photo',
    'Skill proof looks genuine',
  ];

  late final WorkerModel _worker;

  @override
  void initState() {
    super.initState();
    _worker = widget.worker ??
        WorkerModel(
          id: 'w_demo_imran',
          userId: 'u_demo_imran',
          displayName: 'Muhammad Imran',
          phoneNumber: '+92 300 1234567',
          profileImageUrl: '',
          serviceCategory: 'Electrician',
          city: 'Sahiwal',
          experienceYears: 6,
          startingRate: 500,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<_DocSlot> get _slots => [
        _DocSlot('CNIC front', _worker.cnicFrontUrl),
        _DocSlot('CNIC back', _worker.cnicBackUrl),
        _DocSlot(
          'Selfie with CNIC',
          _worker.profileImageUrl.isNotEmpty ? _worker.profileImageUrl : null,
        ),
        _DocSlot('Skill certificate', _worker.policeClearanceUrl),
      ];

  Future<void> _decide(WorkerVerificationStatus status, String message) async {
    setState(() => _isSaving = true);
    try {
      final service = Firebase.apps.isNotEmpty
          ? FirestoreWorkerService()
          : MockWorkerService();
      await service.setVerificationStatus(
        workerId: _worker.id,
        status: status,
        rejectionReason: _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : (status == WorkerVerificationStatus.rejected ? message : null),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: status == WorkerVerificationStatus.approved
              ? AppColors.primary
              : AppColors.emergency,
          content: Text(message),
        ),
      );
      Navigator.pushReplacementNamed(context, AppRoutes.adminVerifyQueue);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emergency,
          content: Text('Could not update status: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _slots;
    final activeSlot = slots[_selectedDocIndex];

    return AdminShell(
      activeIndex: 1,
      pendingCount: 12,
      title: 'Review: ${_worker.displayName}',
      subtitle: 'Inspect each document, then decide',
      backLabel: 'Back to queue',
      onBack: () => Navigator.pushReplacementNamed(context, AppRoutes.adminVerifyQueue),
      authNotifier: widget.authNotifier,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTwoCol = constraints.maxWidth >= 800;

          final viewerColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KhCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activeSlot.label,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        KhStatusPill.approved('${_selectedDocIndex + 1} of 4'),
                        const SizedBox(width: 10),
                        KhIconBoxButton(
                          icon: Icons.zoom_in_rounded,
                          size: 40,
                          onTap: () => setState(() => _zoom = (_zoom + 0.25).clamp(1.0, 2.5)),
                        ),
                        const SizedBox(width: 8),
                        KhIconBoxButton(
                          icon: Icons.zoom_out_rounded,
                          size: 40,
                          onTap: () => setState(() => _zoom = (_zoom - 0.25).clamp(1.0, 2.5)),
                        ),
                        const SizedBox(width: 8),
                        KhIconBoxButton(
                          icon: Icons.rotate_right_rounded,
                          size: 40,
                          onTap: () => setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
                        ),
                        const SizedBox(width: 8),
                        KhIconBoxButton(
                          icon: Icons.visibility_outlined,
                          size: 40,
                          onTap: () {
                            if (activeSlot.url != null && activeSlot.url!.isNotEmpty) {
                              showMediaZoomDialog(
                                context,
                                url: activeSlot.url!,
                                title: activeSlot.label,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 330,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppConstants.radius14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: activeSlot.url != null && activeSlot.url!.isNotEmpty
                          ? GestureDetector(
                              onTap: () => showMediaZoomDialog(
                                context,
                                url: activeSlot.url!,
                                title: activeSlot.label,
                              ),
                              child: Center(
                                child: Transform.scale(
                                  scale: _zoom,
                                  child: RotatedBox(
                                    quarterTurns: _quarterTurns,
                                    child: SmartMediaImage(
                                      url: activeSlot.url!,
                                      fit: BoxFit.contain,
                                      fallback:
                                          _DocPlaceholder(label: activeSlot.label),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : _DocPlaceholder(label: '${activeSlot.label} · document preview'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: List.generate(slots.length, (i) {
                  final selected = i == _selectedDocIndex;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _selectedDocIndex = i;
                        _zoom = 1.0;
                        _quarterTurns = 0;
                      }),
                      child: Container(
                        margin: EdgeInsets.only(right: i < slots.length - 1 ? 10 : 0),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? AppColors.primary : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: Container(
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.photo_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                slots[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );

          final inspectorColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KhCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        KhAvatar(
                          name: _worker.displayName,
                          imageUrl: _worker.profileImageUrl,
                          size: 48,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _worker.displayName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${_worker.serviceCategory} · ${_worker.city}',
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
                    _KeyValueRow('Phone', _worker.phoneNumber),
                    const SizedBox(height: 8),
                    _KeyValueRow(
                      'CNIC entered',
                      (_worker.cnicNumber?.trim().isNotEmpty ?? false)
                          ? _worker.cnicNumber!.trim()
                          : 'Not provided',
                    ),
                    const SizedBox(height: 8),
                    _KeyValueRow(
                      'Submitted',
                      '${_worker.updatedAt.day}/${_worker.updatedAt.month}/${_worker.updatedAt.year}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              KhCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Checks',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_checkLabels.length, (i) {
                      final checked = _checks[i];
                      return Padding(
                        padding: EdgeInsets.only(bottom: i < 3 ? 10 : 0),
                        child: InkWell(
                          onTap: () => setState(() => _checks[i] = !checked),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: checked ? AppColors.primary : AppColors.surface,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: checked ? AppColors.primary : AppColors.cardBorder,
                                    width: 2,
                                  ),
                                ),
                                child: checked
                                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _checkLabels[i],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              KhInputBox(
                controller: _noteController,
                label: 'Note to worker (optional)',
                hintText: 'Add review feedback if needed...',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              KhActionButton.primary(
                label: 'Approve worker',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _isSaving
                    ? null
                    : () => _decide(
                          WorkerVerificationStatus.approved,
                          '${_worker.displayName} approved and verified.',
                        ),
              ),
              const SizedBox(height: 10),
              KhActionButton.amber(
                label: 'Request resubmission',
                icon: Icons.refresh_rounded,
                onPressed: _isSaving
                    ? null
                    : () => _decide(
                          WorkerVerificationStatus.rejected,
                          'Requested document resubmission from ${_worker.displayName}.',
                        ),
              ),
              const SizedBox(height: 10),
              KhActionButton.outlined(
                label: 'Reject',
                icon: Icons.close_rounded,
                foregroundColor: AppColors.emergency,
                onPressed: _isSaving
                    ? null
                    : () => _decide(
                          WorkerVerificationStatus.rejected,
                          'Application for ${_worker.displayName} rejected.',
                        ),
              ),
            ],
          );

          if (isTwoCol) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 16, child: viewerColumn),
                const SizedBox(width: 20),
                SizedBox(width: 340, child: inspectorColumn),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              viewerColumn,
              const SizedBox(height: 16),
              inspectorColumn,
            ],
          );
        },
      ),
    );
  }
}

class _DocSlot {
  final String label;
  final String? url;
  const _DocSlot(this.label, this.url);
}

class _DocPlaceholder extends StatelessWidget {
  final String label;
  const _DocPlaceholder({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo_outlined, size: 28, color: AppColors.textSecondary),
          const SizedBox(height: 6),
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

class _KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  const _KeyValueRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
