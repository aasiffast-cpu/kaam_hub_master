import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/city_location.dart';
import '../../services/location_service.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../widgets/primary_button.dart';

/// Ultra-fast, attractive HD Map Picker for Pakistan.
/// Powered by high-speed CartoDB Voyager / OpenStreetMap tiles with instant
/// GPS auto-detection and city corridor navigation (Sahiwal, Okara, Lahore, Multan, etc.).
class AppMapPicker extends StatefulWidget {
  final LatLng? initialLocation;
  final String? initialCityId;
  final bool autoDetectOnOpen;
  final void Function(LatLng location, String addressDescription)?
  onLocationConfirmed;

  const AppMapPicker({
    super.key,
    this.initialLocation,
    this.initialCityId,
    this.autoDetectOnOpen = true,
    this.onLocationConfirmed,
  });

  @override
  State<AppMapPicker> createState() => _AppMapPickerState();
}

class _AppMapPickerState extends State<AppMapPicker>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  late final AnimationController _pulseController;
  final LocationService _locationService = LocationService();

  late CityLocation _selectedCity;
  late LatLng _currentPin;
  LatLng? _detectedGpsCoords;
  String _addressDetails = '';
  bool _isAutoLocating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    if (widget.initialCityId != null) {
      _selectedCity = CorridorCities.findById(widget.initialCityId!);
    } else {
      _selectedCity = _locationService.selectedCity;
    }

    _currentPin =
        widget.initialLocation ??
        _locationService.deviceGpsLocation ??
        _selectedCity.center;
    _detectedGpsCoords = _locationService.deviceGpsLocation;
    _addressDetails = _locationService.streetAddress.isNotEmpty
        ? _locationService.streetAddress
        : '${_selectedCity.popularAreas.first}, ${_selectedCity.name}';

    if (widget.autoDetectOnOpen && widget.initialLocation == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _detectAndCenterLocation();
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _detectAndCenterLocation() async {
    if (!mounted) return;
    setState(() => _isAutoLocating = true);

    final success = await _locationService.autoDetectLocation();
    if (!mounted) return;

    if (success && _locationService.deviceGpsLocation != null) {
      final gpsPoint = _locationService.deviceGpsLocation!;
      setState(() {
        _detectedGpsCoords = gpsPoint;
        _currentPin = gpsPoint;
        _selectedCity = _locationService.selectedCity;
        _addressDetails = _locationService.streetAddress;
        _isAutoLocating = false;
      });
      _mapController.move(gpsPoint, 16.0);
    } else {
      setState(() {
        _isAutoLocating = false;
      });
    }
  }

  void _onCitySelected(CityLocation city) {
    setState(() {
      _selectedCity = city;
      _currentPin = city.center;
      _addressDetails =
          '${city.popularAreas.isNotEmpty ? city.popularAreas.first : 'Center'}, ${city.name}';
    });
    _locationService.selectCity(city);
    _mapController.move(city.center, city.defaultZoom);
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    final nearest = CorridorCities.findClosestCity(point);
    setState(() {
      _currentPin = point;
      _selectedCity = nearest;
      _addressDetails =
          '${nearest.name} • ${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
    });
    _locationService.setManualPin(point, customAddress: _addressDetails);
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPin, currentZoom + 1.0);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPin, currentZoom - 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 1. Auto-Detection Status & City Corridor Selector Header
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spaceM,
            vertical: AppConstants.spaceS,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_isAutoLocating) ...[
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Locating your GPS coordinates in Pakistan...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ] else if (_locationService.isAutoDetected) ...[
                    const Icon(
                      Icons.gps_fixed_rounded,
                      size: 16,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'GPS Detected: ${_selectedCity.name}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else ...[
                    const Icon(
                      Icons.map_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Select City Corridor or Tap Map Pin:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),

              // City Selector Chips
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: CorridorCities.all.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final city = CorridorCities.all[index];
                    final isSelected = city.id == _selectedCity.id;
                    return ChoiceChip(
                      label: Text(city.name),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => _onCitySelected(city),
                    );
                  },
                ),
              ),

              // Popular Area Chips
              if (_selectedCity.popularAreas.isNotEmpty) ...[
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Popular Areas: ',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      ..._selectedCity.popularAreas.map(
                        (area) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            labelPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            label: Text(
                              area,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onPressed: () {
                              setState(() {
                                _addressDetails =
                                    '$area, ${_selectedCity.name}';
                              });
                              _locationService.selectCity(
                                _selectedCity,
                                customArea: area,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // 2. Ultra-Fast HD Map View (CartoDB Voyager + OSM Fallback)
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _currentPin,
                  initialZoom: _selectedCity.defaultZoom,
                  minZoom: 5.0,
                  maxZoom: 19.0,
                  onTap: _onMapTap,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.kaamhub.kaamhub',
                    maxZoom: 19,
                    fallbackUrl:
                        'https://a.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png',
                  ),
                  MarkerLayer(
                    markers: [
                      // Active Selected Service Pin with Pulse Animation
                      Marker(
                        point: _currentPin,
                        width: 56,
                        height: 56,
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Column(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  color: AppColors.primary,
                                  size: 40 + (_pulseController.value * 4),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      // Blue GPS User Dot if detected
                      if (_detectedGpsCoords != null)
                        Marker(
                          point: _detectedGpsCoords!,
                          width: 28,
                          height: 28,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.info,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.info.withAlpha(120),
                                  blurRadius: 10,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              // Zoom Controls & GPS Auto-Locate Button
              Positioned(
                right: 16,
                top: 16,
                child: Column(
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'map_zoom_in',
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      onPressed: _zoomIn,
                      child: const Icon(Icons.add),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'map_zoom_out',
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      onPressed: _zoomOut,
                      child: const Icon(Icons.remove),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton(
                      heroTag: 'map_auto_detect_btn',
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      onPressed: _detectAndCenterLocation,
                      tooltip: 'Auto-detect location in Pakistan',
                      child: _isAutoLocating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.my_location_rounded),
                    ),
                  ],
                ),
              ),

              // Map instruction badge
              Positioned(
                left: 16,
                top: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(160),
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusFull,
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Tap map to set service location',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // 3. Bottom Address Preview & Confirmation
        Container(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: AppConstants.spaceS),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _addressDetails,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (_locationService.isAutoDetected)
                            const Text(
                              '✓ Auto-detected via GPS',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceM),
                PrimaryButton(
                  text: 'Confirm Service Location',
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () {
                    widget.onLocationConfirmed?.call(
                      _currentPin,
                      _addressDetails,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
