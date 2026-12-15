import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/constants/app_colors.dart';
import '../../models/worker_model.dart';
import '../../services/firestore_worker_service.dart';

/// Individual Public Worker Profile Screen matching Dribbble Modern Design (Screen 3).
/// Displays cover hero image, orange category pill tag, rating, location, bio, and Book Now action bar.
class WorkerProfileScreen extends StatefulWidget {
  final String? workerId;
  final WorkerModel? initialWorker;

  const WorkerProfileScreen({super.key, this.workerId, this.initialWorker});

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  final FirestoreWorkerService _workerService = FirestoreWorkerService();
  WorkerModel? _worker;
  bool _isLoading = true;
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    _loadWorker();
  }

  void _loadWorker() async {
    if (widget.initialWorker != null) {
      setState(() {
        _worker = widget.initialWorker;
        _isLoading = false;
      });
      return;
    }

    if (widget.workerId != null) {
      final fetched = await _workerService.getWorkerById(widget.workerId!);
      if (mounted) {
        setState(() {
          _worker = fetched;
          _isLoading = false;
        });
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final worker = _worker;
    if (worker == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Worker Profile')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_off_outlined, size: 64, color: Color(0xFF9CA3AF)),
              const SizedBox(height: 16),
              const Text('Worker Profile Not Found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('This profile might be under review or unpublished.', style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Background Hero Cover Image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 380,
            child: worker.profileImageUrl.isNotEmpty
                ? Image.network(
                    worker.profileImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFF2563EB),
                      child: const Icon(Icons.person, size: 100, color: Colors.white70),
                    ),
                  )
                : Container(
                    color: const Color(0xFF2563EB),
                    child: const Icon(Icons.person, size: 100, color: Colors.white70),
                  ),
          ),

          // Top Action Buttons Overlay (Back & Bookmark)
          Positioned(
            top: 44,
            left: 18,
            right: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back Button
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(220),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(20),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1F2937), size: 22),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),

                // Bookmark Button
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(220),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(20),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: _isBookmarked ? const Color(0xFF2563EB) : const Color(0xFF1F2937),
                      size: 22,
                    ),
                    onPressed: () {
                      setState(() {
                        _isBookmarked = !_isBookmarked;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 1),
                          content: Text(_isBookmarked ? 'Saved to bookmarks' : 'Removed from bookmarks'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Sliding Card Sheet Container
          Positioned.fill(
            top: 320,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row: Name + Orange Category Pill + Rating
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    worker.displayName,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Category Orange Tag Pill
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
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Location Pin
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 16, color: Color(0xFF6B7280)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${worker.city}, Pakistan',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF6B7280),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Star Rating Badge
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 20, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 4),
                            Text(
                              '${worker.averageRating} (${worker.reviewCount})',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Price display
                    Row(
                      children: [
                        Text(
                          'Rs. ${worker.startingRate.toInt()}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          '(per visit)',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    const Divider(height: 1, color: Color(0xFFE5E7EB)),
                    const SizedBox(height: 20),

                    // About Me Section
                    const Text(
                      'About Me',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hi! I\'m a verified ${worker.serviceCategory.toLowerCase()} technician with ${worker.experienceYears} years of experience in ${worker.city}. I focus on delivering fast, clean, and dependable solutions for all types of maintenance and repair issues. Your comfort and satisfaction come first.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4B5563),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Sub-Categories / Trade Skills
                    if (worker.subCategories.isNotEmpty) ...[
                      const Text(
                        'Services Offered',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: worker.subCategories.map((sub) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            child: Text(
                              sub,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF374151),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Punjab Police Clearance Badge
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.badgeApprovedBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.badgeApprovedText.withAlpha(40)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified_user_rounded, color: AppColors.badgeApprovedText, size: 24),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Punjab Police Clearance Certificate Verified',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.badgeApprovedText,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Identity & CNIC documents verified by KaamHub Admin.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.badgeApprovedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Sticky Action Bar (Book Now)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                height: 52,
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 20),
                  label: const Text(
                    'Book Now',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
