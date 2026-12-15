import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/service_request_model.dart';
import '../../models/report_model.dart';
import '../../services/firestore_request_service.dart';
import '../../services/mock_support_services.dart';

/// Admin screen for managing all service requests (overview + disputes).
class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreRequestService _requestService = FirestoreRequestService();
  final MockReportService _reportService = MockReportService();

  List<ServiceRequestModel> _allRequests = [];
  List<ServiceRequestModel> _disputes = [];
  List<ReportModel> _reports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _requestService.getAllRequestsForAdmin(),
      _reportService.getAllReports(),
    ]);
    if (mounted) {
      setState(() {
        _allRequests = results[0] as List<ServiceRequestModel>;
        _disputes = _allRequests
            .where((r) => r.status == ServiceRequestStatus.disputed)
            .toList();
        _reports = results[1] as List<ReportModel>;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Service Requests & Disputes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'All (${_allRequests.length})'),
            Tab(text: 'Disputes (${_disputes.length})'),
            Tab(text: 'Reports (${_reports.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _RequestListTab(requests: _allRequests),
                _DisputeListTab(
                    disputes: _disputes,
                    requestService: _requestService,
                    onRefresh: _loadData),
                _ReportsTab(
                    reports: _reports,
                    reportService: _reportService,
                    onRefresh: _loadData),
              ],
            ),
    );
  }
}

// ─── All Requests Tab ───────────────────────────────────────────────────────

class _RequestListTab extends StatelessWidget {
  final List<ServiceRequestModel> requests;
  const _RequestListTab({required this.requests});

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return const Center(child: Text('No service requests found.'));
    }
    return ListView.separated(
      padding: AppConstants.paddingScreen,
      itemCount: requests.length,
      separatorBuilder: (_, r) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final req = requests[index];
        return Card(
          child: ListTile(
            title: Text('${req.serviceCategory} • ${req.customerName}'),
            subtitle: Text(
              '${req.serviceAddress} • Rs. ${req.quotedAmount?.toInt() ?? req.budgetMax?.toInt() ?? 0}',
            ),
            trailing: Chip(
              label: Text(req.status.displayName,
                  style: const TextStyle(fontSize: 11, color: Colors.white)),
              backgroundColor: _statusColor(req.status),
            ),
          ),
        );
      },
    );
  }

  Color _statusColor(ServiceRequestStatus status) {
    switch (status) {
      case ServiceRequestStatus.completed:
        return AppColors.success;
      case ServiceRequestStatus.disputed:
      case ServiceRequestStatus.cancelled:
        return AppColors.error;
      case ServiceRequestStatus.inProgress:
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }
}

// ─── Disputes Tab ───────────────────────────────────────────────────────────

class _DisputeListTab extends StatelessWidget {
  final List<ServiceRequestModel> disputes;
  final FirestoreRequestService requestService;
  final VoidCallback onRefresh;

  const _DisputeListTab({
    required this.disputes,
    required this.requestService,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (disputes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.gavel_rounded, size: 56, color: AppColors.textMuted),
            SizedBox(height: 12),
            Text('No Active Disputes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('All customer and worker orders are running smoothly.',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: AppConstants.paddingScreen,
      itemCount: disputes.length,
      separatorBuilder: (_, r) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final req = disputes[index];
        return Container(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
            border: Border.all(color: AppColors.error.withAlpha(80)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('DISPUTE #${req.id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.error)),
                  Text(_formatDate(req.createdAt),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
              const SizedBox(height: 8),
              Text('${req.serviceCategory} • ${req.customerName}',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              Text('Assigned Worker: ${req.workerName ?? 'Unassigned'}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withAlpha(15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('Reason: ${req.disputeReason ?? "No reason specified."}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      await requestService.updateStatus(
                          req.id, ServiceRequestStatus.cancelled);
                      onRefresh();
                    },
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error),
                    child: const Text('Cancel Request'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await requestService.updateStatus(
                          req.id, ServiceRequestStatus.completed);
                      onRefresh();
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success),
                    child: const Text('Resolve & Complete'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ─── Reports Tab ────────────────────────────────────────────────────────────

class _ReportsTab extends StatelessWidget {
  final List<ReportModel> reports;
  final MockReportService reportService;
  final VoidCallback onRefresh;

  const _ReportsTab({
    required this.reports,
    required this.reportService,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (reports.isEmpty) {
      return const Center(child: Text('No submitted reports.'));
    }
    return ListView.separated(
      padding: AppConstants.paddingScreen,
      itemCount: reports.length,
      separatorBuilder: (_, r) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final r = reports[index];
        return Card(
          child: ListTile(
            title: Text('${r.reason} • ${r.reporterName}'),
            subtitle: Text(r.details ?? 'No details provided'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: r.status == ReportStatus.pending
                    ? AppColors.error.withAlpha(20)
                    : AppColors.success.withAlpha(20),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                r.status.displayName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: r.status == ReportStatus.pending
                      ? AppColors.error
                      : AppColors.success,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
