import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../services/auth_notifier.dart';
import '../../services/firestore_request_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_request_service.dart';

/// Screen 17: 24/7 Emergency mode screen matching KaamHub app screens.html.
class EmergencyModeScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;

  const EmergencyModeScreen({super.key, this.authNotifier});

  @override
  State<EmergencyModeScreen> createState() => _EmergencyModeScreenState();
}

class _EmergencyModeScreenState extends State<EmergencyModeScreen> {
  final TextEditingController _detailsController = TextEditingController();
  String _selectedIssue = 'Short circuit';
  bool _isSubmitting = false;

  static const List<Map<String, String>> _issues = [
    {'label': 'Short circuit', 'category': 'Electrician'},
    {'label': 'Water leakage', 'category': 'Plumber'},
    {'label': 'Blocked drain', 'category': 'Plumber'},
    {'label': 'Gas smell', 'category': 'Plumber'},
  ];

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitEmergency() async {
    setState(() => _isSubmitting = true);
    final user = widget.authNotifier?.currentUser;
    final locService = LocationService();
    final category = _issues.firstWhere(
      (i) => i['label'] == _selectedIssue,
      orElse: () => _issues.first,
    )['category']!;
    final desc =
        'EMERGENCY ($_selectedIssue): ${_detailsController.text.trim().isEmpty ? 'Urgent 24/7 assistance requested.' : _detailsController.text.trim()}';

    try {
      String createdId;
      if (Firebase.apps.isNotEmpty) {
        final req = await FirestoreRequestService().createRequest(
          customerId: user?.uid ?? 'cust_guest',
          customerName: user?.name ?? 'Customer',
          serviceCategory: category,
          description: desc,
          serviceAddress: locService.streetAddress,
          cityId: locService.selectedCity.id,
          preferredDate: DateTime.now(),
          preferredTimeSlot: 'Urgent (25-35 min)',
          budgetMin: 1000,
          budgetMax: 2000,
          isQuoteBased: false,
        );
        createdId = req.id;
      } else {
        final req = await MockRequestService().createRequest(
          customerId: user?.uid ?? 'cust_guest',
          customerName: user?.name ?? 'Customer',
          serviceCategory: category,
          description: desc,
          serviceAddress: locService.streetAddress,
          cityId: locService.selectedCity.id,
          preferredDate: DateTime.now(),
          preferredTimeSlot: 'Urgent (25-35 min)',
          budgetMin: 1000,
          budgetMax: 2000,
          isQuoteBased: false,
        );
        createdId = req.id;
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.requestDetail,
        arguments: {'requestId': createdId, 'isWorkerView': false},
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Could not send emergency request: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locService = LocationService();
    final cityName = locService.selectedCity.name;
    final areaText = locService.streetAddress.isNotEmpty
        ? locService.streetAddress
        : 'Farid Town, $cityName';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(
              title: 'Emergency help',
              subtitle: '24/7 · $cityName',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KhCard(
                      color: AppColors.amberBg,
                      borderColor: AppColors.amberBorder,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.emergency,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.phone_in_talk_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'In danger? Call Rescue 1122',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Gas smell or fire: leave the house first, then call.',
                                  style: TextStyle(
                                    fontSize: 13,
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
                    const Text(
                      'What is happening?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _issues.map((issue) {
                        final label = issue['label']!;
                        return KhFilterPill(
                          label: label,
                          selected: _selectedIssue == label,
                          onTap: () => setState(() => _selectedIssue = label),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Stack(
                          children: [
                            const KhStylizedMapBackdrop(),
                            const Center(child: KhBlueLocationDot()),
                            Positioned(
                              left: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(35),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Using live location · $areaText',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _detailsController,
                      label: 'Tell us more (optional)',
                      hintText: 'e.g. Sparks from the kitchen socket, main switch is off.',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      color: AppColors.emergencyBg,
                      borderColor: AppColors.emergencyBorder,
                      padding: const EdgeInsets.all(14),
                      child: const Column(
                        children: [
                          _EmergencyInfoRow(
                            icon: Icons.access_time_rounded,
                            text: 'Arrival in about 25 to 35 minutes',
                          ),
                          SizedBox(height: 10),
                          _EmergencyInfoRow(
                            icon: Icons.group_outlined,
                            text: '3 verified workers within 5 km',
                          ),
                          SizedBox(height: 10),
                          _EmergencyInfoRow(
                            icon: Icons.account_balance_wallet_outlined,
                            text: 'Emergency visit fee Rs 1,000',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    KhActionButton.emergency(
                      label: 'Request emergency worker',
                      icon: Icons.bolt_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _submitEmergency,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cancel for free within 2 minutes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyInfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmergencyInfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.emergency),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
