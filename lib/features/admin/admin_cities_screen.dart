import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/category_model.dart';
import '../../services/mock_category_service.dart';
import 'admin_shell.dart';

/// Admin screen for managing cities and their enabled/disabled status.
class AdminCitiesScreen extends StatefulWidget {
  const AdminCitiesScreen({super.key});

  @override
  State<AdminCitiesScreen> createState() => _AdminCitiesScreenState();
}

class _AdminCitiesScreenState extends State<AdminCitiesScreen> {
  final MockCategoryService _service = MockCategoryService();
  List<CityModel> _cities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  Future<void> _loadCities() async {
    setState(() => _isLoading = true);
    final cities = await _service.getAllCities();
    if (mounted) {
      setState(() {
        _cities = cities;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleCity(CityModel city) async {
    await _service.toggleCity(city.id, !city.isEnabled);
    _loadCities();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: city.isEnabled ? AppColors.accent : AppColors.primary,
        content: Text(
          city.isEnabled
              ? '${city.name} disabled. Workers from this city will be hidden.'
              : '${city.name} enabled. Workers from this city are now visible.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabledCount = _cities.where((c) => c.isEnabled).length;

    return AdminShell(
      activeIndex: 5,
      pendingCount: 12,
      title: 'Cities & areas',
      subtitle: 'Enable or disable corridor cities',
      backLabel: 'Back to dashboard',
      onBack: () => Navigator.pop(context),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KhCard(
                  color: AppColors.primaryTint,
                  borderColor: AppColors.primaryTintBorder,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_city_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$enabledCount / ${_cities.length} Cities Active',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const Text(
                              'Toggle cities to control service availability.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ..._cities.map((city) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: KhCard(
                      color: city.isEnabled ? AppColors.surface : AppColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: city.isEnabled
                                  ? AppColors.primaryTint
                                  : AppColors.surfaceMuted,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.location_on_outlined,
                              color: city.isEnabled
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      city.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: city.isEnabled
                                            ? AppColors.textPrimary
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                    if (city.nameUrdu.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        city.nameUrdu,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (city.areas.isNotEmpty)
                                  Text(
                                    '${city.areas.length} areas: ${city.areas.take(3).join(', ')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          city.isEnabled
                              ? KhStatusPill.approved('LIVE')
                              : KhStatusPill.rejected('OFF'),
                          const SizedBox(width: 10),
                          KhSwitch(
                            value: city.isEnabled,
                            onChanged: (_) => _toggleCity(city),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
