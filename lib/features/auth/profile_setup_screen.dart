import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/city_location.dart';
import '../../services/auth_notifier.dart';
import '../../services/cloud_media_storage_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/location_service.dart';

/// Screen 06: Profile setup screen matching KaamHub app screens.html.
class ProfileSetupScreen extends StatefulWidget {
  final AuthNotifier authNotifier;

  const ProfileSetupScreen({super.key, required this.authNotifier});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _addressController =
      TextEditingController(text: 'House 14, Street 3, Farid Town');
  final LocationService _locationService = LocationService();

  String _selectedCity = 'Sahiwal';
  bool _allowLocation = true;
  String? _photoUrl;
  bool _isSaving = false;

  static const List<String> _cities = [
    'Sahiwal',
    'Lahore',
    'Okara',
    'Multan',
    'Faisalabad',
  ];

  @override
  void initState() {
    super.initState();
    final user = widget.authNotifier.currentUser;
    _nameController.text =
        (user?.name.isNotEmpty ?? false) ? user!.name : 'Ahmed Khan';
    _photoUrl = user?.photoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _pickPhoto() {
    ImagePickerService.showPickerSheet(
      context: context,
      title: 'Profile photo',
      onImageSelected: (url) {
        setState(() => _photoUrl = url);
      },
    );
  }

  Future<void> _saveAndStart() async {
    setState(() => _isSaving = true);
    try {
      final name = _nameController.text.trim().isEmpty
          ? 'Ahmed Khan'
          : _nameController.text.trim();
      String? uploadedPhotoUrl = _photoUrl;
      if (uploadedPhotoUrl != null && uploadedPhotoUrl.isNotEmpty) {
        final userId = widget.authNotifier.currentUser?.uid ?? 'guest';
        uploadedPhotoUrl = await CloudMediaStorageService().uploadProfilePhoto(
          userId: userId,
          dataUrl: uploadedPhotoUrl,
        );
      }
      await widget.authNotifier.updateProfile(
        name: name,
        photoUrl: uploadedPhotoUrl,
      );

      final cityObj = CorridorCities.all.firstWhere(
        (c) => c.name.toLowerCase() == _selectedCity.toLowerCase(),
        orElse: () => CorridorCities.all.first,
      );
      _locationService.selectCity(
        cityObj,
        customArea: _addressController.text.trim(),
      );
      if (_allowLocation) {
        await _locationService.autoDetectLocation(requestIfDenied: true);
      }
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.customerDashboard,
        (r) => false,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const KhHeader(
              title: 'Set up your profile',
              subtitle: 'Step 1 of 1',
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickPhoto,
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryTint,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: _photoUrl != null && _photoUrl!.isNotEmpty
                                ? ClipOval(
                                    child: Image.network(
                                      _photoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.camera_alt_outlined,
                                        size: 28,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 28,
                                    color: AppColors.primary,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Profile photo',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Optional. Helps workers recognise you.',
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
                    const SizedBox(height: 16),
                    KhInputBox(
                      controller: _nameController,
                      label: 'Full name',
                      hintText: 'Ahmed Khan',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Your city',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _cities.map((city) {
                        return KhFilterPill(
                          label: city,
                          selected: _selectedCity == city,
                          onTap: () => setState(() => _selectedCity = city),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _addressController,
                      label: 'Home address',
                      hintText: 'House 14, Street 3, Farid Town',
                      icon: Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.my_location_rounded,
                            size: 22,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Allow location access',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 1),
                                Text(
                                  'Finds workers closest to you on the map.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          KhSwitch(
                            value: _allowLocation,
                            onChanged: (v) =>
                                setState(() => _allowLocation = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: KhActionButton.primary(
                label: 'Start using KaamHub',
                isLoading: _isSaving,
                onPressed: _saveAndStart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
