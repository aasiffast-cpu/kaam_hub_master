import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/worker_model.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_worker_service.dart';

/// Screen 10: Workers list screen matching KaamHub app screens.html.
class WorkersListScreen extends StatefulWidget {
  final String? initialCategory;
  final String? initialQuery;

  const WorkersListScreen({super.key, this.initialCategory, this.initialQuery});

  @override
  State<WorkersListScreen> createState() => _WorkersListScreenState();
}

class _WorkersListScreenState extends State<WorkersListScreen> {
  final MockWorkerService _mockWorkers = MockWorkerService();

  List<WorkerModel> _workers = [];
  StreamSubscription<List<WorkerModel>>? _workersSubscription;
  bool _isLoading = true;
  String? _loadError;
  String _selectedFilter = 'Top rated';
  late String _categoryTitle;

  static const List<String> _filters = [
    'Top rated',
    'Nearest',
    'Lowest price',
    'Available now',
  ];

  @override
  void initState() {
    super.initState();
    _categoryTitle = widget.initialCategory ?? 'All Workers';
    if (Firebase.apps.isNotEmpty) {
      _watchWorkers();
    } else {
      _loadMockWorkers();
    }
  }

  void _watchWorkers() {
    final city = LocationService().selectedCity.name;
    _workersSubscription = FirestoreWorkerService()
        .approvedWorkersStream(category: widget.initialCategory, city: city)
        .listen(
          (workers) {
            final query = widget.initialQuery?.toLowerCase();
            final filtered = query == null || query.isEmpty
                ? workers
                : workers
                      .where(
                        (worker) =>
                            worker.displayName.toLowerCase().contains(query) ||
                            worker.serviceCategory.toLowerCase().contains(
                              query,
                            ),
                      )
                      .toList();
            if (mounted) {
              setState(() {
                _workers = filtered;
                _isLoading = false;
                _loadError = null;
              });
            }
          },
          onError: (Object error) {
            if (mounted) {
              setState(() {
                _isLoading = false;
                _loadError = 'Could not load live worker listings: $error';
              });
            }
          },
        );
  }

  Future<void> _loadMockWorkers() async {
    try {
      final city = LocationService().selectedCity.name;
      var list = await _mockWorkers.getApprovedWorkers(
        category: widget.initialCategory,
        city: city,
      );
      if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
        final q = widget.initialQuery!.toLowerCase();
        list = list
            .where(
              (w) =>
                  w.displayName.toLowerCase().contains(q) ||
                  w.serviceCategory.toLowerCase().contains(q),
            )
            .toList();
      }
      if (mounted) {
        setState(() {
          _workers = list;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Could not load worker listings: $error';
        });
      }
    }
  }

  @override
  void dispose() {
    _workersSubscription?.cancel();
    super.dispose();
  }

  List<WorkerModel> get _sortedWorkers {
    final copy = List<WorkerModel>.from(_workers);
    switch (_selectedFilter) {
      case 'Lowest price':
        copy.sort((a, b) => a.startingRate.compareTo(b.startingRate));
        break;
      case 'Available now':
        copy.sort(
          (a, b) => (b.isAvailable ? 1 : 0).compareTo(a.isAvailable ? 1 : 0),
        );
        break;
      case 'Top rated':
      default:
        copy.sort((a, b) => b.averageRating.compareTo(a.averageRating));
        break;
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cityName = LocationService().selectedCity.name;
    final items = _sortedWorkers;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: _categoryTitle,
              subtitle: '$cityName · ${items.length} available now',
              trailing: KhIconBoxButton(
                icon: Icons.location_on_outlined,
                onTap: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.customerDashboard,
                    (r) => false,
                    arguments: {'tabIndex': 1},
                  );
                },
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final f = _filters[idx];
                  return KhFilterPill(
                    label: f,
                    icon: idx == 0 ? Icons.star_outline_rounded : null,
                    selected: _selectedFilter == f,
                    onTap: () => setState(() => _selectedFilter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _loadError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : items.isEmpty
                  ? const Center(
                      child: Text(
                        'No verified workers found for this filter.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final w = items[idx];
                        final avatarBg = idx % 3 == 0
                            ? AppColors.primaryTint
                            : idx % 3 == 1
                            ? AppColors.amberBg
                            : AppColors.verifiedBg;
                        return _WorkerListCard(
                          worker: w,
                          avatarBg: avatarBg,
                          distanceText:
                              '${(1.2 + idx * 0.9).toStringAsFixed(1)} km',
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: KhBottomNav(
        currentIndex: 0,
        onTap: (idx) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.customerDashboard,
            (r) => false,
            arguments: {'tabIndex': idx},
          );
        },
        items: [
          KhBottomNavItem(icon: Icons.home_outlined, label: loc.navHome),
          KhBottomNavItem(icon: Icons.location_on_outlined, label: loc.navMap),
          KhBottomNavItem(
            icon: Icons.calendar_today_outlined,
            label: loc.navBookings,
          ),
          KhBottomNavItem(
            icon: Icons.chat_bubble_outline_rounded,
            label: loc.navChat,
          ),
          KhBottomNavItem(
            icon: Icons.person_outline_rounded,
            label: loc.navProfile,
          ),
        ],
      ),
    );
  }
}

class _WorkerListCard extends StatelessWidget {
  final WorkerModel worker;
  final Color avatarBg;
  final String distanceText;

  const _WorkerListCard({
    required this.worker,
    required this.avatarBg,
    required this.distanceText,
  });

  @override
  Widget build(BuildContext context) {
    return KhCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KhAvatar(
                name: worker.displayName,
                imageUrl: worker.profileImageUrl,
                size: 56,
                backgroundColor: avatarBg,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          worker.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (worker.isVerified) const KhVerifiedBadge(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${worker.serviceCategory} · ${worker.experienceYears} yrs experience',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${worker.averageRating.toStringAsFixed(1)} (${worker.completedJobsCount} jobs)',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          ' · $distanceText',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Rs ${worker.startingRate.toStringAsFixed(0)} visit',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Material(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppConstants.radius12),
                  child: InkWell(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.workerProfile,
                        arguments: worker,
                      );
                    },
                    borderRadius: BorderRadius.circular(AppConstants.radius12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        'View profile',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppConstants.radius12),
                  child: InkWell(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.createRequest,
                        arguments: {
                          'category': worker.serviceCategory,
                          'worker': worker,
                        },
                      );
                    },
                    borderRadius: BorderRadius.circular(AppConstants.radius12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      child: Text(
                        'Book',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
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
