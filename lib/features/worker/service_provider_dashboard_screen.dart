import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../core/widgets/live_notification_bell.dart';
import '../../models/service_request_model.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_request_service.dart';
import '../../services/mock_worker_service.dart';
import '../auth/profile_screen.dart';
import '../customer/chat_list_screen.dart';
import 'worker_active_job_screen.dart';
import 'worker_job_request_screen.dart';

/// Service Provider (Worker) Dashboard with 5-tab navigation matching Screens 26–29:
/// Home (26), Jobs (27/28), Earnings (29), Chat (19), Profile (23).
class ServiceProviderDashboardScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final int initialTabIndex;

  const ServiceProviderDashboardScreen({
    super.key,
    this.authNotifier,
    this.initialTabIndex = 0,
  });

  @override
  State<ServiceProviderDashboardScreen> createState() =>
      _ServiceProviderDashboardScreenState();
}

class _ServiceProviderDashboardScreenState
    extends State<ServiceProviderDashboardScreen> {
  late int _currentTabIndex;
  WorkerModel? _worker;
  bool _isOnline = true;
  bool _emergencyJobs = false;
  bool _hasActiveAcceptedJob = false;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex.clamp(0, 4);
    _loadWorker();
  }

  Future<void> _loadWorker() async {
    final user = widget.authNotifier?.currentUser;
    if (user == null) return;
    final service = Firebase.apps.isNotEmpty
        ? FirestoreWorkerService()
        : MockWorkerService();
    var w = await service.getWorkerByUserId(user.uid);
    w ??= await service.getWorkerById('w_${user.uid}');
    if (mounted) {
      setState(() => _worker = w);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _currentTabIndex,
          children: [
            _WorkerHomeTab(
              authNotifier: widget.authNotifier,
              worker: _worker,
              isOnline: _isOnline,
              emergencyJobs: _emergencyJobs,
              onOnlineChanged: (v) => setState(() => _isOnline = v),
              onEmergencyChanged: (v) => setState(() => _emergencyJobs = v),
              onOpenNewJob: () => setState(() {
                _hasActiveAcceptedJob = false;
                _currentTabIndex = 1;
              }),
              onOpenScheduledJob: () => setState(() {
                _hasActiveAcceptedJob = true;
                _currentTabIndex = 1;
              }),
            ),
            _WorkerJobsTab(
              authNotifier: widget.authNotifier,
              worker: _worker,
              showActiveJob: _hasActiveAcceptedJob,
              onAccepted: () => setState(() => _hasActiveAcceptedJob = true),
              onDeclined: () => setState(() => _currentTabIndex = 0),
              onCompleted: () => setState(() {
                _hasActiveAcceptedJob = false;
                _currentTabIndex = 2;
              }),
            ),
            _WorkerEarningsTab(
              workerId: _worker?.id ?? widget.authNotifier?.currentUser?.uid,
            ),
            ChatListScreen(authNotifier: widget.authNotifier, embedded: true),
            ProfileScreen(
              authNotifier: widget.authNotifier ?? AuthNotifier(),
              embedded: true,
            ),
          ],
        ),
      ),
      bottomNavigationBar: KhBottomNav(
        currentIndex: _currentTabIndex,
        onTap: (idx) => setState(() => _currentTabIndex = idx),
        items: const [
          KhBottomNavItem(icon: Icons.home_outlined, label: 'Home'),
          KhBottomNavItem(
            icon: Icons.format_list_bulleted_rounded,
            label: 'Jobs',
          ),
          KhBottomNavItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Earnings',
          ),
          KhBottomNavItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Chat',
          ),
          KhBottomNavItem(icon: Icons.person_outline_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 26: Worker Home Tab
// ---------------------------------------------------------------------------
class _WorkerHomeTab extends StatelessWidget {
  final AuthNotifier? authNotifier;
  final WorkerModel? worker;
  final bool isOnline;
  final bool emergencyJobs;
  final ValueChanged<bool> onOnlineChanged;
  final ValueChanged<bool> onEmergencyChanged;
  final VoidCallback onOpenNewJob;
  final VoidCallback onOpenScheduledJob;

  const _WorkerHomeTab({
    required this.authNotifier,
    required this.worker,
    required this.isOnline,
    required this.emergencyJobs,
    required this.onOnlineChanged,
    required this.onEmergencyChanged,
    required this.onOpenNewJob,
    required this.onOpenScheduledJob,
  });

  @override
  Widget build(BuildContext context) {
    final userName =
        worker?.displayName ?? authNotifier?.currentUser?.name ?? 'Imran';
    final firstName = userName.split(' ').first;
    final city = worker?.city ?? LocationService().selectedCity.name;
    final isVerified =
        worker == null ||
        worker!.verificationStatus == WorkerVerificationStatus.approved;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top greeting row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assalam o Alaikum',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      firstName,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (isVerified)
                      const KhVerifiedBadge()
                    else
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.workerApplicationStatus,
                          arguments: worker,
                        ),
                        child: KhStatusPill.pending('Verification pending'),
                      ),
                  ],
                ),
              ),
              LiveNotificationBell(
                userId: authNotifier?.currentUser?.uid,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Online / Offline status card
          KhCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? AppColors.primaryTint
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: isOnline
                            ? AppColors.onlineGreen
                            : AppColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOnline ? 'You are online' : 'You are offline',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        isOnline
                            ? 'Customers in $city can book you'
                            : 'Toggle on to receive job requests',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                KhSwitch(value: isOnline, onChanged: onOnlineChanged),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Earned today hero card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppConstants.radius20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Earned today',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.splashSubtleLight,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Rs 3,200',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'This week Rs 14,500',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.splashSubtleLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3 KPI tiles
          Row(
            children: [
              const Expanded(
                child: _WorkerStatTile(value: '3', label: 'Jobs today'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WorkerStatTile(
                  value: (worker?.averageRating ?? 4.9).toStringAsFixed(1),
                  label: 'Rating',
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _WorkerStatTile(value: '96%', label: 'Accepted'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Amber New Job Request alert card
          KhCard(
            onTap: onOpenNewJob,
            color: AppColors.amberBg,
            borderColor: AppColors.accent,
            borderWidth: 1.5,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppConstants.radius14),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New job request',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Wiring repair · 1.8 km · Rs 500',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.amberDarkText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '02:30',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Today's schedule
          const Text(
            "Today's schedule",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          KhCard(
            onTap: onOpenScheduledJob,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const SizedBox(
                  width: 64,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '4:00 PM',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        'Today',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wiring repair · Ahmed Khan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Farid Town, Sahiwal',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Emergency jobs 24/7 toggle card
          KhCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  size: 24,
                  color: AppColors.emergency,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Emergency jobs (24/7)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Earn extra on urgent calls',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                KhSwitch(value: emergencyJobs, onChanged: onEmergencyChanged),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerStatTile extends StatelessWidget {
  final String value;
  final String label;

  const _WorkerStatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return KhCard(
      radius: AppConstants.radius16,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Jobs Tab: Switches cleanly between Screen 27 (New Job) & Screen 28 (Active Job)
// ---------------------------------------------------------------------------
class _WorkerJobsTab extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final WorkerModel? worker;
  final bool showActiveJob;
  final VoidCallback onAccepted;
  final VoidCallback onDeclined;
  final VoidCallback onCompleted;

  const _WorkerJobsTab({
    required this.authNotifier,
    required this.worker,
    required this.showActiveJob,
    required this.onAccepted,
    required this.onDeclined,
    required this.onCompleted,
  });

  @override
  State<_WorkerJobsTab> createState() => _WorkerJobsTabState();
}

class _WorkerJobsTabState extends State<_WorkerJobsTab> {
  ServiceRequestModel? _liveRequest;

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isEmpty) _loadMockRequests();
  }

  Future<void> _loadMockRequests() async {
    final workerId =
        widget.worker?.id ?? widget.authNotifier?.currentUser?.uid ?? '';
    try {
      final list = await MockRequestService().getRequestsForWorker(workerId);
      if (mounted && list.isNotEmpty) {
        setState(() => _liveRequest = list.first);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isNotEmpty) {
      final workerId =
          widget.worker?.id ?? widget.authNotifier?.currentUser?.uid ?? '';
      return StreamBuilder<List<ServiceRequestModel>>(
        stream: FirestoreRequestService().requestsForWorkerStream(
          workerId,
          serviceCategory: widget.worker?.isVerified == true
              ? widget.worker!.serviceCategory
              : null,
          city: widget.worker?.isVerified == true ? widget.worker!.city : null,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load live jobs: ${snapshot.error}'),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final requests = snapshot.data ?? const <ServiceRequestModel>[];
          final request = requests.isEmpty ? null : requests.first;
          return _buildJobView(request);
        },
      );
    }
    return _buildJobView(_liveRequest);
  }

  Widget _buildJobView(ServiceRequestModel? request) {
    if (widget.showActiveJob ||
        request?.status == ServiceRequestStatus.inProgress ||
        request?.status == ServiceRequestStatus.accepted) {
      return WorkerActiveJobScreen(
        request: request,
        authNotifier: widget.authNotifier,
        embedded: true,
        onCompleted: widget.onCompleted,
      );
    }

    return WorkerJobRequestScreen(
      request: request,
      authNotifier: widget.authNotifier,
      embedded: true,
      onDecline: widget.onDeclined,
      onAccept: widget.onAccepted,
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 29: Worker Earnings Tab
// ---------------------------------------------------------------------------
class _WorkerEarningsTab extends StatelessWidget {
  final String? workerId;
  const _WorkerEarningsTab({this.workerId});

  static const _fallbackDays = [
    _DayBar('Sun', 41, null, false),
    _DayBar('Mon', 82, null, false),
    _DayBar('Tue', 61, null, false),
    _DayBar('Wed', 99, 'Rs 2,900', false),
    _DayBar('Thu', 58, null, false),
    _DayBar('Fri', 44, null, false),
    _DayBar('Sat', 109, 'Rs 3,200', true),
  ];

  String _formatRs(double amount) {
    final rounded = amount.round();
    final str = rounded.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final posFromEnd = str.length - i;
      buf.write(str[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return 'Rs ${buf.toString()}';
  }

  List<_DayBar> _buildLiveBars(List<ServiceRequestModel> completed) {
    final now = DateTime.now();
    final totals = List<double>.filled(7, 0);
    const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final labels = <String>[];
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      labels.add(weekdayNames[day.weekday - 1]);
    }
    for (final req in completed) {
      final diffDays = DateTime(now.year, now.month, now.day)
          .difference(
            DateTime(req.updatedAt.year, req.updatedAt.month, req.updatedAt.day),
          )
          .inDays;
      if (diffDays >= 0 && diffDays < 7) {
        final idx = 6 - diffDays;
        totals[idx] += req.quotedAmount ?? req.budgetMin ?? 0;
      }
    }
    final maxVal = totals.fold<double>(0, (m, v) => v > m ? v : m);
    return List.generate(7, (idx) {
      final value = totals[idx];
      final ratio = maxVal > 0 ? value / maxVal : 0.0;
      final height = value > 0 ? (24.0 + ratio * 85.0) : 12.0;
      final peak = (value > 0 && value == maxVal) || idx == 6 && value > 0
          ? _formatRs(value)
          : null;
      return _DayBar(labels[idx], height, peak, idx == 6);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasLive = Firebase.apps.isNotEmpty &&
        workerId != null &&
        workerId!.isNotEmpty;

    if (!hasLive) {
      return _buildContent(
        totalText: 'Rs 14,500',
        subtitleText: '13 jobs completed · preview summary',
        dateRangeText: 'Last 7 days',
        days: _fallbackDays,
        payouts: const [
          _PayoutRow(
            title: 'Wiring repair · Ahmed Khan',
            time: 'Today, 4:50 PM',
            amount: 'Rs 850',
          ),
          SizedBox(height: 14),
          _PayoutRow(
            title: 'Fan installation · Sana R.',
            time: 'Today, 1:10 PM',
            amount: 'Rs 1,100',
          ),
          SizedBox(height: 14),
          _PayoutRow(
            title: 'Socket repair · Kamran A.',
            time: 'Today, 10:05 AM',
            amount: 'Rs 1,250',
          ),
        ],
      );
    }

    return StreamBuilder<List<ServiceRequestModel>>(
      stream: FirestoreRequestService().requestsForWorkerStream(workerId!),
      builder: (context, snapshot) {
        final all = snapshot.data ?? const [];
        final completed = all
            .where((r) =>
                r.workerId == workerId &&
                r.status == ServiceRequestStatus.completed)
            .toList();

        if (completed.isEmpty) {
          return _buildContent(
            totalText: 'Rs 14,500',
            subtitleText: 'No completed live jobs yet · preview summary',
            dateRangeText: 'Last 7 days',
            days: _fallbackDays,
            payouts: const [
              _PayoutRow(
                title: 'Wiring repair · Ahmed Khan',
                time: 'Preview record',
                amount: 'Rs 850',
              ),
              SizedBox(height: 14),
              _PayoutRow(
                title: 'Fan installation · Sana R.',
                time: 'Preview record',
                amount: 'Rs 1,100',
              ),
            ],
          );
        }

        final now = DateTime.now();
        final weekCompleted = completed.where((r) {
          return now.difference(r.updatedAt).inDays < 7;
        }).toList();
        final weeklyTotal = weekCompleted.fold<double>(
          0,
          (sum, r) => sum + (r.quotedAmount ?? r.budgetMin ?? 0),
        );
        final allTimeTotal = completed.fold<double>(
          0,
          (sum, r) => sum + (r.quotedAmount ?? r.budgetMin ?? 0),
        );
        final liveDays = _buildLiveBars(completed);
        final recent = completed.take(5).toList();
        final payoutWidgets = <Widget>[];
        for (int i = 0; i < recent.length; i++) {
          final r = recent[i];
          if (i > 0) payoutWidgets.add(const SizedBox(height: 14));
          payoutWidgets.add(
            _PayoutRow(
              title: '${r.serviceCategory} · ${r.customerName}',
              time:
                  '${r.updatedAt.day}/${r.updatedAt.month}/${r.updatedAt.year}',
              amount: _formatRs(r.quotedAmount ?? r.budgetMin ?? 0),
            ),
          );
        }

        return _buildContent(
          totalText: _formatRs(weeklyTotal),
          subtitleText:
              '${completed.length} completed · Total ${_formatRs(allTimeTotal)}',
          dateRangeText: 'Last 7 days (live)',
          days: liveDays,
          payouts: payoutWidgets,
        );
      },
    );
  }

  Widget _buildContent({
    required String totalText,
    required String subtitleText,
    required String dateRangeText,
    required List<_DayBar> days,
    required List<Widget> payouts,
  }) {
    return Column(
      children: [
        const KhHeader(title: 'Earnings', showBack: false),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Weekly Earnings hero card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppConstants.radius20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'This week',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.splashSubtleLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        totalText,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 16,
                            color: AppColors.splashSubtleLight,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              subtitleText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.splashSubtleLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Daily earnings 7-bar chart card
                KhCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Daily earnings',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            dateRangeText,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 170,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: days.map((d) {
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      d.peakLabel ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.visible,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      height: d.barHeight,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(6),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      d.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: d.boldDay
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: d.boldDay
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Recent payouts card
                KhCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: payouts),
                ),
                const SizedBox(height: 12),

                const Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cash jobs are paid by the customer directly to you.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayBar {
  final String label;
  final double barHeight;
  final String? peakLabel;
  final bool boldDay;
  const _DayBar(this.label, this.barHeight, this.peakLabel, this.boldDay);
}

class _PayoutRow extends StatelessWidget {
  final String title;
  final String time;
  final String amount;

  const _PayoutRow({
    required this.title,
    required this.time,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.handyman_outlined,
            size: 20,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}
