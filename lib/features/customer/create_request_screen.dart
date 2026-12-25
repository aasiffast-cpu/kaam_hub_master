import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/kaamhub_ui.dart';
import '../../models/worker_model.dart';
import '../../services/auth_notifier.dart';
import '../../services/cloud_media_storage_service.dart';
import '../../services/firestore_request_service.dart';
import '../../services/image_picker_service.dart';
import '../../services/location_service.dart';
import '../../services/mock_request_service.dart';

/// Screen 13: Book a service screen matching KaamHub app screens.html.
class CreateRequestScreen extends StatefulWidget {
  final AuthNotifier? authNotifier;
  final String? preselectedCategory;
  final WorkerModel? worker;

  const CreateRequestScreen({
    super.key,
    this.authNotifier,
    this.preselectedCategory,
    this.worker,
  });

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final TextEditingController _descController = TextEditingController();
  final LocationService _locationService = LocationService();

  late String _selectedCategory;
  late String _selectedSubtask;
  int _selectedDayOffset = 0;
  String _selectedTime = '4:00 PM';
  String _addressText = '';
  String? _photoUrl;
  String? _videoUrl;
  bool _isSubmitting = false;

  static const List<String> _times = [
    '2:00 PM',
    '4:00 PM',
    '6:00 PM',
    '8:00 PM',
  ];

  static const Map<String, List<String>> _subtasksByCategory = {
    'Electrician': [
      'Wiring repair',
      'Fan install',
      'Switch or socket',
      'Other',
    ],
    'Plumber': ['Tap leak repair', 'Drain block', 'Geyser service', 'Other'],
    'AC repair': ['AC gas refill', 'General service', 'Cooling issue', 'Other'],
  };

  List<String> get _subtasks =>
      _subtasksByCategory[_selectedCategory] ??
      ['$_selectedCategory repair', 'Installation', 'Inspection', 'Other'];

  @override
  void initState() {
    super.initState();
    _selectedCategory =
        widget.worker?.serviceCategory ??
        widget.preselectedCategory ??
        'Electrician';
    _selectedSubtask = _subtasks.first;
    _addressText = _locationService.streetAddress.isNotEmpty
        ? _locationService.streetAddress
        : 'House 14, Street 3, Farid Town, ${_locationService.selectedCity.name}';
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  List<DateTime> get _upcomingDays =>
      List.generate(5, (i) => DateTime.now().add(Duration(days: i)));

  String _weekdayShort(DateTime d) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[d.weekday - 1];
  }

  Future<void> _changeLocation() async {
    final res = await Navigator.pushNamed(
      context,
      AppRoutes.mapLocation,
      arguments: {'cityId': _locationService.selectedCity.id},
    );
    if (res is Map && res['address'] != null && mounted) {
      setState(() => _addressText = res['address'] as String);
    }
  }

