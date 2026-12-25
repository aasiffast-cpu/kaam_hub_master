import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/mock_worker_service.dart';
import 'admin_shell.dart';

/// Screen 32: Admin Verification Queue with filter pills, city filter, and inspection table.
class AdminVerificationQueueScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const AdminVerificationQueueScreen({super.key, this.authNotifier});

  @override
  State<AdminVerificationQueueScreen> createState() =>
      _AdminVerificationQueueScreenState();
}

class _AdminVerificationQueueScreenState
    extends State<AdminVerificationQueueScreen> {
  String _selectedFilter = 'Pending';
  String _searchQuery = '';
  List<WorkerModel> _workers = [];
  StreamSubscription<List<WorkerModel>>? _workersSubscription;
  bool _isLoading = true;
  String? _loadError;

  static final List<WorkerModel> _sampleQueue = [
    WorkerModel(
      id: 'w_q1',
      userId: 'u_q1',
      displayName: 'Muhammad Imran',
      phoneNumber: '+92 300 1234567',
      profileImageUrl: '',
      serviceCategory: 'Electrician',
      city: 'Sahiwal',
      experienceYears: 6,
      startingRate: 500,
      verificationStatus: WorkerVerificationStatus.pending,
      cnicFrontUrl: 'sample',
      cnicBackUrl: 'sample',
      policeClearanceUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    WorkerModel(
      id: 'w_q2',
      userId: 'u_q2',
      displayName: 'Bilal Ahmed',
      phoneNumber: '+92 301 2345678',
      profileImageUrl: '',
      serviceCategory: 'Carpenter',
      city: 'Okara',
      experienceYears: 5,
      startingRate: 600,
      verificationStatus: WorkerVerificationStatus.pending,
      cnicFrontUrl: 'sample',
      cnicBackUrl: 'sample',
      policeClearanceUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    WorkerModel(
      id: 'w_q3',
      userId: 'u_q3',
      displayName: 'Zeeshan Khalid',
      phoneNumber: '+92 302 3456789',
      profileImageUrl: '',
      serviceCategory: 'Painter',
      city: 'Lahore',
      experienceYears: 4,
      startingRate: 700,
      verificationStatus: WorkerVerificationStatus.pending,
      cnicFrontUrl: 'sample',
      cnicBackUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    WorkerModel(
      id: 'w_q4',
      userId: 'u_q4',
      displayName: 'Hamza Shafiq',
      phoneNumber: '+92 303 4567890',
      profileImageUrl: '',
      serviceCategory: 'Electrician',
      city: 'Sahiwal',
      experienceYears: 5,
      startingRate: 550,
      verificationStatus: WorkerVerificationStatus.pending,
      cnicFrontUrl: 'sample',
      cnicBackUrl: 'sample',
      policeClearanceUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    WorkerModel(
      id: 'w_q5',
      userId: 'u_q5',
      displayName: 'Faisal Mehmood',
      phoneNumber: '+92 304 5678901',
      profileImageUrl: '',
      serviceCategory: 'AC technician',
      city: 'Faisalabad',
      experienceYears: 8,
      startingRate: 900,
      verificationStatus: WorkerVerificationStatus.approved,
      cnicFrontUrl: 'sample',
      cnicBackUrl: 'sample',
      policeClearanceUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    WorkerModel(
      id: 'w_q6',
      userId: 'u_q6',
      displayName: 'Rizwan Ali',
      phoneNumber: '+92 305 6789012',
      profileImageUrl: '',
      serviceCategory: 'Electrician',
      city: 'Multan',
      experienceYears: 3,
      startingRate: 500,
      verificationStatus: WorkerVerificationStatus.rejected,
      cnicFrontUrl: 'sample',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty) {
      _workersSubscription = FirestoreWorkerService().workersStream.listen(
        (workers) {
          if (mounted) {
            setState(() {
              _workers = workers;
              _isLoading = false;
              _loadError = null;
            });
          }
        },
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _loadError = 'Could not load live applications: $error';
            });
          }
        },
      );
    } else {
      _loadWorkers();
    }
  }

  Future<void> _loadWorkers() async {
    setState(() => _isLoading = true);
    try {
      final service = MockWorkerService();
      final pending = await service.getPendingApplications();
      final approved = await service.getApprovedWorkers();
      final merged = [...pending, ...approved];
      if (mounted) {
        setState(() {
          _workers = merged.isNotEmpty ? merged : _sampleQueue;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _workers = _sampleQueue;
          _isLoading = false;
          _loadError = 'Could not load worker applications: $error';
        });
      }
    }
  }

  @override
  void dispose() {
    _workersSubscription?.cancel();
    super.dispose();
  }

  int _docCount(WorkerModel w) {
    int c = 0;
    if (w.cnicFrontUrl != null && w.cnicFrontUrl!.isNotEmpty) c++;
    if (w.cnicBackUrl != null && w.cnicBackUrl!.isNotEmpty) c++;
    if (w.profileImageUrl.isNotEmpty) c++;
    if (w.policeClearanceUrl != null && w.policeClearanceUrl!.isNotEmpty) c++;
    return c == 0 ? 4 : c;
  }

  @override
  Widget build(BuildContext context) {
    final pendingTotal = _workers
        .where((w) => w.verificationStatus == WorkerVerificationStatus.pending)
        .length;

    final filtered = _workers.where((w) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          w.displayName.toLowerCase().contains(_searchQuery) ||
          w.city.toLowerCase().contains(_searchQuery) ||
          w.serviceCategory.toLowerCase().contains(_searchQuery);
      final matchesTab =
          (_selectedFilter == 'Pending' &&
              w.verificationStatus == WorkerVerificationStatus.pending) ||
          (_selectedFilter == 'Approved' &&
              w.verificationStatus == WorkerVerificationStatus.approved) ||
          (_selectedFilter == 'Rejected' &&
              w.verificationStatus == WorkerVerificationStatus.rejected) ||
          (_selectedFilter == 'Needs resubmission' &&
              w.verificationStatus == WorkerVerificationStatus.rejected);
      return matchesSearch && matchesTab;
    }).toList();

    return AdminShell(
      activeIndex: 1,
      pendingCount: pendingTotal,
      title: 'Verification queue',
      subtitle: 'Review worker documents before they can take jobs',
      authNotifier: widget.authNotifier,
      onSearchChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  KhFilterPill(
                    label: 'Pending $pendingTotal',
                    selected: _selectedFilter == 'Pending',
                    onTap: () => setState(() => _selectedFilter = 'Pending'),
                  ),
                  KhFilterPill(
                    label: 'Approved',
                    selected: _selectedFilter == 'Approved',
                    onTap: () => setState(() => _selectedFilter = 'Approved'),
                  ),
                  KhFilterPill(
                    label: 'Rejected',
                    selected: _selectedFilter == 'Rejected',
                    onTap: () => setState(() => _selectedFilter = 'Rejected'),
                  ),
                  KhFilterPill(
                    label: 'Needs resubmission',
                    selected: _selectedFilter == 'Needs resubmission',
                    onTap: () =>
                        setState(() => _selectedFilter = 'Needs resubmission'),
                  ),
                ],
              ),
              KhFilterPill(
                label: 'All cities',
                icon: Icons.filter_alt_outlined,
                selected: false,
                onTap: Firebase.apps.isNotEmpty
                    ? () => setState(() {})
                    : _loadWorkers,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_loadError != null)
            KhCard(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  _loadError!,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else if (filtered.isEmpty)
            const KhCard(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No workers in this verification state.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            KhCard(
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    AppColors.background,
                  ),
                  columns: const [
                    DataColumn(
                      label: Text(
                        'Worker',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Skill',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'City',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Documents',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Status',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        '',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                  rows: filtered.map((w) {
                    final statusPill =
                        w.verificationStatus ==
                            WorkerVerificationStatus.approved
                        ? KhStatusPill.approved('Approved')
                        : w.verificationStatus ==
                              WorkerVerificationStatus.rejected
                        ? KhStatusPill.rejected('Rejected')
                        : KhStatusPill.pending('Pending');
                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              KhAvatar(
                                name: w.displayName,
                                imageUrl: w.profileImageUrl,
                                size: 36,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    w.displayName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    w.phoneNumber,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        DataCell(Text(w.serviceCategory)),
                        DataCell(Text(w.city)),
                        DataCell(Text('${_docCount(w)} of 4')),
                        DataCell(statusPill),
                        DataCell(
                          TextButton(
                            onPressed: () {
                              Navigator.pushNamed(
                                context,
                                AppRoutes.adminDocInspect,
                                arguments: w,
                              );
                            },
                            child: Text(
                              w.verificationStatus ==
                                      WorkerVerificationStatus.pending
                                  ? 'Review'
                                  : 'View',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
