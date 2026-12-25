import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/service_request_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/mock_request_service.dart';
import 'admin_shell.dart';

/// Screen 35: Bookings and claims management screen connected to FirestoreRequestService.
class AdminRequestsScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const AdminRequestsScreen({super.key, this.authNotifier});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  String _selectedFilter = 'All bookings';
  String _searchQuery = '';
  List<ServiceRequestModel> _requests = [];
  StreamSubscription<List<ServiceRequestModel>>? _requestsSubscription;
  bool _isLoading = true;
  String? _loadError;

  static final List<_DemoBookingRow> _fallbackRows = [
    const _DemoBookingRow(
      'KH-2043',
      'Ahmed Khan',
      'Muhammad Imran',
      'Wiring repair',
      'Sahiwal',
      'Standard',
      'In progress',
      'Rs 850',
    ),
    const _DemoBookingRow(
      'KH-2042',
      'Sana R.',
      'Waqas Iqbal',
      'Fan install',
      'Sahiwal',
      'Standard',
      'Completed',
      'Rs 1,100',
    ),
    const _DemoBookingRow(
      'KH-2041',
      'Kamran A.',
      'Hamza Shafiq',
      'Socket repair',
      'Sahiwal',
      'Emergency',
      'Completed',
      'Rs 1,250',
    ),
    const _DemoBookingRow(
      'KH-2040',
      'Ayesha N.',
      'Faisal Mehmood',
      'AC service',
      'Faisalabad',
      'Standard',
      'Completed',
      'Rs 2,500',
    ),
    const _DemoBookingRow(
      'KH-2031',
      'Ahmed Khan',
      'Ali Raza',
      'Tap leak',
      'Sahiwal',
      'Claim',
      'Open',
      'Rs 0',
    ),
    const _DemoBookingRow(
      'KH-2029',
      'Bushra T.',
      'Bilal Ahmed',
      'Door repair',
      'Okara',
      'Standard',
      'Dispute',
      'Rs 3,000',
    ),
    const _DemoBookingRow(
      'KH-2027',
      'Tariq M.',
      'Naveed Anwar',
      'Wall repair',
      'Multan',
      'Standard',
      'Cancelled',
      'Rs 0',
    ),
    const _DemoBookingRow(
      'KH-2026',
      'Hina S.',
      'Zeeshan Khalid',
      'Painting',
      'Lahore',
      'Standard',
      'Completed',
      'Rs 6,400',
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty) {
      _requestsSubscription = FirestoreRequestService()
          .allRequestsStream()
          .listen(
            (requests) {
              if (mounted) {
                setState(() {
                  _requests = requests;
                  _isLoading = false;
                  _loadError = null;
                });
              }
            },
            onError: (Object error) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _loadError = 'Could not load live bookings: $error';
                });
              }
            },
          );
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final list = await MockRequestService().getAllRequestsForAdmin();
      if (mounted) {
        setState(() {
          _requests = list;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Could not load bookings: $error';
        });
      }
    }
  }

  @override
  void dispose() {
    _requestsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _resolveDispute(
    ServiceRequestModel req,
    ServiceRequestStatus newStatus,
  ) async {
    if (Firebase.apps.isNotEmpty) {
      await FirestoreRequestService().updateStatus(req.id, newStatus);
    }
    if (Firebase.apps.isEmpty) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final disputeCount = _requests
        .where((r) => r.status == ServiceRequestStatus.disputed)
        .length;
    final claimsCount = _requests
        .where(
          (r) => r.disputeReason?.toLowerCase().contains('guarantee') ?? false,
        )
        .length;
    final now = DateTime.now();
    final emergencyCount = _requests
        .where(
          (r) =>
              r.createdAt.year == now.year &&
              r.createdAt.month == now.month &&
              r.createdAt.day == now.day &&
              (r.description.toLowerCase().contains('emergency') ||
                  (r.preferredTimeSlot?.toLowerCase().contains('urgent') ??
                      false)),
        )
        .length;

    return AdminShell(
      activeIndex: 3,
      pendingCount: _requests
          .where((request) => request.status == ServiceRequestStatus.requested)
          .length,
      title: 'Bookings and claims',
      subtitle: 'Track jobs, emergencies, guarantee claims and disputes',
      authNotifier: widget.authNotifier,
      onSearchChanged: (v) =>
          setState(() => _searchQuery = v.trim().toLowerCase()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 700 ? 3 : 1;
              final w = (constraints.maxWidth - (16 * (cols - 1))) / cols;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: w,
                    child: AdminKpiCard(
                      title: 'Open guarantee claims',
                      value: '$claimsCount',
                      note: 'Live Firestore requests',
                      icon: Icons.refresh_rounded,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: AdminKpiCard(
                      title: 'Emergency jobs today',
                      value: '$emergencyCount',
                      note: 'Live Firestore requests',
                      icon: Icons.bolt_rounded,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: AdminKpiCard(
                      title: 'Disputes',
                      value: '$disputeCount',
                      note: 'Live Firestore requests',
                      icon: Icons.flag_outlined,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                const [
                  'All bookings',
                  'Emergency',
                  'Guarantee claims',
                  'Disputes',
                ].map((tab) {
                  return KhFilterPill(
                    label: tab,
                    selected: _selectedFilter == tab,
                    onTap: () => setState(() => _selectedFilter = tab),
                  );
                }).toList(),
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
          else if (_requests.isNotEmpty)
            _buildLiveTable()
          else if (Firebase.apps.isEmpty)
            _buildFallbackTable(),
        ],
      ),
    );
  }

  Widget _buildLiveTable() {
    final filtered = _requests.where((r) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          r.customerName.toLowerCase().contains(_searchQuery) ||
          r.serviceCategory.toLowerCase().contains(_searchQuery) ||
          r.id.toLowerCase().contains(_searchQuery);
      if (_selectedFilter == 'Disputes') {
        return matchesSearch && r.status == ServiceRequestStatus.disputed;
      }
      if (_selectedFilter == 'Emergency') {
        return matchesSearch &&
            (r.description.toLowerCase().contains('emergency') ||
                (r.preferredTimeSlot?.toLowerCase().contains('asap') ?? false));
      }
      if (_selectedFilter == 'Guarantee claims') {
        return matchesSearch &&
            (r.disputeReason?.toLowerCase().contains('guarantee') ?? false);
      }
      return matchesSearch;
    }).toList();

    return KhCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.background),
          columns: const [
            DataColumn(
              label: Text(
                'Booking',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Customer',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Worker',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Service',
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
                'Status',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Amount',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Action',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          rows: filtered.map((req) {
            final code =
                'KH-${req.id.substring(req.id.length > 4 ? req.id.length - 4 : 0).toUpperCase()}';
            final amount =
                req.quotedAmount?.toInt() ?? req.budgetMax?.toInt() ?? 0;
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    code,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                DataCell(Text(req.customerName)),
                DataCell(Text(req.workerName ?? 'Unassigned')),
                DataCell(Text(req.serviceCategory)),
                DataCell(Text(req.cityId)),
                DataCell(_statusPill(req.status)),
                DataCell(Text('Rs $amount')),
                DataCell(
                  req.status == ServiceRequestStatus.disputed
                      ? TextButton(
                          onPressed: () => _resolveDispute(
                            req,
                            ServiceRequestStatus.completed,
                          ),
                          child: const Text(
                            'Resolve',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : const Text('—'),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildFallbackTable() {
    final rows = _fallbackRows.where((r) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          r.code.toLowerCase().contains(_searchQuery) ||
          r.customer.toLowerCase().contains(_searchQuery) ||
          r.worker.toLowerCase().contains(_searchQuery) ||
          r.service.toLowerCase().contains(_searchQuery);
      if (_selectedFilter == 'Emergency') {
        return matchesSearch && r.type == 'Emergency';
      }
      if (_selectedFilter == 'Guarantee claims') {
        return matchesSearch && r.type == 'Claim';
      }
      if (_selectedFilter == 'Disputes') {
        return matchesSearch && r.status == 'Dispute';
      }
      return matchesSearch;
    }).toList();

    return KhCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.background),
          columns: const [
            DataColumn(
              label: Text(
                'Booking',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Customer',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Worker',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            DataColumn(
              label: Text(
                'Service',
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
                'Type',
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
                'Amount',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          rows: rows
              .map(
                (r) => DataRow(
                  cells: [
                    DataCell(
                      Text(
                        r.code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    DataCell(Text(r.customer)),
                    DataCell(Text(r.worker)),
                    DataCell(Text(r.service)),
                    DataCell(Text(r.city)),
                    DataCell(Text(r.type)),
                    DataCell(_demoPill(r.status)),
                    DataCell(Text(r.amount)),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _statusPill(ServiceRequestStatus status) {
    switch (status) {
      case ServiceRequestStatus.completed:
        return KhStatusPill.approved('Completed');
      case ServiceRequestStatus.inProgress:
        return KhStatusPill.inProgress('In progress');
      case ServiceRequestStatus.disputed:
        return KhStatusPill.rejected('Dispute');
      case ServiceRequestStatus.cancelled:
        return KhStatusPill.muted('Cancelled');
      default:
        return KhStatusPill.pending(status.displayName);
    }
  }

  Widget _demoPill(String status) {
    switch (status) {
      case 'Completed':
        return KhStatusPill.approved('Completed');
      case 'In progress':
        return KhStatusPill.inProgress('In progress');
      case 'Dispute':
        return KhStatusPill.rejected('Dispute');
      case 'Cancelled':
        return KhStatusPill.muted('Cancelled');
      default:
        return KhStatusPill.pending(status);
    }
  }
}

class _DemoBookingRow {
  final String code;
  final String customer;
  final String worker;
  final String service;
  final String city;
  final String type;
  final String status;
  final String amount;
  const _DemoBookingRow(
    this.code,
    this.customer,
    this.worker,
    this.service,
    this.city,
    this.type,
    this.status,
    this.amount,
  );
}
