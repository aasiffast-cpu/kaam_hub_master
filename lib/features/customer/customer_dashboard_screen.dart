import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/app_map_picker.dart';
import '../../models/service_request_model.dart';
import '../../models/user_role.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/location_service.dart';
import '../../services/firestore_request_service.dart';
import '../../services/firestore_worker_service.dart';

/// Full Customer Dashboard widget featuring bottom navigation with 4 tabs:
/// 1. Home / Explore Services
/// 2. My Bookings & Orders
/// 3. Corridor Street Map
/// 4. Customer Account & Settings
class CustomerDashboardScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final int initialTabIndex;

  const CustomerDashboardScreen({
    super.key,
    this.authNotifier,
    this.initialTabIndex = 0,
  });

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  late int _currentTabIndex;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _CustomerExploreTab(authNotifier: widget.authNotifier),
          _CustomerBookingsTab(authNotifier: widget.authNotifier),
          const _CustomerMapTab(),
          _CustomerAccountTab(authNotifier: widget.authNotifier),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'customer_ai_chatbot_fab',
        icon: const Icon(Icons.smart_toy_rounded),
        label: const Text('KaamHub Bot'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.pushNamed(context, AppRoutes.aiChatbot);
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTabIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentTabIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded, color: AppColors.primary),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(
              Icons.calendar_month_rounded,
              color: AppColors.primary,
            ),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded, color: AppColors.primary),
            label: 'Corridor Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// TAB 1: Explore & Browse Verified Workers
// -------------------------------------------------------------
class _CustomerExploreTab extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const _CustomerExploreTab({this.authNotifier});

  @override
  State<_CustomerExploreTab> createState() => _CustomerExploreTabState();
}

class _CustomerExploreTabState extends State<_CustomerExploreTab> {
  final FirestoreWorkerService _workerService = FirestoreWorkerService();
  final LocationService _locationService = LocationService();
  final TextEditingController _searchController = TextEditingController();

  int _selectedCategoryIndex = 0;
  String _currentServiceArea = 'Sahiwal, Pakistan';
  String _searchQuery = '';

  List<WorkerModel> _allWorkers = [];
  bool _isLoadingWorkers = true;

  final List<Map<String, dynamic>> _categories = [
    {
      'title': 'All',
      'subtitle': 'Browse all verified service workers along the corridor',
      'icon': Icons.handyman_rounded,
    },
    {
      'title': 'Plumbing',
      'subtitle': AppStrings.catPlumberDesc,
      'icon': Icons.plumbing_rounded,
    },
    {
      'title': 'Cleaning',
      'subtitle': AppStrings.catCarWasherDesc,
      'icon': Icons.cleaning_services_rounded,
    },
    {
      'title': 'Electrician',
      'subtitle': AppStrings.catElectricianDesc,
      'icon': Icons.bolt_rounded,
    },
    {
      'title': 'Mistri',
      'subtitle': AppStrings.catMistriDesc,
      'icon': Icons.foundation_rounded,
    },
    {
      'title': 'Mechanic',
      'subtitle': AppStrings.catMechanicDesc,
      'icon': Icons.car_repair_rounded,
    },
  ];

  final List<Map<String, dynamic>> _mostBookedServices = [
    {'title': 'Plumber', 'icon': Icons.plumbing_rounded, 'color': Color(0xFFE0F2FE)},
    {'title': 'Electrician', 'icon': Icons.bolt_rounded, 'color': Color(0xFFFEF3C7)},
    {'title': 'Carpenter', 'icon': Icons.carpenter_rounded, 'color': Color(0xFFFEE2E2)},
    {'title': 'Painter', 'icon': Icons.format_paint_rounded, 'color': Color(0xFFE0E7FF)},
    {'title': 'Mason', 'icon': Icons.foundation_rounded, 'color': Color(0xFFDCFCE7)},
    {'title': 'Welder', 'icon': Icons.handyman_rounded, 'color': Color(0xFFF3E8FF)},
    {'title': 'Roofer', 'icon': Icons.roofing_rounded, 'color': Color(0xFFFFEDD5)},
    {'title': 'More', 'icon': Icons.grid_view_rounded, 'color': Color(0xFFF3F4F6)},
  ];

