import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../core/widgets/live_notification_bell.dart';
import '../../models/service_request_model.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/favorite_workers_service.dart';
import '../../services/firestore_request_service.dart';
import '../../services/firestore_worker_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_request_service.dart';
import '../../services/mock_worker_service.dart';
import '../auth/profile_screen.dart';
import 'chat_list_screen.dart';
import 'chat_screen.dart';

/// Customer Dashboard implementing Screens 07 (Home), 08 (Home in Urdu RTL),
/// 11 (Map view), 15 (My bookings), 19 (Chat list), and 23 (Profile and settings)
/// with the exact 5-tab bottom navigation bar from KaamHub app screens.html.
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
    _currentTabIndex = widget.initialTabIndex.clamp(0, 4);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _CustomerHomeTab(authNotifier: widget.authNotifier),
          const _CustomerMapTab(),
          _CustomerBookingsTab(authNotifier: widget.authNotifier),
          ChatListScreen(authNotifier: widget.authNotifier, embedded: true),
          ProfileScreen(
            authNotifier: widget.authNotifier ?? AuthNotifier(),
            embedded: true,
          ),
        ],
      ),
      bottomNavigationBar: KhBottomNav(
        currentIndex: _currentTabIndex,
        onTap: (index) => setState(() => _currentTabIndex = index),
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

// ═════════════════════════════════════════════════════════════════════════════
// TAB 0: HOME (Screens 07 & 08)
// ═════════════════════════════════════════════════════════════════════════════
class _CustomerHomeTab extends StatefulWidget {
  final AuthNotifier? authNotifier;
  const _CustomerHomeTab({this.authNotifier});

  @override
  State<_CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<_CustomerHomeTab> {
  final MockWorkerService _mockWorkerService = MockWorkerService();
  final LocationService _locationService = LocationService();
  final FavoriteWorkersService _favoritesService = FavoriteWorkersService();

  List<WorkerModel> _topWorkers = [];

  @override
  void initState() {
    super.initState();
    _loadWorkers();
    _locationService.addListener(_onLocationChanged);
    _favoritesService.addListener(_onLocationChanged);
    _favoritesService.ensureLoaded();
    if (!_locationService.isAutoDetected) {
      _locationService.autoDetectLocation(requestIfDenied: true);
    }
  }

  @override
  void dispose() {
    _locationService.removeListener(_onLocationChanged);
    _favoritesService.removeListener(_onLocationChanged);
    super.dispose();
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _detectGpsNow() async {
    final ok = await _locationService.autoDetectLocation(requestIfDenied: true);
    if (!mounted) return;
    setState(() {});
    final msg = _locationService.statusMessage;
    if (msg != null && msg.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ok ? AppColors.primary : AppColors.amberText,
          content: Text(msg),
        ),
      );
    }
  }

  Future<void> _loadWorkers() async {
    List<WorkerModel> workers = [];
    try {
      if (Firebase.apps.isNotEmpty) {
        workers = await FirestoreWorkerService().getApprovedWorkers();
      }
    } catch (_) {}
    if (workers.isEmpty) {
      workers = await _mockWorkerService.getApprovedWorkers();
    }
    if (mounted) {
      setState(() => _topWorkers = workers);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final userName = widget.authNotifier?.currentUser?.name.isNotEmpty == true
        ? widget.authNotifier!.currentUser!.name
        : (loc.isUrdu ? 'احمد خان' : 'Ahmed Khan');
    final cityName = _locationService.selectedCity.name;
    final locationLabel = _locationService.streetAddress.isNotEmpty
        ? _locationService.streetAddress
        : (loc.isUrdu ? 'فرید ٹاؤن، ساہیوال' : 'Farid Town, $cityName');

    final categories = [
      (loc.catElectrician, 'Electrician', Icons.bolt_rounded),
      (loc.catPlumber, 'Plumber', Icons.water_drop_outlined),
      (loc.catAcRepair, 'AC repair', Icons.ac_unit_rounded),
      (loc.catCarpenter, 'Carpenter', Icons.carpenter_outlined),
      (loc.catPainter, 'Painter', Icons.format_paint_outlined),
      (loc.catCleaning, 'Cleaning', Icons.cleaning_services_outlined),
      (loc.catMistri, 'Mistri / Mason', Icons.grid_view_rounded),
      (loc.catAppliances, 'Appliances', Icons.electrical_services_rounded),
    ];

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadWorkers,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Greeting Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.greeting,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          userName,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        GestureDetector(
                          onTap: () async {
                            await Navigator.pushNamed(
                              context,
                              AppRoutes.mapLocation,
                              arguments: {
                                'cityId': _locationService.selectedCity.id,
                              },
                            );
                            if (mounted) setState(() {});
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  locationLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: _detectGpsNow,
                                child: Icon(
                                  _locationService.isDetecting
                                      ? Icons.sync_rounded
                                      : Icons.my_location_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  LiveNotificationBell(
                    userId: widget.authNotifier?.currentUser?.uid,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Search Bar
              KhCard(
                radius: AppConstants.radius14,
                borderWidth: 1.5,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.workersList),
                child: SizedBox(
                  height: 50,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          loc.searchHint,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.tune_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // 24/7 Emergency Card (#C2410C)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.emergency,
                  borderRadius: BorderRadius.circular(AppConstants.radius20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                loc.emergency247,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emergencyLight,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            loc.needUrgentHelp,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            loc.emergencyEta,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.emergencyLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.emergencyMode,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          child: Text(
                            loc.requestAction,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emergency,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Services Header + 4x2 Grid
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    loc.services,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.allServices),
                    child: Text(
                      loc.seeAll,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, idx) {
                  final item = categories[idx];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.workersList,
                        arguments: {'category': item.$2},
                      );
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            item.$3,
                            size: 26,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.$1,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              // Saved Workers / Book Again strip
              Builder(
                builder: (context) {
                  final savedWorkers = _topWorkers
                      .where((w) => _favoritesService.isFavorite(w.id))
                      .toList();
                  if (savedWorkers.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Saved · Book again',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 68,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: savedWorkers.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, idx) {
                            final sw = savedWorkers[idx];
                            return KhCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.createRequest,
                                arguments: {
                                  'category': sw.serviceCategory,
                                  'worker': sw,
                                },
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KhAvatar(
                                    name: sw.displayName,
                                    imageUrl: sw.profileImageUrl,
                                    size: 40,
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sw.displayName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${sw.serviceCategory} · Book again',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  );
                },
              ),
              // Top Rated Near You
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    loc.topRatedNearYou,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.workersList),
                    child: Text(
                      loc.seeAll,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _topWorkers.isNotEmpty ? _topWorkers.length : 2,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    if (_topWorkers.isEmpty) {
                      return const SizedBox(
                        width: 262,
                        child: KhCard(child: Center(child: Text('Loading...'))),
                      );
                    }
                    final w = _topWorkers[idx];
                    return SizedBox(
                      width: 262,
                      child: KhCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.workerProfile,
                            arguments: w,
                          );
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                KhAvatar(
                                  name: w.displayName,
                                  imageUrl: w.profileImageUrl,
                                  size: 52,
                                  backgroundColor: idx.isEven
                                      ? AppColors.primaryTint
                                      : AppColors.verifiedBg,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${w.serviceCategory} · ${w.city}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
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
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${w.averageRating.toStringAsFixed(1)} (${w.reviewCount})',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (w.isVerified)
                                  KhVerifiedBadge(label: loc.verified),
                                const Spacer(),
                                Text(
                                  'Rs ${w.startingRate.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              // 7-day Service Guarantee Banner
              KhCard(
                color: AppColors.primaryTint,
                borderColor: AppColors.primaryTint,
                padding: const EdgeInsets.all(14),
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.guaranteeClaim),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.guaranteeTitle,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            loc.guaranteeSubtitle,
                            style: const TextStyle(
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
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 1: MAP VIEW (Screen 11)
// ═════════════════════════════════════════════════════════════════════════════
class _CustomerMapTab extends StatefulWidget {
  const _CustomerMapTab();

  @override
  State<_CustomerMapTab> createState() => _CustomerMapTabState();
}

class _CustomerMapTabState extends State<_CustomerMapTab> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();
  final MockWorkerService _mockWorkers = MockWorkerService();

  List<WorkerModel> _workers = [];
  int _selectedIdx = 0;
  String _selectedChip = 'All';
  double _zoom = 13.5;

  static const List<String> _chips = [
    'All',
    'Electrician',
    'Plumber',
    'AC repair',
    'Open now',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _locationService.addListener(_onMapLocationChanged);
    if (!_locationService.isAutoDetected) {
      _autoDetectAndCenter(requestIfDenied: true);
    }
  }

  @override
  void dispose() {
    _locationService.removeListener(_onMapLocationChanged);
    super.dispose();
  }

  void _onMapLocationChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _autoDetectAndCenter({bool requestIfDenied = false}) async {
    final ok = await _locationService.autoDetectLocation(
      requestIfDenied: requestIfDenied,
    );
    if (!mounted) return;
    if (ok) {
      _mapController.move(_locationService.currentPin, 15.0);
    } else if (requestIfDenied && _locationService.statusMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.amberText,
          content: Text(_locationService.statusMessage!),
        ),
      );
    }
  }

  Future<void> _load() async {
    List<WorkerModel> list = [];
    if (Firebase.apps.isNotEmpty) {
      try {
        list = await FirestoreWorkerService().getApprovedWorkers();
      } catch (_) {}
    }
    if (list.isEmpty) {
      list = await _mockWorkers.getApprovedWorkers();
    }
    if (mounted) setState(() => _workers = list);
  }

  List<WorkerModel> get _filtered {
    if (_selectedChip == 'All' || _selectedChip == 'Open now') {
      return _workers;
    }
    final exact = _workers
        .where(
          (w) => w.serviceCategory.toLowerCase().contains(
            _selectedChip.toLowerCase(),
          ),
        )
        .toList();
    return exact.isNotEmpty ? exact : _workers;
  }

  @override
  Widget build(BuildContext context) {
    final center = _locationService.currentPin;
    final visibleWorkers = _filtered;
    final activeWorker = visibleWorkers.isNotEmpty
        ? visibleWorkers[_selectedIdx.clamp(0, visibleWorkers.length - 1)]
        : null;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: center, initialZoom: _zoom),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.kaamhub.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 26,
                  height: 26,
                  child: const KhBlueLocationDot(),
                ),
                ...List.generate(visibleWorkers.length, (i) {
                  final w = visibleWorkers[i];
                  final isSelected = i == _selectedIdx;
                  final offsetPoint = LatLng(
                    center.latitude + (i - 1) * 0.0045,
                    center.longitude + ((i % 2 == 0) ? 0.005 : -0.005),
                  );
                  return Marker(
                    point: offsetPoint,
                    width: 112,
                    height: 44,
                    child: KhMapPin(
                      label: isSelected
                          ? '${w.displayName.split(' ').first} · ${w.averageRating.toStringAsFixed(1)}'
                          : 'Rs ${w.startingRate.toStringAsFixed(0)}',
                      color: isSelected
                          ? AppColors.emergency
                          : AppColors.primary,
                      onTap: () => setState(() => _selectedIdx = i),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
        // Floating Search + Filter Chips
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.workersList),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(45),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Workers near ${_locationService.selectedCity.name}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _chips.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) => KhFilterPill(
                      label: _chips[i],
                      selected: _selectedChip == _chips[i],
                      onTap: () => setState(() {
                        _selectedChip = _chips[i];
                        _selectedIdx = 0;
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Zoom & Locate Controls
        Positioned(
          right: 16,
          top: 210,
          child: Column(
            children: [
              _MapControlButton(
                icon: Icons.add_rounded,
                onTap: () {
                  _zoom = (_zoom + 1).clamp(10.0, 18.0);
                  _mapController.move(center, _zoom);
                },
              ),
              const SizedBox(height: 8),
              _MapControlButton(
                icon: Icons.remove_rounded,
                onTap: () {
                  _zoom = (_zoom - 1).clamp(10.0, 18.0);
                  _mapController.move(center, _zoom);
                },
              ),
              const SizedBox(height: 8),
              _MapControlButton(
                icon: Icons.my_location_rounded,
                onTap: () => _autoDetectAndCenter(requestIfDenied: true),
              ),
            ],
          ),
        ),
        // Bottom Floating Worker Card
        if (activeWorker != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(50),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      KhAvatar(
                        name: activeWorker.displayName,
                        imageUrl: activeWorker.profileImageUrl,
                        size: 52,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    activeWorker.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                if (activeWorker.isVerified)
                                  const KhVerifiedBadge(),
                              ],
                            ),
                            Text(
                              '${activeWorker.serviceCategory} · 1.2 km · about 8 min',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${activeWorker.averageRating.toStringAsFixed(1)} (${activeWorker.reviewCount})',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  ' · Rs ${activeWorker.startingRate.toStringAsFixed(0)} visit',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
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
                  Row(
                    children: [
                      Expanded(
                        flex: 10,
                        child: KhActionButton.outlined(
                          label: 'Profile',
                          height: 46,
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.workerProfile,
                              arguments: activeWorker,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 14,
                        child: KhActionButton.primary(
                          label: 'Book now',
                          height: 46,
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.createRequest,
                              arguments: {
                                'category': activeWorker.serviceCategory,
                                'worker': activeWorker,
                              },
                            );
                          },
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

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _MapControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 3,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 2: MY BOOKINGS (Screen 15)
// ═════════════════════════════════════════════════════════════════════════════
class _CustomerBookingsTab extends StatefulWidget {
  final AuthNotifier? authNotifier;
  const _CustomerBookingsTab({this.authNotifier});

  @override
  State<_CustomerBookingsTab> createState() => _CustomerBookingsTabState();
}

class _CustomerBookingsTabState extends State<_CustomerBookingsTab> {
  final MockRequestService _mockRequests = MockRequestService();

  String _filter = 'Upcoming';
  List<ServiceRequestModel> _fallbackRequests = [];

  @override
  void initState() {
    super.initState();
    _loadFallback();
  }

  Future<void> _loadFallback() async {
    final uid = widget.authNotifier?.currentUser?.uid ?? 'cust_1';
    final list = await _mockRequests.getRequestsForCustomer(uid);
    if (mounted) setState(() => _fallbackRequests = list);
  }

  List<ServiceRequestModel> _applyFilter(List<ServiceRequestModel> list) {
    switch (_filter) {
      case 'Completed':
        return list
            .where(
              (r) =>
                  r.status == ServiceRequestStatus.completed ||
                  r.status == ServiceRequestStatus.disputed,
            )
            .toList();
      case 'Cancelled':
        return list
            .where((r) => r.status == ServiceRequestStatus.cancelled)
            .toList();
      case 'Upcoming':
      default:
        return list.where((r) => r.status.isActive).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final uid = widget.authNotifier?.currentUser?.uid ?? 'cust_1';

    return SafeArea(
      child: Column(
        children: [
          KhHeader(title: loc.myBookings, showBack: false),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: ['Upcoming', 'Completed', 'Cancelled'].map((tab) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: KhFilterPill(
                    label: tab,
                    selected: _filter == tab,
                    onTap: () => setState(() => _filter = tab),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: Firebase.apps.isNotEmpty
                ? StreamBuilder<List<ServiceRequestModel>>(
                    stream: FirestoreRequestService().requestsForCustomerStream(
                      uid,
                    ),
                    builder: (context, snap) {
                      final all = snap.data ?? const <ServiceRequestModel>[];
                      return _buildList(_applyFilter(all));
                    },
                  )
                : _buildList(_applyFilter(_fallbackRequests)),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<ServiceRequestModel> items) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'No $_filter bookings yet',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                child: KhActionButton.primary(
                  label: 'Book a service',
                  height: 44,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.allServices),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final req = items[idx];
        final workerName = req.workerName ?? 'Muhammad Imran';
        final shortId = req.id.length > 8
            ? 'KH-${req.id.substring(req.id.length - 4).toUpperCase()}'
            : req.id.toUpperCase();
        final isCompleted = req.status == ServiceRequestStatus.completed;

        return KhCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KhAvatar(
                    name: workerName,
                    size: 48,
                    backgroundColor: idx.isEven
                        ? AppColors.primaryTint
                        : AppColors.verifiedBg,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workerName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${req.serviceCategory} · $shortId',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              req.preferredTimeSlot ?? 'Today, 4:00 PM',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  isCompleted
                      ? KhStatusPill.approved('Completed')
                      : req.status == ServiceRequestStatus.cancelled
                      ? KhStatusPill.muted('Cancelled')
                      : KhStatusPill.pending(req.status.displayName),
                ],
              ),
              if (isCompleted) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Guarantee active · 5 days left',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  if (isCompleted) ...[
                    Expanded(
                      child: _SmallBookingButton(
                        label: 'Rate',
                        filled: true,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.reviewScreen,
                          arguments: {
                            'requestId': req.id,
                            'workerId': req.workerId ?? '',
                            'workerName': workerName,
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SmallBookingButton(
                        label: 'Claim guarantee',
                        filled: false,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.guaranteeClaim,
                          arguments: {
                            'requestId': req.id,
                            'workerName': workerName,
                            'serviceTitle': req.serviceCategory,
                          },
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: _SmallBookingButton(
                        label: 'Track',
                        filled: true,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.requestDetail,
                          arguments: {
                            'requestId': req.id,
                            'isWorkerView': false,
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SmallBookingButton(
                        label: 'Chat',
                        filled: false,
                        onTap: () => ChatScreen.openConversation(
                          context,
                          authNotifier: widget.authNotifier,
                          customerId: req.customerId,
                          workerId:
                              (req.workerId != null && req.workerId!.isNotEmpty)
                              ? req.workerId!
                              : 'worker_${req.id}',
                          requestId: req.id,
                          customerName: req.customerName,
                          workerName: workerName,
                          otherPartyName: workerName,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SmallBookingButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _SmallBookingButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.primary : AppColors.primaryTint,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 42,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: filled ? Colors.white : AppColors.primaryDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