  Future<void> _submitBooking() async {
    setState(() => _isSubmitting = true);
    final user = widget.authNotifier?.currentUser;
    final visitFee = widget.worker?.startingRate ?? 500.0;
    final selectedDate = _upcomingDays[_selectedDayOffset];
    final desc = _descController.text.trim().isEmpty
        ? _selectedSubtask
        : '$_selectedSubtask: ${_descController.text.trim()}';

    try {
      final customerId = user?.uid ?? 'cust_guest';
      final storage = CloudMediaStorageService();
      final mediaUrls = <String>[];
      if (_photoUrl != null && _photoUrl!.isNotEmpty) {
        mediaUrls.add(
          await storage.uploadRequestMedia(
            customerId: customerId,
            mediaDataUrl: _photoUrl!,
            isVideo: false,
          ),
        );
      }
      if (_videoUrl != null && _videoUrl!.isNotEmpty) {
        mediaUrls.add(
          await storage.uploadRequestMedia(
            customerId: customerId,
            mediaDataUrl: _videoUrl!,
            isVideo: true,
          ),
        );
      }

      String requestId;
      if (Firebase.apps.isNotEmpty) {
        final req = await FirestoreRequestService().createRequest(
          customerId: customerId,
          customerName: user?.name ?? 'Ahmed Khan',
          serviceCategory: _selectedCategory,
          description: desc,
          serviceAddress: _addressText,
          cityId: _locationService.selectedCity.id,
          preferredDate: selectedDate,
          preferredTimeSlot: _selectedTime,
          budgetMin: visitFee,
          budgetMax: visitFee * 2,
          isQuoteBased: false,
          workerId: widget.worker?.id,
          workerName: widget.worker?.displayName,
          photoUrls: mediaUrls,
        );
        requestId = req.id;
      } else {
        final req = await MockRequestService().createRequest(
          customerId: customerId,
          customerName: user?.name ?? 'Ahmed Khan',
          serviceCategory: _selectedCategory,
          description: desc,
          serviceAddress: _addressText,
          cityId: _locationService.selectedCity.id,
          preferredDate: selectedDate,
          preferredTimeSlot: _selectedTime,
          budgetMin: visitFee,
          budgetMax: visitFee * 2,
          isQuoteBased: false,
          photoUrls: mediaUrls,
        );
        requestId = req.id;
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.requestDetail,
        arguments: {'requestId': requestId, 'isWorkerView': false},
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Booking failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workerLabel = widget.worker != null
        ? '${widget.worker!.displayName} · $_selectedCategory'
        : '$_selectedCategory · ${_locationService.selectedCity.name}';
    final visitFee = (widget.worker?.startingRate ?? 500).toStringAsFixed(0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            KhHeader(title: 'Book a service', subtitle: workerLabel),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'What do you need?',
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
                      children: _subtasks
                          .map(
                            (task) => KhFilterPill(
                              label: task,
                              selected: _selectedSubtask == task,
                              onTap: () =>
                                  setState(() => _selectedSubtask = task),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    KhInputBox(
                      controller: _descController,
                      label: 'Describe the problem',
                      hintText: 'e.g. Bedroom sockets keep tripping the breaker since last night.',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Photos or videos',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _MediaSlot(
                          icon: Icons.image_outlined,
                          label: _photoUrl != null ? 'Added' : 'Photo',
                          filled: _photoUrl != null,
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Add Problem Photo',
                            onImageSelected: (u) =>
                                setState(() => _photoUrl = u),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _MediaSlot(
                          icon: Icons.videocam_outlined,
                          label: _videoUrl != null ? 'Added' : 'Video',
                          filled: _videoUrl != null,
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Add Problem Video',
                            onImageSelected: (u) =>
                                setState(() => _videoUrl = u),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => ImagePickerService.showPickerSheet(
                            context: context,
                            title: 'Add Attachment',
                            onImageSelected: (u) =>
                                setState(() => _photoUrl = u),
                          ),
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Add',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Date',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(_upcomingDays.length, (i) {
                        final day = _upcomingDays[i];
                        final selected = i == _selectedDayOffset;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedDayOffset = i),
                            child: Container(
                              height: 64,
                              margin: EdgeInsets.only(right: i < 4 ? 8 : 0),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radius14,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.cardBorder,
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _weekdayShort(day),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Time',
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
                      children: _times
                          .map(
                            (t) => KhFilterPill(
                              label: t,
                              selected: _selectedTime == t,
                              onTap: () => setState(() => _selectedTime = t),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    KhCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 22,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Home',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  _addressText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _changeLocation,
                            child: const Text(
                              'Change',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    KhCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Visit charge',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                'Rs $visitFee',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Parts and extra work',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                'Agreed in chat',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Pay after the job',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                'Cash · Rs $visitFee+',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    KhActionButton.primary(
                      label: 'Confirm booking',
                      icon: Icons.check_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _submitBooking,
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

class _MediaSlot extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _MediaSlot({
    required this.icon,
    required this.label,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: filled ? AppColors.primaryTint : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: filled ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: filled ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