  @override
  void initState() {
    super.initState();
    _fetchWorkers();
    _currentServiceArea = _locationService.streetAddress;
    _locationService.addListener(_onLocationUpdated);
    _locationService.autoDetectLocation(requestIfDenied: false);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  void _onLocationUpdated() {
    if (mounted) {
      setState(() {
        _currentServiceArea = _locationService.streetAddress;
      });
    }
  }

  @override
  void dispose() {
    _locationService.removeListener(_onLocationUpdated);
    _searchController.dispose();
    super.dispose();
  }

  void _fetchWorkers() async {
    setState(() => _isLoadingWorkers = true);
    final workers = await _workerService.getApprovedWorkers();
    if (mounted) {
      setState(() {
        _allWorkers = workers;
        _isLoadingWorkers = false;
      });
    }
  }

  List<WorkerModel> get _filteredWorkers {
    return _allWorkers.where((worker) {
      if (_selectedCategoryIndex > 0) {
        final categoryTitle =
            _categories[_selectedCategoryIndex]['title'] as String;
        if (!worker.serviceCategory
                .toLowerCase()
                .contains(categoryTitle.toLowerCase()) &&
            !categoryTitle
                .toLowerCase()
                .contains(worker.serviceCategory.toLowerCase())) {
          return false;
        }
      }

      if (_searchQuery.isNotEmpty) {
        final matchesName = worker.displayName.toLowerCase().contains(_searchQuery);
        final matchesCategory = worker.serviceCategory.toLowerCase().contains(_searchQuery);
        final matchesCity = worker.city.toLowerCase().contains(_searchQuery);
        final matchesSubcategory = worker.subCategories.any(
          (s) => s.toLowerCase().contains(_searchQuery),
        );
        if (!matchesName &&
            !matchesCategory &&
            !matchesCity &&
            !matchesSubcategory) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authNotifier?.currentUser;
    final workers = _filteredWorkers;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _fetchWorkers(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Greeting & Avatar Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF2563EB).withAlpha(20),
                          backgroundImage: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                              ? NetworkImage(user.photoUrl!)
                              : null,
                          child: (user?.photoUrl == null || user!.photoUrl!.isEmpty)
                              ? Text(
                                  user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'A',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2563EB),
                                    fontSize: 18,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Hello 👋',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              user?.name ?? 'Alex Carter',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 12, color: Color(0xFF2563EB)),
                                const SizedBox(width: 3),
                                Text(
                                  _currentServiceArea,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Notification Bell Badge
                    Stack(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(10),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.notifications_outlined, size: 22, color: Color(0xFF374151)),
                            onPressed: () {
                              Navigator.pushNamed(context, AppRoutes.notifications);
                            },
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF2563EB),
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              '2',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Search Bar + Filter Tune Button
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(8),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            hintText: 'Search for any service...',
                            hintStyle: TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 14,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Color(0xFF6B7280),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(8),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.tune_rounded, color: Color(0xFF374151)),
                        onPressed: () {
                          // Filter modal / action
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Hero Discount Banner Card ("Save 25% Today!")
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0284C7).withAlpha(20),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Save 25% Today!',
                            style: TextStyle(
                              color: Color(0xFFEA580C),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Exclusive discounts\non home service',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushNamed(context, AppRoutes.createRequest);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF97316),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            icon: const Icon(Icons.calendar_today_rounded, size: 16),
                            label: const Text(
                              'Book Now',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        right: -10,
                        bottom: -10,
                        child: Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(60),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.engineering_rounded,
                            size: 60,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Section 1: "Most Booked Services" Grid
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Most Booked Services',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedCategoryIndex = 0);
                      },
                      child: const Text(
                        'View all',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Grid of 8 Service Categories
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _mostBookedServices.length,
                  itemBuilder: (context, idx) {
                    final item = _mostBookedServices[idx];
                    return GestureDetector(
                      onTap: () {
                        final title = item['title'] as String;
                        if (title == 'More') {
                          setState(() => _selectedCategoryIndex = 0);
                        } else {
                          final matchIndex = _categories.indexWhere(
                            (c) => (c['title'] as String).toLowerCase().contains(title.toLowerCase()),
                          );
                          setState(() {
                            _selectedCategoryIndex = matchIndex != -1 ? matchIndex : 0;
                          });
                        }
                      },
                      child: Column(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: item['color'] as Color,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(5),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              item['icon'] as IconData,
                              color: const Color(0xFF1F2937),
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item['title'] as String,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Section 2: "Most Popular Services" / Workers List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Most Popular Services',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    Text(
                      '${workers.length} Available',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Horizontal Category Filter Pills
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategoryIndex == index;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategoryIndex = index;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF2563EB) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE5E7EB),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF2563EB).withAlpha(40),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    )
                                  ]
                                : [],
                          ),
                          child: Text(
                            cat['title'] as String,
                            style: TextStyle(
                              color: isSelected ? Colors.white : const Color(0xFF4B5563),
                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Workers List (Real-Time Firestore Data)
                if (_isLoadingWorkers)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (workers.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.search_off_rounded, size: 44, color: Color(0xFF9CA3AF)),
                        SizedBox(height: 10),
                        Text(
                          'No Workers Registered Yet',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Newly registered service providers will appear here in real-time.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: workers.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final worker = workers[index];
                      return _buildDribbbleWorkerCard(worker);
                    },
                  ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDribbbleWorkerCard(WorkerModel worker) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with Online Green Check Badge
              Stack(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: worker.profileImageUrl.isNotEmpty
                        ? Image.network(
                            worker.profileImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 32, color: Color(0xFF9CA3AF)),
                          )
                        : const Icon(Icons.person, size: 32, color: Color(0xFF9CA3AF)),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          worker.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        // Category Pill Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEDD5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            worker.serviceCategory,
                            style: const TextStyle(
                              color: Color(0xFFEA580C),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rs. ${worker.startingRate.toInt()} / visit',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          '${worker.averageRating} (${worker.reviewCount} reviews)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Action Buttons: View Profile & Book Now
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.workerProfile,
                      arguments: worker,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF374151),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text(
                    'View Profile',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      AppRoutes.createRequest,
                      arguments: {'category': worker.serviceCategory},
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: const Text(
                    'Book Now',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// TAB 2: Customer Bookings & Order History (live data)
// -------------------------------------------------------------
class _CustomerBookingsTab extends StatefulWidget {
  final AuthNotifier? authNotifier;
  const _CustomerBookingsTab({this.authNotifier});

  @override
  State<_CustomerBookingsTab> createState() => _CustomerBookingsTabState();
}

class _CustomerBookingsTabState extends State<_CustomerBookingsTab> {
  final FirestoreRequestService _requestService = FirestoreRequestService();
  List<ServiceRequestModel> _requests = [];
  bool _isLoading = true;

  String get _userId =>
      widget.authNotifier?.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    final reqs = await _requestService.getRequestsForCustomer(_userId);
    if (mounted) {
      setState(() {
        _requests = reqs;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final active =
        _requests.where((r) => r.status.isActive).toList();
    final completed = _requests
        .where((r) => r.status == ServiceRequestStatus.completed)
        .toList();
    final others = _requests
        .where((r) =>
            r.status == ServiceRequestStatus.cancelled ||
            r.status == ServiceRequestStatus.disputed)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings & Orders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadRequests,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.pushNamed(context, AppRoutes.createRequest,
              arguments: <String, dynamic>{});
          _loadRequests();
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Request'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRequests,
              child: _requests.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.work_outline_rounded,
                              size: 56, color: AppColors.textMuted),
                          const SizedBox(height: 16),
                          const Text('No service requests yet',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap the button below to create your first service request.',
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () async {
                              await Navigator.pushNamed(
                                  context, AppRoutes.createRequest,
                                  arguments: <String, dynamic>{});
                              _loadRequests();
                            },
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Create Service Request'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: AppConstants.paddingScreen,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (active.isNotEmpty) ...[
                          _SectionHeader(
                              title: 'Active Requests (${active.length})'),
                          ...active.map((r) => _RequestCard(
                              request: r,
                              onTap: () async {
                                await Navigator.pushNamed(
                                  context,
                                  AppRoutes.requestDetail,
                                  arguments: {
                                    'requestId': r.id,
                                    'isWorkerView': false,
                                  },
                                );
                                _loadRequests();
                              })),
                          const SizedBox(height: AppConstants.spaceM),
                        ],
                        if (completed.isNotEmpty) ...[
                          _SectionHeader(
                              title:
                                  'Completed (${completed.length})'),
                          ...completed.map((r) => _RequestCard(
                              request: r,
                              onTap: () async {
                                await Navigator.pushNamed(
                                  context,
                                  AppRoutes.requestDetail,
                                  arguments: {
                                    'requestId': r.id,
                                    'isWorkerView': false,
                                  },
                                );
                                _loadRequests();
                              })),
                          const SizedBox(height: AppConstants.spaceM),
                        ],
                        if (others.isNotEmpty) ...[
                          _SectionHeader(
                              title: 'Cancelled / Disputed'),
                          ...others.map((r) => _RequestCard(
                              request: r,
                              onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.requestDetail,
                                    arguments: {
                                      'requestId': r.id,
                                      'isWorkerView': false,
                                    },
                                  ))),
                        ],
                        const SizedBox(height: 80),
                      ],
                    ),
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spaceS),
      child: Text(title,
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800)),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final ServiceRequestModel request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  Color get _statusColor {
    switch (request.status) {
      case ServiceRequestStatus.completed:
        return AppColors.success;
      case ServiceRequestStatus.cancelled:
        return AppColors.error;
      case ServiceRequestStatus.disputed:
        return AppColors.warning;
      case ServiceRequestStatus.inProgress:
        return AppColors.info;
      case ServiceRequestStatus.accepted:
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          side: BorderSide(color: _statusColor.withAlpha(60), width: 1.2),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(request.serviceCategory,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _statusColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(
                            AppConstants.radiusFull),
                      ),
                      child: Text(request.status.displayName,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _statusColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(request.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 13, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(request.serviceAddress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary)),
                    ),
                  ],
                ),
                if (request.workerName != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.engineering_rounded,
                          size: 13, color: AppColors.secondary),
                      const SizedBox(width: 4),
                      Text(request.workerName!,
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ],
                if (request.quotedAmount != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Rs. ${request.quotedAmount!.toInt()}',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// TAB 3: Corridor Street Map Tab
// -------------------------------------------------------------
class _CustomerMapTab extends StatelessWidget {
  const _CustomerMapTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Corridor Live Map Explorer')),
      body: const AppMapPicker(autoDetectOnOpen: true),
    );
  }
}

// -------------------------------------------------------------
// TAB 4: Customer Account Tab
// -------------------------------------------------------------
class _CustomerAccountTab extends StatelessWidget {
  final AuthNotifier? authNotifier;

  const _CustomerAccountTab({this.authNotifier});

  @override
  Widget build(BuildContext context) {
    final user = authNotifier?.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Account')),
      body: ListView(
        padding: AppConstants.paddingScreen,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.primary,
                backgroundImage:
                    user?.photoUrl != null && user!.photoUrl!.isNotEmpty
                    ? NetworkImage(user.photoUrl!)
                    : null,
                child: user?.photoUrl == null || user!.photoUrl!.isEmpty
                    ? const Icon(Icons.person, size: 40, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: AppConstants.spaceM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'Customer User',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user?.email?.isNotEmpty == true
                          ? user!.email!
                          : (user?.phoneNumber.isNotEmpty == true
                                ? user!.phoneNumber
                                : '+92 300 1234567'),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusFull,
                        ),
                      ),
                      child: const Text(
                        'Verified Customer',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceM),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.profile);
            },
            icon: const Icon(Icons.edit_note_rounded, size: 18),
            label: const Text('Edit Profile Details'),
          ),
          const SizedBox(height: AppConstants.spaceL),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline_rounded,
                color: AppColors.primary),
            title: const Text('Messages'),
            subtitle: const Text('Chat with service providers'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, AppRoutes.chatList),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined,
                color: AppColors.primary),
            title: const Text('Notifications'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.notifications),
          ),
          ListTile(
            leading: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Saved Addresses'),
            subtitle: const Text('Farid Town Sahiwal, Gulberg Lahore'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, AppRoutes.mapLocation);
            },
          ),
          ListTile(
            leading: const Icon(Icons.help_outline_rounded,
                color: AppColors.primary),
            title: const Text('Help Center & Support'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, AppRoutes.helpCenter),
          ),
          ListTile(
            leading: const Icon(
              Icons.security_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Safety & Verification Info'),
            subtitle: const Text('Punjab Police Khidmat Markaz Checked'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, AppRoutes.helpCenter),
          ),
          ListTile(
            leading: const Icon(
              Icons.swap_horiz_rounded,
              color: AppColors.secondary,
            ),
            title: const Text('Switch to Service Worker Portal'),
            subtitle: const Text('Offer your trade services and get jobs'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              if (authNotifier != null) {
                await authNotifier!.signInWithDemo(UserRole.worker);
              }
              if (context.mounted) {
                Navigator.pushReplacementNamed(
                  context,
                  AppRoutes.workerDashboard,
                );
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text(
              'Sign Out',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () async {
              if (authNotifier != null) {
                await authNotifier!.signOut();
              }
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                  (r) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}



