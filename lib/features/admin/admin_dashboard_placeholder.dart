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

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final service = Firebase.apps.isNotEmpty
          ? FirestoreWorkerService()
          : MockWorkerService();
      final pending = await service.getPendingApplications();
      if (mounted) setState(() => _pendingWorkers = pending);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pendingDisplayCount =
        _pendingWorkers.isEmpty ? 12 : _pendingWorkers.length;

    return AdminShell(
      activeIndex: 0,
      pendingCount: pendingDisplayCount,
      title: 'Dashboard',
      subtitle: 'Saturday 19 December 2026',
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
                    child: const AdminKpiCard(
                      title: 'Bookings today',
                      value: '86',
                      note: 'Across 5 cities',
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const AdminKpiCard(
                      title: 'Active workers',
                      value: '412',
                      note: 'Verified and online-capable',
                      icon: Icons.group_outlined,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const AdminKpiCard(
                      title: 'Open guarantee claims',
                      value: '5',
                      note: '2 due within 24 hours',
                      icon: Icons.refresh_rounded,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Charts row: 7-day Bookings + Bookings by city
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;

              final chartCard = KhCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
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
                          '13 to 19 Dec',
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
                        children: const [
                          _AdminBar('Sun', 106),
                          _AdminBar('Mon', 120),
                          _AdminBar('Tue', 96),
                          _AdminBar('Wed', 135),
                          _AdminBar('Thu', 128),
                          _AdminBar('Fri', 115),
                          _AdminBar('Sat', 143, peak: '86', bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
              );

              const cityCard = KhCard(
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
                    _CityShareRow(city: 'Sahiwal', percentLabel: '38%', progress: 0.91),
                    SizedBox(height: 14),
                    _CityShareRow(city: 'Lahore', percentLabel: '27%', progress: 0.65),
                    SizedBox(height: 14),
                    _CityShareRow(city: 'Faisalabad', percentLabel: '15%', progress: 0.36),
                    SizedBox(height: 14),
                    _CityShareRow(city: 'Multan', percentLabel: '12%', progress: 0.29),
                    SizedBox(height: 14),
                    _CityShareRow(city: 'Okara', percentLabel: '8%', progress: 0.19),
                  ],
                ),
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: chartCard),
                    const SizedBox(width: 16),
                    const Expanded(flex: 1, child: cityCard),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  chartCard,
                  const SizedBox(height: 16),
                  cityCard,
                ],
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
                  title: '$pendingDisplayCount workers waiting for verification',
                  subtitle: 'Oldest submitted yesterday, 9:05 AM',
                  pillLabel: 'Review',
                  onTap: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminVerifyQueue,
                  ),
                ),
                const Divider(height: 1),
                _AttentionRow(
                  icon: Icons.refresh_rounded,
                  title: '5 guarantee claims open',
                  subtitle: '2 due within 24 hours',
                  pillLabel: 'Open',
                  onTap: () => Navigator.pushReplacementNamed(
                    context,
                    AppRoutes.adminRequests,
                  ),
                ),
                const Divider(height: 1),
                _AttentionRow(
                  icon: Icons.bolt_rounded,
                  title: '2 emergency jobs unassigned',
                  subtitle: 'Faisalabad and Multan',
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

  const _AdminBar(
    this.label,
    this.height, {
    this.peak,
    this.bold = false,
  });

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
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
