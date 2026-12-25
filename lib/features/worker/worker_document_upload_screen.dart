import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/cloud_media_storage_service.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_worker_service.dart';

/// Screen 24: Join as a worker — Step 2 of 3 · Documents.
/// Preserves mandatory 4-document submission to FirestoreWorkerService / MockWorkerService.
class WorkerDocumentUploadScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final WorkerModel? existingWorker;

  const WorkerDocumentUploadScreen({
    super.key,
    this.authNotifier,
    this.existingWorker,
  });

  @override
  State<WorkerDocumentUploadScreen> createState() =>
      _WorkerDocumentUploadScreenState();
}

class _WorkerDocumentUploadScreenState
    extends State<WorkerDocumentUploadScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _cnicController = TextEditingController();

  String _selectedSkill = 'Electrician';
  final List<String> _skills = const [
    'Electrician',
    'Plumber',
    'AC repair',
    'Carpenter',
    'Painter',
  ];

  String? _profileImageUrl;
  String? _cnicFrontUrl;
  String? _cnicBackUrl;
  String? _policeClearanceUrl;

  bool _isSubmitting = false;
  String? _validationError;

  static const String _defaultProfileSample =
      'https://images.unsplash.com/photo-1540569014015-19a7be504e3a?auto=format&fit=crop&q=80&w=400';
  static const String _defaultCnicFrontSample =
      'https://images.unsplash.com/photo-1568602471122-7832951cc4c5?auto=format&fit=crop&q=80&w=800';
  static const String _defaultCnicBackSample =
      'https://images.unsplash.com/photo-1544717305-2782549b5136?auto=format&fit=crop&q=80&w=800';
  static const String _defaultPoliceClearanceSample =
      'https://images.unsplash.com/photo-1589829545856-d10d557cf95f?auto=format&fit=crop&q=80&w=800';

  bool get _hasFirebase => Firebase.apps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final user = widget.authNotifier?.currentUser;
    _nameController.text =
        widget.existingWorker?.displayName ?? user?.name ?? 'Muhammad Imran';
    _cnicController.text = widget.existingWorker?.cnicNumber ?? '';
    if (widget.existingWorker != null &&
        _skills.contains(widget.existingWorker!.serviceCategory)) {
      _selectedSkill = widget.existingWorker!.serviceCategory;
    }
    _loadExistingWorkerData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cnicController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingWorkerData() async {
    final user = widget.authNotifier?.currentUser;
    WorkerModel? worker = widget.existingWorker;

    if (worker == null && user != null) {
      if (_hasFirebase) {
        worker = await FirestoreWorkerService().getWorkerByUserId(user.uid);
      } else {
        worker = await MockWorkerService().getWorkerByUserId(user.uid);
      }
    }

    if (worker != null && mounted) {
      setState(() {
        if (worker!.displayName.isNotEmpty) {
          _nameController.text = worker.displayName;
        }
        if (_skills.contains(worker.serviceCategory)) {
          _selectedSkill = worker.serviceCategory;
        }
        if (worker.profileImageUrl.isNotEmpty) {
          _profileImageUrl = worker.profileImageUrl;
        }
        if (worker.cnicNumber != null && worker.cnicNumber!.isNotEmpty) {
          _cnicController.text = worker.cnicNumber!;
        }
        _cnicFrontUrl = worker.cnicFrontUrl;
        _cnicBackUrl = worker.cnicBackUrl;
        _policeClearanceUrl = worker.policeClearanceUrl;
      });
    }
  }

  int get _uploadedCount {
    int count = 0;
    if (_cnicFrontUrl != null && _cnicFrontUrl!.isNotEmpty) count++;
    if (_cnicBackUrl != null && _cnicBackUrl!.isNotEmpty) count++;
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) count++;
    if (_policeClearanceUrl != null && _policeClearanceUrl!.isNotEmpty) count++;
    return count;
  }

  void _pickDocument({
    required String title,
    required String docKey,
    required String defaultPreset,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Upload $title',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Select an upload method or attach a verified document:',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                if (kDebugMode)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.verified_rounded, color: AppColors.primary),
                    ),
                    title: const Text(
                      'Attach Verified Sample Document',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text('Debug-only demo attachment', style: TextStyle(fontSize: 12)),
                    onTap: () {
                      _setDocumentUrl(docKey, defaultPreset);
                      Navigator.pop(ctx);
                    },
                  ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.verifiedBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: AppColors.verifiedText),
                  ),
                  title: const Text(
                    'Take Photo with Camera',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text('Capture document corners clearly', style: TextStyle(fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final dataUrl = await ImagePickerService.pickImage(
                      source: ImageSource.camera,
                    );
                    if (dataUrl != null) _setDocumentUrl(docKey, dataUrl);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_library_rounded, color: AppColors.amberText),
                  ),
                  title: const Text(
                    'Select from Device Gallery',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text('JPG or PNG format', style: TextStyle(fontSize: 12)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final dataUrl = await ImagePickerService.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (dataUrl != null) _setDocumentUrl(docKey, dataUrl);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _setDocumentUrl(String docKey, String url) {
    setState(() {
      _validationError = null;
      switch (docKey) {
        case 'profile':
          _profileImageUrl = url;
          break;
        case 'cnic_front':
          _cnicFrontUrl = url;
          break;
        case 'cnic_back':
          _cnicBackUrl = url;
          break;
        case 'police_clearance':
          _policeClearanceUrl = url;
          break;
      }
    });
  }

  Future<void> _handleSubmit() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _validationError = 'Please enter your full name.');
      return;
    }
    final cnicText = _cnicController.text.trim();
    if (cnicText.isEmpty) {
      setState(() => _validationError = 'Please enter your CNIC number.');
      return;
    }
    if (_cnicFrontUrl == null || _cnicFrontUrl!.isEmpty) {
      setState(() => _validationError = 'Please upload CNIC front side.');
      return;
    }
    if (_cnicBackUrl == null || _cnicBackUrl!.isEmpty) {
      setState(() => _validationError = 'Please upload CNIC back side.');
      return;
    }
    if (_profileImageUrl == null || _profileImageUrl!.isEmpty) {
      setState(() => _validationError = 'Please upload Selfie holding CNIC.');
      return;
    }
    if (_policeClearanceUrl == null || _policeClearanceUrl!.isEmpty) {
      setState(() => _validationError = 'Please upload Police / Skill certificate.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationError = null;
    });

    try {
      final user = widget.authNotifier?.currentUser;
      final workerId = widget.existingWorker?.id ??
          (user != null
              ? 'w_${user.uid}'
              : 'w_pending_${DateTime.now().millisecondsSinceEpoch}');

      final workerService =
          _hasFirebase ? FirestoreWorkerService() : MockWorkerService();

      // Upload all 4 verification documents to dual-cloud storage (Cloudinary + Firebase Storage)
      final storage = CloudMediaStorageService();
      final uploadedDocs = await Future.wait<String>([
        storage.uploadWorkerDocument(
          workerId: workerId,
          docType: 'profile_selfie',
          dataUrl: _profileImageUrl!,
        ),
        storage.uploadWorkerDocument(
          workerId: workerId,
          docType: 'cnic_front',
          dataUrl: _cnicFrontUrl!,
        ),
        storage.uploadWorkerDocument(
          workerId: workerId,
          docType: 'cnic_back',
          dataUrl: _cnicBackUrl!,
        ),
        storage.uploadWorkerDocument(
          workerId: workerId,
          docType: 'police_clearance',
          dataUrl: _policeClearanceUrl!,
        ),
      ]);
      final profileUrl = uploadedDocs[0];
      final cnicFrontUrl = uploadedDocs[1];
      final cnicBackUrl = uploadedDocs[2];
      final policeClearanceUrl = uploadedDocs[3];

      final existing = await workerService.getWorkerById(workerId);
      WorkerModel submittedWorker;

      if (existing == null) {
        submittedWorker = WorkerModel(
          id: workerId,
          userId: user?.uid ?? 'u_worker',
          displayName: _nameController.text.trim(),
          phoneNumber: user?.phoneNumber ?? '+92 300 1234567',
          profileImageUrl: profileUrl,
          serviceCategory: _selectedSkill,
          city: LocationService().selectedCity.name,
          experienceYears: 5,
          startingRate: 500,
          verificationStatus: WorkerVerificationStatus.pending,
          cnicNumber: cnicText,
          cnicFrontUrl: cnicFrontUrl,
          cnicBackUrl: cnicBackUrl,
          policeClearanceUrl: policeClearanceUrl,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await workerService.registerWorker(submittedWorker);
      } else {
        await workerService.submitVerificationDocuments(
          workerId: workerId,
          profileImageUrl: profileUrl,
          cnicFrontUrl: cnicFrontUrl,
          cnicBackUrl: cnicBackUrl,
          policeClearanceUrl: policeClearanceUrl,
          cnicNumber: cnicText,
        );
        submittedWorker = existing.copyWith(
          displayName: _nameController.text.trim(),
          serviceCategory: _selectedSkill,
          profileImageUrl: profileUrl,
          cnicNumber: cnicText,
          cnicFrontUrl: cnicFrontUrl,
          cnicBackUrl: cnicBackUrl,
          policeClearanceUrl: policeClearanceUrl,
          verificationStatus: WorkerVerificationStatus.pending,
        );
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.workerApplicationStatus,
        arguments: submittedWorker,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _validationError = 'Failed to submit documents: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = 0.66 + (_uploadedCount * 0.085);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(
              title: 'Join as a worker',
              subtitle: 'Step 2 of 3 · Documents',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 8px Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.66, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.primaryTint,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 16),

                    KhInputBox(
                      controller: _nameController,
                      label: 'Full name',
                      hintText: 'Muhammad Imran',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 14),

                    KhInputBox(
                      controller: _cnicController,
                      label: 'CNIC number',
                      hintText: '35201-1234567-1',
                      icon: Icons.badge_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Your skills',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _skills.map((skill) {
                        return KhFilterPill(
                          label: skill,
                          selected: _selectedSkill == skill,
                          onTap: () => setState(() => _selectedSkill = skill),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    const Text(
                      'Upload documents',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _DocUploadBox(
                            title: 'CNIC front',
                            isUploaded:
                                _cnicFrontUrl != null && _cnicFrontUrl!.isNotEmpty,
                            onTap: () => _pickDocument(
                              title: 'CNIC front',
                              docKey: 'cnic_front',
                              defaultPreset: _defaultCnicFrontSample,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DocUploadBox(
                            title: 'CNIC back',
                            isUploaded:
                                _cnicBackUrl != null && _cnicBackUrl!.isNotEmpty,
                            onTap: () => _pickDocument(
                              title: 'CNIC back',
                              docKey: 'cnic_back',
                              defaultPreset: _defaultCnicBackSample,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _DocUploadBox(
                            title: 'Selfie holding CNIC',
                            isUploaded: _profileImageUrl != null &&
                                _profileImageUrl!.isNotEmpty,
                            onTap: () => _pickDocument(
                              title: 'Selfie holding CNIC',
                              docKey: 'profile',
                              defaultPreset: _defaultProfileSample,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DocUploadBox(
                            title: 'Police / Skill cert.',
                            isUploaded: _policeClearanceUrl != null &&
                                _policeClearanceUrl!.isNotEmpty,
                            onTap: () => _pickDocument(
                              title: 'Police Clearance / Skill certificate',
                              docKey: 'police_clearance',
                              defaultPreset: _defaultPoliceClearanceSample,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_validationError != null) ...[
                      const SizedBox(height: 12),
                      KhCard(
                        color: AppColors.emergencyBg,
                        borderColor: AppColors.emergencyBorder,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.emergency,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _validationError!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emergencyDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    KhCard(
                      color: AppColors.primaryTint,
                      borderColor: AppColors.primaryTintBorder,
                      padding: const EdgeInsets.all(12),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Only KaamHub admins can see your documents. They are used for verification only.',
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
                      label: 'Submit for verification',
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : _handleSubmit,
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

class _DocUploadBox extends StatelessWidget {
  final String title;
  final bool isUploaded;
  final VoidCallback onTap;

  const _DocUploadBox({
    required this.title,
    required this.isUploaded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isUploaded ? AppColors.primaryTint : AppColors.surface,
      borderRadius: BorderRadius.circular(AppConstants.radius14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radius14),
        child: Container(
          height: 104,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radius14),
            border: Border.all(
              color: isUploaded ? AppColors.primaryTintBorder : AppColors.primary,
              width: isUploaded ? 1.5 : 1.8,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isUploaded ? Icons.check_rounded : Icons.upload_rounded,
                size: 22,
                color: AppColors.primary,
              ),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isUploaded ? AppColors.primaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isUploaded ? 'Uploaded' : 'Tap to upload',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
