import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/city_location.dart';
import '../../models/service_request_model.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/mock_worker_service.dart';
import 'admin_shell.dart';

/// Screen 31: Admin Console Dashboard matching KPIs, 7-day bookings chart,
/// Bookings by city progress bars, and Needs attention action list.
class AdminDashboardScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const AdminDashboardScreen({super.key, this.authNotifier});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<WorkerModel> _pendingWorkers = [];
  List<WorkerModel> _workers = [];
  List<ServiceRequestModel> _requests = [];
  StreamSubscription<List<WorkerModel>>? _workersSubscription;
  StreamSubscription<List<ServiceRequestModel>>? _requestsSubscription;

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty) {
      _workersSubscription = FirestoreWorkerService().workersStream.listen(
        (workers) {
          if (mounted) {
            setState(() {
              _workers = workers;
              _pendingWorkers = workers
                  .where((worker) => worker.isPending)
                  .toList();
            });
          }
        },
        onError: (Object error) =>
            debugPrint('[AdminDashboard] Worker stream failed: $error'),
      );
      _requestsSubscription = FirestoreRequestService()
          .allRequestsStream()
          .listen(
            (requests) {
              if (mounted) setState(() => _requests = requests);
            },
            onError: (Object error) =>
                debugPrint('[AdminDashboard] Booking stream failed: $error'),
          );
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    try {
      final pending = await MockWorkerService().getPendingApplications();
      if (mounted) setState(() => _pendingWorkers = pending);
    } catch (_) {}
  }

  @override
  void dispose() {
    _workersSubscription?.cancel();
    _requestsSubscription?.cancel();
    super.dispose();
  }

  List<MapEntry<DateTime, int>> _lastSevenDays() {
    final today = DateTime.now();
    return List.generate(7, (index) {
      final date = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: 6 - index));
      final count = _requests
          .where(
            (request) =>
                request.createdAt.year == date.year &&
                request.createdAt.month == date.month &&
                request.createdAt.day == date.day,
          )
          .length;
      return MapEntry(date, count);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasFirebase = Firebase.apps.isNotEmpty;
    final pendingDisplayCount = _pendingWorkers.length;
    final now = DateTime.now();
    final bookingsToday = hasFirebase
        ? _requests
              .where(
                (request) =>
                    request.createdAt.year == now.year &&
                    request.createdAt.month == now.month &&
                    request.createdAt.day == now.day,
              )
              .length
        : 86;
    final activeWorkers = hasFirebase
        ? _workers.where((worker) => worker.isVerified).length
        : 412;
    final openClaims = hasFirebase
        ? _requests
              .where(
                (request) => request.status == ServiceRequestStatus.disputed,
              )
              .length
        : 5;
    final emergencyJobs = _requests
        .where(
          (request) =>
              request.description.toUpperCase().contains('EMERGENCY') &&
              request.status.isActive,
        )
        .toList();
    final unassignedEmergencyJobs = emergencyJobs
        .where((request) => request.workerId == null)
        .length;

    return AdminShell(
      activeIndex: 0,
      pendingCount: pendingDisplayCount,
      title: 'Dashboard',
      subtitle: 'Live marketplace activity',
      authNotifier: widget.authNotifier,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 4 KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 4
                  : constraints.maxWidth >= 540
                  ? 2
                  : 1;
              final width = (constraints.maxWidth - (16 * (cols - 1))) / cols;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: width,
                    child: AdminKpiCard(
                      title: 'Pending verifications',
                      value: '$pendingDisplayCount',
                      note: '4 new today',
                      icon: Icons.verified_user_outlined,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AdminKpiCard(
                      title: 'Bookings today',
                      value: '$bookingsToday',
                      note: 'Live bookings',
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AdminKpiCard(
                      title: 'Active workers',
                      value: '$activeWorkers',
                      note: 'Approved profiles',
                      icon: Icons.group_outlined,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: AdminKpiCard(
                      title: 'Open guarantee claims',
                      value: '$openClaims',
                      note: 'Open disputes',
                      icon: Icons.refresh_rounded,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Live Dual-Cloud Media Backup Health Card (Cloudinary + Firebase Storage)
          if (Firebase.apps.isNotEmpty) ...[
            const _MediaBackupHealthCard(),
            const SizedBox(height: 16),
          ],

          // Charts row: 7-day Bookings + Bookings by city
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              final weekData = _lastSevenDays();
              final maxBookings = weekData.fold<int>(
                0,
                (max, day) => day.value > max ? day.value : max,
              );

              final chartCard = KhCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Bookings, last 7 days',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${weekData.first.key.day}/${weekData.first.key.month} – ${weekData.last.key.day}/${weekData.last.key.month}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 200,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: weekData
                            .map(
                              (day) => _AdminBar(
                                const [
                                  'Mon',
                                  'Tue',
                                  'Wed',
                                  'Thu',
                                  'Fri',
                                  'Sat',
                                  'Sun',
                                ][day.key.weekday - 1],
                                maxBookings == 0
                                    ? 4
                                    : 140 * day.value / maxBookings,
                                peak: '${day.value}',
                                bold:
                                    day.value == maxBookings && maxBookings > 0,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              );

              final cityCounts = <String, int>{};
              for (final request in _requests) {
                final city = CorridorCities.findById(request.cityId).name;
                cityCounts.update(
                  city,
                  (count) => count + 1,
                  ifAbsent: () => 1,
                );
              }
              final cityEntries = cityCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final maxCityBookings = cityEntries.isEmpty
                  ? 0
                  : cityEntries.first.value;
              final cityCard = KhCard(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bookings by city',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 16),
                    if (cityEntries.isEmpty)
                      const Text(
                        'No bookings yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      ...cityEntries.take(5).map((entry) {
                        final percentage = _requests.isEmpty
                            ? 0
                            : (entry.value / _requests.length * 100).round();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _CityShareRow(
                            city: entry.key,
                            percentLabel: '$percentage%',
                            progress: maxCityBookings == 0
                                ? 0
                                : entry.value / maxCityBookings,
                          ),
                        );
                      }),
                  ],
                ),
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: chartCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 1, child: cityCard),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [chartCard, const SizedBox(height: 16), cityCard],
              );
            },
          ),
          const SizedBox(height: 16),

          // Needs attention list card
          KhCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Text(
                    'Needs attention',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Divider(height: 1),
                _AttentionRow(
                  icon: Icons.verified_user_outlined,
                  title:
                      '$pendingDisplayCount workers waiting for verification',
                  subtitle: 'Applications update live',
                  pillLabel: 'Review',
                  onTap: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminVerifyQueue,
                  ),
                ),
                const Divider(height: 1),
                _AttentionRow(
                  icon: Icons.refresh_rounded,
                  title: '$openClaims open disputes',
                  subtitle: 'Updates live from bookings',
                  pillLabel: 'Open',
                  onTap: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminRequests,
                  ),
                ),
                const Divider(height: 1),
                _AttentionRow(
                  icon: Icons.bolt_rounded,
                  title: '$unassignedEmergencyJobs emergency jobs unassigned',
                  subtitle: 'Updates live from bookings',
                  pillLabel: 'Urgent',
                  onTap: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminRequests,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick platform config links (Categories & Cities preserved)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: KhActionButton.outlined(
                  label: 'Manage Categories',
                  icon: Icons.category_outlined,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.adminCategories),
                ),
              ),
              SizedBox(
                width: 220,
                child: KhActionButton.outlined(
                  label: 'Manage Cities',
                  icon: Icons.location_city_outlined,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.adminCities),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminBar extends StatelessWidget {
  final String label;
  final double height;
  final String? peak;
  final bool bold;

  const _AdminBar(this.label, this.height, {this.peak, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              peak ?? '',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: height,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityShareRow extends StatelessWidget {
  final String city;
  final String percentLabel;
  final double progress;

  const _CityShareRow({
    required this.city,
    required this.percentLabel,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                city,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              percentLabel,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.primaryTint,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class _AttentionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String pillLabel;
  final VoidCallback onTap;

  const _AttentionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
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
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            KhStatusPill.pending(pillLabel),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaBackupHealthCard extends StatelessWidget {
  const _MediaBackupHealthCard();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('media_backups').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return KhCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Media backup status unavailable right now.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final docs = snapshot.data?.docs ?? const [];
        int dualCount = 0;
        int singleCount = 0;
        int fallbackCount = 0;
        for (final doc in docs) {
          final data = doc.data();
          final isRedundant = data['isRedundant'] == true;
          final usedFallback = data['usedFallback'] == true;
          if (isRedundant) {
            dualCount++;
          } else if (usedFallback) {
            fallbackCount++;
          } else {
            singleCount++;
          }
        }

        return KhCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Media Backup Health (Cloudinary + Firebase)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  KhStatusPill.approved('Dual cloud: $dualCount'),
                  KhStatusPill.pending('Single cloud: $singleCount'),
                  KhStatusPill(
                    label: 'Fallback: $fallbackCount',
                    backgroundColor: AppColors.surfaceMuted,
                    textColor: AppColors.textPrimary,
                  ),
                  KhStatusPill(
                    label: 'Total: ${docs.length}',
                    backgroundColor: AppColors.surfaceMuted,
                    textColor: AppColors.textPrimary,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
