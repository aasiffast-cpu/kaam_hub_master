import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/location_service.dart';

/// Screen 09: All services grid matching KaamHub app screens.html.
class AllServicesScreen extends StatefulWidget {
  const AllServicesScreen({super.key});

  @override
  State<AllServicesScreen> createState() => _AllServicesScreenState();
}

class _AllServicesScreenState extends State<AllServicesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const List<Map<String, dynamic>> _allServices = [
    {
      'title': 'Electrician',
      'ur': 'الیکٹریشن',
      'price': 'from Rs 500',
      'icon': Icons.bolt_rounded,
      'category': 'Electrician',
    },
    {
      'title': 'Plumber',
      'ur': 'پلمبر',
      'price': 'from Rs 400',
      'icon': Icons.water_drop_outlined,
      'category': 'Plumber',
    },
    {
      'title': 'AC repair',
      'ur': 'اے سی مرمت',
      'price': 'from Rs 800',
      'icon': Icons.ac_unit_rounded,
      'category': 'AC repair',
    },
    {
      'title': 'Carpenter',
      'ur': 'کارپینٹر',
      'price': 'from Rs 600',
      'icon': Icons.carpenter_outlined,
      'category': 'Carpenter',
    },
    {
      'title': 'Painter',
      'ur': 'پینٹر',
      'price': 'from Rs 700',
      'icon': Icons.format_paint_outlined,
      'category': 'Painter',
    },
    {
      'title': 'Cleaning',
      'ur': 'صفائی',
      'price': 'from Rs 900',
      'icon': Icons.cleaning_services_outlined,
      'category': 'Cleaning',
    },
    {
      'title': 'Mason',
      'ur': 'راج مستری',
      'price': 'from Rs 1,000',
      'icon': Icons.grid_view_rounded,
      'category': 'Mistri / Mason',
    },
    {
      'title': 'Appliances',
      'ur': 'ایپلائنسز',
      'price': 'from Rs 600',
      'icon': Icons.electrical_services_rounded,
      'category': 'Appliances',
    },
    {
      'title': 'Geyser and gas',
      'ur': 'گیزر اور گیس',
      'price': 'from Rs 500',
      'icon': Icons.local_fire_department_outlined,
      'category': 'Plumber',
    },
    {
      'title': 'Solar and UPS',
      'ur': 'سولر اور یو پی ایس',
      'price': 'from Rs 800',
      'icon': Icons.wb_sunny_outlined,
      'category': 'Electrician',
    },
    {
      'title': 'Pest control',
      'ur': 'کیڑے مار سپرے',
      'price': 'from Rs 1,200',
      'icon': Icons.bug_report_outlined,
      'category': 'Cleaning',
    },
    {
      'title': 'Handyman',
      'ur': 'ہینڈی مین',
      'price': 'from Rs 400',
      'icon': Icons.handyman_outlined,
      'category': 'Mechanic',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final cityName = LocationService().selectedCity.name;
    final filtered = _allServices.where((s) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return (s['title'] as String).toLowerCase().contains(q) ||
          (s['ur'] as String).contains(_query);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: loc.allServices,
              subtitle: cityName,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: KhInputBox(
                controller: _searchController,
                hintText: loc.isUrdu ? 'کوئی بھی سروس تلاش کریں' : 'Search any service',
                icon: Icons.search_rounded,
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: filtered.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.15,
                ),
                itemBuilder: (context, idx) {
                  final item = filtered[idx];
                  return KhCard(
                    radius: AppConstants.radius16,
                    padding: const EdgeInsets.all(12),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.workersList,
                        arguments: {'category': item['category']},
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius:
                                BorderRadius.circular(AppConstants.radius14),
                          ),
                          child: Icon(
                            item['icon'] as IconData,
                            size: 24,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loc.isUrdu
                                    ? item['ur'] as String
                                    : item['title'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                item['price'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
          KhBottomNavItem(icon: Icons.calendar_today_outlined, label: loc.navBookings),
          KhBottomNavItem(icon: Icons.chat_bubble_outline_rounded, label: loc.navChat),
          KhBottomNavItem(icon: Icons.person_outline_rounded, label: loc.navProfile),
        ],
      ),
    );
  }
}
